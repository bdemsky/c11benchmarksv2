; ModuleID = 'as.ll'
source_filename = "as.ll"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@x = global i32 0
@0 = private unnamed_addr constant [15 x i8] c"vol: spin loop\00", align 1
@1 = private unnamed_addr constant [15 x i8] c"mix: spin loop\00", align 1
@2 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@3 = private unnamed_addr constant [4 x i8] c"mix\00", align 1
@4 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@5 = private unnamed_addr constant [4 x i8] c"vst\00", align 1

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p257.i64(ptr noalias writeonly captures(none), ptr addrspace(257) noalias readonly captures(none), i64, i1 immarg) #0

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.inline.p257.p0.i64(ptr addrspace(257) noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #0

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p257.i64(ptr addrspace(257) writeonly captures(none), i8, i64, i1 immarg) #1

define void @vol(ptr addrspace(257) %p) {
e:
  %cds.spin.rec = alloca [2 x i64], align 8
  br label %h

h:                                                ; preds = %h.h_crit_edge, %e
  call void @cds_spin_enter(i32 1, ptr %cds.spin.rec)
  %v = load volatile i32, ptr addrspace(257) %p, align 4
  %c = icmp eq i32 %v, 0
  br i1 %c, label %h.h_crit_edge, label %out

h.h_crit_edge:                                    ; preds = %h
  call void @cds_spin_exit(ptr @0, ptr %cds.spin.rec)
  br label %h

out:                                              ; preds = %h
  ret void
}

define void @mix(ptr addrspace(257) %p) {
e:
  call void @cds_func_entry(ptr @3)
  %cds.spin.rec = alloca [2 x i64], align 8
  br label %h

h:                                                ; preds = %h.h_crit_edge, %e
  call void @cds_spin_enter(i32 1, ptr %cds.spin.rec)
  %w = load i32, ptr addrspace(257) %p, align 4
  %0 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @2)
  %s = add i32 %0, %w
  %c = icmp eq i32 %s, 0
  br i1 %c, label %h.h_crit_edge, label %out

h.h_crit_edge:                                    ; preds = %h
  call void @cds_spin_exit(ptr @1, ptr %cds.spin.rec)
  br label %h

out:                                              ; preds = %h
  call void @cds_func_exit(ptr @3)
  ret void
}

define void @vst(ptr addrspace(257) %p) {
e:
  call void @cds_func_entry(ptr @5)
  br label %h

h:                                                ; preds = %h, %e
  %0 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @4)
  store volatile i32 %0, ptr addrspace(257) %p, align 4
  %c = icmp eq i32 %0, 0
  br i1 %c, label %h, label %out

out:                                              ; preds = %h
  call void @cds_func_exit(ptr @5)
  ret void
}

define void @mem(ptr addrspace(257) %p, ptr %q, i64 %n) {
  call void @llvm.memcpy.p0.p257.i64(ptr %q, ptr addrspace(257) %p, i64 %n, i1 false)
  call void @llvm.memcpy.inline.p257.p0.i64(ptr addrspace(257) %p, ptr %q, i64 %n, i1 false)
  call void @llvm.memset.p257.i64(ptr addrspace(257) %p, i8 0, i64 %n, i1 true)
  ret void
}

; Function Attrs: nounwind
declare void @cds_spin_enter(i32, ptr) #2

; Function Attrs: nounwind
declare void @cds_spin_exit(ptr, ptr) #2

; Function Attrs: nounwind
declare void @cds_spin_annot(i32, i64, i32) #2

; Function Attrs: nounwind
declare void @cds_zne_fai_rec(ptr, ptr, ptr) #2

; Function Attrs: nounwind
declare void @cds_zne_lock(ptr) #2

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
