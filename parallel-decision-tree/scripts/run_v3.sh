#!/usr/bin/env bash
set -eu
PROJECT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$PROJECT_DIR"
mkdir -p build
for tb in tb_v3_units tb_v3_traversal; do
    iverilog -g2012 -Wall -s "$tb" -o "build/$tb.out" rtl/paper_v3/*.v "tb/$tb.v"
    vvp "build/$tb.out"
done
