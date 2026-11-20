#To run rtl and tb
iverilog -o lac.out \
cla_counter_24bit_tb.sv \
../../rtl/cla_counter_24bit.sv 


#To show output to terminal
vvp lac.out
