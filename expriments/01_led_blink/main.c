#include <stdint.h>

/* System Control registers for GPIO clock gating */
#define SYSCTL_RCGCGPIO_R   (*((volatile uint32_t *)0x400FE608U))
#define SYSCTL_PRGPIO_R     (*((volatile uint32_t *)0x400FEA08U))

/* GPIO Port F registers */
#define GPIO_PORTF_DATA_R   (*((volatile uint32_t *)0x400253FCU))
#define GPIO_PORTF_DIR_R    (*((volatile uint32_t *)0x40025400U))
#define GPIO_PORTF_DEN_R    (*((volatile uint32_t *)0x4002551CU))

/* Onboard RGB LED pins on Port F */
#define LED_RED             (1U << 1)   /* PF1 */
#define LED_BLUE            (1U << 2)   /* PF2 */
#define LED_GREEN           (1U << 3)   /* PF3 */
#define LED_ACTIVE          LED_BLUE

static void delay_cycles(volatile uint32_t count) {
    while (count > 0U) {
        count--;
    }
}

int main(void) {
    /* 1. Enable clock for GPIO Port F (bit 5) and wait until ready */
    SYSCTL_RCGCGPIO_R |= (1U << 5);
    while ((SYSCTL_PRGPIO_R & (1U << 5)) == 0U) {
    }

    /* 2. Configure active LED pin as a digital output */
    GPIO_PORTF_DIR_R |= LED_ACTIVE;
    GPIO_PORTF_DEN_R |= LED_ACTIVE;

    /* 3. Blink single LED */
    while (1) {
        GPIO_PORTF_DATA_R ^= LED_ACTIVE;
        delay_cycles(1600000U);
    }
}
