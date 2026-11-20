#To run rtl and tb
iverilog -o ctimer.out \
clk_timer_tb.sv \
../../rtl/clk_timer.sv \
../../rtl/cla_counter_24bit.sv 


#To show output to terminal
vvp ctimer.out
