# frozen_string_literal: true

# Console output of the demo, provided by app/main.c.
module Log
  ffi_func :hw_log, %i[int int int], :void
  ffi_func :hw_log_button, [:int], :void
  ffi_func :hw_log_timing, [], :void
  ffi_func :hw_log_gc, %i[int int int], :void
end
