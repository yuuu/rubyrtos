/* Boots the demo: a consumer waiting on a semaphore, a producer that posts it
   every 10 ms, and below both a CPU hog and a task that keeps the
   garbage collector busy, which never yield. */
#include "app.h"
#include "port.h"

static unsigned late_max[3];  /* worst wake-up of cons (1) and prod (2), in us */

/* A line goes out whole: the lines of two tasks do not mix. */
void hw_log(int task, int due, int now) {
  static unsigned hog;
  unsigned late = task == 3 ? 0 : port_late_us(due);
  int s = hw_irq_save();
  if (task == 3) {
    hog++;
  } else {
    if (late > late_max[task]) late_max[task] = late;
    con_puts(task == 1 ? "cons " : "prod "); con_putu(due);
    con_puts(" at="); con_putu(now);
    con_puts(" hog="); con_putu(hog);
    con_puts(" sw="); con_putu(port_switches);
    if (port_log_dropped) { con_puts(" DROPPED="); con_putu(port_log_dropped); }
    con_puts("\n");
  }
  hw_irq_restore(s);
}

void hw_log_button(int presses) {
  static unsigned wake_max;
  unsigned wake = port_button_us();
  int s = hw_irq_save();
  if (wake > wake_max) wake_max = wake;
  con_puts("button "); con_putu(presses);
  con_puts(" wake="); con_putu(wake_max);
  con_puts("\n");
  hw_irq_restore(s);
}

void hw_log_timing(void) {
  int s = hw_irq_save();
  con_puts("time prod="); con_putu(late_max[2]);
  con_puts(" cons="); con_putu(late_max[1]);
  con_puts(" irqoff="); con_putu(port_irq_off_us());
  con_puts(" lost="); con_putu(port_lost_ticks);
  con_puts("\n");
  hw_irq_restore(s);
}

void hw_log_gc(int runs, int strings, int broken) {
  int s = hw_irq_save();
  con_puts("gc runs="); con_putu(runs);
  con_puts(" strings="); con_putu(strings);
  con_puts(" broken="); con_putu(broken);
  con_puts("\n");
  hw_irq_restore(s);
}

static void idle(void) { for (;;) __asm__ volatile("wfi"); }

int main(void) {
  port_init();
  con_puts("\nrubyrtos: boot\n");
  kernel_init();
  con_puts("rubyrtos: kernel_init ok\n");
  port_task(0, 0, idle);
  port_task(1, 3, (void (*)(void))sp_Tasks_s_consumer);
  port_task(2, 2, (void (*)(void))sp_Tasks_s_producer);
  port_task(3, 1, (void (*)(void))sp_Tasks_s_hog);
  port_task(4, 1, (void (*)(void))sp_Tasks_s_text);
  port_task(5, 4, (void (*)(void))sp_Tasks_s_button);
  port_button(9, 1);          /* Tasks::BUTTON, Tasks::PRESSED */
  port_start();
}
