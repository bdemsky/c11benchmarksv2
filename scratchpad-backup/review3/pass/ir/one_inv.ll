; ModuleID = 'sw_latch.ll'
source_filename = "sw_latch.ll"
target triple = "x86_64-pc-linux-gnu"

@x = external global i32

declare void @__VERIFIER_assume(i32)

declare i32 @__gxx_personality_v0(...)

define i32 @inv() personality ptr @__gxx_personality_v0 {
entry:
  br label %h

h:                                                ; preds = %b, %entry
  %n = load atomic i32, ptr @x seq_cst, align 4
  %t = icmp eq i32 %n, 5
  br i1 %t, label %out, label %b

b:                                                ; preds = %h
  invoke void @__VERIFIER_assume(i32 %n)
          to label %h unwind label %lp

lp:                                               ; preds = %b
  %l = landingpad { ptr, i32 }
          cleanup
  resume { ptr, i32 } %l

out:                                              ; preds = %h
  ret i32 %n
}
