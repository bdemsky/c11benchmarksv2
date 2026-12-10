; ModuleID = 't_fai2.c'
source_filename = "t_fai2.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@y = dso_local global i32 0, align 4
@out = dso_local global i32 0, align 4
@.str = private unnamed_addr constant [9 x i8] c"t_fai2.c\00", align 1
@x = dso_local global i32 0, align 4
@z = dso_local global i32 0, align 4
@0 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@1 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@2 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@3 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@4 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@5 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@6 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@7 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@8 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@9 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: noinline nounwind optnone sanitize_thread uwtable
define dso_local i32 @main() #0 {
  call void @cds_func_entry(ptr @2)
  %1 = alloca i32, align 4
  %2 = alloca i64, align 8
  %3 = alloca i64, align 8
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  store i32 0, ptr %1, align 4
  store i32 1, ptr %4, align 4
  %6 = load i32, ptr %4, align 4
  call void @cds_atomic_store32(ptr @y, i32 %6, i32 5, ptr @0)
  %7 = call i32 @pthread_create(ptr noundef %2, ptr noundef null, ptr noundef @t, ptr noundef null) #3
  call void @cds_load64(ptr %2)
  %8 = load i64, ptr %2, align 8
  %9 = call i32 @pthread_join(i64 noundef %8, ptr noundef null)
  %10 = call i32 @cds_atomic_load32(ptr @out, i32 5, ptr @1)
  store i32 %10, ptr %5, align 4
  %11 = load i32, ptr %5, align 4
  %12 = icmp eq i32 %11, 0
  call void @model_assert(i1 noundef zeroext %12, ptr noundef @.str, i32 noundef 17)
  call void @cds_func_exit(ptr @2)
  ret i32 0
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) #1

; Function Attrs: noinline nounwind optnone sanitize_thread uwtable
define internal ptr @t(ptr noundef %0) #0 {
  call void @cds_func_entry(ptr @9)
  %2 = alloca ptr, align 8
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  %7 = alloca i32, align 4
  %8 = alloca i32, align 4
  %9 = alloca i32, align 4
  %10 = alloca i32, align 4
  store ptr %0, ptr %2, align 8
  br label %11

11:                                               ; preds = %28, %26, %1
  %12 = call i32 @cds_atomic_load32(ptr @z, i32 5, ptr @3)
  store i32 %12, ptr %3, align 4
  %13 = load i32, ptr %3, align 4
  %14 = icmp ne i32 %13, 0
  br i1 %14, label %15, label %16

15:                                               ; preds = %11
  br label %29

16:                                               ; preds = %11
  store i32 1, ptr %4, align 4
  %17 = load i32, ptr %4, align 4
  %18 = call i32 @cds_atomic_fetch_add32(ptr @x, i32 %17, i32 5, ptr @4)
  store i32 %18, ptr %5, align 4
  %19 = load i32, ptr %5, align 4
  store i32 1, ptr %6, align 4
  %20 = load i32, ptr %6, align 4
  %21 = call i32 @cds_atomic_fetch_sub32(ptr @x, i32 %20, i32 5, ptr @5)
  store i32 %21, ptr %7, align 4
  %22 = load i32, ptr %7, align 4
  %23 = call i32 @cds_atomic_load32(ptr @y, i32 5, ptr @6)
  store i32 %23, ptr %8, align 4
  %24 = load i32, ptr %8, align 4
  %25 = icmp ne i32 %24, 0
  br i1 %25, label %26, label %28

26:                                               ; preds = %16
  store i32 1, ptr %9, align 4
  %27 = load i32, ptr %9, align 4
  call void @cds_atomic_store32(ptr @z, i32 %27, i32 5, ptr @7)
  br label %11

28:                                               ; preds = %16
  br label %11

29:                                               ; preds = %15
  store i32 1, ptr %10, align 4
  %30 = load i32, ptr %10, align 4
  call void @cds_atomic_store32(ptr @out, i32 %30, i32 5, ptr @8)
  call void @cds_func_exit(ptr @9)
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
