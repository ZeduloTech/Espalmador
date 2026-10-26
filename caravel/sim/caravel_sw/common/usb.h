#ifndef USB_H
#define USB_H

#include <stdint.h>
#include <irq_vex.h>
#include <soc.h>

// ---------------------------------------------------------------------------
// Memory-mapped registers
// ---------------------------------------------------------------------------
#define USB_BASE        (0x30001000UL)
#define SRAM_BASE       (0x30001800UL)
#define USB_REG(off)    (*(volatile uint32_t*)(USB_BASE + (off)))
#define USB_NOP()  ((void)USB_REG(USBSTAT))

// ---------------------------------------------------------------------------
// USB Register offsets
// ---------------------------------------------------------------------------
#define INTR_STATE       (0x00)
#define INTR_ENABLE      (0x04)
#define USBCTRL          (0x10)
#define EP_OUT_ENABLE    (0x14)
#define EP_IN_ENABLE     (0x18)
#define USBSTAT          (0x1C)
#define AVOUTBUFFER      (0x20)
#define AVSETUPBUFFER    (0x24)
#define RXFIFO           (0x28)
#define RXENABLE_SETUP   (0x2C)
#define RXENABLE_OUT     (0x30)
#define IN_SENT          (0x38)
#define OUT_STALL        (0x3C)
#define IN_STALL         (0x40)
#define CONFIGIN         (0x44)
#define OUT_DATA_TOGGLE  (0x7C)
#define IN_DATA_TOGGLE   (0x80)
#define PHY_CONFIG       (0x8C)

#define CONFIGIN_EP2  (0x44 + 2*4)  // = 0x4C

// ---------------------------------------------------------------------------
// INTR bits
// ---------------------------------------------------------------------------
#define INTR_PKT_RECEIVED  (1u << 0)
#define INTR_PKT_SENT      (1u << 1)
#define INTR_LINK_RESET    (1u << 4)

// ---------------------------------------------------------------------------
// RXFIFO field extraction
// ---------------------------------------------------------------------------
#define RXFIFO_BUFID(x)   ((x) & 0x1Fu)
#define RXFIFO_SIZE(x)    (((x) >> 8)  & 0x7Fu)
#define RXFIFO_SETUP(x)   (((x) >> 19) & 0x1u)
#define RXFIFO_EP(x)      (((x) >> 20) & 0xFu)

// ---------------------------------------------------------------------------
// Buffer allocation
// ---------------------------------------------------------------------------
#define BUF_SETUP_0   (0)
#define BUF_SETUP_1   (1)
#define BUF_OUT_0     (2)
#define BUF_OUT_1     (3)
#define BUF_IN_EP0    (4)
#define BUF_EP2_IN    (5)   // buffer 5 for EP2 IN data
#define BUF_CFG       (6)

// ---------------------------------------------------------------------------
// IRQs
// ---------------------------------------------------------------------------
#define IRQ_RX   USER_IRQ_0_INTERRUPT   // pkt_received
#define IRQ_TX   USER_IRQ_1_INTERRUPT   // pkt_sent
#define IRQ_RST  USER_IRQ_2_INTERRUPT   // link_reset

extern volatile uint8_t addr_pending;
extern volatile uint8_t new_addr;

void usb_handle_packet(uint8_t bufid, uint8_t setup, uint8_t ep);
#endif
