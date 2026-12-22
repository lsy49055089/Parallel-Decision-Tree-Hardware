# Paper Reference

The values below are the results reported in the 2025 conference paper, not measurements of the current public RTL. See [RTL design and verification](rtl-design.md) for the separate December 2026 RTL simulation.

## Publication

- **Korean title:** 병렬 구조 기반 결정트리 하드웨어 설계 및 분석
- **English title:** Parallel Decision Tree Hardware Design and Analysis
- **Authors:** SeungYeol Lee, Chung-Soo Lim
- **Venue:** 2025 한국스마트미디어학회 추계학술대회
- **Target:** Xilinx Artix-7 FPGA

## Reviewed Source Material

- Final two-page conference paper PDF
- HWP manuscript
- Eight-slide poster presentation

The source files were reviewed to document the paper specification and are not redistributed in this repository.

## Proposed Architecture

The work parallelizes the traversal of a **single input vector**, rather than only processing multiple vectors in parallel.

1. UN1 evaluates the current parent node.
2. UN2 and UN3 speculatively evaluate the left and right child nodes.
3. Logic uses the UN1 branch direction and the child node/leaf types to select the next node or class.
4. Shared I-Memory and AD-Memory reduce duplicated data and keep the three UNs aligned.

Each Universal Node includes attribute/threshold storage, child-class information, comparison logic and decision logic.

## Paper-Specified FSM

```text
001 LOAD → 010 COMPARE → 011 DECISION → 100 DONE
```

The final paper and poster present this four-state flow. The current public parallel controller uses the fourth state (COMMIT, code 100) for both next-node updates and valid-class completion. Its timing is documented separately in [RTL design and verification](rtl-design.md).

## Four Logic Cases

| Case | Left Child | Right Child | Behavior |
|---:|---|---|---|
| 1 | Node | Node | Use the selected child UN result: class or next node |
| 2 | Node | Leaf | Select direct class or selected child UN result by direction |
| 3 | Leaf | Node | Select direct class or selected child UN result by direction |
| 4 | Leaf | Leaf | Select class and finish traversal |

## Paper-Reported Synthesis Results

| Metric | Single UN | Parallel UN3 | Ratio |
|---|---:|---:|---:|
| LUT | 1,247 | 2,884 | 2.31× |
| FF | 2,309 | 2,516 | 1.09× |
| Clock period | 13.10 ns | 13.10 ns | same |
| Effective frequency | 76.3 MHz | 76.3 MHz | same |
| Total on-chip power | 0.084 W | 0.229 W | 2.73× |

The paper reports WNS > 0 at a clock period of 13.10 ns. The synthesis and timing figures above come from the paper. Vivado synthesis and timing analysis have not been run again on the RTL in this repository.

## Paper-Reported Traversal Cycles

| Tree Level | Single | Parallel | Speedup | Cycle Reduction |
|---|---:|---:|---:|---:|
| LV2 | 6 | 4 | 1.500× | 33.3% |
| LV3 | 9 | 8 | 1.125× | 11.1% |
| LV4 | 12 | 8 | 1.500× | 33.3% |
| Reported average | - | - | 1.37× | - |

### Metric Normalization

The Korean abstract describes a maximum `50%` reduction, while the published cycle table shows a maximum `1.5×` speedup. These are not mathematically identical:

```text
speedup = old cycles / new cycles
cycle reduction = (old cycles - new cycles) / old cycles
```

For `6→4` or `12→8`, the exact values are `1.5× speedup` and `33.3% cycle reduction`. The repository therefore uses the table-derived values in portfolio-facing summaries and preserves the original wording only as a source note.

## Verification Evidence in the Poster

The poster describes ModelSim-based checks for:

- input loading from I-Memory;
- simultaneous UN1–UN3 operation;
- all four Logic cases;
- class agreement with a Python reference model;
- synchronized output timing.

The current repository includes a reproducible Icarus Verilog regression with two 37-vector synthetic fixtures and direct sequential/parallel 4-state/6-state comparisons. This is new repository evidence and is not presented as the original ModelSim result.

## Future Work Recorded in the Sources

- Improve AD-Memory addressing to reduce the four-cycle traversal to three cycles.
- Extend the parallel width beyond three UNs.
- Explore Decision Tree Ensemble and Random Forest structures.
