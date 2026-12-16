#! /usr/bin/env python3
# SPDX-FileCopyrightText: © 2025 Project Template Contributors
# SPDX-License-Identifier: Apache-2.0

import os
import json
import logging
import random
from pathlib import Path
import shutil

import cocotb
cocotb.__version__ = "2.1.0"    # !!! ugly hack to workaround nix-eda bug !!!
from cocotb.clock import Clock
from cocotb.triggers import Timer, RisingEdge
from cocotbext.uart import UartSink
from cocotbext.jtag import JTAGBus, JTAGDriver, JTAGDevice
from cocotbext.jtag.ocd_client import OCDDriver
from cocotb_tools.runner import get_runner
from cocotb.utils import get_sim_time

sim = os.getenv("SIM", "icarus")
gl = os.getenv("GL", False)
sdf = os.getenv("SDF", False)
pdk_root = os.getenv("PDK_ROOT", Path("../gf180mcu").absolute())
pdk = os.getenv("PDK", "gf180mcuD")
scl = os.getenv("SCL", "gf180mcu_as_sc_mcu7t3v3")
pad = os.getenv("PAD", "gf180mcu_fd_io")
sram = os.getenv("SRAM", "gf180mcu_ocd_ip_sram")
slot = os.getenv("SLOT", "1X0P5").upper()
test_env = os.getenv("TEST", "all")
add_build_args = os.getenv("ADD_BUILD_ARGS", "").split()
add_plus_args = os.getenv("ADD_PLUS_ARGS", "").split()

#JTAG
ABITS = 7
IR_IDCODE, IR_DTMCS, IR_DMI = 0x01, 0x10, 0x11
DMCONTROL, DMSTATUS = 0x10, 0x11
OP_NOP, OP_READ, OP_WRITE = 0, 1, 2
DMI_SUCCESS, DMI_BUSY = 0, 3
DTMCS_DMIRESET = 1 << 16

uart_recv = ""
async def uart_monitor(uart_sink):
    global uart_recv
    while True:
        uart_byte = await uart_sink.read()
        if int.from_bytes(uart_byte) != 0:
            if int.from_bytes(uart_byte) != 0xd:    # ignore CR
                uart_recv += uart_byte.decode("utf-8")
        else:
            # allow zero bytes at the beginning
            assert(not uart_recv)

# JTAG starts here
def dmi_pack(addr, data, op):
    """Raw bitstream shifted into the DMI DR"""
    return (addr << 34) | ((data & 0xFFFFFFFF) << 2) | (op & 0x03)

class VexDevice(JTAGDevice):
    """JTAG model matching the generated VexRiscv TAP"""
    def __init__(self):
        super().__init__(name="vexriscv", idcode=0x10002FFF, ir_len=5)
        self.add_jtag_reg("IDCODE", 32, IR_IDCODE)
        self.add_jtag_reg("DTMCS", 32, IR_DTMCS)
        self.add_jtag_reg("DMI", ABITS + 32 + 2, IR_DMI)

async def scan(jtag, reg, val):
    await jtag.write(reg, val)
    return jtag.ret_val

async def dmireset(jtag):
    """Clear the sticky busy flag"""
    await scan(jtag, "DTMCS", DTMCS_DMIRESET)

async def dmi_read(jtag, addr, tries=16):
    await scan(jtag, "DMI", dmi_pack(addr, 0, OP_READ))
    raw = 0
    for _ in range(tries):
        raw = await scan(jtag, "DMI", dmi_pack(0, 0, OP_NOP))
        op = raw & 0x3
        if op == DMI_SUCCESS:
            return (raw >> 2) & 0xFFFFFFFF   # mask off the 2-bit op
        if op == DMI_BUSY:
            await dmireset(jtag)
            await scan(jtag, "DMI", dmi_pack(addr, 0, OP_READ))
    raise Exception(f"DMI read @0x{addr:x} stuck busy; last data=0x{(raw >> 2) & 0xFFFFFFFF:08x}")

async def dmi_write(jtag, addr, data, tries=16):
    await scan(jtag, "DMI", dmi_pack(addr, data, OP_WRITE))
    for _ in range(tries):
        raw = await scan(jtag, "DMI", dmi_pack(0, 0, OP_NOP))
        op = raw & 0x3
        if op == DMI_SUCCESS:
            return
        if op == DMI_BUSY:
            await dmireset(jtag)
            await scan(jtag, "DMI", dmi_pack(addr, data, OP_WRITE))
    raise Exception(f"DMI write @0x{addr:x} stuck busy")

@cocotb.test(timeout_time=20, timeout_unit="ms")
async def jtag_test(dut):
    """IDCODE + DTMCS + DM alive over DMI, through the chip_top pads"""
    logger = logging.getLogger()
    logger.setLevel(logging.INFO)
    logger.info("Starting JTAG/DMI test")

    await RisingEdge(dut.RSTB)
    await Timer(20, "us")

    bus = JTAGBus(dut, prefix="jtag")
    jtag = JTAGDriver(bus, period=100)
    dev = VexDevice()
    dev.idle_delay = 16     # CDC toggle needs core-clock cycles to land
    jtag.add_device(dev)
    await jtag.reset_fsm()

    # TAP alive
    idcode = await scan(jtag, "IDCODE", 0)
    logger.info(f"IDCODE = 0x{idcode:08x}")
    assert idcode == 0x10002FFF, f"idcode 0x{idcode:08x}"

    # DTM config
    dtmcs = await scan(jtag, "DTMCS", 0)
    logger.info(f"DTMCS = 0x{dtmcs:08x} version={dtmcs & 0xF} abits={(dtmcs >> 4) & 0x3F}")
    assert (dtmcs >> 4) & 0x3F == ABITS, "DTMCS abits mismatch"
    await dmireset(jtag)

    # DM across the CDC
    await dmi_write(jtag, DMCONTROL, 0x00000001)    # dmactive = 1
    data = await dmi_read(jtag, DMSTATUS)

    version       = data & 0x0F
    authenticated = (data >> 7) & 1
    anyhalted     = (data >> 8) & 1
    allhalted     = (data >> 9) & 1
    allrunning    = (data >> 11) & 1
    anyunavail    = (data >> 12) & 1
    logger.info(
        f"dmstatus = 0x{data:08x} version={version} auth={authenticated} "
        f"anyhalted={anyhalted} allhalted={allhalted} allrunning={allrunning} "
        f"anyunavail={anyunavail}"
    )
    assert version in (2, 3), f"dmstatus.version {version}"
    assert authenticated == 1, "DM not authenticated"
    assert anyunavail == 0, "hart reports unavailable - core still held in reset"
    assert allrunning == 1, "hart not running after POR"

    logger.info("PASS: TAP + DTM + DM alive through chip pads")

@cocotb.test()
async def gdb_test(dut):
    """OpenOCD over remote-bitbang against the integrated chip"""
    logger = logging.getLogger()
    logger.setLevel(logging.INFO)

    await RisingEdge(dut.RSTB)
    cocotb.start_soon(gpio_monitor(dut, logger))
    await Timer(50, "us")

    bus = JTAGBus(dut, prefix="jtag")
    logger.info("Waiting for OpenOCD on localhost:9999 ...")
    driver = OCDDriver(bus, host="localhost", port=9999, period=100, units="ns")
    await driver._start_parse()
    logger.info("session finished")

async def gpio_monitor(dut, logger):
    """Raising GPIO from program wrttten into SRAM via JTAG"""
    while True:
        await dut.gpio.value_change
        logger.info(f"gpio -> {dut.gpio.value} @ {get_sim_time('us'):.1f} us")

@cocotb.test(timeout_time=200, timeout_unit="ms")
async def caravel_test(dut):
    """Run the Caravel test"""

    # Create a logger for this testbench
    logger = logging.getLogger()
    logger.setLevel(logging.INFO)
    logger.info(f"Starting Caravel test {os.getenv('TEST_NAME')}")
    
    # Copy efuse hex
    efuse = os.getenv("EFUSE_HEX")
    if efuse:
        shutil.copy(efuse, "efuse_init.hex")

    # Connect UART
    uart_sink = UartSink(dut.uart_tx, baud=115200, bits=8)
    cocotb.start_soon(uart_monitor(uart_sink))
    
    await RisingEdge(dut.test_success)
    if os.getenv("TEST_NAME") == "caravel_bod":
        await Timer(10, "us") # keep simulating to see final edges/ gtkwave

    uart = os.getenv("EXPECT_UART")
    if uart:
        while len(uart_recv) < len(uart):
            logger.info("Waiting for UART data to arrive...")
            await Timer(100, "us")
        logger.info(f"Checking received UART data: got {uart_recv}, expected {uart}")
        assert(uart == uart_recv)

    logger.info("Done!")


def skip_test(msg):
    """Test skip helper"""
    if "PYTEST_CURRENT_TEST" in os.environ:
        # skip in pytest
        from pytest import skip
        skip(msg)
    else:
        print(msg)

def test_chip_top_runner(test : str):

    proj_path = Path(__file__).resolve().parent

    sources = []
    defines = {}
    includes = []

    hex_prefix = str(proj_path / "../caravel/sim/caravel_sw") + "/"
    defines.update({
        "SIM" : 1, 
        "SIM_FAST" : 1, 
        "BIT_ADC" : 6,  # 6bit adc 
        "SLOT_" + slot : "", 
        "HEX_PREFIX" : rf'''"{hex_prefix}"''',
        "FINAL_PREFIX" : rf'''"{str(proj_path / "../final") + "/"}"''',
        "CARAVEL_FINAL_PREFIX" : str(proj_path / "../caravel/final") + "/",
        "OSC_FINAL_PREFIX" : str(proj_path / "../caravel/ring_osc2x13/final") + "/"
    })

    sources.append(Path(pdk_root) / pdk / "libs.ref" / scl / "verilog" / f"{scl}.v")
    # sources.append(Path(pdk_root) / pdk / "libs.ref" / scl / "verilog" / "primitives.v")
    # 5V cells needed for ring_osc2x13 macro
    sources.append(Path(pdk_root) / pdk / "libs.ref" / "gf180mcu_fd_sc_mcu7t5v0" / "verilog" / "gf180mcu_fd_sc_mcu7t5v0.v")
    sources.append(Path(pdk_root) / pdk / "libs.ref" / "gf180mcu_fd_sc_mcu7t5v0" / "verilog" / "primitives.v")
    if gl:
        # Use the powered netlist
        sources.append(proj_path / "../caravel/ring_osc2x13/final/pnl/ring_osc2x13.pnl.v")
        sources.append(proj_path / "../caravel/final/pnl/caravel_core.pnl.v")
        sources.append(proj_path / "../final/pnl/chip_top.pnl.v")
        
        #sources.append(proj_path / "../pstdc/final/pnl/shrinking_tdc.pnl.v"),

        defines.update({"GL" : 1, "USE_POWER_PINS": 1})
        if sdf:
            defines.update({"ENABLE_SDF" : 1})
    else:
        sources.append(proj_path / "../src/chip_top.sv")
        sources.append(proj_path / "../src/chip_core.sv")

        # BOD
        sources.append(proj_path / "../brownout/verilog/brownout_wrapper.v")
        sources.append(proj_path / "../brownout/verilog/aux_regs.v")

        # ADC
        sources.append(proj_path / "../sar_adc/verilog/adc_wb.v")

        sources += (proj_path / "../caravel/verilog/").glob("*.v")
        
        # Timer IP
        sources += (proj_path / "../ztimer/src/").glob("*.sv")
        sources += (proj_path / "../ztimer/src/").glob("*.v")

        #sources.append(proj_path / "../pstdc/shrinking_tdc.v"),

        # USB IP
        sources.append(proj_path / "../otUSB/src/usb_wrapper.sv"),
        sources.append(proj_path / "../otUSB/src/prim_util/prim_util_pkg.sv"),
        sources.append(proj_path / "../otUSB/src/other_prim/prim_mubi_pkg.sv"),
        sources.append(proj_path / "../otUSB/src/other_prim/prim_buf.sv"),
        sources.append(proj_path / "../otUSB/src/other_prim/prim_clock_mux2.sv"),
        sources.append(proj_path / "../otUSB/src/other_prim/prim_intr_hw.sv"),
        sources.append(proj_path / "../otUSB/src/other_prim/prim_onehot_check.sv"),
        sources.append(proj_path / "../otUSB/src/other_prim/prim_xnor2.sv"),
        sources.append(proj_path / "../otUSB/src/other_prim/prim_reg_we_check.sv"),
        sources.append(proj_path / "../otUSB/src/prim_cdc/prim_cdc_rand_delay.sv"),
        sources.append(proj_path / "../otUSB/src/prim_flop/prim_flop.sv"),
        sources.append(proj_path / "../otUSB/src/prim_flop/prim_sparse_fsm_flop.sv"),
        sources.append(proj_path / "../otUSB/src/prim_flop/prim_flop_2sync.sv"),
        sources.append(proj_path / "../otUSB/src/prim_count/prim_count_pkg.sv"),
        sources.append(proj_path / "../otUSB/src/prim_count/prim_count.sv"),
        sources.append(proj_path / "../otUSB/src/prim_sec/prim_sec_anchor_buf.sv"),
        sources.append(proj_path / "../otUSB/src/prim_sec/prim_sec_anchor_flop.sv"),
        sources.append(proj_path / "../otUSB/src/other_prim/prim_diff_decode.sv"),
        sources.append(proj_path / "../otUSB/src/other_prim/prim_edge_detector.sv"),
        sources.append(proj_path / "../otUSB/src/other_prim/prim_filter.sv"),
        sources.append(proj_path / "../otUSB/src/prim_sync/prim_sync_reqack.sv"),
        sources.append(proj_path / "../otUSB/src/prim_sync/prim_pulse_sync.sv"),
        sources.append(proj_path / "../otUSB/src/prim_cdc/prim_reg_cdc_arb.sv"),
        sources.append(proj_path / "../otUSB/src/prim_cdc/prim_reg_cdc.sv"),
        sources.append(proj_path / "../otUSB/src/prim_fifo/prim_fifo_assert.svh"),
        sources.append(proj_path / "../otUSB/src/prim_fifo/prim_fifo_sync_cnt.sv"),
        sources.append(proj_path / "../otUSB/src/prim_fifo/prim_fifo_sync.sv"),
        sources.append(proj_path / "../otUSB/src/prim_subreg/prim_subreg_pkg.sv"),
        sources.append(proj_path / "../otUSB/src/prim_subreg/prim_subreg_ext.sv"),
        sources.append(proj_path / "../otUSB/src/prim_subreg/prim_subreg_arb.sv"),
        sources.append(proj_path / "../otUSB/src/prim_subreg/prim_subreg.sv"),
        sources.append(proj_path / "../otUSB/src/usb_consts_pkg.sv"),
        sources.append(proj_path / "../otUSB/src/usb_fs_nb_out_pe.sv"),
        sources.append(proj_path / "../otUSB/src/usb_fs_nb_in_pe.sv"),
        sources.append(proj_path / "../otUSB/src/usb_fs_rx.sv"),
        sources.append(proj_path / "../otUSB/src/usb_fs_tx.sv"),
        sources.append(proj_path / "../otUSB/src/usb_fs_tx_mux.sv"),
        sources.append(proj_path / "../otUSB/src/usb_fs_nb_pe.sv"),
        sources.append(proj_path / "../otUSB/src/usbdev_reg_pkg.sv"),
        sources.append(proj_path / "../otUSB/src/support_reg_hw_pkg.sv"),
        sources.append(proj_path / "../otUSB/src/usbdev_counter.sv"),
        sources.append(proj_path / "../otUSB/src/usbdev_linkstate.sv"),
        sources.append(proj_path / "../otUSB/src/usbdev_aon_wake.sv"),
        sources.append(proj_path / "../otUSB/src/usbdev_iomux.sv"),
        sources.append(proj_path / "../otUSB/src/usbdev_usbif.sv"),
        sources.append(proj_path / "../otUSB/src/bus_reg_pkg.sv"),
        sources.append(proj_path / "../otUSB/src/usbdev_reg_top.sv"),
        sources.append(proj_path / "../otUSB/src/usbdev.sv"),


        defines.update({"FUNCTIONAL": 1})

    includes.append(proj_path / "../src")
    includes.append(proj_path / "../caravel/verilog/")
    includes.append(proj_path / "../caravel/sim/common/")
    includes.append(proj_path / "../otUSB/src/prim_fifo/")
    includes.append(proj_path / "../sar_adc/verilog/")

    sources += [
        # IO pad models
        Path(pdk_root) / pdk / f"libs.ref/{pad}/verilog/{pad}.v",
        
        # SRAM macros
        Path(pdk_root) / pdk / f"libs.ref/{sram}/verilog/{sram}__sram512x8m8wm1.v",
        proj_path / "../ip/sram/gf180_ram_1024x8_wrapper.v",
        
        # USB model
        proj_path / "../otUSB/tb/usb_host.sv",
        proj_path / "../otUSB/tb/host_rx_pe.sv",

        # BOD
        proj_path / "../brownout/verilog/brownout.v",

        # ADC
        proj_path / "../sar_adc/verilog/sar_adc_model.v",
        proj_path / "../sar_adc/verilog/SAR_LOGIC.v",

        # TDC
        proj_path / "../pstdc/sim/pstdc_models.sv",
 
        # XTAL IP model
        proj_path / "../ip/XTAL3P3/XTAL.v",
        
        # Analog pad helper
        proj_path / "../ip/apad_helper/apad_helper.v",
 
        # Caravel POR IP
        # proj_path / "../ip/simple_por/verilog/simple_por.v",
        proj_path / "../ip/por_3v3_selfbiased/verilog/por_3v3_selfbiased.v",
 
        # Custom IP
        proj_path / "../ip/gf180mcu_ws_ip__project_id/vh/gf180mcu_ws_ip__project_id.v",
        proj_path / "../ip/gf180mcu_ws_ip__qrcode_id/vh/gf180mcu_ws_ip__qrcode_id.v",
        proj_path / "../ip/gf180mcu_ws_ip__shuttle_id/vh/gf180mcu_ws_ip__shuttle_id.v",
        proj_path / "../ip/gf180mcu_ws_ip__logo/vh/gf180mcu_ws_ip__logo.v",
        proj_path / "../ip/gf180mcu_ws_ip__marker/vh/gf180mcu_ws_ip__marker.v",
        proj_path / "../ip/LOGO/LOGO.v",
    ]

    build_args = []

    if sim == "icarus":
        build_args = ["-g2012"]

    build_args += add_build_args

    if sim == "verilator":
        build_args = ["--timing", "--trace", "--trace-fst", "--trace-structs"]

    tests = json.load(open("test_list.json"))
    test_list = list(tests.keys())

    if test != "all":
        assert test in test_list, f"Unknown test name {test}, valid tests are: {test_list}"
        test_list = [ test ]
    else:
        test_list = [t for t in test_list if not tests[t].get("manual")]
        
    for test in test_list:
        
        extra_env = {"TEST_NAME" : test}
        attrib = tests[test]
        waves = True

        if ("skip_glnosdf" in attrib) and (not sdf and gl):
            skip_test(f"Test {test} can't be run with gate level netlist without SDF")
            continue
        
        if "uart" in attrib:
            extra_env.update({"EXPECT_UART" : attrib["uart"]})
            
        if ("no_wave" in attrib):
            waves = False


        # allow a test to name its own Verilog top
        top = attrib.get("top", "")

        if test[:8] == "caravel_":
            caravel_test = test[8:]

            # Add Caravel sim top and Verilog helpers
            sources += (proj_path / "../caravel/sim/common/").glob("*.v")
            top = f"{caravel_test}_tb"
            sources.append(proj_path / f"../caravel/sim/caravel_tb/{top}.v")

            testcase = "caravel_test"

        else:
            # could be used to launch "cocotb.test" function other than caravel_test
            testcase = f"{test}_test"
            if not top:
                top = "chip_wrapper"

        # JTAG tb lives with the Caravel tbs and needs spiflash from common/
        if top == "jtag_tb":
            sources += (proj_path / "../caravel/sim/common/").glob("*.v")
            sources.append(proj_path / "../caravel/sim/caravel_tb/jtag_tb.v")

        runner = get_runner(sim)
        runner.build(
            sources=sources,
            hdl_toplevel=top,
            defines=defines,
            always=True,
            includes=includes,
            build_args=build_args,
            build_dir=f"sim_build/{test}" + ("_gl" if gl else ""),
            waves=waves,
        )

        plusargs = add_plus_args

        runner.test(
            hdl_toplevel=top,
            test_module="chip_top_tb,",
            plusargs=plusargs,
            waves=waves, 
            testcase=testcase,
            extra_env=extra_env
        )

if __name__ == "__main__":
    test_chip_top_runner(test_env)
