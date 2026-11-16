# Introduction
This guides shows how to test the JTAG Debugger on Esplamdor in simulation.
The core regenerated with JTAG TAP with IDCODE as 0x10002FFF.
The chain is:

```
GDB -> OpenOCD -> JTAG (remote_bitbanging :9999) -> cocotb sim
```

## Quick check (optional)
This quick check tests runs without the need for OpenOCD and GDB. 
A quick test reads on IDCODE, DTMCS and Debug Module status (DMI).
This will be done in the root of Espalmador repo

```bash
cd espalmador
nix-shell
cd cocotb
pytest -v -s --log-cli-level=INFO chip_top_tb.py --test jtag
```

Once done just exit the nix-shell with `exit`.

## Debug Session
For the JTAG debug session, 3 terminals required and started in this order. 
Each terminal depends on the order as shown in the chain.

** Terminal 1: cocotb simulation **

```bash
cd espalmador
nix-shell
cd cocotb
pytest -v -s --log-cli-level=INFO chip_top_tb.py --test gdb
```

In the logs it will show `Waiting for OpenOCD on localhost:9999...`

** Terminal 2: OpenOCD **

```bash
cd openocd_riscv
./src/openocd -f vexriscv_gdb.cfg
```

Wait till logs shows `Listening on port 3333 for gdb connections`

** Terminal 3: GDB **

```bash
xpack-riscv-none-elf-gcc-12.2.0-1/bin/riscv-none-elf-gdb -ex 'set remotetimeout 200' -ex 'target extended-remote localhost:3333'
```

Wait for `0x10000114 in ?? ()` and also see Terminal 2 showing `accepting 'gdb' connection on tcp/3333`

## Useful GDB commands to try
`info registers`
`monitor halt`
`stepi`
`set $x1 = 0xdeadbeed`
`maintanance flush register-cache`
`p/x $x1`

## Stopping Operation
In GDB, run

```bash
monitor shutdown
quit
```

This also ends the simulation.


