"""
Unit tests for BOD beaviour model

bod_rst = 1, unless brownout_event  is asserted
bod_rst = 0, as brwonout_event = 1
bod_rst stays 0 for 50ns after brown_out deasseared, then back to 1 
"""

import os
import cocotb
from pathlib import Path
from cocotb.simtime import get_sim_time
from cocotb.triggers import ReadOnly, RisingEdge, Timer

RESET_STRETCHER = 50_000  # 50 ns

# Reads current simualtion time in ps as can see
def now_ps():
    return int(get_sim_time("ps"))

# Wait peroid until simulator activity finished in current time,
async def settle():
    await ReadOnly() 

# Drive brown_event, assert 
async def event(dut, val):
    await Timer(1, "ps") # never write in ReadOnly phase
    dut.brownout_event.value = val
    await Timer(1, "ps")
    await settle()

# Deasserts brownout_event
async def deassert(dut):
    await Timer(1, "ps")
    timestamp = now_ps()
    dut.brownout_event.value = 0
    return timestamp

# Check  hold is exact
async def expect_release(dut, timestamp_deassert):
    await Timer(timestamp_deassert + RESET_STRETCHER - 1 - now_ps(), "ps")
    await settle()
    assert dut.bod_rst.value == 0, f"released early at {now_ps()} ps"
    await RisingEdge(dut.bod_rst)
    hold = now_ps() - timestamp_deassert
    assert hold == RESET_STRETCHER, f"hold was {hold} ps, expected {RESET_STRETCHER} ps"

# basline, no brownout
@cocotb.test()
async def t1_baseline(dut):
    await settle()
    assert str(dut.bod_rst.value) == "1", f"bod_rst at t=0 is {dut.bod_rst.value}"
    await Timer(200, "ns")
    await settle()
    assert dut.bod_rst.value == 1

# Full brownout
@cocotb.test()
async def t2_assert_hold_release(dut):
    await Timer(100, "ns")
    await event(dut, 1)
    assert dut.bod_rst.value ==0, "did not go low on assertion"

    await Timer(100, "ns")
    await settle()
    assert dut.bod_rst.value == 0, "not held low while asserted"

    timestamp_off = await deassert(dut)
    await expect_release(dut, timestamp_off)

    await Timer(100, "ns")
    await settle()
    assert dut.bod_rst.value == 1, "did not stay high aftr release"

# Assert in hold window
@cocotb.test()
async def t3_reassert_in_window(dut):
    """Re-assert 30 ns into the hold: stays 0; 50 ns counts from the LAST deassertion."""
    await event(dut, 1)
    await Timer(20, "ns")
    await deassert(dut)
    await Timer(30, "ns")
    await event(dut, 1)  # inside the 50 ns window

    await Timer(40, "ns")
    await settle()
    assert dut.bod_rst.value == 0, "pending release was not cancelled"

    timestamp_off = await deassert(dut)
    await expect_release(dut, timestamp_off)

# Hold window triggered repeated
@cocotb.test()
async def t4_back_to_back_pulse(dut):
    timestamp_off = None
    for _ in range(4):
        await event(dut, 1)
        await Timer(5, "ns")
        timestamp_off = await deassert(dut)
        await Timer(20, "ns")
        await settle()
        assert dut.bod_rst.value == 0
    await expect_release(dut, timestamp_off)

    await Timer(100, "ns")
    await settle()
    assert dut.bod_rst.value == 1, "stuck after back-t-back pulses"

# Short brownout blip
@cocotb.test()
async def t5_short_glitch(dut):
    await event(dut, 1)
    await Timer(1, "ns")
    timestamp_off = await deassert(dut)
    await expect_release(dut, timestamp_off)


def test_brownout_runner():
    from cocotb_tools.runner import get_runner

    here = Path(__file__).resolve().parent
    power_pins = os.getenv("USE_POWER_PINS", "1") == "1"
    runner = get_runner("icarus")
    runner.build(
        sources=[here.parent / "verilog" / "brownout.v"],
        hdl_toplevel="brownout",
        defines={"USE_POWER_PINS": 1} if power_pins else {},
        build_dir=here / ("sim_build_pp" if power_pins else "sim_build"),
        always=True,
        timescale=("1ns", "1ps"),
    )
    runner.test(
        hdl_toplevel="brownout",
        test_module="test_brownout",
        test_dir=here,
        build_dir=here / ("sim_build_pp" if power_pins else "sim_build"),
    )

if __name__ == "__main__":
    test_brownout_runner()
