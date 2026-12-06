SHELL := /usr/bin/env bash
UVM_TESTNAME ?= axi_pwm_uvm_test

.PHONY: sim clean

sim:
	UVM_TESTNAME=$(UVM_TESTNAME) bash ./run_questa.sh

clean:
	bash ./scripts/clean.sh
