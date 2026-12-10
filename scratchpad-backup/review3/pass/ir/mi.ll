target triple = "x86_64-pc-linux-gnu"
declare void @llvm.memcpy.inline.p0.p0.i64(ptr, ptr, i64, i1)
declare void @llvm.memset.inline.p0.i64(ptr, i8, i64, i1)
define void @v(ptr %d, ptr %s, i64 %n) {
  call void @llvm.memcpy.inline.p0.p0.i64(ptr %d, ptr %s, i64 %n, i1 false)
  call void @llvm.memset.inline.p0.i64(ptr %d, i8 0, i64 %n, i1 false)
  ret void
}
define void @c(ptr %d, ptr %s) {
  call void @llvm.memcpy.inline.p0.p0.i64(ptr %d, ptr %s, i64 131, i1 false)
  call void @llvm.memset.inline.p0.i64(ptr %d, i8 0, i64 7, i1 false)
  ret void
}
