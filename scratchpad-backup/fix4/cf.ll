target triple = "x86_64-unknown-linux-gnu"
@x = global i32 0
@y = global i32 0
; flag set by control flow that depends on a load; used after the loop
define i32 @cf() {
e:
  br label %h
h:
  %f = phi i32 [0, %e], [%f2, %l]
  %a = load atomic i32, ptr @x seq_cst, align 4
  %c = icmp eq i32 %a, 0
  br i1 %c, label %b, label %out
b:
  %v = load atomic i32, ptr @y seq_cst, align 4
  %d = icmp eq i32 %v, 1
  br i1 %d, label %s, label %l
s:
  br label %l
l:
  %f2 = phi i32 [1, %s], [%f, %b]
  br label %h
out:
  ret i32 %f
}
; same, the flag is tested by the header (cloneable) and a second exit uses it
define i32 @cf2() {
e:
  br label %h
h:
  %f = phi i32 [0, %e], [%f2, %l]
  %c0 = icmp eq i32 %f, 7
  br i1 %c0, label %out, label %b0
b0:
  %a = load atomic i32, ptr @x seq_cst, align 4
  %c = icmp eq i32 %a, 0
  br i1 %c, label %b, label %out
b:
  %v = load atomic i32, ptr @y seq_cst, align 4
  %d = icmp eq i32 %v, 1
  br i1 %d, label %s, label %l
s:
  br label %l
l:
  %f2 = phi i32 [1, %s], [%f, %b]
  br label %h
out:
  ret i32 %f
}
