# GUIDE TO RUN TEST
Simple guide to run the VexRiscv Core + JTAG test for verfication of sucessful core
regeneration and integration into Caravel build.. [Proper README will be done]

## STEPS
### Terminal 1
```bash
nix-shell
```
cd into cocotb
```bash
cd cocotb
```
run sim
```bash
pytest -v -s --log-cli-level=INFO chip_top_tb.py --test jtag
```
OR just
```bash
pytest -v chip_top_tb.py --test jtag
```
the above test "jtag" is to perform basic verfication : IDCODE, DTMCS, DMI

```bash
pytest -v -s --log-cli-level=INFO chip_top_tb.py --test gdb
```
the above test "gdb" is to perform openOCD+GDB remote-bitbanging

### Terminal 2
start openocd
```bash
cd  openocd_riscv
```
run
```bash
./src/openocd -f vexriscv_gdb.cfg
```

### Termainl 3

```bash
xpack-riscv-none-elf-gcc-12.2.0-1/bin/riscv-none-elf-gdb -ex 'set remotetimeout 60' -ex 'target extended-remote localhost:3333'
```
gdb connection established..
in gdb
```bash
info registers
```






 
