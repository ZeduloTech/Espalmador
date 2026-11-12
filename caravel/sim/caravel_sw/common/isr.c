// This file is Copyright (c) 2020 Florent Kermarrec <florent@enjoy-digital.fr>
// License: BSD
#include <csr.h>
#include <soc.h>
#include <defs.h>
#include "usb.h"

__attribute__((weak)) __typeof__(addr_pending) addr_pending;
__attribute__((weak)) __typeof__(new_addr)     new_addr;
#pragma weak usb_handle_packet

void isr(void) __attribute__((section(".data")));
void isr(void)
{
    if (user_irq_2_ev_pending_read() & 1u) {              // link_reset
        user_irq_2_ev_pending_write(1);
        USB_REG(INTR_STATE) = INTR_LINK_RESET;            // W1C
        addr_pending = 0;
        USB_REG(USBCTRL) = 1u;                            // back to address 0
    }

    if (user_irq_0_ev_pending_read() & 1u) {              // pkt_received
        user_irq_0_ev_pending_write(1);
        while (USB_REG(INTR_STATE) & INTR_PKT_RECEIVED) {
            uint32_t rxf   = USB_REG(RXFIFO);
            uint8_t  bufid = RXFIFO_BUFID(rxf);
            uint8_t  ep    = RXFIFO_EP(rxf);
            uint8_t  setup = RXFIFO_SETUP(rxf);

            usb_handle_packet(bufid, setup, ep);

            if (setup) USB_REG(AVSETUPBUFFER) = bufid;
            else       USB_REG(AVOUTBUFFER)   = bufid;
        }
    }

    if (user_irq_1_ev_pending_read() & 1u) {              // pkt_sent
        user_irq_1_ev_pending_write(1);
        uint32_t sent;
        while ((sent = USB_REG(IN_SENT)) != 0) {
            USB_REG(IN_SENT) = sent;                      // W1C
            if (addr_pending && (sent & 1u)) {
                USB_REG(USBCTRL) = 1u | ((uint32_t)new_addr << 16);
                addr_pending = 0;
            }
        }
    }
}
