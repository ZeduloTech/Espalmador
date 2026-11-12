v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
N 240 40 280 40 {lab=bod_rst}
N 240 70 280 70 {lab=Out}
N 240 10 280 10 {lab=V_ctrl}
N 240 -20 280 -20 {lab=V_bias}
N 120 -80 120 -60 {lab=VDD}
N 120 110 120 140 {lab=VSS}
C {code.sym} 330 -180 0 0 {name=BOD_very_short_supply_drop_duration_tb
SIM=ngspice 
only_toplevel=false 
value="

* Power Supplies & PWL Source (10 ns drop from 3.3V to 1.8V at t=100ns)
VVDD VDD 0 PWL(0 3.3V 100n 3.3V 100.1n 0.6V 120.1n 0.6V 120.2n 3.3V 400n 3.3V)
VVSS VSS 0 DC 0

* GF180MCU PDK Includes
.include $PDK_ROOT/$PDK/libs.tech/ngspice/design.ngspice
.lib $PDK_ROOT/$PDK/libs.tech/ngspice/sm141064.ngspice typical
.lib $PDK_ROOT/$PDK/libs.tech/ngspice/sm141064.ngspice res_typical
.include $PDK_ROOT/$PDK/libs.ref/gf180mcu_as_sc_mcu7t3v3/spice/gf180mcu_as_sc_mcu7t3v3.spice

.options temp = 25

.tran 0.1n 400n

.control
  run

  * 1. MINIMUM VOLTAGES (DURING BROWNOUT GLITCH)
  meas tran v_reset_min min v(bod_rst) from=90n to=400n
  meas tran v_ctrl_min  min v(V_ctrl) from=90n to=400n

  * Timestamp when VDD drops below V_trip (2.77 V)
  meas tran t_vdd_drop WHEN v(VDD)=2.77 fall=1 from=90n to=400n

  * Timestamp when RESET falls active-LOW through 1.65 V
  meas tran t_assert WHEN v(bod_rst)=1.65 fall=1 from=90n to=400n

  * Timestamp when VDD recovers back above V_trip (2.77 V)
  meas tran t_vdd_recover WHEN v(VDD)=2.77 rise=1 from=100n to=400n

  * Timestamp when RESET releases back HIGH through 1.65 V
  meas tran t_end WHEN v(bod_rst)=1.65 rise=1 from=100n to=400n

  let reaction_delay = t_assert - t_vdd_drop
  let release_delay  = t_end - t_vdd_recover
  let pulse_width    = t_end - t_assert

  print v_reset_min v_ctrl_min
  print t_vdd_drop t_assert reaction_delay
  print t_vdd_recover t_end release_delay
  print pulse_width
  
  plot v(VDD) v(bod_rst) v(V_ctrl)
.endc
"}
C {iopin.sym} 20 -140 0 0 {name=p1 lab=VDD}
C {iopin.sym} 20 -100 0 0 {name=p2 lab=VSS}
C {opin.sym} 280 40 0 0 {name=p14 lab=bod_rst}
C {opin.sym} 280 70 0 0 {name=p3 lab=Out}
C {opin.sym} 280 10 0 0 {name=p4 lab=V_ctrl}
C {opin.sym} 280 -20 0 0 {name=p5 lab=V_bias}
C {lab_pin.sym} 120 -80 0 1 {name=p6 lab=VDD}
C {lab_pin.sym} 120 140 0 1 {name=p7 lab=VSS}
C {brownout.sym} 20 -30 0 0 {name=x1}
