target triple = "x86_64-unknown-linux-gnu"
declare i32 @__gxx_personality_v0(...)
declare void @__VERIFIER_assume(i32)
@x = global i32 0
; latch is an invoke whose normal destination is the header
define void @inv() personality ptr @__gxx_personality_v0 {
e:
  br label %h
h:
  %v = load atomic i32, ptr @x seq_cst, align 4
  %c = icmp eq i32 %v, 0
  br i1 %c, label %l, label %out
l:
  invoke void @__VERIFIER_assume(i32 1) to label %h unwind label %lp
lp:
  %p = landingpad { ptr, i32 } cleanup
  resume { ptr, i32 } %p
out:
  ret void
}
; invoke whose normal AND unwind go round the loop via a landing pad inside the loop
define void @inv2() personality ptr @__gxx_personality_v0 {
e:
  br label %h
h:
  %v = load atomic i32, ptr @x seq_cst, align 4
  %c = icmp eq i32 %v, 0
  br i1 %c, label %l, label %out
l:
  invoke void @__VERIFIER_assume(i32 1) to label %h unwind label %lp
lp:
  %p = landingpad { ptr, i32 } catch ptr null
  br label %h
out:
  ret void
}
; header phi fed by the invoke latch; header test on carried phi
define void @inv3() personality ptr @__gxx_personality_v0 {
e:
  %v0 = load atomic i32, ptr @x seq_cst, align 4
  br label %h
h:
  %r = phi i32 [%v0, %e], [%v, %l]
  %c = icmp eq i32 %r, 0
  br i1 %c, label %l, label %out
l:
  %v = load atomic i32, ptr @x seq_cst, align 4
  invoke void @__VERIFIER_assume(i32 1) to label %h unwind label %lp
lp:
  %p = landingpad { ptr, i32 } cleanup
  resume { ptr, i32 } %p
out:
  ret void
}
