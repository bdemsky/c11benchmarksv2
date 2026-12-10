; ModuleID = 'sw_latch.ll'
source_filename = "sw_latch.ll"
target triple = "x86_64-pc-linux-gnu"

@x = external global i32

define i32 @f() {
entry:
  %a = load atomic i32, ptr @x seq_cst, align 4
  br label %h

h:                                                ; preds = %c, %b, %b, %entry
  %r = phi i32 [ %a, %entry ], [ %n, %b ], [ %n, %b ], [ %n, %c ]
  %t = icmp eq i32 %r, 5
  br i1 %t, label %out, label %b

b:                                                ; preds = %h
  %n = load atomic i32, ptr @x seq_cst, align 4
  switch i32 %n, label %c [
    i32 1, label %h
    i32 2, label %h
  ]

c:                                                ; preds = %b
  br label %h

out:                                              ; preds = %h
  ret i32 %r
}
