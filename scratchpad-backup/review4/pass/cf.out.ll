; ModuleID = 'cf.ll'
source_filename = "cf.ll"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@x = global i32 0
@y = global i32 0
@0 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@1 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@2 = private unnamed_addr constant [3 x i8] c"cf\00", align 1
@3 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@4 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@5 = private unnamed_addr constant [4 x i8] c"cf2\00", align 1

define i32 @cf() {
e:
  call void @cds_func_entry(ptr @2)
  br label %h

h:                                                ; preds = %l, %e
  %f = phi i32 [ 0, %e ], [ %f2, %l ]
  %0 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @0)
  %c = icmp eq i32 %0, 0
  br i1 %c, label %b, label %out

b:                                                ; preds = %h
  %1 = call i32 @cds_atomic_load32(ptr @y, i32 5, ptr @1)
  %d = icmp eq i32 %1, 1
  br i1 %d, label %s, label %l

s:                                                ; preds = %b
  br label %l

l:                                                ; preds = %s, %b
  %f2 = phi i32 [ 1, %s ], [ %f, %b ]
  br label %h

out:                                              ; preds = %h
  call void @cds_func_exit(ptr @2)
  ret i32 %f
}

define i32 @cf2() {
e:
  call void @cds_func_entry(ptr @5)
  br label %h

h:                                                ; preds = %l, %e
  %f = phi i32 [ 0, %e ], [ %f2, %l ]
  %c0 = icmp eq i32 %f, 7
  br i1 %c0, label %out, label %b0

b0:                                               ; preds = %h
  %0 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @3)
  %c = icmp eq i32 %0, 0
  br i1 %c, label %b, label %out

b:                                                ; preds = %b0
  %1 = call i32 @cds_atomic_load32(ptr @y, i32 5, ptr @4)
  %d = icmp eq i32 %1, 1
  br i1 %d, label %s, label %l

s:                                                ; preds = %b
  br label %l

l:                                                ; preds = %s, %b
  %f2 = phi i32 [ 1, %s ], [ %f, %b ]
  br label %h

out:                                              ; preds = %b0, %h
  call void @cds_func_exit(ptr @5)
  ret i32 %f
}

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

attributes #0 = { nounwind }
