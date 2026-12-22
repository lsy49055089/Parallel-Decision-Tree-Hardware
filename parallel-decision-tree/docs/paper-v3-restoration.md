# 논문 기반 RTL 재구성 V3 (2026-12)

## 범위 및 출처

- 2025 한국스마트미디어학회 추계학술대회, 「병렬 구조 기반 결정트리 하드웨어 설계 및 분석」 2.1–2.4절, 그림 1/2, 표 1/3.
- 2025-10-10 개발 기록: Decision은 sum + thold의 부호로 CL/CR 및 ADL/ADR 선택, dir = ~n; qmult(Q=4,N=8), qadd, step_mode, leaf_hit 및 C-shadow/leaf-mask.
- 기준 저장소 커밋 `2ca7b6211b7fe139f8f31c33b3c710ae4bdaeed6`의 기존 RTL과 회귀테스트는 그대로 보존한다.
- 원본 전체 RTL, 학습된 모델 가중치/임계값, 37개 원본 벡터 및 최종 합성 원자료는 확보되지 않았다. 이 구현은 확인된 설계 원리를 다시 구현한 개선 버전이지, 원본 바이트 단위 복구나 2025년 실측 재현의 증명은 아니다.
- 4CLK는 이번 작업에서 새로 달성 여부를 검증할 목표다. 논문의 1.37배와 당시 미달성 가능성을 새 구현의 측정값과 혼용하지 않는다.

## Datapath

`v3_ad_memory`는 현재 노드 및 좌·우 후보의 주소 6개를 공유 조회한다. LOAD에서 입력 벡터, 세 노드 ID, 여섯 주소를 함께 등록한다.
각 `v3_un`에는 A-Memory, CL/CR C-Memory, M2, Decision이 있다.

1. A-Memory의 4개 signed 8-bit Q4.4 가중치와 signed 10-bit additive threshold를 사용한다.
2. 4개 곱셈에서 16-bit product를 산술 우시프트한 뒤 8-bit로 절삭한다. Negative quantization은 floor, overflow는 wrap으로 명시한다. 기존 원본의 정확한 overflow/rounding 방식은 확인되지 않아 이 방식을 재구성 명세로 사용한다.
3. 9/10-bit 균형 누산 및 11-bit sum + thold의 부호로 direction을 결정한다. Zero는 Right.
4. C-Memory는 현재 내부 노드 자신의 class가 아니라 좌/우 자식의 class(CL/CR)를 제공한다. 선택 class가 유효하면 address는 INVALID_NODE로 마스킹한다. Class가 없으면 선택 AD를 사용한다.
5. COMPARE에서 세 UN 결과 및 부모 CL/CR(C-shadow)을 같은 에지에 저장한다.
6. Selection Logic은 부모의 direct class를 우선하고, 그렇지 않으면 부모가 선택한 주소와 실제 후보 ID가 일치하는 유효한 UN2/UN3 결과만 채택한다. 선택되지 않은 자식의 class는 무시한다.
7. INVALID_NODE만으로 leaf_hit를 설정하지 않는다. Class/주소 둘 다 무효면 error로 종료한다. step_mode는 실제 소비한 internal-node decisions(1 또는 2), error는 0이다. 과거 step_mode의 제어 신호 인코딩을 그대로 복제한 것은 아니다.

## Controller 및 4 clocks/round

새 4-state 컨트롤러가 accept한 상승 에지 t0에서 vector_start_dbg가 유효하다.

| 에지 | 실행 상태 | 완료 작업 |
|---|---|---|
| t1 | LOAD (001) | input/address registers |
| t2 | COMPARE (010) | 3-UN registered results |
| t3 | DECISION (011) | registered selection |
| t4 | COMMIT (100) | next node or final valid class |

COMMIT은 논문의 DONE 코드 100을 사용하되 중간 탐색에서는 done=0이다. 최종 Class commit에서만 done=1이며, 중간 다음 round의 LOAD는 t5에서 수행한다. start acceptance에서 결과 valid까지 edge 차이를 측정한다. Batch 전환 시의 스케줄링 오버헤드는 따로 측정한다.
SIX_STATE=1은 IDLE/ADVANCE 제어를 추가한 개선형 비교 버전이다. 기존 6-state RTL은 보존한다.
단일 UN 기준선도 동일한 데이터, M2, Decision으로 LOAD/COMPARE/COMMIT 3 clocks/node를 갖도록 구성하였다.

## Fixture

| Parent | Legacy ADL/ADR | Figure 2 ADL/ADR |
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
**논문 Figure 2의 연결 및 leaf/node 타입만 복원**했다. 가중치, class 값 및 37개 입력은 검증을 위한 결정적 합성 fixture이며 원래 학습 데이터는 아니다. PAPER_TREE=0은 이전 저장소의 9개 leaf 경로/37개 예상 Class를 유지한다.
5-bit all-ones node=31, 2-bit all-ones class=3은 각각 예약된 invalid sentinel이다. 현재 구현은 4 features, 8-bit, 위 두 fixed fixtures를 대상으로 한다.

## 실행 및 증거

```bash
python3 parallel-decision-tree/scripts/compare_v3_model.py  # reference only
bash parallel-decision-tree/scripts/run_v3.sh              # RTL tests with Icarus
bash parallel-decision-tree/scripts/run_iverilog.sh        # legacy + v3
```

- `tb_v3_units`: quantization/부호/overflow, 직접 Leaf, 손자 Leaf, 선택되지 않은 Class 무시, invalid address.
- `tb_v3_traversal`: 두 fixture 각각 37 vectors, independent expected class and depth, 4-case coverage, actual step count, individual start→done, batch, invalid request and reset.
- RTL 검증 실행 전에는 PASS나 실측 성능을 주장하지 않는다. 목표는 LV2 6/4, LV3 9/8, LV4 12/8 clocks (mean 1.375x at equal clock periods). 모델 출력은 측정 결과가 아니다.

Vivado (사용자 설치 환경):
```bash
vivado -mode batch -source parallel-decision-tree/scripts/synth_v3.tcl -tclargs v3_single 13.10 xc7a35tcpg236-1
vivado -mode batch -source parallel-decision-tree/scripts/synth_v3.tcl -tclargs v3_parallel 13.10 xc7a35tcpg236-1
```
동일 clock/part에서 post-synthesis WNS, utilization, timing report를 수집한다. Clock-only constraint는 실제 보드의 I/O 제약/route timing 검증을 대체하지 않는다. WNS가 음수이면 13.10ns timing closure로 판단하지 않는다. Vivado 및 실제 Fmax 검증이 끝나기 전에는 FPGA 성능 향상을 주장하지 않는다.

## Initial CI evidence

[GitHub Actions run 19](https://github.com/lsy49055089/Parallel-Decision-Tree-Hardware/actions/runs/51131187142) on `8c08368692c4176af6b0a86188542d9f521dc72d` returned success, with actual RTL start-to-done cycle counts:

| LV | Single | V3 parallel | Cycles ratio |
|---|---:|---:|---:|
| 2 | 6 | 4 | 1.50 |
| 3 | 9 | 8 | 1.125 |
| 4 | 12 | 8 | 1.50 |

Both fixtures passed 37/37 classification for single, improved 4-state, and improved 6-state controllers; all four cases covered. V3 batch completion edge differences = 312 (4-state), 348 (6-state) including batch scheduling overhead. Prior common-datapath legacy tests still report 293/255 for the older controllers with a different traversal/state schedule. These batch values are not the single-vs-parallel speedup. Arithmetic mean of the three cycle ratios = 1.375x, **cycle ratio at equal clock periods only**. Vivado timing and true hardware speedup pending.

## Follow-up CI evidence

[GitHub Actions run 20](https://github.com/lsy49055089/Parallel-Decision-Tree-Hardware/actions/runs/51131709853) on `4bdb2f8fad15d99bd74de37c4b5d028d0223bf11` **PASS**. See job log: all 74 independent fixtures/vectors report actual_leaf, expected class, path, depth and measured cycles. Final Leaf IDs are asserted in all three designs. The two 37-vector batch tests and invalid-request/in-flight reset tests passed, as did legacy regressions. The measured 6/4, 9/8 and 12/8 cycles and V3 312/348 batch cycles were unchanged.

No-debug equal single-vector synthesis wrappers are provided. Vivado is not installed in the current execution environment; Tcl syntax was checked with mock commands, but neither synthesis nor WNS/Fmax is measured. Original learned weights/thresholds and full qmult/qadd source remain unavailable. The new measurement pertains to these two deterministic fixtures, not the complete historical experiment.
