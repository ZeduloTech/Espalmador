/*
 * SAR ADC Wishbone interface
 *
 * firmware  checks the interface behaviour :
 * reset values, pointer, wrap, read-only buffer
 *  and reads every captured slot. The testbench records
 *  OUT at each EOC and checks the values firmware reads back.
 *
 * Pass: mgmt gpio goes 0 -> 1.
 * Fail: error code written to 0x30002004 (reg_aux_rsvd0), then hang.
 */

#include <defs.h>

#define ADC_BASE        0x30002100
#define ADC_DEPTH       32
#define reg_adc_ctrl    (*(volatile uint32_t *)(ADC_BASE + 0x00))
#define reg_adc_ptr     (*(volatile uint32_t *)(ADC_BASE + 0x04))
#define reg_adc_buf(i)  (*(volatile uint32_t *)(ADC_BASE + 4 * ADC_DEPTH + 4 * (i)))

#define FAIL(n) do { reg_aux_rsvd0 = (n); (void)reg_aux_rsvd0; while (1); } while (0)

static void delay(int n) { for (volatile int i = 0; i < n; i++); }

/* Stop the ADC and return the final pointer, checking it no longer moves. */
static uint32_t adc_stop(void)
{
    reg_adc_ctrl = 0;
    delay(10);
    uint32_t p = reg_adc_ptr;
    delay(50);
    if (reg_adc_ptr != p) FAIL(5);  // ADC still writing while in reset
    return p;
}

void main()
{
    uint32_t p, i, v;

    reg_gpio_out = 0;
    reg_gpio_oeb = 0;
    reg_wb_enable = 1;

    /* Reset values */
    if (reg_adc_ctrl != 0) FAIL(1);
    if (reg_adc_ptr  != 0) FAIL(2);

    /* Pointer is writable */
    reg_adc_ptr = 5;
    if (reg_adc_ptr != 5) FAIL(3);
    reg_adc_ptr = 0;

    /* Run, collect at least 8 samples (but not a full wrap, stop */
    reg_adc_ctrl = 1;
    if (reg_adc_ctrl != 1) FAIL(4);
    while (reg_adc_ptr < 8);
    p = adc_stop();
    if (p < 8 || p >= ADC_DEPTH - 1) FAIL(6);  // wrapped: firmware too slow
    for (i = 0; i < p; i++)
        (void)reg_adc_buf(i); // values checked by the testbench

    /* Buffer is read-only (write ignored, still ACKed) */
    v = reg_adc_buf(0);
    reg_adc_buf(0) = ~v & 0x3F;
    if (reg_adc_buf(0) != v) FAIL(7);

    /* Circular wrap: start at slot 28, run past the end */
    reg_adc_ptr = 28;
    reg_adc_ctrl = 1;
    while (reg_adc_ptr >= 28); // wait until it wraps to 0..
    while (reg_adc_ptr < 2);  // nd at least 2 more samples
    p = adc_stop();
    if (p < 2 || p >= 28) FAIL(8);
    for (i = 0; i < 4 + p; i++)  // slots 28..31, then 0..p-1
        (void)reg_adc_buf((28 + i) % ADC_DEPTH);

    reg_gpio_out = 1;
    (void)reg_gpio_out;
    while (1);
}

