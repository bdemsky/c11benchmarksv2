target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"
declare void @llvm.memcpy.inline.p0.p0.i64(ptr, ptr, i64, i1)
declare void @llvm.memcpy.inline.p0.p0.i32(ptr, ptr, i32, i1)
declare void @llvm.memset.inline.p0.i64(ptr, i8, i64, i1)
declare void @llvm.memset.inline.p0.i128(ptr, i8, i128, i1)
declare i32 @__gxx_personality_v0(...)
declare void @g()
; two in one block, phi user after, i32 length
define i32 @a(ptr %d, ptr %s, i32 %n, i64 %m, i1 %c) {
e:
  br i1 %c, label %x, label %y
x:
  call void @llvm.memcpy.inline.p0.p0.i32(ptr %d, ptr %s, i32 %n, i1 false)
  call void @llvm.memset.inline.p0.i64(ptr %d, i8 0, i64 %m, i1 false)
  br label %y
y:
  %p = phi i32 [0, %e], [1, %x]
  ret i32 %p
}
; in a landing pad block and a loop latch that is its own header
define void @b(ptr %d, ptr %s, i64 %m) personality ptr @__gxx_personality_v0 {
e:
  invoke void @g() to label %ok unwind label %lp
ok:
  ret void
lp:
  %l = landingpad { ptr, i32 } cleanup
  call void @llvm.memcpy.inline.p0.p0.i64(ptr %d, ptr %s, i64 %m, i1 false)
  resume { ptr, i32 } %l
}
define void @c(ptr %d, i128 %m, i64 %k) {
e:
  br label %h
h:
  %i = phi i64 [0, %e], [%i1, %h]
  call void @llvm.memset.inline.p0.i128(ptr %d, i8 1, i128 %m, i1 true)
  %i1 = add i64 %i, 1
  %q = icmp ult i64 %i1, %k
  br i1 %q, label %h, label %x
x:
  ret void
}
