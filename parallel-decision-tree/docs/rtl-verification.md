# 병렬 결정트리 RTL 검증 조건 (이전 공개 RTL)

이 문서의 293/255 결과는 기존 공개 RTL에 대한 기록입니다. 새 V3의 CL/CR 기반 판정과 실제 Cycle 결과는 [V3 검증 및 명세](paper-v3-restoration.md)를 참조하세요.

## 제어 구조와 시험 범위

- `rtl/fsm_6state`는 대기와 다음 입력 준비를 각각 `IDLE`과 `ADVANCE`에서 처리합니다.
- `rtl/refined_4state`는 논문의 네 가지 상태를 사용합니다. `LOAD`에서 시작 요청을 받고 `DONE`에서 다음 입력의 처리 여부를 결정합니다.
- 두 FSM에 같은 데이터패스와 입력 37개를 적용해 분류 결과와 배치 완료 시점을 비교합니다.

## 검토한 최종 산출물

- `2025 추계학술대회 논문_이승열.hwp`
- `2025 추계학술대회 논문_이승열-수정 (2).hwp.pdf`
- `이승열-포스터.pptx`

최종 PDF와 포스터는 4-state FSM, 세 UN의 병렬 구조, 네 가지 Logic case, Artix-7 합성 표와 트리 레벨별 cycle 결과를 공통으로 설명합니다. 세부 근거와 수치 계산은 [`paper-reference.md`](paper-reference.md)에 정리했습니다.

## 논문에서 직접 확인된 내용

- 논문 제목: `병렬 구조 기반 결정트리 하드웨어 설계 및 분석`
- 영문 제목: `Parallel Decision Tree Hardware Design and Analysis`
- 학술대회: 2025 한국스마트미디어학회 추계학술대회
- 한 입력 벡터에 대해 UN1~UN3이 현재 노드와 양쪽 자식 노드를 병렬 계산합니다.
- 세 UN은 공통 I-Memory와 하나의 외부 AD-Memory를 공유합니다.
- 각 UN은 A-Memory, C-Memory, 비교 연산부(M2), Decision 기능을 포함합니다.
- Logic은 node/leaf 조합의 네 가지 case를 처리합니다.
- 논문 상태 코드는 `001 LOAD → 010 COMPARE → 011 DECISION → 100 DONE`입니다.
- Xilinx Artix-7 합성 결과는 13.10 ns 주기에서 WNS > 0을 보고합니다.
- 논문 표의 cycle 결과는 LV2 `6→4`, LV3 `9→8`, LV4 `12→8`, 평균 speedup `1.37×`입니다.

## RTL 구성과 주요 파라미터

- 6-state 설계 및 테스트벤치 파일:
  - `top_prefetch_un3.v`
  - `I_Memory_ext.v`
  - `ad_ro.v`
  - `decision_tree.v`
  - `logic_param_prefetch.v`
  - `tb_top_prefetch_depth4_scenario.v`
- 주요 파라미터:
  - `ATTR_NUM=4`
  - `ATTR_NUM_ENC=2`
  - `WORD_LEN=8`
  - `ND_NUM_ENC=5`
  - `CLASS_ENC=2`
  - `MAX_ND=32`
  - `ADDER_TREE_DEPTH=2`
  - `STATE_ENC=3`
  - `IN_NUM_ENC=6`
  - `IN_NUM=37`
  - `FRAC_BITS=4`
- Logic은 `UN1_direction=0`일 때 UN2, `1`일 때 UN3 결과를 선택합니다.
- 최종 Logic 수정본은 `class != INVALID_CLASS`로 leaf 해결 여부를 판정합니다.
- 테스트 트리의 내부 노드는 `0,1,2,3,5,6,7,12`입니다.
- 과거 Vivado 합성 기록에는 `Controller.state`가 six-state one-hot으로 인코딩된 로그가 있습니다.

6-state와 4-state는 모두 본인이 설계한 FSM입니다. 최종 논문에는 4-state 제어 흐름이 기재되어 있으며, 저장소에서는 두 구현의 기능 동등성과 완료 사이클을 확인합니다.

## 검증용 트리와 메모리 초기값

논문 실험 당시의 전체 소스와 메모리 초기값은 확인되지 않았습니다. 이 저장소에서는 다음 트리와 입력값으로 두 FSM의 동작을 검사합니다.

- AD-Memory의 자식 연결:
  - `0→(1,2)`, `1→(3,4)`, `2→(5,6)`, `3→(7,8)`
  - `5→(9,10)`, `6→(11,12)`, `7→(13,14)`, `12→(15,16)`
- A-Memory는 각 내부 노드에서 한 특성만 비교하는 one-hot Q4.4 계수를 사용합니다.
- C-Memory class map은 `2'b11`을 invalid 값으로 예약하고 class 0~2를 사용합니다.
- I-Memory의 37개 벡터는 아홉 leaf 경로를 반복해서 모두 검증하도록 구성했습니다.
- 6-state FSM은 `100 DONE` 다음에 `101 ADVANCE`로 이동합니다. 다음 입력이 있으면 `001 LOAD`로, 배치가 끝나면 `000 IDLE`로 이동합니다.

이 시험은 노드와 리프 판정, 배치 진행, 두 FSM의 분류 결과 일치를 확인합니다. 37개 벡터의 통과율은 학습 데이터에 대한 분류 정확도와 구분합니다.

## 상태별 완료 기준

### 6-state FSM

`done`은 DECIDE에서 class가 확정되는 상승 에지에 설정되며, 출력 파형상 `state=100 (DONE)`인 한 클록 동안 유효합니다. `101 (ADVANCE)`은 결과 계산 시간이 아니라 다음 벡터 준비/배치 종료 상태입니다.

### 4-state FSM

`done`은 DECISION에서 class가 확정되는 상승 에지에 설정되며, `state=100 (DONE)` 동안 유효합니다. 다음 벡터 진행과 종료 판정은 DONE에서 처리합니다.

## 결과 출처 구분

| 출처 | LUT | FF | 주기/타이밍 | 의미 |
|---|---:|---:|---|---|
| 과거 Vivado post-synthesis 로그 | 3,120 | 2,526 | 10 ns target, WNS -3.083 ns | 개발 중간 기록 |
| 최종 논문 표 | 2,884 | 2,516 | 13.10 ns, WNS > 0 | 병렬 UN3 논문 보고값 |
| 현재 repository regression | - | - | 6-state 293 / 4-state 255 batch cycles | 두 FSM의 분류 결과와 완료 사이클 비교 |

논문의 평균 1.37배는 순차 탐색과 병렬 탐색의 성능 비율입니다. 293클록과 255클록은 두 병렬 FSM이 각각 37개 입력을 모두 처리할 때까지 걸린 클록 수입니다.
