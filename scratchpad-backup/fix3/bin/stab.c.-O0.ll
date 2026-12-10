; ModuleID = 'stab.c'
source_filename = "stab.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@out = dso_local global i32 0, align 4
@.str = private unnamed_addr constant [7 x i8] c"stab.c\00", align 1
@x = dso_local global i32 0, align 4
@go = dso_local global i32 0, align 4
@0 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@1 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@2 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@3 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@4 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@5 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@6 = private unnamed_addr constant [2 x i8] c"t\00", align 1
@7 = private unnamed_addr constant [13 x i8] c"w: spin loop\00", align 1
@8 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@9 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@10 = private unnamed_addr constant [2 x i8] c"w\00", align 1

; Function Attrs: noinline nounwind optnone sanitize_thread uwtable
define dso_local i32 @main() #0 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca i32, align 4
  %2 = alloca i64, align 8
  %3 = alloca i64, align 8
  %4 = alloca i32, align 4
  store i32 0, ptr %1, align 4
  %5 = call i32 @pthread_create(ptr noundef %2, ptr noundef null, ptr noundef @t, ptr noundef null) #3
  %6 = call i32 @pthread_create(ptr noundef %3, ptr noundef null, ptr noundef @w, ptr noundef null) #3
  call void @cds_load64(ptr %2)
  %7 = load i64, ptr %2, align 8
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null)
  call void @cds_load64(ptr %3)
  %9 = load i64, ptr %3, align 8
  %10 = call i32 @pthread_join(i64 noundef %9, ptr noundef null)
  %11 = call i32 @cds_atomic_load32(ptr @out, i32 5, ptr @0)
  store i32 %11, ptr %4, align 4
  %12 = load i32, ptr %4, align 4
  %13 = icmp eq i32 %12, 0
  call void @model_assert(i1 noundef zeroext %13, ptr noundef @.str, i32 noundef 27)
  call void @cds_func_exit(ptr @1)
  ret i32 0
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) #1

; Function Attrs: noinline nounwind optnone sanitize_thread uwtable
define internal ptr @t(ptr noundef %0) #0 {
  call void @cds_func_entry(ptr @6)
  %2 = alloca ptr, align 8
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  %7 = alloca i32, align 4
  %8 = alloca i32, align 4
  store ptr %0, ptr %2, align 8
  %9 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @2)
  store i32 %9, ptr %4, align 4
  %10 = load i32, ptr %4, align 4
  store i32 %10, ptr %3, align 4
  store i32 1, ptr %6, align 4
  %11 = load i32, ptr %6, align 4
  call void @cds_atomic_store32(ptr @go, i32 %11, i32 5, ptr @3)
  br label %12

12:                                               ; preds = %19, %1
  %13 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @4)
  store i32 %13, ptr %7, align 4
  %14 = load i32, ptr %7, align 4
  store i32 %14, ptr %5, align 4
  %15 = load i32, ptr %3, align 4
  %16 = load i32, ptr %5, align 4
  %17 = icmp eq i32 %15, %16
  br i1 %17, label %18, label %19

18:                                               ; preds = %12
  br label %21

19:                                               ; preds = %12
  %20 = load i32, ptr %5, align 4
  store i32 %20, ptr %3, align 4
  br label %12

21:                                               ; preds = %18
  %22 = load i32, ptr %5, align 4
  %23 = icmp eq i32 %22, 5
  br i1 %23, label %24, label %26

24:                                               ; preds = %21
  store i32 1, ptr %8, align 4
  %25 = load i32, ptr %8, align 4
  call void @cds_atomic_store32(ptr @out, i32 %25, i32 5, ptr @5)
  br label %26

26:                                               ; preds = %24, %21
  call void @cds_func_exit(ptr @6)
  ret ptr null
}

; Function Attrs: noinline nounwind optnone sanitize_thread uwtable
define internal ptr @w(ptr noundef %0) #0 {
  call void @cds_func_entry(ptr @10)
  %2 = alloca [2 x i64], align 8
  %3 = alloca ptr, align 8
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  store ptr %0, ptr %3, align 8
  br label %6

6:                                                ; preds = %12, %1
  call void @cds_spin_enter(i32 1, ptr %2)
  %7 = call i32 @cds_atomic_load32(ptr @go, i32 5, ptr @8)
  store i32 %7, ptr %4, align 4
  %8 = load i32, ptr %4, align 4
  %9 = icmp ne i32 %8, 0
  %10 = xor i1 %9, true
  br i1 %10, label %11, label %13

11:                                               ; preds = %6
  br label %12

12:                                               ; preds = %11
  call void @cds_spin_exit(ptr @7, ptr %2)
  br label %6, !llvm.loop !6

13:                                               ; preds = %6
  store i32 5, ptr %5, align 4
  %14 = load i32, ptr %5, align 4
  call void @cds_atomic_store32(ptr @x, i32 %14, i32 5, ptr @9)
  call void @cds_func_exit(ptr @10)
  ret ptr null
}

declare i32 @pthread_join(i64 noundef, ptr noundef) #2

declare void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) #2

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #3

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #3

; Function Attrs: nounwind
declare void @cds_load8(ptr) #3

; Function Attrs: nounwind
declare void @cds_store8(ptr) #3

; Function Attrs: nounwind
declare i8 @cds_volatile_load8(ptr, ptr) #3

; Function Attrs: nounwind
declare void @cds_volatile_store8(ptr, i8, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_init8(ptr, i8, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_load8(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_store8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_exchange8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_add8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_sub8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_and8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_nand8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_or8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_xor8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_max8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_min8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_umax8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_umin8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_compare_exchange8_v1(ptr, i8, i8, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange8_v2(ptr, ptr, i8, i32, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_load16(ptr) #3

; Function Attrs: nounwind
declare void @cds_store16(ptr) #3

; Function Attrs: nounwind
declare i16 @cds_volatile_load16(ptr, ptr) #3

; Function Attrs: nounwind
declare void @cds_volatile_store16(ptr, i16, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_init16(ptr, i16, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_load16(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_store16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_exchange16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_add16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_sub16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_and16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_nand16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_or16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_xor16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_max16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_min16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_umax16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_umin16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_compare_exchange16_v1(ptr, i16, i16, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange16_v2(ptr, ptr, i16, i32, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_load32(ptr) #3

; Function Attrs: nounwind
declare void @cds_store32(ptr) #3

; Function Attrs: nounwind
declare i32 @cds_volatile_load32(ptr, ptr) #3

; Function Attrs: nounwind
declare void @cds_volatile_store32(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_init32(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_exchange32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_sub32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_and32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_nand32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_or32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_xor32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_max32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_min32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_umax32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_umin32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_compare_exchange32_v1(ptr, i32, i32, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange32_v2(ptr, ptr, i32, i32, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_load64(ptr) #3

; Function Attrs: nounwind
declare void @cds_store64(ptr) #3

; Function Attrs: nounwind
declare i64 @cds_volatile_load64(ptr, ptr) #3

; Function Attrs: nounwind
declare void @cds_volatile_store64(ptr, i64, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_init64(ptr, i64, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_load64(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_store64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_exchange64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_add64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_sub64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_and64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_nand64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_or64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_xor64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_max64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_min64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_umax64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_umin64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_compare_exchange64_v1(ptr, i64, i64, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange64_v2(ptr, ptr, i64, i32, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_thread_fence(i32, ptr) #3

; Function Attrs: nounwind
declare ptr @memmove(ptr, ptr, i64) #3

; Function Attrs: nounwind
declare ptr @memcpy(ptr, ptr, i64) #3

; Function Attrs: nounwind
declare ptr @memset(ptr, i32, i64) #3

; Function Attrs: nounwind
declare void @cds_spin_enter(i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_spin_exit(ptr, ptr) #3

; Function Attrs: nounwind
declare void @cds_spin_annot(i32, i64, i32) #3

; Function Attrs: nounwind
declare void @cds_zne_fai_rec(ptr, ptr, ptr) #3

; Function Attrs: nounwind
declare void @cds_zne_lock(ptr) #3

attributes #0 = { noinline nounwind optnone sanitize_thread uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 7, !"frame-pointer", i32 2}
!5 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!6 = distinct !{!6, !7}
!7 = !{!"llvm.loop.mustprogress"}
