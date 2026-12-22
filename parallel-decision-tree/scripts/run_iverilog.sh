#!/usr/bin/env bash
set -eu
PROJECT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$PROJECT_DIR"
mkdir -p build
for tb in tb_units tb_traversal; do
    iverilog -g2012 -Wall -s "$tb" -o "build/$tb.out" rtl/core/*.v rtl/parallel/*.v rtl/sequential/*.v rtl/synth/*.v "tb/$tb.v"
    vvp "build/$tb.out"
done
