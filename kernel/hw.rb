# frozen_string_literal: true

# Interrupt masking, the task switch and buttons, provided by the port in C.
module HW
  ffi_func :hw_irq_save, [], :int
  ffi_func :hw_irq_restore, [:int], :void
  ffi_func :hw_yield, [], :void
  ffi_func :hw_button_arm, [:int], :void
  ffi_func :hw_button_quiet, [:int], :int
  ffi_func :hw_button_drive, %i[int int], :void
end
