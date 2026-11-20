#!/usr/bin/env bash

#clear

echo "Running zTimer Simulation"

RTL_SRC="../../rtl"

iverilog -g2012 -s ztimer_tb -o ztimer \
    "$RTL_SRC/spi_byte_sm.sv" \
    "$RTL_SRC/spi_core.sv" \
    "$RTL_SRC/spi_device.sv" \
    "$RTL_SRC/cla_counter_24bit.sv" \ 
    "$RTL_SRC/clk_timer.sv" \
    "$RTL_SRC/ztimer.sv" \
    ztimer_tb.sv

vvp ztimer
