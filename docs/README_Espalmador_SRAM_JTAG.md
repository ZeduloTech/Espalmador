# WRITE/READ SRAM VIA JTAG
There's already a basic JTAG bring-up README available.
What this seeks to do is push the JTAG much further than the halt/resume activities.
This guides shows how to use JTAG to write/read SRAM.
Focus here is the ff:
* Write from JTAG a couple of SRAM addresses with instructions to raise GPIO high.
* Set the PC to that "program".
* Release the CPU and wait for GPIO in the testbench.

## Setup the JTAG environment
Follow the guide at espalmador/docs/README_Espalmador_JTAG.md to setup.
Right after setup is done, no need to continue the prompts(command) in the GDB.

## GDB Session: STEP1
Run this
```bash
monitor halt
```
and
```bash
info reg pc
```

## STEP2 
Run this to see GPIO register high after boot.
```bash
x/1xw 0xf0002814
```
should return 0x00000001

```bash
set {int}0xf0002814 = 0
```
that sets the GPIO register low.

## STEP3
writing a tiny program into SRAM to raise GPIO
```bash
source sram_load.gdb
```
sram_load.gdb contains couple of SRAM addresses written to with instructions

## STEP4
```bash
set $pc = 0x1000
```
setting PC to the program written

## STEP5
```bash
info reg pc
```

and 

```bash
continue
```
After few seconds, press Ctrl+C

##  STEP6
```bash
info reg pc
```

and 

```bash
x/1xw 0xf0002814
```

## Sim Logs
Sim logs shows the gpio transition
* gpio -> 1: firmware boot from uart.hex, before we connect
* gpio -> 0: our JTAG write
* gpio -> 1: our SRAM program

# Conclusion
in GDB:
```bash
monitor shutdown
quit
```
and Ctrl+C in OpenOCD session. That will instantly end or close the sim side.
 
