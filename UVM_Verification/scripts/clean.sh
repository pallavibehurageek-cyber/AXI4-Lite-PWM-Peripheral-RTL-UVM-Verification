#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
UVM_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
cd "$UVM_DIR"

rm -rf work transcript vsim.wlf modelsim.ini
find . -type f \( -name "*.log" -o -name "*.ucdb" -o -name "*.wlf" \) -delete
