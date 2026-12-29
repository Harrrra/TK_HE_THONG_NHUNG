/******************************************************************************
* Copyright (C) 2023 Advanced Micro Devices, Inc. All Rights Reserved.
* SPDX-License-Identifier: MIT
******************************************************************************/
/*
 * helloworld.c: simple test application
 *
 * This application configures UART 16550 to baud rate 9600.
 * PS7 UART (Zynq) is not initialized by this application, since
 * bootrom/bsp configures it to baud rate 115200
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

int main(void)
{
    xil_printf("\r\n=== Parking IP ===\r\n");

    Xil_Out32(PARKING_BASE + REG_CAPACITY, 6);   // suc chua 6 xe
    Xil_Out32(PARKING_BASE + REG_CTRL, 1);       // clear bo dem

    xil_printf("DEBOUNCE = %d chu ky\r\n", (int)Xil_In32(PARKING_BASE + REG_DEBOUNCE));
    xil_printf("CAPACITY = %d\r\n", (int)Xil_In32(PARKING_BASE + REG_CAPACITY));

    u32 last = 0xFFFFFFFF;
    while (1) {
        u32 count  = Xil_In32(PARKING_BASE + REG_COUNT);
        u32 status = Xil_In32(PARKING_BASE + REG_STATUS);
        if (count != last) {
            xil_printf("count=%d full=%d empty=%d\r\n",
                       (int)count, (int)(status & 1), (int)((status >> 1) & 1));
            last = count;
        }
        usleep(1000);
    }
    return 0;
}