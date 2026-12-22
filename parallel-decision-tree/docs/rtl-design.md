# RTL 설계 및 검증 명세

현재 공개 RTL(2026.12)은 2025년 학술대회의 논문 아키텍처를 기준으로 구현하고 별도의 결정적 검증 fixture로 기능과 탐색 사이클을 확인한 설계이다. 논문의 2025년 실험 결과와 현재 공개 RTL의 실험 결과는 구분한다.

## Datapath

`dt_ad_memory`는 현재 노드 및 좌·우 후보의 주소 6개를 공유 조회한다. LOAD에서 입력 벡터, 세 노드 ID, 여섯 주소를 함께 등록한다.
각 `dt_un`에는 A-Memory, CL/CR C-Memory, M2, Decision이 있다.

1. A-Memory의 4개 signed 8-bit Q4.4 가중치와 signed 10-bit additive threshold를 사용한다.
2. 4개 곱셈에서 16-bit product를 산술 우시프트한 뒤 8-bit로 절삭한다. Negative quantization은 floor, overflow는 wrap으로 명시한다. 현재 RTL의 명시적인 산술 계약이다.
3. 9/10-bit 균형 누산 및 11-bit sum + thold의 부호로 direction을 결정한다. Zero는 Right.
4. C-Memory는 현재 내부 노드 자신의 class가 아니라 좌/우 자식의 class(CL/CR)를 제공한다. 선택 class가 유효하면 address는 INVALID_NODE로 마스킹한다. Class가 없으면 선택 AD를 사용한다.
5. COMPARE에서 세 UN 결과 및 부모 CL/CR(C-shadow)을 같은 에지에 저장한다.
6. Selection Logic은 부모의 direct class를 우선하고, 그렇지 않으면 부모가 선택한 주소와 실제 후보 ID가 일치하는 유효한 UN2/UN3 결과만 채택한다. 선택되지 않은 자식의 class는 무시한다.
7. INVALID_NODE만으로 leaf_hit를 설정하지 않는다. Class/주소 둘 다 무효면 error로 종료한다. step_mode는 실제 소비한 internal-node decisions(1 또는 2), error는 0이다. 과거 step_mode의 제어 신호 인코딩을 그대로 복제한 것은 아니다.

## Controller 및 4 clocks/round

4-state 컨트롤러가 accept한 상승 에지 t0에서 vector_start_dbg가 유효하다.

| 에지 | 실행 상태 | 완료 작업 |
|---|---|---|
| t1 | LOAD (001) | input/address registers |
| t2 | COMPARE (010) | 3-UN registered results |
| t3 | DECISION (011) | registered selection |
| t4 | COMMIT (100) | next node or final valid class |

COMMIT은 논문의 DONE 코드 100을 사용하되 중간 탐색에서는 done=0이다. 최종 Class commit에서만 done=1이며, 중간 다음 round의 LOAD는 t5에서 수행한다. start acceptance에서 결과 valid까지 edge 차이를 측정한다. Batch 전환 시의 스케줄링 오버헤드는 따로 측정한다.
SIX_STATE=1은 IDLE/ADVANCE 제어를 추가한 비교용 스케줄이다.
단일 UN 기준선도 동일한 데이터, M2, Decision으로 LOAD/COMPARE/COMMIT 3 clocks/node를 갖도록 구성하였다.

## Fixture

| Parent | Regression ADL/ADR | Figure 2 ADL/ADR |
|---|---|---|
| 0 | 1 / 2 | 1 / 2 |
| 1 | 3 / 4 | 3 / 4 |
| 2 | 5 / 6 | 5 / 6 |
| 3 | 7 / 8 | 7 / 8 |
| 5 | 9 / 10 | 11 / 12 |
| 6 | 11 / 12 | 13 / 14 |
| 7 | 13 / 14 | 15 / 16 |
| 12 | 15 / 16 | 25 / 26 |

Figure 2의 leaf ID: 4, 8, 11, 13, 14, 15, 16, 25, 26. Case 1/2/3/4는 Node 0/3/5/6이다.
**Figure 2의 연결 및 leaf/node 타입을 기준으로 구성**했다. 가중치, class 값 및 37개 입력은 검증을 위한 결정적 합성 fixture이며 원래 학습 데이터는 아니다. PAPER_TREE=0은 이전 저장소의 9개 leaf 경로/37개 예상 Class를 유지한다.
5-bit all-ones node=31, 2-bit all-ones class=3은 각각 예약된 invalid sentinel이다. 현재 구현은 4 features, 8-bit, 위 두 fixed fixtures를 대상으로 한다.

## 실행 및 검증

```bash
python3 parallel-decision-tree/scripts/compare_model.py   # independent reference
bash parallel-decision-tree/scripts/run_iverilog.sh      # full current RTL regression
```

- `tb_units`: quantization, 부호, overflow, 직접 Leaf, 손자 Leaf, 선택되지 않은 Class 무시, invalid address.
- `tb_traversal`: 두 검증 fixture 각각 37 vectors, independent expected class and depth, 4가지 Case, 실제 Leaf ID, 탐색 횟수, 개별 start→done, batch, invalid request 및 reset.
- Python 참조 모델과 RTL 시뮬레이션은 별개의 검증이다.

| Leaf depth | Single UN | Parallel UN3 | Cycle ratio |
|---|---:|---:|---:|
| LV2 | 6 | 4 | 1.50× |
| LV3 | 9 | 8 | 1.125× |
| LV4 | 12 | 8 | 1.50× |

2026년 12월의 RTL 시뮬레이션에서 두 fixture의 Class 및 최종 Leaf ID 각각 37/37 일치, 네 가지 Case 검증을 완료했다. 37-vector 배치의 시작부터 완료까지 4-state 312 cycles, 6-state 348 cycles이며 배치 스케줄링 오버헤드를 포함한다. 세 깊이의 사이클 비율 산술평균은 1.375×이며, 동일 클록 주기를 가정한 지표이다.

[자동 회귀 테스트 기록](https://github.com/lsy49055089/Parallel-Decision-Tree-Hardware/actions/workflows/verilog-ci.yml)

## Vivado 합성

```bash
vivado -mode batch -source parallel-decision-tree/scripts/synth.tcl -tclargs single_un 13.10 xc7a35tcpg236-1
vivado -mode batch -source parallel-decision-tree/scripts/synth.tcl -tclargs parallel_un3 13.10 xc7a35tcpg236-1
```

두 Top은 동일한 단일 입력 인터페이스를 가지며 debug 출력은 제외한다. 현재 RTL의 Vivado 재합성, post-route timing, WNS/Fmax, 실제 FPGA 성능은 검증 전이다. Clock-only constraint는 보드 I/O 제약을 대체하지 않는다. 2025년 학회 논문에 보고된 합성 결과는 [Paper Reference](paper-reference.md)에서 별도로 확인할 수 있다.
