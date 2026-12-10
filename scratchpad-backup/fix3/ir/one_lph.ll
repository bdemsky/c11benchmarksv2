; ModuleID = 'sw_latch.ll'
source_filename = "sw_latch.ll"
target triple = "x86_64-pc-linux-gnu"

@x = external global i32

declare void @__VERIFIER_assume(i32)

declare i32 @__gxx_personality_v0(...)

define i32 @lph() personality ptr @__gxx_personality_v0 {
entry:
  invoke void @__VERIFIER_assume(i32 1)
          to label %out unwind label %h

h:                                                ; preds = %b, %entry
  %l = landingpad { ptr, i32 }
          cleanup
  %n = load atomic i32, ptr @x seq_cst, align 4
  %t = icmp eq i32 %n, 5
  br i1 %t, label %out, label %b

b:                                                ; preds = %h
  invoke void @__VERIFIER_assume(i32 %n)
          to label %out unwind label %h

out:                                              ; preds = %b, %h, %entry
  ret i32 0
}
