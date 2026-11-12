/*
 * SPDX-License-Identifier: Apache-2.0
 *
 * caravel_bod firmware.
 * Runs on every boot (POR and after each brownout reset):
 *   1. enable the user Wishbone
 *   2. check the aux regs come up at reset value (BOD_CTRL = 0, reserved = 0)
 *   3. arm the BOD (BOD_CTRL = 1) and read it back
 *   4. gpio = 1 -> tells the testbench "armed"
 * Any failed check leaves gpio = 0 -> testbench times out.
 */

#include <defs.h>

void main()
{
    reg_wb_enable = 1;  // user Wishbone on

    if (reg_aux_bod_ctrl != 0) while(1);  // reset value must be 0 on every boot
    if (reg_aux_rsvd0    != 0) while(1);  // reserved reads 0

    reg_aux_bod_ctrl = BOD_ENABLE;  // arm the BOD
    if ((reg_aux_bod_ctrl & BOD_ENABLE) == 0) while(1);

    reg_gpio_out = 1; // signal: armed 
    (void) reg_gpio_out;
    while (1);
}
