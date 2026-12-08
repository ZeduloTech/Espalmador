// Pad assignment
// Please use PAD_x for bidir pads, PADI_x for inputs and PADA_x for analog ones

`ifndef _PINOUT_VH
`define _PINOUT_VH


// System
`define PADI_SYS_CLKSEL         3
`define PAD_SYS_CLK_FB          42

// Caravel
`define PAD_CARAVELIO_0         0
`define PAD_GPIO                13
`define PAD_FLASH_CSB           14
`define PAD_FLASH_CLK           15
`define PAD_FLASH_IO0           16
`define PAD_FLASH_IO1           17
`define PAD_CARAVEL_END         `PAD_FLASH_IO1
        
// USB      
`define PAD_USB_START           `PAD_USB_DIFF_RX
`define PAD_USB_DIFF_RX         34
`define PAD_USB_DIFF_TX         35
`define PAD_USB_DP              36
`define PAD_USB_DN              37
`define PAD_USB_END             `PAD_USB_DN
`define PADI_USB_SENSE          2

// zTimer
`define PAD_ZTIMER_SDO          38 //MISO
`define PAD_ZTIMER_SCK          39 //SCK
`define PAD_ZTIMER_SDI          40 //MOSI
`define PAD_ZTIMER_CSB          41 //CS
`define PADI_ZTIMER_ROSC_EN     1  //Rosc enable
`define PADA_ZTIMER_START       2  //start_i
`define PADA_ZTIMER_STOP        3
`define PADA_ZTIMER_EXTPULSE    4
// SPI, start, end markers
`define PAD_ZTIMER_SPI_LO       `PAD_ZTIMER_SDO
`define PAD_ZTIMER_SPI_HI       `PAD_ZTIMER_CSB
`define PAD_ZTIMER_BEGIN        `PAD_ZTIMER_SDO
`define PAD_ZTIMER_END          `PAD_ZTIMER_CSB

// XTAL
`define PADA_XTAL_OSC2          0  
`define PADA_XTAL_OSC1          1  

// I2C
// `define PAD_OT_LOW      33
// `define PAD_OT_I2CSDA   34
// `define PAD_OT_I2CSCL   35
// `define PAD_OT_HIGH     36

//JTAG
`define PAD_JTAG_TCK 18
`define PAD_JTAG_TMS 19
`define PAD_JTAG_TDI 20
`define PAD_JTAG_TDO 21

//ADC
`define PADA_ADC6_VIN 5
`define PADA_ADC10_VIN 6

`endif
