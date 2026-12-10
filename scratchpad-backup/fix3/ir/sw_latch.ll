target triple = "x86_64-pc-linux-gnu"
@x = external global i32
declare void @__VERIFIER_assume(i32)
declare i32 @__gxx_personality_v0(...)
; switch latch with two edges to the header, header-tested phi
define i32 @f() {
entry:
  %a = load atomic i32, ptr @x seq_cst, align 4
  br label %h
h:
  %r = phi i32 [ %a, %entry ], [ %n, %b ], [ %n, %b ], [ %n, %c ]
  %t = icmp eq i32 %r, 5
  br i1 %t, label %out, label %b
b:
  %n = load atomic i32, ptr @x seq_cst, align 4
  switch i32 %n, label %c [ i32 1, label %h
                            i32 2, label %h ]
c:
  br label %h
out:
  ret i32 %r
}
; phi swap in a header-tested loop
define i32 @g() {
entry:
  %a = load atomic i32, ptr @x seq_cst, align 4
  %a2 = load atomic i32, ptr @x seq_cst, align 4
  br label %h
h:
  %p = phi i32 [ %a, %entry ], [ %q, %b ]
  %q = phi i32 [ %a2, %entry ], [ %p, %b ]
  %t = icmp eq i32 %p, 5
  br i1 %t, label %out, label %b
b:
  %n = load atomic i32, ptr @x seq_cst, align 4
  br label %h
out:
  ret i32 %q
}
; invoke latch
define i32 @inv() personality ptr @__gxx_personality_v0 {
entry:
  br label %h
h:
  %n = load atomic i32, ptr @x seq_cst, align 4
  %t = icmp eq i32 %n, 5
  br i1 %t, label %out, label %b
b:
  invoke void @__VERIFIER_assume(i32 %n) to label %h unwind label %lp
lp:
  %l = landingpad { ptr, i32 } cleanup
  resume { ptr, i32 } %l
out:
  ret i32 %n
}
; header that is a landing pad of an invoke of assume in the loop
define i32 @lph() personality ptr @__gxx_personality_v0 {
entry:
  invoke void @__VERIFIER_assume(i32 1) to label %out unwind label %h
h:
  %l = landingpad { ptr, i32 } cleanup
  %n = load atomic i32, ptr @x seq_cst, align 4
  %t = icmp eq i32 %n, 5
  br i1 %t, label %out, label %b
b:
  invoke void @__VERIFIER_assume(i32 %n) to label %out unwind label %h
out:
  ret i32 0
}
; non-zero address space atomics and volatile
define i32 @as1(ptr addrspace(1) %p) {
  %n = load atomic i32, ptr addrspace(1) %p seq_cst, align 4
  store atomic i32 %n, ptr addrspace(1) %p seq_cst, align 4
  %v = load volatile i32, ptr addrspace(1) %p, align 4
  %o = atomicrmw add ptr addrspace(1) %p, i32 1 seq_cst
  ret i32 %v
}
