<a id="parallel-decision-tree-hardware"></a>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/readme/header-dark.svg">
  <img src="./assets/readme/header-light.svg" width="100%" alt="Parallel Decision Tree">
</picture>

한 입력 벡터의 현재 노드와 좌·우 자식 노드를 병렬 계산하는 FPGA 결정트리 분류기입니다.


<a id="portfolio-navigation"></a>


[개요](#개요) · [담당 역할](#담당-역할) · [설계·구현](#설계구현) · [검증 결과](#검증-결과) · [실행 방법](#실행-방법)

## 개요

| 항목 | 내용 |
|---|---|
| 논문 | 병렬 구조 기반 결정트리 하드웨어 설계 및 분석 |
| 영문 제목 | Parallel Decision Tree Hardware Design and Analysis |
| 발표 | 2025.11.15 · 한국스마트미디어학회 추계학술대회 · 포스터 P2-14 |
| 저자 | SeungYeol Lee · Chung-Soo Lim |
| 기술 | Verilog · Vivado · Artix-7 · Icarus Verilog |

## 담당 역할

- 현재 노드 및 좌·우 자식 후보의 병렬 평가를 위한 3-UN Datapath 설계
- Node/Leaf 판정 Logic 및 탐색 제어 FSM 설계
- 순차/병렬 구조 비교, 논문 작성 및 제1저자 학술대회 발표

## 설계·구현

<a id="research-contribution"></a>

### 병렬 탐색 구조

여러 입력 벡터를 병렬 처리하는 대신 **한 입력 벡터의 결정트리 탐색 자체**를 병렬화합니다. UN1이 현재 노드를 평가하는 동안 UN2와 UN3는 각각 좌·우 자식 후보를 미리 연산합니다.

<a id="architecture"></a>

### 시스템 구조

<p align="center">
  <img src="./assets/architecture-paper.svg" alt="Parallel Decision Tree architecture" width="100%">
</p>

- 공유 I-Memory와 AD-Memory에서 입력 및 노드 주소를 세 UN에 전달합니다.
- 각 UN은 A-Memory, C-Memory(CL/CR), M2 연산부, Decision 로직으로 구성됩니다.
- C-Memory의 좌·우 자식 Class를 확인하고, 선택된 자식이 내부 노드이면 해당 자식 UN의 연산 결과를 채택합니다.
- 세 UN의 결과를 동일한 클럭 에지에 저장한 뒤 Selection Logic으로 최종 Class 또는 다음 노드 주소를 선택합니다.

<a id="four-logic-cases"></a>

### Node/Leaf 선택

| Case | Left Child | Right Child | Logic Result |
|---:|---|---|---|
| 1 | Node | Node | 선택된 자식 UN의 Class 또는 다음 노드 주소 |
| 2 | Node | Leaf | 직접 Class 또는 선택된 자식 UN 결과 |
| 3 | Leaf | Node | 직접 Class 또는 선택된 자식 UN 결과 |
| 4 | Leaf | Leaf | 선택된 Class 확정 및 종료 |

<a id="controller-implementations"></a>

### 4-State FSM

| State | 역할 |
|---|---|
| LOAD (001) | 입력과 주소를 레지스터에 저장 |
| COMPARE (010) | 세 UN 병렬 연산 결과 저장 |
| DECISION (011) | Selection Logic 결과 저장 |
| COMMIT (100) | Class 확정 또는 다음 탐색 주소 갱신 |

4-State 병렬 구조는 탐색 라운드당 4 CLK를 사용합니다. 같은 Datapath의 단일 UN은 노드당 3 CLK를 사용합니다. 6-State 비교 스케줄은 IDLE/ADVANCE를 추가합니다. 논문의 DONE(100)에 대응하는 현재 RTL의 COMMIT은 중간 주소 갱신에도 사용되며, 최종 Class가 유효할 때만 done을 출력합니다.

## 검증 결과

<a id="verification"></a>

### RTL 기능 및 사이클 검증

2026년 12월 현재 공개 RTL을 논문 아키텍처에 따라 구현하고 검증했습니다. Figure 2의 트리 연결 구조를 포함한 두 개의 결정적 검증 fixture를 사용했으며 가중치·Class·입력값은 기능 검증용입니다. 이 결과는 2025년 논문 실험과 별개입니다.

| 검증 항목 | 결과 |
|---|---|
| 단일 UN / 4-State / 6-State 분류 결과 및 최종 Leaf | 각 fixture 37/37 PASS (총 74개 벡터) |
| Selection Logic의 네 가지 Case | PASS |
| Fixed-point 연산, invalid request, reset | PASS |
| 순차 탐색 | 3 CLK / 내부 노드 |
| 병렬 탐색 | 4 CLK / 라운드 |

| 탐색 깊이 | Single UN | Parallel UN3 | 사이클 비율 |
|---|---:|---:|---:|
| LV2 | 6 | 4 | 1.50× |
| LV3 | 9 | 8 | 1.125× |
| LV4 | 12 | 8 | 1.50× |

**평균 1.375×** — 세 탐색 깊이별 사이클 비율의 산술평균이며 동일 동작 주파수를 가정합니다. 현재 RTL의 Vivado 합성, WNS/Fmax 및 실제 FPGA 성능은 검증 전입니다.

[자동 회귀 테스트 결과](https://github.com/lsy49055089/Parallel-Decision-Tree-Hardware/actions/workflows/verilog-ci.yml) · [상세 RTL 설계 및 검증 명세](./parallel-decision-tree/docs/rtl-design.md)

<a id="paper-reported-fpga-results"></a>

### 논문 보고 합성·성능 결과 (2025)

**출처:** 2025 학술대회 논문 · Xilinx Artix-7 · Vivado · 단일 UN/병렬 UN3 비교. 아래 수치는 현재 RTL의 재합성 결과가 아닙니다.

| Metric | Single UN | Parallel UN3 |
|---|---:|---:|
| LUT | 1,247 | 2,884 |
| FF | 2,309 | 2,516 |
| Clock period | 13.10 ns | 13.10 ns |
| Effective frequency | 약 76.3 MHz | 약 76.3 MHz |
| Total on-chip power | 0.084 W | 0.229 W |

| Tree Level | Single | Parallel | Speedup |
|---|---:|---:|---:|
| LV2 | 6 cycles | 4 cycles | 1.50× |
| LV3 | 9 cycles | 8 cycles | 1.12× |
| LV4 | 12 cycles | 8 cycles | 1.50× |
| Paper average | - | - | **1.37×** |

<details>
<summary><strong>제출 논문의 원본 그림과 결과표</strong></summary>
<p align="center">
  <img src="./assets/submitted-paper-figures.svg" alt="Submitted paper Figure 1 and FPGA result tables" width="100%">
</p>
</details>

[논문 명세 및 성능 계산 기준](./parallel-decision-tree/docs/paper-reference.md)

<a id="conference-presentation"></a>

### 학술대회 발표

**2025 한국스마트미디어학회 추계학술대회 · 2025.11.15 · 포스터 P2-14 · 제1저자 발표**

<p align="center">
  <img src="./assets/decision-tree-conference-program.png" alt="2025 추계학술대회 발표 프로그램의 P2-14 논문 제목·저자" width="900">
</p>

## 실행 방법

```bash
bash parallel-decision-tree/scripts/run_iverilog.sh
python3 parallel-decision-tree/scripts/compare_model.py
```

### Vivado 합성 스크립트

```bash
vivado -mode batch -source parallel-decision-tree/scripts/synth.tcl -tclargs single_un 13.10 xc7a35tcpg236-1
vivado -mode batch -source parallel-decision-tree/scripts/synth.tcl -tclargs parallel_un3 13.10 xc7a35tcpg236-1
```

<a id="repository-structure"></a>

### 디렉터리

```text
parallel-decision-tree/
├── rtl/
│   ├── core/           # Memory, M2, Decision, Selection Logic
│   ├── parallel/       # 3-UN Datapath and controller
│   ├── sequential/     # Single-UN baseline
│   └── synth/          # No-debug synthesis interface
├── tb/                 # Unit and traversal tests
├── scripts/            # Icarus, Python reference, Vivado
└── docs/               # Design and paper reference
```

<a id="project-links"></a>

- [RTL 소스](./parallel-decision-tree/rtl)
- [테스트벤치](./parallel-decision-tree/tb)
- [RTL 설계 및 검증 명세](./parallel-decision-tree/docs/rtl-design.md)
- [Paper Reference](./parallel-decision-tree/docs/paper-reference.md)
- [개발 이력](https://github.com/lsy49055089/Parallel-Decision-Tree-Hardware/tree/development-history)

---

[웹 포트폴리오](https://seungyeol-rtl-portfolio.azuretide33.chatgpt.site) · [GitHub 프로필](https://github.com/lsy49055089)

[논문](https://github.com/lsy49055089/Parallel-Decision-Tree-Hardware) · [RTL / FPGA Design](https://github.com/lsy49055089/RTL-Design-Projects) · [Design Verification](https://github.com/lsy49055089/RTL-Verification-Projects) · [Embedded Systems](https://github.com/lsy49055089/Embedded-Systems-Projects) · [AI / CV](https://github.com/lsy49055089/AI-Projects)
