#!/usr/bin/env bash
set -euo pipefail

: "${UVM_HOME:?Set UVM_HOME to the root of your UVM installation}"

vlib work
vlog -sv -timescale 1ns/1ps \
  +incdir+"${UVM_HOME}/src" \
  "${UVM_HOME}/src/uvm_pkg.sv" \
  ../axi_pwm_peripheral.v \
  axi_pwm_if.sv \
  axi_pwm_uvm_pkg.sv \
  axi_pwm_sva_checker.sv \
  tb_axi_pwm_uvm.sv

vsim -c -assertdebug tb_axi_pwm_uvm +UVM_TESTNAME=axi_pwm_uvm_test \
  -do 'run -all; quit -f'
