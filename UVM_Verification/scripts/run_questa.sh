#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
UVM_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd -- "$UVM_DIR/.." && pwd)"
cd "$UVM_DIR"

: "${UVM_HOME:?Set UVM_HOME to the root of a UVM installation}"
TEST_NAME="${UVM_TESTNAME:-axi_pwm_uvm_test}"

if ! command -v vlog >/dev/null 2>&1 || ! command -v vsim >/dev/null 2>&1; then
  echo "Questa/ModelSim commands vlog and vsim must be available on PATH." >&2
  exit 2
fi

if [[ ! -f "$UVM_HOME/src/uvm_pkg.sv" ]]; then
  echo "Cannot find uvm_pkg.sv under UVM_HOME=$UVM_HOME" >&2
  exit 2
fi

rm -rf work
vlib work

vlog -sv -timescale 1ns/1ps \
  +incdir+. \
  +incdir+ral \
  +incdir+tests \
  +incdir+"$UVM_HOME/src" \
  "$UVM_HOME/src/uvm_pkg.sv" \
  "$REPO_ROOT/axi_pwm_peripheral.v" \
  axi_pwm_if.sv \
  axi_pwm_uvm_pkg.sv \
  axi_pwm_sva_checker.sv \
  tb_axi_pwm_uvm.sv

vsim -c -coverage -assertdebug tb_axi_pwm_uvm \
  "+UVM_TESTNAME=$TEST_NAME" \
  -do 'run -all; coverage report -summary; quit -f'
