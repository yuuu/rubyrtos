/* rv32imc has no atomic instructions: single core, so masking interrupts is enough. */
#include <stdbool.h>
#include <stdint.h>
int hw_irq_save(void);
void hw_irq_restore(int s);
bool __atomic_compare_exchange_4(volatile void *p, void *expected, unsigned desired, bool weak, int ok, int fail) {
  (void)weak; (void)ok; (void)fail;
  volatile uint32_t *q = p;
  uint32_t *e = expected;
  int s = hw_irq_save();
  uint32_t v = *q;
  bool same = v == *e;
  if (same) *q = desired; else *e = v;
  hw_irq_restore(s);
  return same;
}
