# frozen_string_literal: true

# Interrupt masking and the task switch, provided by the port in C.
module HW
  ffi_func :hw_irq_save, [], :int
  ffi_func :hw_irq_restore, [:int], :void
  ffi_func :hw_yield, [], :void
end
