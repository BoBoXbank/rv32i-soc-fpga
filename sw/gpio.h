/* gpio.h -- GPIO register addresses (must match gpio.v)
 * volatile: every read/write really goes to the bus (KEY changes by itself,
 * and writes to LED/HEX must not be removed as "unused").
 */
#ifndef GPIO_H
#define GPIO_H

#define GPIO_BASE 0x20000000u

#define LED  (*(volatile unsigned int *)(GPIO_BASE + 0x00u))  /* W: LEDR[9:0]        */
#define SW   (*(volatile unsigned int *)(GPIO_BASE + 0x04u))  /* R: SW[9:0]          */
#define KEY  (*(volatile unsigned int *)(GPIO_BASE + 0x08u))  /* R: KEY[3:0], 1=press */
#define HEX0 (*(volatile unsigned int *)(GPIO_BASE + 0x0Cu))  /* W: digit 0-F, HEX0   */
#define HEX1 (*(volatile unsigned int *)(GPIO_BASE + 0x10u))  /* W: digit 0-F, HEX1   */
#define HEX2 (*(volatile unsigned int *)(GPIO_BASE + 0x14u))  /* W: digit 0-F, HEX2   */
#define HEX3 (*(volatile unsigned int *)(GPIO_BASE + 0x18u))  /* W: digit 0-F, HEX3   */

/* bit masks of the KEY register */
#define KEY0_MASK 0x1u
#define KEY1_MASK 0x2u

#endif
