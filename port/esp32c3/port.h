#ifndef RUBYRTOS_PORT_H
#define RUBYRTOS_PORT_H
#include <stdint.h>
#define PORT_TASKS 8          /* Kern::MAX */
#define PORT_STACK_WORDS 1024
void port_init(void);                                   /* 80 MHz, watchdogs off, interrupts masked */
void port_task(int id, int prio, void (*fn)(void));     /* id 0 is the idle task */
void port_button(int pin, int sem);                     /* a press posts the semaphore, once armed */
void port_start(void) __attribute__((noreturn));        /* start the 1 ms tick, run the first task */
int hw_irq_save(void);
void hw_irq_restore(int s);
void hw_button_arm(int pin);
int hw_button_quiet(int pin);
void hw_button_drive(int pin, int down);                /* simulates the button */
void con_puts(const char *s);
void con_putu(unsigned n);
unsigned port_late_us(int tick);                        /* time since a tick was due */
unsigned port_button_us(void);                          /* time since the last press interrupted */
unsigned port_irq_off_us(void);                         /* longest time with interrupts off */
extern volatile unsigned port_switches, port_irqs, port_lost_ticks, port_log_dropped;
#endif
