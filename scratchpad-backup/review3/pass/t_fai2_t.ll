; for(;;){ if (z) break; inc x; dec x; if (y) { z = 1; continue; } }   (two latches)
target triple = "x86_64-pc-linux-gnu"
@x = external global i32
@y = external global i32
@z = external global i32
@out = external global i32
define ptr @t(ptr %a) {
entry:
  br label %h
h:
  %zz = load atomic i32, ptr @z seq_cst, align 4
  %c0 = icmp eq i32 %zz, 0
  br i1 %c0, label %b, label %exit
b:
  %i = atomicrmw add ptr @x, i32 1 seq_cst
  %j = atomicrmw sub ptr @x, i32 1 seq_cst
  %v = load atomic i32, ptr @y seq_cst, align 4
  %c = icmp eq i32 %v, 0
  br i1 %c, label %h, label %e
e:
  store atomic i32 1, ptr @z seq_cst, align 4
  br label %h
exit:
  store atomic i32 1, ptr @out seq_cst, align 4
  ret ptr null
}
