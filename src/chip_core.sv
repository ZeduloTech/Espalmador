// SPDX-License-Identifier: Apache-2.0

`timescale 1 ns / 1 ps
`default_nettype none
`include "pinout.vh"
`include "defines.v" // from Caravel

module chip_core #(
    parameter NUM_INPUT_PADS,
    parameter NUM_BIDIR_PADS,
    parameter NUM_ANALOG_PADS
    )(
    `ifdef USE_POWER_PINS
    inout  wire VDD,
    inout  wire VSS,
    `endif

    input  wire clk,       // clock
    input  wire rst_n,     // reset (active low)

    input  wire [NUM_INPUT_PADS-1:0] input_in,   // Input value
    output wire [NUM_INPUT_PADS-1:0] input_pu,   // Pull-up
    output wire [NUM_INPUT_PADS-1:0] input_pd,   // Pull-down

    input  wire [NUM_BIDIR_PADS-1:0] bidir_in,   // Input value
    output wire [NUM_BIDIR_PADS-1:0] bidir_out,  // Output value
    output wire [NUM_BIDIR_PADS-1:0] bidir_oe,   // Output enable
    output wire [NUM_BIDIR_PADS-1:0] bidir_cs,   // Input type (0=CMOS Buffer, 1=Schmitt Trigger)
    output wire [NUM_BIDIR_PADS-1:0] bidir_sl,   // Slew rate (0=fast, 1=slow)
    output wire [NUM_BIDIR_PADS-1:0] bidir_ie,   // Input enable
    output wire [NUM_BIDIR_PADS-1:0] bidir_pu,   // Pull-up
    output wire [NUM_BIDIR_PADS-1:0] bidir_pd,   // Pull-down
    inout  wire [NUM_ANALOG_PADS-1:0] analog  // Analog
);

    // #####################################################################
    // ############################### WIRES ###############################
    // #####################################################################

    // Clocks
    (* dont_touch *) wire xtal_clk_prebuf;
    (* dont_touch *) wire xtal_clk;
    wire core_clk_prebuf;
    wire core_clk;

    // Wishbone from Caravel
    wire user_wb_clk_prebuf;
    wire user_wb_clk;
    wire user_wb_rst;
    wire user_wb_cyc;
    wire user_wb_stb;
    wire user_wb_we;
    wire [3:0]  user_wb_sel;
    wire [31:0] user_wb_adr;
    wire [31:0] user_wb_dat_wr;
    wire [31:0] user_wb_dat_rd;
    wire user_wb_ack;

    // bod / usb
    wire [31:0] usb_wb_dat_rd;
    wire usb_wb_ack;
    wire [31:0] aux_wb_dat_rd;
    wire aux_wb_ack;
    wire [63:0] aux_reg_out;
    wire bod_enable = aux_reg_out[0];

    // ADC
    wire [31:0] adc_wb_dat_rd;
    wire    adc_wb_ack;
    wire     adc_xrst;
    wire [5:0]  adc_out;
    wire    adc_eoc;
    (* dont_touch *) wire analog_adc6_vin;
    (* dont_touch *) wire analog_adc10_vin;
    
    // Additional Caravel signals
    wire npor;
    wire caravel_start_mode;
    
    // USB
    wire usb_dp_oe;
    wire usb_dn_oe;
    wire usb_rx_en;
    wire [2:0] usb_irq;
    
    // Ztimer
    (* dont_touch *) wire analog_ztimer_extpulse;
    (* dont_touch *) wire analog_ztimer_start;
    (* dont_touch *) wire analog_ztimer_stop;
    
    // Xtal
    (* dont_touch *) wire analog_xtal_osc1, analog_xtal_osc2;
    wire clk_sel;

    // #####################################################################
    // ############################# IO CONFIG #############################
    // #####################################################################

    // Set input pads to pull-down, no pull ups
    // ROSC_EN on input pad 1, off 
    assign input_pu = '0;
    assign input_pd = '1;

    // set pad config for flash & GPIO
    assign bidir_pu[`PAD_FLASH_IO1:`PAD_GPIO] = 5'b0010;
    assign bidir_pd[`PAD_FLASH_IO1:`PAD_GPIO] = 5'b0000;
    assign bidir_sl[`PAD_FLASH_IO1:`PAD_GPIO] = 5'b0000;
    assign bidir_cs[`PAD_FLASH_IO1:`PAD_GPIO] = 5'b0000;
    assign bidir_ie[`PAD_FLASH_CLK:`PAD_FLASH_CSB] = 2'b00;

    // set all other bidir configs between the Caravel & USB block to zero
    assign bidir_pu[`PAD_USB_START-1:`PAD_JTAG_TDO+1] = '0; // usb TO jtag
    assign bidir_pd[`PAD_USB_START-1:`PAD_JTAG_TDO+1] = '0;
    assign bidir_sl[`PAD_USB_START-1:`PAD_JTAG_TDO+1] = '0;
    assign bidir_cs[`PAD_USB_START-1:`PAD_JTAG_TDO+1] = '0;
    assign bidir_ie[`PAD_USB_START-1:`PAD_JTAG_TDO+1] = '0;
    assign bidir_oe[`PAD_USB_START-1:`PAD_JTAG_TDO+1] = '0;

    // JTAG
    assign bidir_ie[`PAD_JTAG_TDI:`PAD_JTAG_TCK] = 3'b111;
    assign bidir_oe[`PAD_JTAG_TDI:`PAD_JTAG_TCK] = 3'b000;
    assign bidir_out[`PAD_JTAG_TDI:`PAD_JTAG_TCK] = 3'b000;
    assign bidir_ie[`PAD_JTAG_TDO]  = 1'b0;
    assign bidir_oe[`PAD_JTAG_TDO]  = 1'b1;

    assign bidir_pu[`PAD_JTAG_TDO:`PAD_JTAG_TCK] = 4'b0000;
    assign bidir_pd[`PAD_JTAG_TDO:`PAD_JTAG_TCK] = 4'b0000;
    assign bidir_sl[`PAD_JTAG_TDO:`PAD_JTAG_TCK] = 4'b0000;
    assign bidir_cs[`PAD_JTAG_TDO:`PAD_JTAG_TCK] = 4'b0111;

    // USB pad config
    assign bidir_sl[`PAD_USB_END:`PAD_USB_START] = 4'b0000;
    assign bidir_cs[`PAD_USB_END:`PAD_USB_START] = 4'b0000;
    assign bidir_pd[`PAD_USB_END:`PAD_USB_START] = 4'b0000;

    // ztimer SPI pad config [CSB, SDI, SCK, SDO]
    assign bidir_pu[`PAD_ZTIMER_SPI_HI:`PAD_ZTIMER_SPI_LO] = 4'b1000; // CSB pull-up
    assign bidir_pd[`PAD_ZTIMER_SPI_HI:`PAD_ZTIMER_SPI_LO] = 4'b0110; // SCK & SDI pull-down
    assign bidir_sl[`PAD_ZTIMER_SPI_HI:`PAD_ZTIMER_SPI_LO] = 4'b0000; // fast slew
    assign bidir_cs[`PAD_ZTIMER_SPI_HI:`PAD_ZTIMER_SPI_LO] = 4'b1110; // Schmitt on 3 inputs
    assign bidir_ie[`PAD_ZTIMER_SPI_HI:`PAD_ZTIMER_SPI_LO] = 4'b1110; // inputs enabled
    assign bidir_oe[`PAD_ZTIMER_SPI_HI:`PAD_ZTIMER_SPI_LO] = 4'b0001; // SDO output enabled

/*
    // bidir 39 to 38
    assign bidir_pu[`PAD_ZTIMER_BEGIN-1:`PAD_USB_END+1] = 2'b00;
    assign bidir_pd[`PAD_ZTIMER_BEGIN-1:`PAD_USB_END+1] = 2'b11;
    assign bidir_sl[`PAD_ZTIMER_BEGIN-1:`PAD_USB_END+1] = 2'b00;
    assign bidir_cs[`PAD_ZTIMER_BEGIN-1:`PAD_USB_END+1] = 2'b00;
    assign bidir_ie[`PAD_ZTIMER_BEGIN-1:`PAD_USB_END+1] = 2'b00;
    assign bidir_oe[`PAD_ZTIMER_BEGIN-1:`PAD_USB_END+1] = 2'b00;
*/

    // Clock feedback pin
    assign bidir_pu[`PAD_SYS_CLK_FB] = 1'b0;
    assign bidir_pd[`PAD_SYS_CLK_FB] = 1'b0;
    assign bidir_sl[`PAD_SYS_CLK_FB] = 1'b0;
    assign bidir_cs[`PAD_SYS_CLK_FB] = 1'b0;
    assign bidir_ie[`PAD_SYS_CLK_FB] = 1'b0;
    assign bidir_oe[`PAD_SYS_CLK_FB] = 1'b1;


    // #####################################################################
    // ########################## CORE INSTANCES ###########################
    // #####################################################################

    // XTAL driver IP
    (* keep, dont_touch *) XTAL xtal_driver (
        .OSC1(analog_xtal_osc1),
        .OSC2(analog_xtal_osc2),
        .VCLOCK(xtal_clk_prebuf)
    );
    
    (* keep, dont_touch *) gf180mcu_as_sc_mcu7t3v3__clkbuff_12 xtal_clk_buf (
        .A(xtal_clk_prebuf),
        .Y(xtal_clk)
    );
    assign bidir_out[`PAD_SYS_CLK_FB] = xtal_clk;

    // Clock input selector, 0 - CMOS, 1 - XTAL
    (* keep, dont_touch *) gf180mcu_as_sc_mcu7t3v3__mux2_2 clk_mux (
        .A(clk),
        .B(xtal_clk),
        .S(clk_sel),
        .Y(core_clk_prebuf)
    );
    
    (* keep, dont_touch *) gf180mcu_as_sc_mcu7t3v3__buff_4 clk_sel_buf (
        .A(input_in[`PADI_SYS_CLKSEL]),
        .Y(clk_sel)
    );
    
    (* keep, dont_touch *) gf180mcu_as_sc_mcu7t3v3__clkbuff_8 wb_clk_buf (
        .A(user_wb_clk_prebuf),
        .Y(user_wb_clk)
    );

    // Buffer wb clock
    (* keep, dont_touch *) gf180mcu_as_sc_mcu7t3v3__clkbuff_8 sys_clk_buf (
        .A(core_clk_prebuf),
        .Y(core_clk)
    );

    caravel_core caravel (
        `ifdef USE_POWER_PINS
        .VDD(VDD),
        .VSS(VSS),
        `endif
        // SoC Core Interface
        .rstb(rst_n),
        .clock_core(core_clk),
        .gpio_out_core(bidir_out[`PAD_GPIO]),
        .gpio_in_core(bidir_in[`PAD_GPIO]),
        .gpio_outenb_core(bidir_oe[`PAD_GPIO]),
        .gpio_inenb_core(bidir_ie[`PAD_GPIO]),

        .flash_csb_frame(bidir_out[`PAD_FLASH_CSB]),
        .flash_clk_frame(bidir_out[`PAD_FLASH_CLK]),
        .flash_csb_oe(bidir_oe[`PAD_FLASH_CSB]),
        .flash_clk_oe(bidir_oe[`PAD_FLASH_CLK]),
        .flash_io0_oe(bidir_oe[`PAD_FLASH_IO0]),
        .flash_io1_oe(bidir_oe[`PAD_FLASH_IO1]),
        .flash_io0_ie(bidir_ie[`PAD_FLASH_IO0]),
        .flash_io1_ie(bidir_ie[`PAD_FLASH_IO1]),
        .flash_io0_do(bidir_out[`PAD_FLASH_IO0]),
        .flash_io1_do(bidir_out[`PAD_FLASH_IO1]),
        .flash_io0_di(bidir_in[`PAD_FLASH_IO0]),
        .flash_io1_di(bidir_in[`PAD_FLASH_IO1]),

        .caravel_io_in(bidir_in[`CARAVEL_IO_PADS-1:0]),
        .caravel_io_out(bidir_out[`CARAVEL_IO_PADS-1:0]),
        .caravel_io_oe(bidir_oe[`CARAVEL_IO_PADS-1:0]),
        .caravel_io_ie(bidir_ie[`CARAVEL_IO_PADS-1:0]),
        .caravel_io_schmitt_sel(bidir_cs[`CARAVEL_IO_PADS-1:0]),
        .caravel_io_pullup_sel(bidir_pu[`CARAVEL_IO_PADS-1:0]),
        .caravel_io_pulldown_sel(bidir_pd[`CARAVEL_IO_PADS-1:0]),
        .caravel_io_slew_sel(bidir_sl[`CARAVEL_IO_PADS-1:0]),

        // User wishbone stub
        .user_wb_clk_o(user_wb_clk_prebuf),
        .user_wb_rst_o(user_wb_rst),
        .user_wb_cyc_o(user_wb_cyc),
        .user_wb_stb_o(user_wb_stb),
        .user_wb_we_o (user_wb_we),
        .user_wb_sel_o(user_wb_sel),
        .user_wb_adr_o(user_wb_adr),
        .user_wb_dat_o(user_wb_dat_wr),
        .user_wb_dat_i(user_wb_dat_rd),
        .user_wb_ack_i(user_wb_ack),

        .user_irq_core(usb_irq),

        // User IO stub
        .user_gpio_out({`CARAVEL_IO_PADS{1'b0}}),
        .user_gpio_oeb({`CARAVEL_IO_PADS{1'b1}}),

        .npor(npor),
        .start_mode(caravel_start_mode),

        //JTAG : naps_add
        .jtag_tck(bidir_in[`PAD_JTAG_TCK]),
        .jtag_tms(bidir_in[`PAD_JTAG_TMS]),
        .jtag_tdi(bidir_in[`PAD_JTAG_TDI]),
        .jtag_tdo(bidir_out[`PAD_JTAG_TDO]),

        //BOD
        .bod_enable(bod_enable)

    );
    assign caravel_start_mode = 1'b0;

    //
    // ztimer 
    //


   (* keep, dont_touch *) ztimer  u_ztimer (
        `ifdef USE_POWER_PINS
        .VDD(VDD),
        .VSS(VSS),
        `endif

        .clk_i         (core_clk),   // post-mux chip clock
        .rst_ni        (rst_n),

        // SPI slave
        .cio_sck_i     (bidir_in[`PAD_ZTIMER_SCK]),
        .cio_csb_i     (bidir_in[`PAD_ZTIMER_CSB]),
        .cio_sd_i      (bidir_in[`PAD_ZTIMER_SDI]),
        .cio_sd_o      (bidir_out[`PAD_ZTIMER_SDO]),

        // controls
        .extpulse      (analog_ztimer_extpulse), 
        .start_i       (analog_ztimer_start),
        .stop_i        (analog_ztimer_stop)
    );

    //
    // OpenTitan USB
    //
    naxos_usb_wrapper usb (
        `ifdef USE_POWER_PINS
        .VDD(VDD),
        .VSS(VSS),
        `endif
        .wb_clk_i(user_wb_clk),
        .wb_rst_i(user_wb_rst),
        .wb_stb_i(user_wb_stb),
        .wb_cyc_i(user_wb_cyc),
        .wb_adr_i(user_wb_adr),
        .wb_dat_i(user_wb_dat_wr),
        .wb_we_i (user_wb_we),
        .wb_sel_i(user_wb_sel),
        .wb_dat_o(usb_wb_dat_rd),
        .wb_ack_o(usb_wb_ack),

        .usb_dp_oe_o      (usb_dp_oe),
        .usb_dn_oe_o      (usb_dn_oe),
    .usb_interrupts   (usb_irq),
        .usb_dp_pullup_o  (bidir_pu [`PAD_USB_DP]),
        .usb_dn_pullup_o  (bidir_pu [`PAD_USB_DN]),
        .usb_diff_rx_en_o (usb_rx_en),
        .usb_diff_tx_o    (bidir_out[`PAD_USB_DIFF_TX]),
        .usb_dp_o         (bidir_out[`PAD_USB_DP]),
        .usb_dn_o         (bidir_out[`PAD_USB_DN]),
        .usb_dp_i         (bidir_in [`PAD_USB_DP]),
        .usb_dn_i         (bidir_in [`PAD_USB_DN]),
        .usb_diff_rx_i    (bidir_in [`PAD_USB_DIFF_RX]),
        .usb_sense_i      (input_in [`PADI_USB_SENSE])
    );

    assign bidir_ie[`PAD_USB_DP] = ~usb_dp_oe;
    assign bidir_ie[`PAD_USB_DN] = ~usb_dn_oe;
    assign bidir_oe[`PAD_USB_DP] = usb_dp_oe;
    assign bidir_oe[`PAD_USB_DN] = usb_dn_oe;
    assign bidir_ie[`PAD_USB_DIFF_RX] = 1'b1;
    assign bidir_oe[`PAD_USB_DIFF_RX] = 1'b0;
    assign bidir_ie[`PAD_USB_DIFF_TX] = 1'b0;
    assign bidir_oe[`PAD_USB_DIFF_TX] = 1'b1;
    
    // Brownout detector
    /* BOD lives in caravel_core next to POR cell
     * only firmware enable (BOD_CTRL[0]) is generated here
     *
    */
    aux_regs #(
       .BASE_ADDR (32'h3000_2000),
       .NUM_REGS  (2),
       .RW_MASK   ({32'h0000_0000,     // +0x04 reserved (ADC)
                    32'h0000_0001})    // +0x00 BOD_CTRL[0] = enable
    ) u_aux (
       .wb_clk_i (user_wb_clk),
       .wb_rst_i (user_wb_rst),
       .wb_stb_i (user_wb_stb),
       .wb_cyc_i (user_wb_cyc),
       .wb_we_i  (user_wb_we),
       .wb_sel_i (user_wb_sel),
       .wb_adr_i (user_wb_adr),
       .wb_dat_i (user_wb_dat_wr),
       .wb_dat_o (aux_wb_dat_rd),
       .wb_ack_o (aux_wb_ack),
       .ro_in    (64'h0),
       .reg_out  (aux_reg_out)
    );


    // bod / usb
    assign user_wb_dat_rd = usb_wb_dat_rd | aux_wb_dat_rd | adc_wb_dat_rd;
    assign user_wb_ack = usb_wb_ack | aux_wb_ack | adc_wb_ack;


    //  ADC Digital interface + Macro
    adc_wb #(
        .BASE (32'h3000_2100),
        .DEPTH (32)
    ) u_adc_wb (
        .wb_clk_i (user_wb_clk),
        .wb_rst_i (user_wb_rst),
        .wbs_stb_i (user_wb_stb),
        .wbs_cyc_i (user_wb_cyc),
        .wbs_we_i (user_wb_we),
        .wbs_sel_i (user_wb_sel),
        .wbs_adr_i (user_wb_adr),
        .wbs_dat_i (user_wb_dat_wr),
        .wbs_ack_o (adc_wb_ack),
        .wbs_dat_o (adc_wb_dat_rd),

        .adc_xrst (adc_xrst),
        .adc_out  (adc_out),
        .adc_eoc  (adc_eoc) 
    );

    (* keep, dont_touch *)
    SAR_ADC u_adc (
        `ifdef USE_POWEPINS
        .VDD(VDD),
        .VSS(VSS),
        `endif
        .VIN  (analog_adc6_vin),
        .CLK  (user_wb_clk),
        .XRST (adc_xrst),
        .OUT  (adc_out),
        .EOC  (adc_eoc)
    );

    // Analog pad helpers, necessary for analog signals to be routed by OpenROAD
    (* keep, dont_touch *) apad_helper apad_helper_adc6_vin (
        .PAD(analog[`PADA_ADC6_VIN]),
        .SIG(analog_adc6_vin)
    );

    (* keep, dont_touch *) apad_helper apad_helper_adc10_vin (
        .PAD(analog[`PADA_ADC10_VIN]),
        .SIG(analog_adc10_vin)
    );

    (* keep, dont_touch *) apad_helper apad_helper_extpulse (
        .PAD(analog[`PADA_ZTIMER_EXTPULSE]),
        .SIG(analog_ztimer_extpulse)
    );
    
    (* keep, dont_touch *) apad_helper apad_helper_start (
        .PAD(analog[`PADA_ZTIMER_START]),
        .SIG(analog_ztimer_start)
    );
    
    (* keep, dont_touch *) apad_helper apad_helper_stop (
        .PAD(analog[`PADA_ZTIMER_STOP]),
        .SIG(analog_ztimer_stop)
    );
    
    (* keep, dont_touch *) apad_helper apad_helper_osc1 (
        .PAD(analog[`PADA_XTAL_OSC1]),
        .SIG(analog_xtal_osc1)
    );
    
    (* keep, dont_touch *) apad_helper apad_helper_osc2 (
        .PAD(analog[`PADA_XTAL_OSC2]),
        .SIG(analog_xtal_osc2)
    );

endmodule
`default_nettype wire

