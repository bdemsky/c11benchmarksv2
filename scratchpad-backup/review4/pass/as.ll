target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"
@x = global i32 0
declare void @llvm.memcpy.p0.p257.i64(ptr, ptr addrspace(257), i64, i1)
declare void @llvm.memcpy.inline.p257.p0.i64(ptr addrspace(257), ptr, i64, i1)
declare void @llvm.memset.p257.i64(ptr addrspace(257), i8, i64, i1)
; volatile (non-atomic) segment load is the loop's only read
define void @vol(ptr addrspace(257) %p) {
e:
  br label %h
h:
  %v = load volatile i32, ptr addrspace(257) %p, align 4
  %c = icmp eq i32 %v, 0
  br i1 %c, label %h, label %out
out:
  ret void
}
; plain segment load + atomic AS0 load
define void @mix(ptr addrspace(257) %p) {
e:
  br label %h
h:
  %w = load i32, ptr addrspace(257) %p, align 4
  %v = load atomic i32, ptr @x seq_cst, align 4
  %s = add i32 %v, %w
  %c = icmp eq i32 %s, 0
  br i1 %c, label %h, label %out
out:
  ret void
}
; volatile segment STORE in an otherwise spin loop
define void @vst(ptr addrspace(257) %p) {
e:
  br label %h
h:
  %v = load atomic i32, ptr @x seq_cst, align 4
  store volatile i32 %v, ptr addrspace(257) %p, align 4
  %c = icmp eq i32 %v, 0
  br i1 %c, label %h, label %out
out:
  ret void
}
define void @mem(ptr addrspace(257) %p, ptr %q, i64 %n) {
  call void @llvm.memcpy.p0.p257.i64(ptr %q, ptr addrspace(257) %p, i64 %n, i1 false)
  call void @llvm.memcpy.inline.p257.p0.i64(ptr addrspace(257) %p, ptr %q, i64 %n, i1 false)
  call void @llvm.memset.p257.i64(ptr addrspace(257) %p, i8 0, i64 %n, i1 true)
  ret void
}
