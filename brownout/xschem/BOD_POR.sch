v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
N 110 -30 150 -30 {lab=por}
N 110 -10 150 -10 {lab=porb}
N 110 10 150 10 {lab=porb_u}
N -40 50 -40 60 {lab=GND}
N -40 240 -40 250 {lab=GND}
N 110 190 150 190 {lab=bod_rst}
N -40 -110 -40 -70 {lab=vdd3v3}
N -380 250 -40 250 {lab=GND}
N -210 -30 -190 -30 {lab=vdd3v3}
N -210 -110 -210 -30 {lab=vdd3v3}
N -390 -110 -40 -110 {lab=vdd3v3}
N -380 -30 -380 60 {lab=GND}
N -380 -110 -380 -90 {lab=vdd3v3}
N -380 60 -380 250 {lab=GND}
N -380 60 -40 60 {lab=GND}
N -40 120 -40 140 {lab=vdd3v3}
N 420 100 480 100 {lab=RESET}
N 150 190 240 190 {lab=bod_rst}
N 240 120 240 190 {lab=bod_rst}
N 150 -10 240 -10 {lab=porb}
N 240 -10 240 10 {lab=porb}
N 240 10 240 40 {lab=porb}
N 240 40 240 80 {lab=porb}
N 300 40 360 40 {lab=vdd3v3}
N 300 160 360 160 {lab=GND}
C {devices/opin.sym} 150 10 2 1 {name=p4 lab=porb_u}
C {devices/lab_wire.sym} 240 -10 0 1 {name=p5 lab=porb}
C {devices/opin.sym} 150 -30 0 0 {name=p6 lab=por}
C {por_3v3_selfbiased.sym} -40 -20 0 0 {name=x1}
C {devices/lab_wire.sym} 240 190 2 0 {name=p2 lab=bod_rst}
C {gnd.sym} -40 250 0 0 {name=l1 lab=GND}
C {devices/vsource.sym} -380 -60 0 1 {name=V1 value="PWL(0.00m 0.0V 0.01m 3.3V 70.0000m 3.3V 70.0001m 0.9V 70.0200m 0.9V 70.0201m 3.3V 100.0000m 3.3V)"}
C {code_shown.sym} -390 310 0 0 {name=s1 only_toplevel=false value="
* GF180MCU PDK Includes
.include $PDK_ROOT/$PDK/libs.tech/ngspice/design.ngspice
.lib $PDK_ROOT/$PDK/libs.tech/ngspice/sm141064.ngspice typical
.lib $PDK_ROOT/$PDK/libs.tech/ngspice/sm141064.ngspice res_typical
.lib /home/iappiah/pdk/gf180mcuD/libs.tech/ngspice/sm141064.spice diode_typical
.lib /home/iappiah/pdk/gf180mcuD/libs.tech/ngspice/sm141064.spice mimcap_typical
.include $PDK_ROOT/$PDK/libs.ref/gf180mcu_as_sc_mcu7t3v3/spice/gf180mcu_as_sc_mcu7t3v3.spice
"}
C {devices/gnd.sym} -40 60 0 0 {name=l2 lab=GND}
C {devices/opin.sym} -390 -110 0 1 {name=p1 lab=vdd3v3}
C {lab_wire.sym} -260 -110 0 0 {name=p3 sig_type=std_logic lab=vdd3v3}
C {code_shown.sym} -390 510 0 0 {name=s2 only_toplevel=false value="
.options temp = 25
.save all
*.save V(vdd3v3) V(porb) V(bod_rst) V(RESET)
.control
  tran 1u 80m

  plot V(vdd3v3)
  plot V(porb)+7.0 V(bod_rst)+3.5 V(RESET)
  write BOD_POR1.raw
.endc
"}
C {lab_pin.sym} -40 120 0 0 {name=p7 sig_type=std_logic lab=vdd3v3}
C {devices/opin.sym} 480 100 0 0 {name=p8 lab=RESET}
C {gf180mcu_as_sc_mcu7t3v3__and2_2.sym} 220 100 0 0 {name=x3}
C {lab_pin.sym} 360 40 2 0 {name=p9 sig_type=std_logic lab=vdd3v3}
C {gnd.sym} 320 160 0 0 {name=l3 lab=GND}
C {BOD.sym} -40 190 0 0 {name=x2}
