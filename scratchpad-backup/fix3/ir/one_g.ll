; ModuleID = 'sw_latch.ll'
source_filename = "sw_latch.ll"
target triple = "x86_64-pc-linux-gnu"

@x = external global i32

define i32 @g() {
entry:
  %a = load atomic i32, ptr @x seq_cst, align 4
  %a2 = load atomic i32, ptr @x seq_cst, align 4
  br label %h

h:                                                ; preds = %b, %entry
  %p = phi i32 [ %a, %entry ], [ %q, %b ]
  %q = phi i32 [ %a2, %entry ], [ %p, %b ]
  %t = icmp eq i32 %p, 5
  br i1 %t, label %out, label %b

b:                                                ; preds = %h
  %n = load atomic i32, ptr @x seq_cst, align 4
  br label %h

out:                                              ; preds = %h
  ret i32 %q
}
