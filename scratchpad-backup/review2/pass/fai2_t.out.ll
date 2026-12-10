; ModuleID = 'fai2_t.ll'
source_filename = "fai2_t.ll"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@x = external global i32
@y = external global i32
@z = external global i32
@out = external global i32
@0 = private unnamed_addr constant [16 x i8] c"t: fai zne loop\00", align 1
@1 = private unnamed_addr constant [16 x i8] c"t: fai zne loop\00", align 1
@2 = private unnamed_addr constant [13 x i8] c"t: spin loop\00", align 1
@3 = private unnamed_addr constant [13 x i8] c"t: spin loop\00", align 1
@4 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@5 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@6 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@7 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@8 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@9 = private unnamed_addr constant [2 x i8] c"t\00", align 1

define ptr @t(ptr %a) personality ptr @__gcc_personality_v0 {
entry:
  call void @cds_func_entry(ptr @9)
  br label %h

h:                                                ; preds = %.noexc1, %.noexc, %entry
  %cds.spin4 = invoke i64 @cds_spin_begin(i32 1)
          to label %cds.spin.noexc unwind label %cds_cleanup

cds.spin.noexc:                                   ; preds = %h
  invoke void @cds_zne_fai_since(ptr @x, ptr @0, i64 %cds.spin4)
          to label %.noexc3 unwind label %cds_cleanup

.noexc3:                                          ; preds = %cds.spin.noexc
  %0 = call i32 @cds_atomic_fetch_add32(ptr @x, i32 1, i32 5, ptr @4)
  %1 = call i32 @cds_atomic_load32(ptr @y, i32 5, ptr @5)
  br label %d

d:                                                ; preds = %.noexc3
  invoke void @cds_zne_fai_since(ptr @x, ptr @1, i64 %cds.spin4)
          to label %.noexc2 unwind label %cds_cleanup

.noexc2:                                          ; preds = %d
  %2 = call i32 @cds_atomic_fetch_sub32(ptr @x, i32 1, i32 5, ptr @6)
  %c = icmp eq i32 %1, 1
  br i1 %c, label %d.h_crit_edge, label %e

d.h_crit_edge:                                    ; preds = %.noexc2
  invoke void @cds_spin_end(ptr @3, i64 %cds.spin4)
          to label %.noexc1 unwind label %cds_cleanup

.noexc1:                                          ; preds = %d.h_crit_edge
  br label %h

e:                                                ; preds = %.noexc2
  %3 = call i32 @cds_atomic_load32(ptr @z, i32 5, ptr @7)
  %c2 = icmp eq i32 %3, 0
  br i1 %c2, label %e.h_crit_edge, label %exit

e.h_crit_edge:                                    ; preds = %e
  invoke void @cds_spin_end(ptr @2, i64 %cds.spin4)
          to label %.noexc unwind label %cds_cleanup

.noexc:                                           ; preds = %e.h_crit_edge
  br label %h

exit:                                             ; preds = %e
  call void @cds_atomic_store32(ptr @out, i32 1, i32 5, ptr @8)
  call void @cds_func_exit(ptr @9)
  ret ptr null

cds_cleanup:                                      ; preds = %h, %cds.spin.noexc, %d, %d.h_crit_edge, %e.h_crit_edge
  %cleanup.lpad = landingpad { ptr, i32 }
          cleanup
  call void @cds_func_exit(ptr @9)
  resume { ptr, i32 } %cleanup.lpad
}

declare i64 @cds_spin_begin(i32)

declare void @cds_spin_end(ptr, i64)

declare void @cds_spin_annot(i32, i64, i32)

declare void @cds_zne_fai_since(ptr, ptr, i64)

declare void @cds_zne_lock(ptr)

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #0

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #0

; Function Attrs: nounwind
declare void @cds_load8(ptr) #0

; Function Attrs: nounwind
declare void @cds_store8(ptr) #0

; Function Attrs: nounwind
declare i8 @cds_volatile_load8(ptr, ptr) #0

; Function Attrs: nounwind
declare void @cds_volatile_store8(ptr, i8, ptr) #0

; Function Attrs: nounwind
declare void @cds_atomic_init8(ptr, i8, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_load8(ptr, i32, ptr) #0

; Function Attrs: nounwind
declare void @cds_atomic_store8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_exchange8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_add8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_sub8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_and8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_nand8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_or8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_xor8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_max8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_min8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_umax8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_umin8(ptr, i8, i32, ptr) #0

; Function Attrs: nounwind
declare i8 @cds_atomic_compare_exchange8_v1(ptr, i8, i8, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange8_v2(ptr, ptr, i8, i32, i32, ptr) #0

; Function Attrs: nounwind
declare void @cds_load16(ptr) #0

; Function Attrs: nounwind
declare void @cds_store16(ptr) #0

; Function Attrs: nounwind
declare i16 @cds_volatile_load16(ptr, ptr) #0

; Function Attrs: nounwind
declare void @cds_volatile_store16(ptr, i16, ptr) #0

; Function Attrs: nounwind
declare void @cds_atomic_init16(ptr, i16, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_load16(ptr, i32, ptr) #0

; Function Attrs: nounwind
declare void @cds_atomic_store16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_exchange16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_add16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_sub16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_and16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_nand16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_or16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_xor16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_max16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_min16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_umax16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_umin16(ptr, i16, i32, ptr) #0

; Function Attrs: nounwind
declare i16 @cds_atomic_compare_exchange16_v1(ptr, i16, i16, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange16_v2(ptr, ptr, i16, i32, i32, ptr) #0

; Function Attrs: nounwind
declare void @cds_load32(ptr) #0

; Function Attrs: nounwind
declare void @cds_store32(ptr) #0

; Function Attrs: nounwind
declare i32 @cds_volatile_load32(ptr, ptr) #0

; Function Attrs: nounwind
declare void @cds_volatile_store32(ptr, i32, ptr) #0

; Function Attrs: nounwind
declare void @cds_atomic_init32(ptr, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #0

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_exchange32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_sub32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_and32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_nand32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_or32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_xor32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_max32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_min32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_umax32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_umin32(ptr, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i32 @cds_atomic_compare_exchange32_v1(ptr, i32, i32, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange32_v2(ptr, ptr, i32, i32, i32, ptr) #0

; Function Attrs: nounwind
declare void @cds_load64(ptr) #0

; Function Attrs: nounwind
declare void @cds_store64(ptr) #0

; Function Attrs: nounwind
declare i64 @cds_volatile_load64(ptr, ptr) #0

; Function Attrs: nounwind
declare void @cds_volatile_store64(ptr, i64, ptr) #0

; Function Attrs: nounwind
declare void @cds_atomic_init64(ptr, i64, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_load64(ptr, i32, ptr) #0

; Function Attrs: nounwind
declare void @cds_atomic_store64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_exchange64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_add64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_sub64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_and64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_nand64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_or64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_xor64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_max64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_min64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_umax64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_umin64(ptr, i64, i32, ptr) #0

; Function Attrs: nounwind
declare i64 @cds_atomic_compare_exchange64_v1(ptr, i64, i64, i32, i32, ptr) #0

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange64_v2(ptr, ptr, i64, i32, i32, ptr) #0

; Function Attrs: nounwind
declare void @cds_atomic_thread_fence(i32, ptr) #0

; Function Attrs: nounwind
declare ptr @memmove(ptr, ptr, i64) #0

; Function Attrs: nounwind
declare ptr @memcpy(ptr, ptr, i64) #0

; Function Attrs: nounwind
declare ptr @memset(ptr, i32, i64) #0

declare i32 @__gcc_personality_v0(...)

attributes #0 = { nounwind }
