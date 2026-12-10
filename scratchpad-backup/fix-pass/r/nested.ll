; ModuleID = 'nested.c'
source_filename = "nested.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@x = dso_local global i32 0, align 4
@y = dso_local local_unnamed_addr global i32 0, align 4
@z = dso_local local_unnamed_addr global i32 0, align 4
@.str = private unnamed_addr constant [9 x i8] c"nested.c\00", align 1
@0 = private unnamed_addr constant [13 x i8] c"A: spin loop\00", align 1
@1 = private unnamed_addr constant [2 x i8] c"A\00", align 1
@2 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@3 = private unnamed_addr constant [2 x i8] c"B\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noalias noundef ptr @A(ptr readnone captures(none) %0) #0 {
  call void @cds_func_entry(ptr @1)
  br label %2

2:                                                ; preds = %23, %1
  %3 = call i64 @cds_spin_begin(i32 1)
  %4 = call i32 @cds_atomic_compare_exchange32_v1(ptr @x, i32 0, i32 1, i32 5, i32 5, ptr @2)
  %5 = icmp eq i32 %4, 0
  %6 = insertvalue { i32, i1 } undef, i32 %4, 0
  %7 = insertvalue { i32, i1 } %6, i1 %5, 1
  %8 = extractvalue { i32, i1 } %7, 1
  br i1 %8, label %14, label %9

9:                                                ; preds = %2
  %10 = call i32 @cds_atomic_compare_exchange32_v1(ptr @x, i32 1, i32 2, i32 5, i32 5, ptr @2)
  %11 = icmp eq i32 %10, 1
  %12 = insertvalue { i32, i1 } undef, i32 %10, 0
  %13 = insertvalue { i32, i1 } %12, i1 %11, 1
  br label %14

14:                                               ; preds = %9, %2
  br label %15

15:                                               ; preds = %19, %14
  %16 = call i64 @cds_spin_begin(i32 1)
  call void @cds_spin_annot(i32 33, i64 0, i32 32)
  %17 = call i32 @cds_atomic_load32(ptr @y, i32 5, ptr @2)
  %18 = icmp eq i32 %17, 0
  br i1 %18, label %19, label %20, !llvm.loop !5

19:                                               ; preds = %15
  call void @cds_spin_end(ptr @0, i64 %16)
  br label %15, !llvm.loop !5

20:                                               ; preds = %15
  %21 = call i32 @cds_atomic_load32(ptr @z, i32 5, ptr @2)
  %22 = icmp eq i32 %21, 0
  br i1 %22, label %23, label %24

23:                                               ; preds = %20
  call void @cds_spin_end(ptr @0, i64 %3)
  br label %2

24:                                               ; preds = %20
  %25 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @2)
  %26 = icmp ne i32 %25, 2
  tail call void @model_assert(i1 noundef zeroext %26, ptr noundef nonnull @.str, i32 noundef 16) #5
  call void @cds_func_exit(ptr @1)
  ret ptr null
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

declare void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @B(ptr readnone captures(none) %0) #3 {
  call void @cds_func_entry(ptr @3)
  call void @cds_atomic_store32(ptr @y, i32 1, i32 5, ptr @2)
  call void @cds_atomic_store32(ptr @z, i32 1, i32 5, ptr @2)
  call void @cds_func_exit(ptr @3)
  ret ptr null
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 {
  %1 = alloca i64, align 8
  %2 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #5
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @A, ptr noundef null) #5
  %4 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @B, ptr noundef null) #5
  call void @cds_load64(ptr %1)
  %5 = load i64, ptr %1, align 8, !tbaa !8
  %6 = call i32 @pthread_join(i64 noundef %5, ptr noundef null) #5
  call void @cds_load64(ptr %2)
  %7 = load i64, ptr %2, align 8, !tbaa !8
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5
  ret i32 0
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #4

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #2

declare i64 @cds_spin_begin(i32)

declare void @cds_spin_end(ptr, i64)

declare void @cds_spin_annot(i32, i64, i32)

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #5

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_compare_exchange32_v1(ptr, i32, i32, i32, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_load64(ptr) #5

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = distinct !{!5, !6, !7}
!6 = !{!"llvm.loop.mustprogress"}
!7 = !{!"llvm.loop.unroll.disable"}
!8 = !{!9, !9, i64 0}
!9 = !{!"long", !10, i64 0}
!10 = !{!"omnipotent char", !11, i64 0}
!11 = !{!"Simple C/C++ TBAA"}
