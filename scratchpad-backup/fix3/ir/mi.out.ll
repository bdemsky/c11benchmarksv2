; ModuleID = 'mi.ll'
source_filename = "mi.ll"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.inline.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #0

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.inline.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #1

define void @v(ptr %d, ptr %s, i64 %n) {
  call void @llvm.memcpy.inline.p0.p0.i64(ptr %d, ptr %s, i64 %n, i1 false)
  call void @llvm.memset.inline.p0.i64(ptr %d, i8 0, i64 %n, i1 false)
  ret void
}

define void @c(ptr %d, ptr %s) {
  br label %.split

.split:                                           ; preds = %.split, %0
  %iv = phi i64 [ 0, %0 ], [ %iv.next, %.split ]
  %1 = shl i64 %iv, 3
  %2 = getelementptr inbounds i8, ptr %s, i64 %1
  call void @cds_load64(ptr %2)
  %3 = getelementptr inbounds i8, ptr %d, i64 %1
  call void @cds_store64(ptr %3)
  %iv.next = add nuw nsw i64 %iv, 1
  %iv.check = icmp eq i64 %iv.next, 16
  br i1 %iv.check, label %.split.split, label %.split

.split.split:                                     ; preds = %.split
  %4 = getelementptr inbounds i8, ptr %s, i64 128
  call void @cds_load16(ptr %4)
  %5 = getelementptr inbounds i8, ptr %s, i64 130
  call void @cds_load8(ptr %5)
  %6 = getelementptr inbounds i8, ptr %d, i64 128
  call void @cds_store16(ptr %6)
  %7 = getelementptr inbounds i8, ptr %d, i64 130
  call void @cds_store8(ptr %7)
  call void @llvm.memcpy.inline.p0.p0.i64(ptr %d, ptr %s, i64 131, i1 false)
  call void @cds_store32(ptr %d)
  %8 = getelementptr inbounds i8, ptr %d, i64 4
  call void @cds_store16(ptr %8)
  %9 = getelementptr inbounds i8, ptr %d, i64 6
  call void @cds_store8(ptr %9)
  call void @llvm.memset.inline.p0.i64(ptr %d, i8 0, i64 7, i1 false)
  ret void
}

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #2

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #2

; Function Attrs: nounwind
declare void @cds_load8(ptr) #2

; Function Attrs: nounwind
declare void @cds_store8(ptr) #2

; Function Attrs: nounwind
declare i8 @cds_volatile_load8(ptr, ptr) #2

; Function Attrs: nounwind
declare void @cds_volatile_store8(ptr, i8, ptr) #2

; Function Attrs: nounwind
declare void @cds_atomic_init8(ptr, i8, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_load8(ptr, i32, ptr) #2

; Function Attrs: nounwind
declare void @cds_atomic_store8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_exchange8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_add8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_sub8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_and8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_nand8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_or8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_xor8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_max8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_min8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_umax8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_umin8(ptr, i8, i32, ptr) #2

; Function Attrs: nounwind
declare i8 @cds_atomic_compare_exchange8_v1(ptr, i8, i8, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange8_v2(ptr, ptr, i8, i32, i32, ptr) #2

; Function Attrs: nounwind
declare void @cds_load16(ptr) #2

; Function Attrs: nounwind
declare void @cds_store16(ptr) #2

; Function Attrs: nounwind
declare i16 @cds_volatile_load16(ptr, ptr) #2

; Function Attrs: nounwind
declare void @cds_volatile_store16(ptr, i16, ptr) #2

; Function Attrs: nounwind
declare void @cds_atomic_init16(ptr, i16, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_load16(ptr, i32, ptr) #2

; Function Attrs: nounwind
declare void @cds_atomic_store16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_exchange16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_add16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_sub16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_and16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_nand16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_or16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_xor16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_max16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_min16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_umax16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_umin16(ptr, i16, i32, ptr) #2

; Function Attrs: nounwind
declare i16 @cds_atomic_compare_exchange16_v1(ptr, i16, i16, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange16_v2(ptr, ptr, i16, i32, i32, ptr) #2

; Function Attrs: nounwind
declare void @cds_load32(ptr) #2

; Function Attrs: nounwind
declare void @cds_store32(ptr) #2

; Function Attrs: nounwind
declare i32 @cds_volatile_load32(ptr, ptr) #2

; Function Attrs: nounwind
declare void @cds_volatile_store32(ptr, i32, ptr) #2

; Function Attrs: nounwind
declare void @cds_atomic_init32(ptr, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #2

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_exchange32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_sub32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_and32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_nand32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_or32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_xor32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_max32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_min32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_umax32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_umin32(ptr, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i32 @cds_atomic_compare_exchange32_v1(ptr, i32, i32, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange32_v2(ptr, ptr, i32, i32, i32, ptr) #2

; Function Attrs: nounwind
declare void @cds_load64(ptr) #2

; Function Attrs: nounwind
declare void @cds_store64(ptr) #2

; Function Attrs: nounwind
declare i64 @cds_volatile_load64(ptr, ptr) #2

; Function Attrs: nounwind
declare void @cds_volatile_store64(ptr, i64, ptr) #2

; Function Attrs: nounwind
declare void @cds_atomic_init64(ptr, i64, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_load64(ptr, i32, ptr) #2

; Function Attrs: nounwind
declare void @cds_atomic_store64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_exchange64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_add64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_sub64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_and64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_nand64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_or64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_xor64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_max64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_min64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_umax64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_umin64(ptr, i64, i32, ptr) #2

; Function Attrs: nounwind
declare i64 @cds_atomic_compare_exchange64_v1(ptr, i64, i64, i32, i32, ptr) #2

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange64_v2(ptr, ptr, i64, i32, i32, ptr) #2

; Function Attrs: nounwind
declare void @cds_atomic_thread_fence(i32, ptr) #2

; Function Attrs: nounwind
declare ptr @memmove(ptr, ptr, i64) #2

; Function Attrs: nounwind
declare ptr @memcpy(ptr, ptr, i64) #2

; Function Attrs: nounwind
declare ptr @memset(ptr, i32, i64) #2

attributes #0 = { nocallback nofree nounwind willreturn memory(argmem: readwrite) }
attributes #1 = { nocallback nofree nounwind willreturn memory(argmem: write) }
attributes #2 = { nounwind }
