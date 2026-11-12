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
C {opin.sym} 200 110 2 1 {name=p5 sig_type=std_logic lab=V_ctrl}
C {lab_pin.sym} -40 -60 0 0 {name=p6 sig_type=std_logic lab=VDD}
C {lab_pin.sym} -60 230 0 0 {name=p7 sig_type=std_logic lab=VSS}
C {code.sym} 350 -120 0 0 {name=BOD_dc_sweep_tb_TT
SIM=ngspice 
only_toplevel=false 
value="

* Power Supplies
VVDD VDD 0 DC 3.3
VVSS VSS 0 DC 0

* PDK Includes
.include $PDK_ROOT/$PDK/libs.tech/ngspice/design.ngspice
.lib $PDK_ROOT/$PDK/libs.tech/ngspice/sm141064.ngspice typical
.lib $PDK_ROOT/$PDK/libs.tech/ngspice/sm141064.ngspice res_typical

.include $PDK_ROOT/$PDK/libs.ref/gf180mcu_as_sc_mcu7t3v3/spice/gf180mcu_as_sc_mcu7t3v3.spice

.param
+ sw_stat_global = 0
+ sw_stat_mismatch = 0
+ mc_skew = 3
+ res_mc_skew = 3
+ cap_mc_skew = 3
+ fnoicor = 0

.options temp=25

.control
  
* Sweep VVDD to 3.5V so 3.3V is inside the dataset
  dc VVDD 0 3.5 0.005

  
* Define supply current vector
  let i_dd = -i(vvdd)

  * Measurements
* Trip voltage (VDD where V_ctrl reaches VDD/2)
  meas dc v_trip when v(V_ctrl)=1.65   

* Stack bias voltage at 3.3V supply      
  meas dc v_bias_3v3 find v(V_bias) at=3.3 

* Output voltage level at 3.3V supply    
  meas dc v_ctrl_3v3 find v(V_ctrl) at=3.3

* Static supply current at 3.3V supply   
  meas dc i_quiescent find i_dd at=3.3       

* Print results to terminal
  print v_trip v_bias_3v3 v_ctrl_3v3 i_quiescent

* Plot curves
  plot v(V_ctrl) v(vdd) v(V_bias)
  plot i_dd
.endc
"}
C {lab_pin.sym} -20 60 2 1 {name=p8 sig_type=std_logic lab=V_bias}
