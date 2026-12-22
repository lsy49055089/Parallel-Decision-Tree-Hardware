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

Icarus Verilog와 Python 참조 모델로 기능 및 탐색 사이클을 검증합니다. Vivado 합성 방법은 RTL 설계 및 검증 명세를 참조하세요.

저장소 루트에서 실행:

```bash
bash parallel-decision-tree/scripts/run_iverilog.sh
python3 parallel-decision-tree/scripts/compare_model.py
```
