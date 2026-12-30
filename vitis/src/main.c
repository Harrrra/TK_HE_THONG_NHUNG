/******************************************************************************
* Copyright (C) 2023 Advanced Micro Devices, Inc. All Rights Reserved.
* SPDX-License-Identifier: MIT
******************************************************************************/
/*
 * helloworld.c: Parking IP test application
 *
 * ------------------------------------------------
 * | UART TYPE   BAUD RATE                        |
 * ------------------------------------------------
 *   uartns550   9600
 *   uartlite    Configurable only in HW design
 *   ps7_uart    115200 (configured by bootrom/bsp)
 */
#include "xparameters.h"
#include "xil_io.h"
#include "xil_printf.h"
#include "sleep.h"

#define PARKING_BASE   XPAR_PARKING_IP_0_BASEADDR

#define REG_CTRL       0x00
#define REG_CAPACITY   0x04
#define REG_COUNT      0x08
#define REG_STATUS     0x0C
#define REG_DEBOUNCE   0x10

/* Cac bit cua thanh ghi STATUS */
#define ST_FULL        (1u << 0)   /* bai day */
#define ST_EMPTY       (1u << 1)   /* bai rong */
#define ST_IN_BLOCKED  (1u << 2)   /* co xe vao khi bai day (giu toi khi clear) */
#define ST_OUT_BLOCKED (1u << 3)   /* co xe ra khi bai rong (giu toi khi clear) */

int main(void)
{
    xil_printf("\r\n=== Parking IP ===\r\n");

    Xil_Out32(PARKING_BASE + REG_CAPACITY, 6);   // suc chua 6 xe
    Xil_Out32(PARKING_BASE + REG_CTRL, 1);       // clear bo dem va cac co bao

    xil_printf("DEBOUNCE = %d chu ky\r\n", (int)Xil_In32(PARKING_BASE + REG_DEBOUNCE));
    xil_printf("CAPACITY = %d\r\n", (int)Xil_In32(PARKING_BASE + REG_CAPACITY));

    u32 last_count  = 0xFFFFFFFF;   /* ep in dong dau tien */
    u32 last_status = 0;

    while (1) {
        u32 count  = Xil_In32(PARKING_BASE + REG_COUNT);
        u32 status = Xil_In32(PARKING_BASE + REG_STATUS);

        if (count != last_count || status != last_status) {
            xil_printf("count=%d full=%d empty=%d\r\n",
                       (int)count,
                       (int)((status & ST_FULL)  ? 1 : 0),
                       (int)((status & ST_EMPTY) ? 1 : 0));

            /* Co bao vua bat len (truoc do chua bat) */
            if ((status & ST_IN_BLOCKED) && !(last_status & ST_IN_BLOCKED)) {
                xil_printf("  [!] Bai day: xe vao bi chan\r\n");
            }
            if ((status & ST_OUT_BLOCKED) && !(last_status & ST_OUT_BLOCKED)) {
                xil_printf("  [!] Bai rong: khong co xe de ra\r\n");
            }

            last_count  = count;
            last_status = status;
        }
        usleep(1000);
    }
    return 0;
}
