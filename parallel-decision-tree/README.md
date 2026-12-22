# Parallel Decision Tree Hardware

[프로젝트 개요 및 연구 결과](../README.md)

## RTL 소스

| 디렉터리 | 구성 |
|---|---|
| [core](rtl/core) | I/AD/A/C-Memory, M2, Decision, Selection Logic |
| [parallel](rtl/parallel) | 3-UN 병렬 Datapath 및 4-state/6-state FSM |
| [sequential](rtl/sequential) | 단일 UN 비교 모델 |
| [synth](rtl/synth) | 같은 I/O 조건의 합성 Wrapper |
| [tb](tb) | 산술 및 탐색 검증 |
| [scripts](scripts) | 회귀 테스트, Python 참조 모델 및 Vivado 합성 |

## 상세 자료

- [RTL 설계 및 검증 명세](docs/rtl-design.md)
- [2025 학회 논문 명세 및 합성 결과](docs/paper-reference.md)

현재 공개 RTL의 기능·사이클 검증은 2026년 12월의 기능 검증용 데이터로 수행했습니다. 논문의 2025년 실험 데이터와 현재 검증 fixture는 구분합니다. Vivado 타이밍 및 실제 FPGA 성능은 검증 전입니다.

저장소 루트에서 실행:

```bash
bash parallel-decision-tree/scripts/run_iverilog.sh
python3 parallel-decision-tree/scripts/compare_model.py
```
