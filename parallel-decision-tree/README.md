# Parallel Decision Tree Hardware

현재 노드와 좌·우 자식 노드를 함께 계산하는 3-UN Datapath와 탐색 제어 FSM을 설계했습니다.


<a id="portfolio-navigation"></a>


[개요](#개요) · [담당 역할](#담당-역할) · [설계·구현](#설계구현) · [검증 결과](#검증-결과) · [실행 방법](#실행-방법)

## 논문 기반 개선 RTL V3

2026년 재구성 버전은 논문 Figure 2 주소 구조, CL/CR 기반 조기 분류, fixed-point 연산 및 병렬 탐색 4-clock 탐색을 별도 구현하고 Icarus RTL 시뮬레이션으로 검증했습니다. 기존 6-state/4-state RTL과 검증 기록은 이전 구현의 기록으로 보존됩니다. 2025년 논문 보고값은 이 개선본의 실측 성능이 아닙니다.

- [V3 설계·검증 명세](docs/paper-v3-restoration.md)
- [V3 RTL](rtl/paper_v3)
- [V3 테스트 실행](scripts/run_v3.sh)
### V3 시뮬레이션 측정 결과

| Leaf depth | 동일 V3 단일 UN | V3 병렬 UN | 사이클 비율 |
|---|---:|---:|---:|
| LV2 | 6 | 4 | 1.50× |
| LV3 | 9 | 8 | 1.125× |
| LV4 | 12 | 8 | 1.50× |

- 두 fixture 각각 37/37 분류 결과·최종 Leaf ID·탐색 경로/횟수 검증, 네 가지 Case 및 reset/invalid request 검사 통과.
- 개선 4-state/6-state 배치 완료 edge 차이: 각각 312/348 cycles (37 vectors).
- 위 세 레벨의 평균 사이클 개선 비율 1.375× (동일 클록 가정). **Vivado 재합성, WNS/Fmax 및 실제 FPGA 시간 개선은 미검증.**
- [GitHub Actions V3 검증 run 20](https://github.com/lsy49055089/Parallel-Decision-Tree-Hardware/actions/runs/51131709853) · 검증 소스 `4bdb2f8fad15d99bd74de37c4b5d028d0223bf11`.


## 개요

| 항목 | 내용 |
|---|---|
| 발표 | 2025.11.15 · 한국스마트미디어학회 추계학술대회 · P2-14 |
| 기술 | Verilog · Vivado · Artix-7 · Icarus Verilog |


## 담당 역할

- 3-UN 병렬 Datapath, Node/Leaf 선택 Logic과 탐색 제어 FSM 설계
- 6-state·4-state 제어 구현, 37개 벡터의 분류 결과·동등성 검사
- 논문 작성과 제1저자 학술대회 발표


## 설계·구현

### 연구 아이디어

기존 batch-parallel 결정트리 하드웨어가 여러 입력 벡터를 병렬 처리하는 것과 달리, 이 설계는 **한 입력 벡터가 통과하는 노드 탐색 자체를 병렬화**합니다.

- UN1: 현재 노드 비교
- UN2: 왼쪽 자식 노드 사전 계산
- UN3: 오른쪽 자식 노드 사전 계산
- Logic: UN1의 분기 방향과 자식의 node/leaf 조합에 따라 next node 또는 class 선택

### 핵심 구조

- `I_Memory_ext`가 동일한 입력 벡터를 UN1~UN3에 공급합니다.
- `ad_ro`가 현재 노드와 두 자식 노드의 주소를 동시에 제공합니다.
- 각 `decision_tree` 인스턴스는 attribute/threshold와 class 정보를 사용해 비교·분기 결과를 계산합니다.
- `logic_param_prefetch`는 UN1의 방향에 따라 UN2 또는 UN3의 결과를 선택합니다.
- 선택 결과가 leaf이면 class를 출력하고, node이면 그 주소로 다음 병렬 탐색을 반복합니다.

### 논문의 네 가지 Logic Case

| Case | Left Child | Right Child | Result |
|---:|---|---|---|
| 1 | Node | Node | 선택된 자식의 연산 결과에 따라 next node 또는 class |
| 2 | Node | Leaf | next node 또는 class 선택 |
| 3 | Leaf | Node | class 또는 next node 선택 |
| 4 | Leaf | Leaf | class 확정 후 탐색 종료 |

### 탐색 제어 FSM 설계

최종 제출 논문은 `001 LOAD → 010 COMPARE → 011 DECISION → 100 DONE`의 네 상태를 명시합니다.

| 버전 | 상태 | 역할 |
|---|---|---|
| 6-state FSM | `IDLE · LOAD · PREFETCH · DECIDE · DONE · ADVANCE` | 이전 개발 기반 6-state 공개 구현 |
| 4-state FSM | `LOAD · COMPARE · DECISION · DONE` | 논문에서 정의한 4-state 흐름의 이전 공개 구현 |

4-state 버전은 `active` 플래그로 LOAD 상태의 대기/실행 여부를 구분하지만 별도의 숨은 FSM 상태는 사용하지 않습니다. 분류 데이터패스와 Logic은 두 버전이 동일합니다.

### 향후 개선

- AD-Memory 주소 참조 구조를 개선해 논문의 4-cycle 탐색을 3-cycle로 단축
- 4개 이상의 UN으로 병렬 폭 확장
- Decision Tree Ensemble 또는 Random Forest 구조로 확장


## 검증 결과

### 논문에서 보고한 결과

**결과 출처:** 2025 학술대회 논문 · Xilinx Artix-7 · Vivado · 순차 UN1/병렬 UN3 비교.

| 항목 | 단일 UN | 병렬 UN3 |
|---|---:|---:|
| LUT | 1,247 | 2,884 |
| FF | 2,309 | 2,516 |
| 클록 주기 | 13.10 ns | 13.10 ns |
| 유효 주파수 | 약 76.3 MHz | 약 76.3 MHz |
| Total On-Chip Power | 0.084 W | 0.229 W |

| Tree Level | Single | Parallel | Speedup | Cycle Reduction |
|---|---:|---:|---:|---:|
| LV2 | 6 | 4 | 1.50× | 33.3% |
| LV3 | 9 | 8 | 1.12× | 11.1% |
| LV4 | 12 | 8 | 1.50× | 33.3% |
| 논문 평균 | - | - | 1.37× | - |

### 이전 공개 RTL 분류·동등성 검사 (legacy)

테스트 항목:

1. `tb_top_prefetch_depth4_scenario`
   - 37개 입력 벡터 분류
   - 예상 class 일치 확인
   - `done`이 반드시 `state=100`에서만 발생하는지 확인
2. `tb_refined_4state_equivalence`
   - 6-state와 4-state의 37개 결과 전수 비교
   - 두 FSM의 분류 결과와 배치 완료 사이클 확인

GitHub Actions에서도 같은 회귀 테스트를 자동 실행합니다.

| Repository Regression | Result |
|---|---:|
| 6-state FSM | 37 / 37 PASS |
| 4-state FSM | 37 / 37 equivalent |
| 6-state batch completion | 293 cycles |
| 4-state batch completion | 255 cycles |

### 합성 기록의 구분

| Source | Tool / Target | Timing | Status |
|---|---|---|---|
| 최종 논문 | Vivado, Xilinx Artix-7 | 13.10 ns, WNS > 0 | 논문 보고값 |
| 과거 개발 로그 | Vivado 2023.2, `xc7a35tcpg236-1` | 10 ns target, WNS -3.083 ns | timing optimization 전 기록 |
| 현재 저장소 RTL | Icarus Verilog regression | functional simulation | Vivado 재합성 전 |

### 학술대회 발표

**2025 한국스마트미디어학회 추계학술대회 · 2025.11.15 · 포스터 P2-14 · 제1저자 발표**

<p align="center">
  <img src="../assets/decision-tree-conference-program.png" alt="2025 추계학술대회 발표 프로그램의 일시·장소와 P2-14 논문 제목·저자" width="900">
</p>


## 실행 방법

<a id="테스트"></a>

### Icarus Verilog 실행

Icarus Verilog가 설치된 Linux 환경에서 저장소 루트 기준으로 실행합니다.

```bash
bash parallel-decision-tree/scripts/run_iverilog.sh
```


### 제어 구조와 검증 범위

논문에는 4-state 제어 흐름을 실었으며, 이전 공개 RTL의 두 FSM에는 같은 데이터패스와 37개 검증용 입력 벡터를 적용한 기능 비교를 보존합니다. V3는 별도의 개선 구현입니다.

- [논문 명세와 수치](docs/paper-reference.md)
- [검증용 트리와 입력 벡터](docs/rtl-verification.md)

### 디렉터리

```text
parallel-decision-tree/
├── rtl/
│   ├── common/
│   │   ├── I_Memory_ext.v
│   │   ├── ad_ro.v
│   │   ├── decision_tree.v
│   │   └── logic_param_prefetch.v
│   ├── fsm_6state/
│   │   └── top_prefetch_un3.v
│   ├── refined_4state/
│   │   └── top_prefetch_un3_4state.v
│   └── paper_v3/           # paper-aligned new implementation
├── tb/
│   ├── tb_top_prefetch_depth4_scenario.v
│   └── tb_refined_4state_equivalence.v
├── scripts/run_iverilog.sh
└── docs/
    ├── paper-reference.md
    └── rtl-verification.md
```


---

[웹 포트폴리오](https://seungyeol-rtl-portfolio.azuretide33.chatgpt.site) · [GitHub 프로필](https://github.com/lsy49055089)

[논문](https://github.com/lsy49055089/Parallel-Decision-Tree-Hardware) · [RTL / FPGA Design](https://github.com/lsy49055089/RTL-Design-Projects) · [Design Verification](https://github.com/lsy49055089/RTL-Verification-Projects) · [Embedded Systems](https://github.com/lsy49055089/Embedded-Systems-Projects) · [AI / CV](https://github.com/lsy49055089/AI-Projects)
