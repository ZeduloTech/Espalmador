"""
Unit tests of brownout_wrapper

bodpor_reset = por_reset & (bod_out | ~enable_reg)
enable_reg: async reset by por_reset, set by enable on posedge clk
"""

import os
import cocotb
from pathlib import Path
from cocotb.clock import Clock
from cocotb.simtime import get_sim_time
from cocotb.triggers import ClockCycles, ReadOnly, RisingEdge, Timer

WB_CLK = 20 # ~48 MHz wb clock
RESET_STRETCHER = 50_000

# Reads current simualtion time in ps as can see
def now_ps():
    return int(get_sim_time("ps"))

# Wait peroid until simulator activity finished in current time,
async def settle():
    await ReadOnly() 

# Leaves ReadOnly Phase
async def step():
    await Timer(1, "ps")

# Drive brownout_vent
async def bod_event(dut, val):
    await step()
    dut.u_bod.brownout_event.value = val
    await step()

# Apply clean POR Pulse
async def por(dut, cycles=3):
    await step()
    dut.por_reset.value = 0
    await ClockCycles(dut.clk, cycles) # holds 3 clk edges. so sync logic see reset
    await step()
    dut.por_reset.value = 1
    await step()

# BOD armed by writing to the latch
# Firmware takes charge of this  through WB reg
async def arm(dut):
    await step()
    dut.enable.value = 1
    await RisingEdge(dut.clk)
    await step()
    dut.enable.value = 0
    await settle()
    assert dut.enable_reg.value == 1, "enable_reg not set by enable"

# POR path: PR released, BOD disabled
async def start(dut):
    dut.por_reset.value = 0
    dut.enable.value = 0
    cocotb.start_soon(Clock(dut.clk, WB_CLK, "ns").start())
    await ClockCycles(dut.clk, 3)
    await settle()
    assert dut.bodpor_reset.value == 0, "POR not passed through"
    assert dut.enable_reg.value == 0, "enable_reg not cleared by POR"
    await step()
    dut.por_reset.value = 1
    await step()
    await settle()
    assert dut.bodpor_reset.value == 1, "reset not released adter POR"

# POR baseline: POR resets regardles of BOD enable
@cocotb.test()
async def t1_por_passtrhough(dut):
    await start(dut)
    await arm(dut)
    await step()
    dut.por_reset.value = 0
    await step()
    await settle()
    assert dut.bodpor_reset.value == 0
    assert dut.enable_reg.value == 0, "POR did not cleat enable_reg"

# BOD disabled, chip not reset
@cocotb.test()
async def t2_bod_disabled(dut):
    await start(dut)
    await bod_event(dut, 1)
    await settle()
    assert dut.u_bod.bod_rst.value == 0, "model did not fire"
    assert dut.bodpor_reset.value == 1, "BOD reset while disabled"
    await bod_event(dut, 0)
    await Timer(100, "ns")
    await settle()
    assert dut.bodpor_reset.value == 1

# enable_reg latch and holds, even after enable pulse gone
@cocotb.test()
async def t3_enable_latches(dut):
    await start(dut)
    await arm(dut)
    await ClockCycles(dut.clk, 20)
    await settle()
    assert dut.enable_reg.value == 1, "enable_reg not latched"

# enable is synchronous
# takes effect only at rising clock edge
@cocotb.test()
async def t4_enable_sync(dut):
    await start(dut)
    await RisingEdge(dut.clk)
    await Timer(WB_CLK // 4, "ns")     # mid-cycle
    dut.enable.value = 1
    await Timer(WB_CLK // 4, "ns")
    await settle()
    assert dut.enable_reg.value == 0, "enable_reg changed without a clock edge"
    await RisingEdge(dut.clk)
    await settle()
    assert dut.enable_reg.value == 1

# Full BOD
@cocotb.test()
async def t5_full_bod(dut):
    await start(dut)
    await arm(dut)
    await bod_event(dut, 1)
    await settle()
    assert dut.bodpor_reset.value == 0, "no reset on brownout"

    await Timer(200, "ns")
    await settle()
    assert dut.bodpor_reset.value == 0, "reset not held during brownout"

    await step()
    timestamp_off = now_ps()
    dut.u_bod.brownout_event.value = 0
    await RisingEdge(dut.bodpor_reset)
    assert now_ps() - timestamp_off == RESET_STRETCHER, f"reset hold {now_ps() - timestamp_off} ps"
    await settle()
    assert dut.enable_reg.value == 1, "brownout disarmed the BOD"

# No re-arming BOD, still fires
@cocotb.test()
async def t6_bod_still_armed(dut):
    await start(dut)
    await arm(dut)
    for _ in range(2):
        await bod_event(dut, 1)
        await Timer(50, "ns")
        await settle()
        assert dut.bodpor_reset.value == 0
        await bod_event(dut, 0)
        await Timer(60, "ns")
        await settle()
        assert dut.bodpor_reset.value == 1
        assert dut.enable.value == 0

# POR overrides latched enable
@cocotb.test()
async def t7_enable_ignored(dut):
    await start(dut)
    await step()
    dut.por_reset.value = 0
    dut.enable.value = 1
    await ClockCycles(dut.clk, 5)
    await settle()
    assert dut.enable_reg.value == 0, "enable_reg set during POR"

# Truth table for bodpor_reset
# compares the  three input combinations
@cocotb.test()
async def t8_truth_table(dut):
    await start(dut)
    for enable in (0, 1):
        if enable:
            await arm(dut)
        for bod in (0, 1):
            await bod_event(dut, 1 - bod)  # brownout_event=1 -> bod_out=0
            if bod:
                await Timer(60, "ns")  # wait out the 50 ns hold
            for por in (1, 0):
                await step()
                dut.por_reset.value = por
                await step()
                await settle()
                exp = por & (bod | (1 - int(dut.enable_reg.value)))
                assert int(dut.bodpor_reset.value) == exp, (
                    f"por={por} en_reg={int(dut.enable_reg.value)} bod_out={bod}: "
                    f"got {dut.bodpor_reset.value}, expected {exp}")
                if por == 0 and enable:
                    await step()
                    dut.por_reset.value = 1
                    await arm(dut) # POR cleared it; re-arm
            await step()
            dut.por_reset.value = 1


def test_brownout_wrapper_runner():
    from cocotb_tools.runner import get_runner

    here = Path(__file__).resolve().parent
    vdir = here.parent / "verilog"
    power_pins = os.getenv("USE_POWER_PINS", "1") == "1"
    build_dir = here / ("sim_build_wrap_pp" if power_pins else "sim_build_wrap")
    runner = get_runner("icarus")
    runner.build(
        sources=[vdir / "brownout.v", vdir / "brownout_wrapper.v"],
        hdl_toplevel="brownout_wrapper",
        defines={"USE_POWER_PINS": 1} if power_pins else {},
        build_dir=build_dir,
        always=True,
        timescale=("1ns", "1ps"),
    )
    runner.test(
        hdl_toplevel="brownout_wrapper",
        test_module="test_brownout_wrapper",
        test_dir=here,
        build_dir=build_dir,
    )

if __name__ == "__main__":
    test_brownout_wrapper_runner()
