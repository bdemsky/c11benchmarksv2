; ModuleID = 't_faiphi.c'
source_filename = "t_faiphi.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@out = dso_local local_unnamed_addr global i32 0, align 4
@.str = private unnamed_addr constant [11 x i8] c"t_faiphi.c\00", align 1
@x = dso_local global i32 0, align 4
@b = dso_local local_unnamed_addr global i32 0, align 4
@go = dso_local local_unnamed_addr global i32 0, align 4
@0 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@1 = private unnamed_addr constant [16 x i8] c"t: fai zne loop\00", align 1
@2 = private unnamed_addr constant [13 x i8] c"t: spin loop\00", align 1
@3 = private unnamed_addr constant [2 x i8] c"t\00", align 1
@4 = private unnamed_addr constant [13 x i8] c"w: spin loop\00", align 1
@5 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@6 = private unnamed_addr constant [2 x i8] c"w\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @0)
  %1 = alloca i64, align 8
  %2 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #5
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #5
  %4 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @w, ptr noundef null) #5
  call void @cds_load64(ptr %1)
  %5 = load i64, ptr %1, align 8, !tbaa !5
  %6 = call i32 @pthread_join(i64 noundef %5, ptr noundef null) #5
  call void @cds_load64(ptr %2)
  %7 = load i64, ptr %2, align 8, !tbaa !5
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #5
  %9 = call i32 @cds_atomic_load32(ptr @out, i32 5, ptr @5)
  %10 = icmp eq i32 %9, 0
  call void @model_assert(i1 noundef zeroext %10, ptr noundef nonnull @.str, i32 noundef 23) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5
  call void @cds_func_exit(ptr @0)
  ret i32 0
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 {
  call void @cds_func_entry(ptr @3)
  %2 = alloca [2 x i64], align 8
  %3 = call i32 @cds_atomic_load32(ptr @b, i32 5, ptr @5)
  call void @cds_atomic_store32(ptr @go, i32 1, i32 5, ptr @5)
  br label %4

4:                                                ; preds = %14, %1
  %5 = phi i32 [ %3, %1 ], [ %10, %14 ]
  call void @cds_spin_enter(i32 1, ptr %2)
  %6 = call i32 @cds_atomic_fetch_add32(ptr @x, i32 1, i32 5, ptr @5)
  %7 = icmp eq i32 %5, 0
  br i1 %7, label %8, label %15

8:                                                ; preds = %4
  call void @cds_zne_fai_rec(ptr @x, ptr @1, ptr %2)
  %9 = call i32 @cds_atomic_fetch_sub32(ptr @x, i32 1, i32 5, ptr @5)
  %10 = call i32 @cds_atomic_load32(ptr @b, i32 5, ptr @5)
  br label %11

11:                                               ; preds = %8
  %12 = icmp eq i32 %10, 0
  br i1 %12, label %13, label %14

13:                                               ; preds = %11
  call void @cds_spin_exit(ptr @2, ptr %2)
  br label %14

14:                                               ; preds = %11, %13
  br label %4, !llvm.loop !9

15:                                               ; preds = %4
  call void @cds_atomic_store32(ptr @out, i32 1, i32 5, ptr @5)
  call void @cds_func_exit(ptr @3)
  ret ptr null
}

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @w(ptr readnone captures(none) %0) #3 {
  call void @cds_func_entry(ptr @6)
  %2 = alloca [2 x i64], align 8
  br label %3

3:                                                ; preds = %6, %1
  call void @cds_spin_enter(i32 1, ptr %2)
  call void @cds_spin_annot(i32 33, i64 0, i32 32)
  %4 = call i32 @cds_atomic_load32(ptr @go, i32 5, ptr @5)
  %5 = icmp eq i32 %4, 0
  br i1 %5, label %6, label %7, !llvm.loop !11

6:                                                ; preds = %3
  call void @cds_spin_exit(ptr @4, ptr %2)
  br label %3, !llvm.loop !11

7:                                                ; preds = %3
  call void @cds_atomic_store32(ptr @b, i32 1, i32 5, ptr @5)
  call void @cds_func_exit(ptr @6)
  ret ptr null
}

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

declare void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #4

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #5

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_sub32(ptr, i32, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_load64(ptr) #5

; Function Attrs: nounwind
declare void @cds_spin_enter(i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_spin_exit(ptr, ptr) #5

; Function Attrs: nounwind
declare void @cds_spin_annot(i32, i64, i32) #5

; Function Attrs: nounwind
declare void @cds_zne_fai_rec(ptr, ptr, ptr) #5

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = !{!6, !6, i64 0}
!6 = !{!"long", !7, i64 0}
!7 = !{!"omnipotent char", !8, i64 0}
!8 = !{!"Simple C/C++ TBAA"}
!9 = distinct !{!9, !10}
!10 = !{!"llvm.loop.unroll.disable"}
!11 = distinct !{!11, !12, !10}
!12 = !{!"llvm.loop.mustprogress"}
