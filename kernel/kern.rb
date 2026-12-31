# frozen_string_literal: true

require_relative 'hw'

# RTOS kernel core: fixed-priority preemptive scheduler, tick and semaphores.
#
# These methods run in the timer interrupt and in the context switch, so they
# must not allocate. Tables are constants, not ivars: Spinel infers a constant
# `Array.new(n, 0)` as a plain integer array, while an ivar can widen to the
# boxed (slow) representation. Scalars live in VARS for the same reason.
module Kern
  MAX = 8
  READY = 1
  BLOCKED = 2
  STATE = Array.new(8, 0)
  PRIO = Array.new(8, 0)
  WAKE = Array.new(8, 0)
  SEM = Array.new(8, 0)
  WAIT = Array.new(8, -1)
  VARS = Array.new(2, 0)
  CUR = 0
  TICK = 1

  #: (Integer, Integer) -> Integer
  def self.create(id, prio)
    STATE[id] = READY
    PRIO[id] = prio
    id
  end

  # The priority of a task that can run, -1 for one that cannot.
  #: (Integer) -> Integer
  def self.ready_prio(id)
    STATE[id] == READY ? PRIO[id] : -1
  end

  # Pick the next task: the highest priority, round robin among equals. Task 0,
  # the idle task, is always ready.
  #: () -> Integer
  def self.schedule
    best = (VARS[CUR] + 1) & (MAX - 1)
    i = 2
    while i <= MAX
      id = (VARS[CUR] + i) & (MAX - 1)
      best = id if ready_prio(id) > ready_prio(best)
      i += 1
    end
    VARS[CUR] = best
    best
  end

  #: () -> Integer
  def self.tick
    now = VARS[TICK] + 1
    VARS[TICK] = now
    i = 0
    while i < MAX
      STATE[i] = READY if STATE[i] == BLOCKED && WAKE[i] == now
      i += 1
    end
    now
  end

  #: () -> Integer
  def self.now
    VARS[TICK]
  end

  # Take the current task off the CPU at the next switch, until the given tick
  # (-1: none) or a post of the given semaphore (-1: none).
  #: (Integer, Integer) -> Integer
  def self.block(wake, sem)
    cur = VARS[CUR]
    WAKE[cur] = wake
    WAIT[cur] = sem
    STATE[cur] = BLOCKED
    cur
  end

  # Block for a number of ticks from now.
  #: (Integer) -> Integer
  def self.sleep_ticks(ticks)
    sleep_until(VARS[TICK] + ticks)
  end

  # Block until the given tick; a periodic task that adds its period to the
  # last deadline does not drift. A deadline already past does not block.
  #: (Integer) -> Integer
  def self.sleep_until(deadline)
    s = HW.hw_irq_save
    block(deadline, -1) if (deadline - VARS[TICK]).positive?
    HW.hw_irq_restore(s)
    HW.hw_yield
    0
  end

  #: (Integer) -> Integer
  def self.sem_wait(id)
    s = HW.hw_irq_save
    if SEM[id].positive?
      SEM[id] -= 1
    else
      block(-1, id)
    end
    HW.hw_irq_restore(s)
    HW.hw_yield
    0
  end

  # The highest-priority task waiting for a semaphore, -1 if there is none.
  #: (Integer) -> Integer
  def self.waiter(sem)
    best = -1
    i = 0
    while i < MAX
      best = i if STATE[i] == BLOCKED && WAIT[i] == sem && (best.negative? || PRIO[i] > PRIO[best])
      i += 1
    end
    best
  end

  # Wakes a waiting task and switches to it at once if its priority is higher.
  # Not for interrupt handlers or with interrupts off.
  #: (Integer) -> Integer
  def self.sem_post(id)
    s = HW.hw_irq_save
    task = sem_give(id)
    preempt = task >= 0 && PRIO[task] > PRIO[VARS[CUR]]
    HW.hw_irq_restore(s)
    HW.hw_yield if preempt
    0
  end

  # Wakes the highest-priority waiter and returns it, or counts the post and
  # returns -1. Call with interrupts off.
  #: (Integer) -> Integer
  def self.sem_give(id)
    task = waiter(id)
    if task >= 0
      WAIT[task] = -1
      STATE[task] = READY
    else
      SEM[id] += 1
    end
    task
  end
end
