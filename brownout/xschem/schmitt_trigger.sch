v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
N 100 400 140 400 {lab=V_ctrl}
N 140 260 140 400 {lab=V_ctrl}
N 100 100 140 100 {lab=V_ctrl}
N 100 260 140 260 {lab=V_ctrl}
N 60 400 60 460 {lab=VSS}
N 60 340 60 370 {lab=#net1}
N 60 180 60 230 {lab=#net2}
N 60 20 60 70 {lab=#net3}
N 60 -100 60 -40 {lab=VDD}
N 20 100 60 100 {lab=VDD}
N 20 260 60 260 {lab=VSS}
N -60 20 60 20 {lab=#net3}
N -60 340 60 340 {lab=#net1}
N -90 180 -90 300 {lab=#net2}
N 60 130 60 180 {lab=#net2}
N 140 -40 140 100 {lab=V_ctrl}
N 100 -40 140 -40 {lab=V_ctrl}
N -90 60 -90 180 {lab=#net2}
N -90 180 60 180 {lab=#net2}
N -140 180 -90 180 {lab=#net2}
N -90 340 -90 380 {lab=VSS}
N -90 -20 -90 20 {lab=VDD}
N 140 180 200 180 {lab=V_ctrl}
N -160 20 -120 20 {lab=VSS}
N -160 340 -120 340 {lab=VDD}
N -400 180 -380 180 {lab=RESET}
N 140 180 140 260 {lab=V_ctrl}
N 60 -10 60 20 {lab=#net3}
N 60 290 60 340 {lab=#net1}
N 140 100 140 180 {lab=V_ctrl}
N -280 60 -220 60 {lab=VDD}
N -280 300 -220 300 {lab=VSS}
N -280 150 -280 190 {lab=RESET}
N -220 120 -220 220 {lab=#net2}
N -240 120 -220 120 {lab=#net2}
N -220 220 -220 240 {lab=#net2}
N -240 240 -220 240 {lab=#net2}
N -280 190 -280 210 {lab=RESET}
N -280 240 -280 270 {lab=VSS}
N -280 90 -280 120 {lab=VDD}
N -280 60 -280 90 {lab=VDD}
N -280 270 -280 300 {lab=VSS}
N -220 180 -140 180 {lab=#net2}
N -380 180 -280 180 {lab=RESET}
C {symbols/pfet_03v3.sym} 80 -40 0 1 {name=M1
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
C {symbols/pfet_03v3.sym} 80 100 0 1 {name=M2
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
C {symbols/nfet_03v3.sym} 80 260 0 1 {name=M3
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
C {symbols/nfet_03v3.sym} 80 400 0 1 {name=M4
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
C {iopin.sym} -220 -120 0 0 {name=p1 lab=VDD}
C {iopin.sym} -220 -80 0 0 {name=p2 lab=VSS}
C {lab_pin.sym} 60 460 3 0 {name=p4 sig_type=std_logic lab=VSS}
C {lab_pin.sym} 60 -100 1 0 {name=p6 sig_type=std_logic lab=VDD}
C {lab_pin.sym} 20 100 0 0 {name=p3 sig_type=std_logic lab=VDD}
C {lab_pin.sym} 20 260 0 0 {name=p5 sig_type=std_logic lab=VSS}
C {symbols/pfet_03v3.sym} -90 40 1 1 {name=M5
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
C {symbols/nfet_03v3.sym} -90 320 3 1 {name=M6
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
C {lab_pin.sym} -90 380 3 0 {name=p8 sig_type=std_logic lab=VSS}
C {lab_pin.sym} -90 -20 1 0 {name=p9 sig_type=std_logic lab=VDD}
C {ipin.sym} 200 180 0 1 {name=p10 lab=V_ctrl}
C {lab_pin.sym} -160 20 0 0 {name=p11 sig_type=std_logic lab=VSS}
C {lab_pin.sym} -160 340 0 0 {name=p12 sig_type=std_logic lab=VDD}
C {code.sym} 230 -100 0 0 {name=tb_schmitt_trigger_dc_sweep
SIM=ngspice 
only_toplevel=false 
value="

* Power Supplies & Input Voltage Source
VVDD VDD 0 DC 3.3
VVSS VSS 0 DC 0

* 10ms ramp UP (0V -> 3.3V), followed by 10ms ramp DOWN (3.3V -> 0V)
VVIN V_ctrl 0 PWL(0ms 0V  10ms 3.3V  20ms 0V)


* GF180MCU PDK Includes
.include $PDK_ROOT/$PDK/libs.tech/ngspice/design.ngspice
.lib $PDK_ROOT/$PDK/libs.tech/ngspice/sm141064.ngspice typical

.include $PDK_ROOT/$PDK/libs.ref/gf180mcu_as_sc_mcu7t3v3/spice/gf180mcu_as_sc_mcu7t3v3.spice

.param
+ sw_stat_global = 0
+ sw_stat_mismatch = 0
+ mc_skew = 3
+ res_mc_skew = 3
+ cap_mc_skew = 3
+ fnoicor = 0

.options temp = 25

.control

  * Run transient simulation across the 20ms triangular ramp
  tran 10u 20m

  * 1. Rising Threshold V_th+ (samples V_ctrl at the rising transition)
  meas tran v_th_plus find v(V_ctrl) when v(Out)=1.65 rise=1

  * 2. Falling Threshold V_th- (samples V_ctrl at the falling transition)
  meas tran v_th_minus find v(V_ctrl) when v(Out)=1.65 fall=1

  * 3. Compute Hysteresis Width
  let v_hyst = v_th_plus - v_th_minus

  print v_th_plus v_th_minus v_hyst

  * 4. Plot closed VTC Hysteresis Loop cleanly
  plot v(Out) vs v(V_ctrl) retraceplot

.endc
"}
C {opin.sym} -400 180 0 1 {name=p14 lab=Out}
C {lab_pin.sym} -220 60 2 0 {name=p7 sig_type=std_logic lab=VDD}
C {lab_pin.sym} -220 300 2 0 {name=p13 sig_type=std_logic lab=VSS}
C {symbols/nfet_03v3.sym} -260 240 0 1 {name=M11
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
C {symbols/pfet_03v3.sym} -260 120 0 1 {name=M12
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
