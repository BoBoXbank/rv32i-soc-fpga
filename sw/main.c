/* main.c -- Lab 11: 4-digit decimal up/down counter (0000-9999) on HEX3..HEX0
 *
 *   KEY0 : +1   ... 8, 9, 10, 11 ... 99, 100 ... 9999 -> 0000
 *   KEY1 : -1   ... 11, 10, 9 ... 0000 -> 9999
 *   KEY3 : reset (done in hardware, soc_top.v) -> count starts at 0000 again
 *   HEX3..HEX0 = thousands, hundreds, tens, units (leading zeros are shown)
 *   LEDR = the same count in binary (only LEDR[9:0] exist -> bits above 9 are not shown)
 *
 * Rules of this core: unsigned int only, compare with == and != only
 * (no BLT/BGE/SLTU in the CPU), no * / %, no const tables, no initialized globals.
 *
 * Why 4 separate digits instead of one number:
 * splitting a binary number into decimal digits needs / 10 and % 10, which are
 * not allowed (no M extension, no library). Keeping each digit in its own
 * variable (BCD) and doing the carry/borrow by hand needs only +1, -1 and ==.
 */
#include "gpio.h"

int main(void)
{
    unsigned int d0, d1, d2, d3;  /* units, tens, hundreds, thousands (0..9 each) */
    unsigned int count;           /* same value in binary, only for LEDR          */
    unsigned int key_now;         /* KEY read in this loop                        */
    unsigned int key_prev;        /* KEY read in the previous loop                */
    unsigned int pressed;         /* bit = 1 only in the loop where the key       */
                                  /* changes from released to pressed             */

    d0 = 0u;  d1 = 0u;  d2 = 0u;  d3 = 0u;
    count    = 0u;
    key_prev = KEY;               /* a key already held at start is not counted   */

    HEX0 = d0;  HEX1 = d1;  HEX2 = d2;  HEX3 = d3;
    LED  = count;

    while (1) {
        key_now  = KEY;

        /* Edge detect: the loop runs every few microseconds, so one press is
         * seen thousands of times. Count only "was 0, is now 1".             */
        pressed  = key_now & (key_now ^ key_prev);
        key_prev = key_now;

        /* ---------- KEY0: +1 with carry  (0009 -> 0010, 9999 -> 0000) ---------- */
        if ((pressed & KEY0_MASK) != 0u) {
            if (d0 != 9u) {
                d0 = d0 + 1u;                     /* no carry                   */
            } else {
                d0 = 0u;                          /* 9 -> 0, carry to tens      */
                if (d1 != 9u) {
                    d1 = d1 + 1u;
                } else {
                    d1 = 0u;                      /* carry to hundreds          */
                    if (d2 != 9u) {
                        d2 = d2 + 1u;
                    } else {
                        d2 = 0u;                  /* carry to thousands         */
                        if (d3 != 9u) {
                            d3 = d3 + 1u;
                        } else {
                            d3 = 0u;              /* 9999 -> 0000               */
                        }
                    }
                }
            }

            if (count == 9999u) {
                count = 0u;
            } else {
                count = count + 1u;
            }
        }

        /* ---------- KEY1: -1 with borrow (0010 -> 0009, 0000 -> 9999) ---------- */
        if ((pressed & KEY1_MASK) != 0u) {
            if (d0 != 0u) {
                d0 = d0 - 1u;                     /* no borrow                  */
            } else {
                d0 = 9u;                          /* 0 -> 9, borrow from tens   */
                if (d1 != 0u) {
                    d1 = d1 - 1u;
                } else {
                    d1 = 9u;                      /* borrow from hundreds       */
                    if (d2 != 0u) {
                        d2 = d2 - 1u;
                    } else {
                        d2 = 9u;                  /* borrow from thousands      */
                        if (d3 != 0u) {
                            d3 = d3 - 1u;
                        } else {
                            d3 = 9u;              /* 0000 -> 9999               */
                        }
                    }
                }
            }

            if (count == 0u) {
                count = 9999u;
            } else {
                count = count - 1u;
            }
        }

        /* hex7seg in hardware turns each 0-9 into segments */
        HEX0 = d0;
        HEX1 = d1;
        HEX2 = d2;
        HEX3 = d3;
        LED  = count;
    }

    return 0;                     /* never reached */
}
