/* Boots the demo: a consumer waiting on a semaphore, a producer that posts it
   every 10 ms, and a CPU hog below both that never yields. */
#include "app.h"
#include "port.h"

/* A line goes out whole: the lines of two tasks do not mix. */
void hw_log(int task, int due, int now) {
  static unsigned hog;
  int s = hw_irq_save();
  if (task == 3) {
    hog++;
  } else {
    con_puts(task == 1 ? "cons " : "prod "); con_putu(due);
    con_puts(" at="); con_putu(now);
    con_puts(" hog="); con_putu(hog);
    con_puts(" sw="); con_putu(port_switches);
    if (port_log_dropped) { con_puts(" DROPPED="); con_putu(port_log_dropped); }
    con_puts("\n");
  }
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
  port_start();
}
