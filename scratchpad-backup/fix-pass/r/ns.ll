; ModuleID = 'ns.c'
source_filename = "ns.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@x = dso_local global i32 0, align 4
@y = dso_local local_unnamed_addr global i32 0, align 4
@z = dso_local local_unnamed_addr global i32 0, align 4
@.str = private unnamed_addr constant [5 x i8] c"ns.c\00", align 1
@0 = private unnamed_addr constant [13 x i8] c"A: spin loop\00", align 1
@1 = private unnamed_addr constant [2 x i8] c"A\00", align 1
@2 = private unnamed_addr constant [2 x i8] c"B\00", align 1
@3 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@4 = private unnamed_addr constant [2 x i8] c"C\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noalias noundef ptr @A(ptr readnone captures(none) %0) #0 {
  call void @cds_func_entry(ptr @1)
  br label %2

2:                                                ; preds = %18, %1
  %3 = call i32 @cds_atomic_compare_exchange32_v1(ptr @x, i32 0, i32 1, i32 5, i32 5, ptr @3)
  %4 = icmp eq i32 %3, 0
  %5 = insertvalue { i32, i1 } undef, i32 %3, 0
  %6 = insertvalue { i32, i1 } %5, i1 %4, 1
  %7 = extractvalue { i32, i1 } %6, 1
  br i1 %7, label %13, label %8

8:                                                ; preds = %2
  %9 = call i32 @cds_atomic_compare_exchange32_v1(ptr @x, i32 1, i32 2, i32 5, i32 5, ptr @3)
  %10 = icmp eq i32 %9, 1
  %11 = insertvalue { i32, i1 } undef, i32 %9, 0
  %12 = insertvalue { i32, i1 } %11, i1 %10, 1
  br label %13

13:                                               ; preds = %8, %2
  br label %14

14:                                               ; preds = %17, %13
  call void @cds_spin_start()
  call void @cds_spin_annot(i32 33, i64 0, i32 32)
  %15 = call i32 @cds_atomic_load32(ptr @y, i32 5, ptr @3)
  %16 = icmp eq i32 %15, 0
  br i1 %16, label %17, label %18, !llvm.loop !5

17:                                               ; preds = %14
  call void @cds_spin_block(ptr @0)
  br label %14, !llvm.loop !5

18:                                               ; preds = %14
  %19 = call i32 @cds_atomic_load32(ptr @z, i32 5, ptr @3)
  %20 = icmp eq i32 %19, 0
  br i1 %20, label %2, label %21

21:                                               ; preds = %18
  %22 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @3)
  %23 = icmp ne i32 %22, 2
  tail call void @model_assert(i1 noundef zeroext %23, ptr noundef nonnull @.str, i32 noundef 21) #5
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
  call void @cds_func_entry(ptr @2)
  call void @cds_atomic_store32(ptr @y, i32 1, i32 5, ptr @3)
  call void @cds_func_exit(ptr @2)
  ret ptr null
}

; Function Attrs: mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @C(ptr readnone captures(none) %0) #3 {
  call void @cds_func_entry(ptr @4)
  call void @cds_atomic_store32(ptr @z, i32 1, i32 5, ptr @3)
  call void @cds_func_exit(ptr @4)
  ret ptr null
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 {
  %1 = alloca i64, align 8
  %2 = alloca i64, align 8
  %3 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #5
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %3) #5
  %4 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @A, ptr noundef null) #5
  %5 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @B, ptr noundef null) #5
  %6 = call i32 @pthread_create(ptr noundef nonnull %3, ptr noundef null, ptr noundef nonnull @C, ptr noundef null) #5
  call void @cds_load64(ptr %1)
  %7 = load i64, ptr %1, align 8, !tbaa !8
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #5
  call void @cds_load64(ptr %2)
  %9 = load i64, ptr %2, align 8, !tbaa !8
  %10 = call i32 @pthread_join(i64 noundef %9, ptr noundef null) #5
  call void @cds_load64(ptr %3)
  %11 = load i64, ptr %3, align 8, !tbaa !8
  %12 = call i32 @pthread_join(i64 noundef %11, ptr noundef null) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %3) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5
  ret i32 0
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #4

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #2

declare void @cds_spin_block(ptr)

declare void @cds_spin_start()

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
