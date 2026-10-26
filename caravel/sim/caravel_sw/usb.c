#include <defs.h>
#include <irq_vex.h>
#include <soc.h>
#include <stdint.h>
#include "usb.h"

// ---------------------------------------------------------------------------
// Address
// ---------------------------------------------------------------------------
volatile uint8_t addr_pending;
volatile uint8_t new_addr;

// ---------------------------------------------------------------------------
// IRQs
// ---------------------------------------------------------------------------
static void usb_irq_init(void)
{
    user_irq_ena_out_write(0x7);                  // gate: all 3 lines through

    user_irq_0_mode_write(1); user_irq_0_edge_write(1);
    user_irq_1_mode_write(1); user_irq_1_edge_write(1);
    user_irq_2_mode_write(1); user_irq_2_edge_write(1);

    user_irq_0_ev_pending_write(1);
    user_irq_1_ev_pending_write(1);
    user_irq_2_ev_pending_write(1);

    user_irq_0_ev_enable_write(1);
    user_irq_1_ev_enable_write(1);
    user_irq_2_ev_enable_write(1);

    irq_setie(1);
}

// ---------------------------------------------------------------------------
// USB device descriptor & Configuration
// ---------------------------------------------------------------------------
#define USB_VID  (0xDEAD)
#define USB_PID  (0xCAFE)

static const uint8_t dev_desc[18] = {
    18,                         // bLength
    0x01,                       // bDescriptorType = Device
    0x00, 0x02,                 // bcdUSB = 2.00
    0x00,                       // bDeviceClass
    0x00,                       // bDeviceSubClass
    0x00,                       // bDeviceProtocol
    0x40,                       // bMaxPacketSize0 = 64  ← change from 0x08
    (USB_VID & 0xFF), (USB_VID >> 8),
    (USB_PID & 0xFF), (USB_PID >> 8),
    0x00, 0x01,                 // bcdDevice = 1.00
    0x00,                       // iManufacturer
    0x00,                       // iProduct
    0x00,                       // iSerialNumber
    0x01                        // bNumConfigurations
};

static const uint8_t cfg_desc[18] = {
    // Configuration descriptor (9 bytes)
    0x09,        // bLength
    0x02,        // bDescriptorType = Configuration
    0x12, 0x00,  // wTotalLength = 18 (config + interface)
    0x01,        // bNumInterfaces = 1
    0x01,        // bConfigurationValue = 1
    0x00,        // iConfiguration
    0x80,        // bmAttributes = bus powered
    0x32,        // bMaxPower = 100mA
    // Interface descriptor (9 bytes)
    0x09,        // bLength
    0x04,        // bDescriptorType = Interface
    0x00,        // bInterfaceNumber = 0
    0x00,        // bAlternateSetting = 0
    0x00,        // bNumEndpoints = 0
    0xFF,        // bInterfaceClass = vendor
    0x00,        // bInterfaceSubClass
    0x00,        // bInterfaceProtocol
    0x00         // iInterface
};

// ---------------------------------------------------------------------------
// sram_read_word
// ---------------------------------------------------------------------------
static inline uint32_t sram_read_word(uint8_t bufid, uint8_t word_idx)
{
    volatile uint32_t *p =
        (volatile uint32_t *)(SRAM_BASE
                              + ((uint32_t)bufid    * 64u)
                              + ((uint32_t)word_idx *  4u));
    return *p;
}

static inline void sram_write_word(uint8_t bufid, uint8_t word_idx, uint32_t val)
{
    volatile uint32_t *p =
        (volatile uint32_t *)(SRAM_BASE
                              + ((uint32_t)bufid    * 64u)   // byte stride
                              + ((uint32_t)word_idx *  4u)); // byte stride
    *p = val;
    //USB_NOP();
}

// ---------------------------------------------------------------------------
// send_ep0_in
// ---------------------------------------------------------------------------
void send_ep0_in(uint8_t len, uint8_t buffer) __attribute__((section(".data")));
void send_ep0_in(uint8_t len, uint8_t buffer)
{
    // Arm CONFIGIN_0:  [31]=rdy  [14:8]=size  [4:0]=buffer
    USB_REG(CONFIGIN) = (1u << 31) | ((uint32_t)len << 8) | (uint32_t)buffer;
    USB_NOP();
}

void preset_sram(const uint8_t *data, uint8_t len, uint8_t buffer)
{
    if (len > 0) {
        uint8_t num_words = (uint8_t)((len + 3u) / 4u);
        for (uint8_t w = 0; w < num_words; w++) {
            uint32_t word = 0;
            for (uint8_t b = 0; b < 4u; b++) {
                uint8_t idx = (uint8_t)(w * 4u + b);
                if (idx < len) word |= ((uint32_t)data[idx]) << (b * 8u);
            }
            sram_write_word(buffer, w, word);
        }
    }
}

// ---------------------------------------------------------------------------
// usb_handle_packet + SETUP dispatcher
// ---------------------------------------------------------------------------
void usb_handle_packet(uint8_t bufid, uint8_t setup, uint8_t ep) __attribute__((section(".data")));
void usb_handle_packet(uint8_t bufid, uint8_t setup, uint8_t ep)
{
    uint32_t w0 = sram_read_word(bufid, 0);
    uint32_t w1 = sram_read_word(bufid, 1);

    // Step 3: dispatch SETUP requests — AFTER all SRAM reads are complete
    if (setup == 0u || ep != 0u) return;

    uint8_t  bmRequestType = (uint8_t)w0;
    uint8_t  bRequest      = (uint8_t)(w0 >>  8);
    uint8_t  wValue        = (uint8_t)(w0 >> 16);
    uint8_t  descType      = (uint8_t)(w0 >> 24);
    uint16_t wLength       = (uint16_t)(w1 >> 16);

    if (bmRequestType == 0x80 && bRequest == 0x06) {
        // GET_DESCRIPTOR
        USB_REG(IN_SENT) = (1u << 0);  USB_NOP();
        if (descType == 0x01) {
            // Device Descriptor
            uint8_t send_len = 18u;
            send_ep0_in(send_len, BUF_IN_EP0);
        } else if (descType == 0x02) {
            // Configuration descriptor
            uint8_t send_len = (wLength == 0 || wLength > 18u) ? 18u : (uint8_t)wLength;

            send_ep0_in(send_len, BUF_CFG);
        }
    } else if (bmRequestType == 0x00 && bRequest == 0x05) {
        new_addr = wValue;
        // Clear any stale IN_SENT for EP0 before arming ZLP
        USB_REG(IN_SENT) = (1u << 0);  USB_NOP();
        addr_pending = 1;
        // Send ZLP at current address
        send_ep0_in(0, BUF_IN_EP0);
    } else if (bmRequestType == 0x00 && bRequest == 0x09) {
        // SET_CONFIGURATION — acknowledge with ZLP
        // Clear any stale IN_SENT for EP0 before arming ZLP
        USB_REG(IN_SENT) = (1u << 0);  USB_NOP();

        send_ep0_in(0, BUF_IN_EP0);
    }
}

// ---------------------------------------------------------------------------
// main
// ---------------------------------------------------------------------------
void main(void) __attribute__((section(".data")));
void main(void)
{
    reg_wb_enable = 1; //enable wishbone

    // Apply configuration  
   // reg_mprj_xfer = 1;  
   // while (reg_mprj_xfer == 1); 

    // ===== DEVICE INITIALISATION =====
    // 1. Enable device first so register writes take effect correctly
    USB_REG(USBCTRL)        = 0x00000001;  USB_NOP();

    //Enable Differential Receiver Use (if needed)
    // USB_REG(PHY_CONFIG)   = 0x00000003;  USB_NOP();

    // 2. Clear stalls and toggles
    USB_REG(OUT_STALL)       = 0;           USB_NOP();
    USB_REG(IN_STALL)        = 0;           USB_NOP();
    USB_REG(OUT_DATA_TOGGLE) = 0x003F0000;  USB_NOP();
    USB_REG(IN_DATA_TOGGLE)  = 0x003F0000;  USB_NOP();

    // 3. Enable endpoints
    USB_REG(EP_IN_ENABLE)    = (1u << 0);   USB_NOP();
    USB_REG(EP_OUT_ENABLE)   = (1u << 0);   USB_NOP();
    USB_REG(RXENABLE_SETUP)  = (1u << 0);   USB_NOP();
    USB_REG(RXENABLE_OUT)    = (1u << 0);   USB_NOP();

    // 4. Load available buffers AFTER endpoints are enabled
    USB_REG(AVSETUPBUFFER) = BUF_SETUP_0; USB_NOP();
    USB_REG(AVSETUPBUFFER) = BUF_SETUP_1; USB_NOP();
    USB_REG(AVOUTBUFFER)   = BUF_OUT_0;   USB_NOP();
    USB_REG(AVOUTBUFFER)   = BUF_OUT_1;   USB_NOP();

    // 5. preset sram with descriptor
    uint8_t send_len = 18u;
    preset_sram(dev_desc, send_len, BUF_IN_EP0);//device descriptor
    preset_sram(cfg_desc, send_len, BUF_CFG);//config descriptor

    // 6. initialise address variables and enable irqs
    addr_pending = 0;
    new_addr     = 0;
    usb_irq_init();

    // 7. Interrupts last
    USB_REG(INTR_ENABLE)   = INTR_PKT_RECEIVED | INTR_PKT_SENT | INTR_LINK_RESET;
    USB_NOP();

    while (1) {}
}
