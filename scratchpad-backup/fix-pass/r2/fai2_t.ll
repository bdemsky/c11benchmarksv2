; thread body with a two-latch loop:
;   h: inc x; v = y;  d: dec x; if (v==1) goto h;  e: if (z) break; goto h
target triple = "x86_64-pc-linux-gnu"
@x = external global i32
@y = external global i32
@z = external global i32
@out = external global i32
define ptr @t(ptr %a) {
entry:
  br label %h
h:
  %i = atomicrmw add ptr @x, i32 1 seq_cst
  %v = load atomic i32, ptr @y seq_cst, align 4
  br label %d
d:
  %j = atomicrmw sub ptr @x, i32 1 seq_cst
  %c = icmp eq i32 %v, 1
  br i1 %c, label %h, label %e
e:
  %w = load atomic i32, ptr @z seq_cst, align 4
  %c2 = icmp eq i32 %w, 0
  br i1 %c2, label %h, label %exit
exit:
  store atomic i32 1, ptr @out seq_cst, align 4
  ret ptr null
}
