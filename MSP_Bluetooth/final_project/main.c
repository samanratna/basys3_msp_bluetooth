#include "msp.h"
#include <stdint.h>
#include <string.h>
#include <ctype.h>

#define MAX_BUF 64

// RGB LED pins (P2.0 R, P2.1 G, P2.2 B)
#define RGB_R BIT0
#define RGB_G BIT1
#define RGB_B BIT2
#define RGB_PORT P2
#define RGB_MASK (RGB_R | RGB_G | RGB_B)

// Buffers defination
volatile char rxBuf0[MAX_BUF];
volatile uint8_t rxIdx0 = 0;
volatile uint8_t rxReady0 = 0;

volatile char rxBuf2 = 0;
volatile uint8_t rxIdx2 = 0;
volatile uint8_t rxReady2 = 0;

// SysTick
static void SysTick_Init(void) {
    SysTick->CTRL = 0;
    SysTick->LOAD = 3000 - 1;       // 3 MHz -> 1 ms
    SysTick->VAL = 0;
    SysTick->CTRL = SysTick_CTRL_CLKSOURCE_Msk | SysTick_CTRL_ENABLE_Msk;
}

static void delay_ms(uint32_t ms) {
    uint32_t i;
    for (i = 0; i < ms; i++) {
        while (!(SysTick->CTRL & SysTick_CTRL_COUNTFLAG_Msk)) {}
    }
}

// UART TX to send only a byte
static void UART0_sendByte(uint8_t c) {         // for uart0 (teraterm)
    while (!(EUSCI_A0->IFG & UCTXIFG)) {}
    EUSCI_A0->TXBUF = c;
    delay_ms(2);
}

static void UART2_sendByte(uint8_t c) {
    while (!(EUSCI_A2->IFG & UCTXIFG)) {}       // for uart2 (to Basys3 board)
    EUSCI_A2->TXBUF = c;
    delay_ms(2);
}

static void UART0_sendText(const char *s) { while (*s) UART0_sendByte(*s++); }
static void UART2_sendText(const char *s) { while (*s) UART2_sendByte(*s++); }

static void UART0_sendChar(char c) {
    UART0_sendByte((uint8_t)c);
}


/* ===== RGB Control ===== */
static void RGB_init(void) {
    RGB_PORT->DIR |= RGB_MASK;
    RGB_PORT->OUT &= ~RGB_MASK;
}

static void RGB_off(void) {
    RGB_PORT->OUT &= ~RGB_MASK;
}

// Set color based on received value
static void RGB_setColor(char char_received) {

    switch (char_received) {
            case 'R':
                RGB_PORT->OUT &= ~(RGB_G | RGB_B);
                RGB_PORT->OUT |= RGB_R;
                break;
            case 'G':
                RGB_PORT->OUT &= ~(RGB_R | RGB_B);
                RGB_PORT->OUT |= RGB_G;
                break;
            case 'B':
                RGB_PORT->OUT &= ~(RGB_R | RGB_G);
                RGB_PORT->OUT |= RGB_B;
                break;
            case 'O':
                RGB_off();
                break;
            default:
                break;
        }
}


// UART IRQ handlers
void EUSCIA0_IRQHandler(void) {
    if (EUSCI_A0->IFG & UCRXIFG) {
        char c = (char)EUSCI_A0->RXBUF;
        if (!rxReady0) {
            if (c == '\r' || c == '\n') {
                rxBuf0[rxIdx0] = '\0';
                rxIdx0 = 0;
                rxReady0 = 1;
            } else if (rxIdx0 < MAX_BUF - 1) {
                rxBuf0[rxIdx0++] = c;
            } else rxIdx0 = 0;
        }
    }
}


// Only setting flags and assignments to make handler very light
void EUSCIA2_IRQHandler(void)
{
    if (EUSCI_A2->IFG & UCRXIFG)
    {
        char c = (char)EUSCI_A2->RXBUF;

        rxReady2 = 1;
        rxBuf2 = c;
    }
}


// UART Init
static void UART0_init(void) {
    EUSCI_A0->CTLW0 = UCSWRST | UCSSEL__SMCLK;
    EUSCI_A0->MCTLW = 0;
    EUSCI_A0->BRW = 312;
    P1->SEL0 |= (BIT2 | BIT3);
    P1->SEL1 &= ~(BIT2 | BIT3);
    EUSCI_A0->CTLW0 &= ~UCSWRST;
    EUSCI_A0->IE |= UCRXIE;
    NVIC_EnableIRQ(EUSCIA0_IRQn);
}

static void UART2_init(void) {
    EUSCI_A2->CTLW0 = UCSWRST | UCSSEL__SMCLK;
    EUSCI_A2->MCTLW = 0;
    EUSCI_A2->BRW = 26;
    P3->SEL0 |= (BIT2 | BIT3);
    P3->SEL1 &= ~(BIT2 | BIT3);
    EUSCI_A2->CTLW0 &= ~UCSWRST;
    EUSCI_A2->IE |= UCRXIE;
    NVIC_EnableIRQ(EUSCIA2_IRQn);
}

void switch_init(void) {
    // --- Configure S1 (P1.1) and S2 (P1.4) ---
       P1->DIR &= ~(BIT1 | BIT4);        // set as inputs
       P1->REN |=  (BIT1 | BIT4);        // enable pull resistors
       P1->OUT |=  (BIT1 | BIT4);        // pull-up resistors (buttons active-low)

       // --- Interrupt configuration ---
       P1->IES |=  (BIT1 | BIT4);        // interrupt on high-to-low edge (button press)
       P1->IFG &= ~(BIT1 | BIT4);        // clear interrupt flags
       P1->IE  |=  (BIT1 | BIT4);        // enable interrupts for P1.1 and P1.4

       // Enable NVIC interrupt for Port 1
       NVIC->ISER[1] = 1 << ((PORT1_IRQn) & 31);
}

void led1_init(void) {
    // -------- LED1 (P1.0) ----------
    P1->DIR |= BIT0;      // Set P1.0 as output
    P1->OUT &= ~BIT0;     // LED initially OFF
}

void PORT1_IRQHandler(void)
{
    if (P1->IFG & BIT1)        // S1 pressed?
    {
        P1->IFG &= ~BIT1;      // Clear interrupt flag
        P1->OUT |= BIT0;       // Turn LED ON
        UART2_sendText((const char *)"1");
    }

    if (P1->IFG & BIT4)        // S2 pressed?
    {
        P1->IFG &= ~BIT4;      // Clear interrupt flag
        P1->OUT &= ~BIT0;      // Turn LED OFF
        UART2_sendText((const char *)"0");
    }
}

/* ===== Main ===== */
int main(void) {
    WDT_A->CTL = WDT_A_CTL_PW | WDT_A_CTL_HOLD;
    SysTick_Init();
    RGB_init();
    UART0_init();
    UART2_init();

    switch_init();
    led1_init();
    __enable_irq();

    UART0_sendText("\r\nMSP432 <-> HC-05 Bridge Ready @115200\r\n");

    while (1) {

        /* Handle BT -> PC + RGB */
        if (rxReady2) {

            // reset receive flag for uart2
            rxReady2 = 0;

            // Send the data received by uart2 to uart0 i.e. display on my terminal
            UART0_sendText("BT->PC: ");
            UART0_sendChar(rxBuf2);
            UART0_sendText("\r\n");

            // change LED2 color in response to the values received
            RGB_setColor(rxBuf2);
        }
    }
}
