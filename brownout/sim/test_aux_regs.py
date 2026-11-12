"""
Unit tests for aux_regs.v

Map: BASE 0x3000_2000, 
+0x00 BOD_CTRL (bit0 RW), +0x04 reserved (ADC).
"""
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, ReadOnly, RisingEdge, Timer

BASE = 0x3000_2000
BOD_CTRL = BASE + 0x00
RSVD = BASE + 0x04
USB_ADDR = 0x3000_1000
TIMEOUT_CYC = 20


class WbMaster:
    """Minimal Wishbone master, holds stb until the edge after ack."""

    def __init__(self, dut):
        self.dut = dut
        self.acks = 0

    async def _cycle(self, addr, we, data=0, sel=0xF):
        d = self.dut
        await FallingEdge(d.wb_clk_i)
        d.wb_adr_i.value = addr
        d.wb_we_i.value = we
        d.wb_dat_i.value = data
        d.wb_sel_i.value = sel
        d.wb_cyc_i.value = 1
        d.wb_stb_i.value = 1
        for _ in range(TIMEOUT_CYC):
            await RisingEdge(d.wb_clk_i)
            await ReadOnly()
            if d.wb_ack_o.value == 1:
                rd = int(d.wb_dat_o.value)
                # Synchronous master: sees ACK at the NEXT edge, so stb is still
                # high at that edge -> the slave must not ACK twice.
                await RisingEdge(d.wb_clk_i)
                await Timer(1, "ps")
                d.wb_cyc_i.value = 0
                d.wb_stb_i.value = 0
                d.wb_we_i.value = 0
                return True, rd
        await FallingEdge(d.wb_clk_i)
        d.wb_cyc_i.value = 0
        d.wb_stb_i.value = 0
        return False, None

    async def write(self, addr, data, sel=0xF):
        ok, _ = await self._cycle(addr, 1, data, sel)
        assert ok, f"no ACK on write to {addr:#010x}"

    async def read(self, addr):
        ok, rd = await self._cycle(addr, 0)
        assert ok, f"no ACK on read from {addr:#010x}"
        return rd


async def monitor(dut, stats):
    """Bus rules checked on every clock: dat_o is 0 unless ACK, and ACK is never 2 cycles in a row."""
    prev_ack = 0
    while True:
        await RisingEdge(dut.wb_clk_i)
        await ReadOnly()
        ack = int(dut.wb_ack_o.value)
        if not ack:
            assert int(dut.wb_dat_o.value) == 0, "wb_dat_o not 0 outside ACK"
        assert not (ack and prev_ack), "ACK held for 2 cycles (double ACK)"
        stats["acks"] += ack
        prev_ack = ack


async def setup(dut):
    for s in ("wb_stb_i", "wb_cyc_i", "wb_we_i", "wb_adr_i", "wb_dat_i"):
        getattr(dut, s).value = 0
    dut.wb_sel_i.value = 0
    dut.ro_in.value = 0
    dut.wb_rst_i.value = 1
    cocotb.start_soon(Clock(dut.wb_clk_i, 20, "ns").start())
    stats = {"acks": 0}
    await ClockCycles(dut.wb_clk_i, 3)
    await FallingEdge(dut.wb_clk_i)
    dut.wb_rst_i.value = 0
    cocotb.start_soon(monitor(dut, stats))
    return WbMaster(dut), stats


def bod_enable(dut):
    return int(dut.reg_out.value) & 1


@cocotb.test()
async def t1_reset_value(dut):
    """BOD_CTRL resets to 0 and enable output is 0."""
    wb, _ = await setup(dut)
    assert bod_enable(dut) == 0
    assert await wb.read(BOD_CTRL) == 0


@cocotb.test()
async def t2_write_read_enable(dut):
    """Write 1 -> enable = 1 and reads back 1; write 0 -> clears."""
    wb, _ = await setup(dut)
    await wb.write(BOD_CTRL, 1)
    assert bod_enable(dut) == 1
    assert await wb.read(BOD_CTRL) == 1
    await wb.write(BOD_CTRL, 0)
    assert bod_enable(dut) == 0
    assert await wb.read(BOD_CTRL) == 0


@cocotb.test()
async def t3_only_bit0_writable(dut):
    """Writing all ones reads back only bit0."""
    wb, _ = await setup(dut)
    await wb.write(BOD_CTRL, 0xFFFF_FFFF)
    assert await wb.read(BOD_CTRL) == 0x1
    assert int(dut.reg_out.value) == 0x1


@cocotb.test()
async def t4_byte_select(dut):
    """sel without byte 0 does not touch bit0."""
    wb, _ = await setup(dut)
    await wb.write(BOD_CTRL, 0xFFFF_FFFF, sel=0b1110)
    assert bod_enable(dut) == 0
    await wb.write(BOD_CTRL, 0x1, sel=0b0001)
    assert bod_enable(dut) == 1


@cocotb.test()
async def t5_reserved_and_window(dut):
    """Reserved/unused words are ACKed, read 0, writes ignored, BOD_CTRL untouched."""
    wb, _ = await setup(dut)
    for a in (RSVD, BASE + 0x08, BASE + 0xFFC):
        await wb.write(a, 0xFFFF_FFFF)
        assert await wb.read(a) == 0, f"{a:#010x} not 0"
    assert bod_enable(dut) == 0
    assert int(dut.reg_out.value) == 0


@cocotb.test()
async def t6_no_ack_outside_window(dut):
    """USB and other addresses get no ACK from aux_regs (bus is shared)."""
    wb, stats = await setup(dut)
    for a in (USB_ADDR, BASE - 4, BASE + 0x1000, 0x3000_0000):
        ok, _ = await wb._cycle(a, 0)
        assert not ok, f"aux_regs ACKed foreign address {a:#010x}"
        ok, _ = await wb._cycle(a, 1, 0xFFFF_FFFF)
        assert not ok
    assert stats["acks"] == 0
    assert bod_enable(dut) == 0


@cocotb.test()
async def t7_one_ack_per_access(dut):
    """N accesses -> exactly N ACKs."""
    wb, stats = await setup(dut)
    for n in range(10):
        await wb.write(BOD_CTRL, n & 1)
        await wb.read(BOD_CTRL)
    await ClockCycles(dut.wb_clk_i, 3)
    assert stats["acks"] == 20, f"{stats['acks']} ACKs for 20 accesses"


@cocotb.test()
async def t8_ro_inputs(dut):
    """Non-writable bits read from ro_in (ready for ADC data); RW bit unaffected by ro_in."""
    wb, _ = await setup(dut)
    dut.ro_in.value = (0xABCD_1234 << 32) | 0xFFFF_FFFF
    assert await wb.read(RSVD) == 0xABCD_1234
    assert await wb.read(BOD_CTRL) == 0xFFFF_FFFE  # bit0 is RW (=0), rest from ro_in
    await wb.write(BOD_CTRL, 1)
    assert await wb.read(BOD_CTRL) == 0xFFFF_FFFF


@cocotb.test()
async def t9_reset_clears(dut):
    """Bus reset (as on a brownout) clears the enable."""
    wb, _ = await setup(dut)
    await wb.write(BOD_CTRL, 1)
    assert bod_enable(dut) == 1
    dut.wb_rst_i.value = 1
    await Timer(1, "ns")
    assert bod_enable(dut) == 0
    await FallingEdge(dut.wb_clk_i)
    dut.wb_rst_i.value = 0
    assert await wb.read(BOD_CTRL) == 0


def test_aux_regs_runner():
    from cocotb_tools.runner import get_runner

    here = Path(__file__).resolve().parent
    runner = get_runner("icarus")
    runner.build(
        sources=[here.parent / "verilog" / "aux_regs.v"],
        hdl_toplevel="aux_regs",
        build_dir=here / "sim_build_aux",
        always=True,
        timescale=("1ns", "1ps"),
    )
    runner.test(
        hdl_toplevel="aux_regs",
        test_module="test_aux_regs",
        test_dir=here,
        build_dir=here / "sim_build_aux",
    )


if __name__ == "__main__":
    test_aux_regs_runner()
