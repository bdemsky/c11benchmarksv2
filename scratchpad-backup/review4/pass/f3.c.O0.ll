; ModuleID = 'f3.c'
source_filename = "f3.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@x = dso_local global i32 0, align 4
@y = dso_local global i32 0, align 4
@c = dso_local global i32 0, align 4
@.str = private unnamed_addr constant [9 x i8] c"tmp != 1\00", align 1
@.str.1 = private unnamed_addr constant [5 x i8] c"f3.c\00", align 1
@__PRETTY_FUNCTION__.t = private unnamed_addr constant [16 x i8] c"void *t(void *)\00", align 1
@0 = private unnamed_addr constant [13 x i8] c"t: spin loop\00", align 1
@1 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@2 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@3 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@4 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@5 = private unnamed_addr constant [2 x i8] c"t\00", align 1
@6 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@7 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@8 = private unnamed_addr constant [2 x i8] c"w\00", align 1

; Function Attrs: noinline nounwind optnone sanitize_thread uwtable
define dso_local i32 @main() #0 {
  %1 = alloca i32, align 4
  %2 = alloca i64, align 8
  %3 = alloca i64, align 8
  store i32 0, ptr %1, align 4
  %4 = call i32 @pthread_create(ptr noundef %2, ptr noundef null, ptr noundef @t, ptr noundef null) #4
  %5 = call i32 @pthread_create(ptr noundef %3, ptr noundef null, ptr noundef @w, ptr noundef null) #4
  call void @cds_load64(ptr %2)
  %6 = load i64, ptr %2, align 8
  %7 = call i32 @pthread_join(i64 noundef %6, ptr noundef null)
  call void @cds_load64(ptr %3)
  %8 = load i64, ptr %3, align 8
  %9 = call i32 @pthread_join(i64 noundef %8, ptr noundef null)
  ret i32 0
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) #1

; Function Attrs: noinline nounwind optnone sanitize_thread uwtable
define internal ptr @t(ptr noundef %0) #0 {
  call void @cds_func_entry(ptr @5)
  %2 = alloca [2 x i64], align 8
  %3 = alloca ptr, align 8
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  %7 = alloca i32, align 4
  %8 = alloca i32, align 4
  %9 = alloca i32, align 4
  %10 = alloca i32, align 4
  store ptr %0, ptr %3, align 8
  store i32 0, ptr %4, align 4
  br label %11

11:                                               ; preds = %25, %1
  call void @cds_spin_enter(i32 1, ptr %2)
  store i32 1, ptr %5, align 4
  %12 = load i32, ptr %5, align 4
  %13 = call i32 @cds_atomic_fetch_add32(ptr @c, i32 %12, i32 5, ptr @1)
  store i32 %13, ptr %6, align 4
  %14 = load i32, ptr %6, align 4
  %15 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @2)
  store i32 %15, ptr %7, align 4
  %16 = load i32, ptr %7, align 4
  %17 = icmp ne i32 %16, 0
  br i1 %17, label %18, label %19

18:                                               ; preds = %11
  br label %26

19:                                               ; preds = %11
  %20 = call i32 @cds_atomic_load32(ptr @y, i32 5, ptr @3)
  store i32 %20, ptr %8, align 4
  %21 = load i32, ptr %8, align 4
  store i32 %21, ptr %4, align 4
  store i32 1, ptr %9, align 4
  %22 = load i32, ptr %9, align 4
  %23 = call i32 @cds_atomic_fetch_sub32(ptr @c, i32 %22, i32 5, ptr @4)
  store i32 %23, ptr %10, align 4
  %24 = load i32, ptr %10, align 4
  br label %25

25:                                               ; preds = %19
  call void @cds_spin_exit(ptr @0, ptr %2)
  br label %11

26:                                               ; preds = %18
  %27 = load i32, ptr %4, align 4
  %28 = icmp ne i32 %27, 1
  br i1 %28, label %29, label %30

29:                                               ; preds = %26
  br label %31

30:                                               ; preds = %26
  call void @__assert_fail(ptr noundef @.str, ptr noundef @.str.1, i32 noundef 14, ptr noundef @__PRETTY_FUNCTION__.t) #5
  unreachable

31:                                               ; preds = %29
  call void @cds_func_exit(ptr @5)
  ret ptr null
}

; Function Attrs: noinline nounwind optnone sanitize_thread uwtable
define internal ptr @w(ptr noundef %0) #0 {
  call void @cds_func_entry(ptr @8)
  %2 = alloca ptr, align 8
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  store ptr %0, ptr %2, align 8
  store i32 1, ptr %3, align 4
  %5 = load i32, ptr %3, align 4
  call void @cds_atomic_store32(ptr @y, i32 %5, i32 5, ptr @6)
  store i32 1, ptr %4, align 4
  %6 = load i32, ptr %4, align 4
  call void @cds_atomic_store32(ptr @x, i32 %6, i32 5, ptr @7)
  call void @cds_func_exit(ptr @8)
  ret ptr null
}

declare i32 @pthread_join(i64 noundef, ptr noundef) #2

; Function Attrs: cold noreturn nounwind
declare void @__assert_fail(ptr noundef, ptr noundef, i32 noundef, ptr noundef) #3

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #4

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #4

; Function Attrs: nounwind
declare void @cds_load8(ptr) #4

; Function Attrs: nounwind
declare void @cds_store8(ptr) #4

; Function Attrs: nounwind
declare i8 @cds_volatile_load8(ptr, ptr) #4

; Function Attrs: nounwind
declare void @cds_volatile_store8(ptr, i8, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_init8(ptr, i8, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_load8(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_store8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_exchange8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_add8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_sub8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_and8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_nand8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_or8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_xor8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_max8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_min8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_umax8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_umin8(ptr, i8, i32, ptr) #4

; Function Attrs: nounwind
declare i8 @cds_atomic_compare_exchange8_v1(ptr, i8, i8, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange8_v2(ptr, ptr, i8, i32, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_load16(ptr) #4

; Function Attrs: nounwind
declare void @cds_store16(ptr) #4

; Function Attrs: nounwind
declare i16 @cds_volatile_load16(ptr, ptr) #4

; Function Attrs: nounwind
declare void @cds_volatile_store16(ptr, i16, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_init16(ptr, i16, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_load16(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_store16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_exchange16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_add16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_sub16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_and16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_nand16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_or16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_xor16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_max16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_min16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_umax16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_umin16(ptr, i16, i32, ptr) #4

; Function Attrs: nounwind
declare i16 @cds_atomic_compare_exchange16_v1(ptr, i16, i16, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange16_v2(ptr, ptr, i16, i32, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_load32(ptr) #4

; Function Attrs: nounwind
declare void @cds_store32(ptr) #4

; Function Attrs: nounwind
declare i32 @cds_volatile_load32(ptr, ptr) #4

; Function Attrs: nounwind
declare void @cds_volatile_store32(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_init32(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_exchange32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_sub32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_and32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_nand32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_or32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_xor32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_max32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_min32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_umax32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_umin32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_compare_exchange32_v1(ptr, i32, i32, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange32_v2(ptr, ptr, i32, i32, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_load64(ptr) #4

; Function Attrs: nounwind
declare void @cds_store64(ptr) #4

; Function Attrs: nounwind
declare i64 @cds_volatile_load64(ptr, ptr) #4

; Function Attrs: nounwind
declare void @cds_volatile_store64(ptr, i64, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_init64(ptr, i64, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_load64(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_store64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_exchange64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_add64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_sub64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_and64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_nand64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_or64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_xor64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_max64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_min64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_umax64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_umin64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_compare_exchange64_v1(ptr, i64, i64, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange64_v2(ptr, ptr, i64, i32, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_thread_fence(i32, ptr) #4

; Function Attrs: nounwind
declare ptr @memmove(ptr, ptr, i64) #4

; Function Attrs: nounwind
declare ptr @memcpy(ptr, ptr, i64) #4

; Function Attrs: nounwind
declare ptr @memset(ptr, i32, i64) #4

; Function Attrs: nounwind
declare void @cds_spin_enter(i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_spin_exit(ptr, ptr) #4

; Function Attrs: nounwind
declare void @cds_spin_annot(i32, i64, i32) #4

; Function Attrs: nounwind
declare void @cds_zne_fai_rec(ptr, ptr, ptr) #4

; Function Attrs: nounwind
declare void @cds_zne_lock(ptr) #4

attributes #0 = { noinline nounwind optnone sanitize_thread uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { cold noreturn nounwind "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind }
attributes #5 = { cold noreturn nounwind }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 7, !"frame-pointer", i32 2}
!5 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
