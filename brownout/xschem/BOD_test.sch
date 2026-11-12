v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
N 100 80 100 220 {lab=V_bias}
N 100 220 120 220 {lab=V_bias}
N 160 -80 160 -30 {lab=VDD}
N 160 110 160 190 {lab=V_ctrl}
N 160 30 160 110 {lab=V_ctrl}
N 100 0 100 80 {lab=V_bias}
N 100 0 120 0 {lab=V_bias}
N -20 60 100 60 {lab=V_bias}
N 160 110 200 110 {lab=V_ctrl}
N 160 -120 160 -80 {lab=VDD}
N -20 -120 160 -120 {lab=VDD}
N -20 -120 -20 -90 {lab=VDD}
N -20 380 -20 410 {lab=VSS}
N -20 410 160 410 {lab=VSS}
N 160 250 160 410 {lab=VSS}
N -20 140 -20 200 {lab=V_bias}
N -20 260 -20 320 {lab=#net1}
N 20 170 20 230 {lab=V_bias}
N -20 170 20 170 {lab=V_bias}
N 20 290 20 350 {lab=#net1}
N -20 290 20 290 {lab=#net1}
N 160 -30 160 0 {lab=VDD}
N 160 220 160 250 {lab=VSS}
N -20 350 -20 380 {lab=VSS}
N -60 230 -20 230 {lab=VSS}
N -20 -30 -20 140 {lab=V_bias}
N 260 360 300 360 {lab=V_ctrl}
N 260 -60 260 360 {lab=V_ctrl}
N 260 60 300 60 {lab=V_ctrl}
N 260 220 300 220 {lab=V_ctrl}
N 340 -110 340 -80 {lab=VDD}
N 340 360 340 390 {lab=VSS}
N 340 250 340 330 {lab=#net2}
N 340 110 340 190 {lab=#net3}
N 340 -50 340 30 {lab=#net4}
N 340 390 340 420 {lab=VSS}
N 340 -140 340 -110 {lab=VDD}
N 340 60 380 60 {lab=VDD}
N 340 220 380 220 {lab=VSS}
N 340 -20 460 -20 {lab=#net4}
N 340 300 460 300 {lab=#net2}
N 490 40 490 260 {lab=#net3}
N 340 90 340 110 {lab=#net3}
N 260 -80 260 -60 {lab=V_ctrl}
N 260 -80 300 -80 {lab=V_ctrl}
N 490 20 490 40 {lab=#net3}
N 490 140 540 140 {lab=#net3}
N 490 300 490 340 {lab=VSS}
N 490 -60 490 -20 {lab=VDD}
N 200 140 260 140 {lab=V_ctrl}
N 520 -20 560 -20 {lab=VSS}
N 520 300 560 300 {lab=VDD}
N 1050 140 1070 140 {lab=bod_rst}
N 200 110 200 140 {lab=V_ctrl}
N 340 140 490 140 {lab=#net3}
N 540 140 580 140 {lab=#net3}
N 950 140 970 140 {lab=Out}
N 920 140 950 140 {lab=Out}
N 660 20 720 20 {lab=VDD}
N 660 260 720 260 {lab=VSS}
N 910 310 910 330 {lab=VSS}
N 910 330 970 330 {lab=VSS}
N 970 310 970 330 {lab=VSS}
N 940 310 940 330 {lab=VSS}
N 940 330 940 350 {lab=VSS}
N 940 250 940 270 {lab=Out}
N 940 140 940 250 {lab=Out}
N 720 110 720 150 {lab=Out}
N 660 80 660 180 {lab=#net3}
N 660 80 680 80 {lab=#net3}
N 660 180 660 200 {lab=#net3}
N 660 200 680 200 {lab=#net3}
N 720 150 720 170 {lab=Out}
N 720 200 720 230 {lab=VSS}
N 720 50 720 80 {lab=VDD}
N 720 20 720 50 {lab=VDD}
N 720 230 720 260 {lab=VSS}
N 940 350 940 420 {lab=VSS}
N 820 140 920 140 {lab=Out}
N 580 140 660 140 {lab=#net3}
N 720 140 820 140 {lab=Out}
N 800 240 800 280 {lab=Out}
N 800 340 800 420 {lab=VSS}
N 720 310 760 310 {lab=V_ctrl}
N 800 140 800 240 {lab=Out}
N 800 310 840 310 {lab=VDD}
C {symbols/ppolyf_u_1k.sym} -20 -60 0 0 {name=R1
W=1e-6
L=1000e-6
model=ppolyf_u_1k
spiceprefix=X
m=1}
C {symbols/pfet_03v3.sym} 140 0 0 0 {name=M1
L=0.35u
W=2.0u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=pfet_03v3
spiceprefix=X
}
C {symbols/nfet_03v3.sym} 140 220 0 0 {name=M2
L=10.0u
W=2.0u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=nfet_03v3
spiceprefix=X
}
C {symbols/nfet_03v3.sym} 0 350 0 1 {name=M3
L=0.5u
W=1.0u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=nfet_03v3
spiceprefix=X
}
C {symbols/nfet_03v3.sym} 0 230 0 1 {name=M4
L=0.5u
W=1.0u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=nfet_03v3
spiceprefix=X
}
C {iopin.sym} -220 -100 0 0 {name=p1 lab=VDD}
C {iopin.sym} -220 -60 0 0 {name=p2 lab=VSS}
C {lab_pin.sym} 60 -120 1 0 {name=p3 sig_type=std_logic lab=VDD}
C {lab_pin.sym} 60 410 3 0 {name=p4 sig_type=std_logic lab=VSS}
C {iopin.sym} 160 80 0 0 {name=p5 sig_type=std_logic lab=V_ctrl}
C {lab_pin.sym} -40 -60 0 0 {name=p6 sig_type=std_logic lab=VSS}
C {lab_pin.sym} -60 230 0 0 {name=p7 sig_type=std_logic lab=VSS}
C {symbols/pfet_03v3.sym} 320 -80 0 0 {name=M5
L=0.35u
W=2.0u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=pfet_03v3
spiceprefix=X
}
C {symbols/pfet_03v3.sym} 320 60 0 0 {name=M6
L=0.35u
W=2.0u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=pfet_03v3
spiceprefix=X
}
C {symbols/nfet_03v3.sym} 320 220 0 0 {name=M7
L=0.5u
W=1.0u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=nfet_03v3
spiceprefix=X
}
C {symbols/nfet_03v3.sym} 320 360 0 0 {name=M8
L=0.5u
W=1.0u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=nfet_03v3
spiceprefix=X
}
C {lab_pin.sym} 340 420 1 1 {name=p10 sig_type=std_logic lab=VSS}
C {lab_pin.sym} 340 -140 3 1 {name=p11 sig_type=std_logic lab=VDD}
C {lab_pin.sym} 380 60 0 1 {name=p12 sig_type=std_logic lab=VDD}
C {lab_pin.sym} 380 220 0 1 {name=p13 sig_type=std_logic lab=VSS}
C {symbols/pfet_03v3.sym} 490 0 3 0 {name=M9
L=2.0u
W=0.5u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=pfet_03v3
spiceprefix=X
}
C {symbols/nfet_03v3.sym} 490 280 1 0 {name=M10
L=2.0u
W=0.5u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=nfet_03v3
spiceprefix=X
}
C {opin.sym} 1070 140 0 0 {name=p14 lab=bod_rst}
C {lab_pin.sym} 490 340 1 1 {name=p15 sig_type=std_logic lab=VSS}
C {lab_pin.sym} 490 -60 3 1 {name=p16 sig_type=std_logic lab=VDD}
C {lab_pin.sym} 560 -20 0 1 {name=p18 sig_type=std_logic lab=VSS}
C {lab_pin.sym} 560 300 0 1 {name=p19 sig_type=std_logic lab=VDD}
C {code.sym} 750 -140 0 0 {name=BOD_very_short_supply_drop_duration_tb
SIM=ngspice 
only_toplevel=false 
value="

* Power Supplies & PWL Source (10 ns drop from 3.3V to 1.8V at t=100ns)
VVDD VDD 0 PWL(0 3.3V 100n 3.3V 100.1n 0.0V 120.1n 0.0V 120.2n 3.3V 400n 3.3V)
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
C {iopin.sym} -20 60 0 1 {name=p20 lab=V_bias}
C {lab_pin.sym} 660 20 2 1 {name=p8 sig_type=std_logic lab=VDD}
C {lab_pin.sym} 660 260 2 1 {name=p9 sig_type=std_logic lab=VSS}
C {symbols/nfet_03v3.sym} 700 200 0 0 {name=M11
L=0.35u
W=2.0u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=nfet_03v3
spiceprefix=X
}
C {symbols/pfet_03v3.sym} 700 80 0 0 {name=M12
L=6u
W=0.5u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=pfet_03v3
spiceprefix=X
}
C {symbols/nfet_03v3.sym} 940 290 1 0 {name=M13
L=10.0u
W=10.0u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=nfet_03v3
spiceprefix=X
}
C {lab_pin.sym} 940 420 1 1 {name=p17 sig_type=std_logic lab=VSS}
C {symbols/pfet_03v3.sym} 780 310 0 0 {name=M14
L=0.35u
W=0.5u
nf=1
m=1
ad="'int((nf+1)/2) * W/nf * 0.18u'"
pd="'2*int((nf+1)/2) * (W/nf + 0.18u)'"
as="'int((nf+2)/2) * W/nf * 0.18u'"
ps="'2*int((nf+2)/2) * (W/nf + 0.18u)'"
nrd="'0.18u / W'" nrs="'0.18u / W'"
sa=0 sb=0 sd=0
model=pfet_03v3
spiceprefix=X
}
C {lab_pin.sym} 800 420 1 1 {name=p22 sig_type=std_logic lab=VSS}
C {lab_wire.sym} 720 310 0 0 {name=p23 sig_type=std_logic lab=V_ctrl}
C {lab_pin.sym} 840 310 0 1 {name=p21 sig_type=std_logic lab=VDD}
C {clkbuff_12.sym} 1010 140 0 0 {name=x1 VDD=VDD VNW=VNW VPW=VPW VSS=VSS prefix=gf180mcu_as_sc_mcu7t3v3__ }
C {iopin.sym} 760 140 1 1 {name=p24 sig_type=std_logic lab=Out}
