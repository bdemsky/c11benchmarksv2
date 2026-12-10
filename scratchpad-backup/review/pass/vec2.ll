; ModuleID = 'vec2.c'
source_filename = "vec2.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@plain = dso_local global [64 x i32] zeroinitializer, align 16
@arr = dso_local global [64 x i32] zeroinitializer, align 16
@.str = private unnamed_addr constant [6 x i8] c"v=%d\0A\00", align 1
@.str.1 = private unnamed_addr constant [7 x i8] c"vec2.c\00", align 1
@0 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@1 = private unnamed_addr constant [5 x i8] c"main\00", align 1

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @thr(ptr readnone captures(none) %0) #0 {
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @plain, i64 12))
  store i32 9, ptr getelementptr inbounds nuw (i8, ptr @plain, i64 12), align 4, !tbaa !5
  ret ptr null
}

; Function Attrs: nofree noinline norecurse nosync nounwind sanitize_thread memory(argmem: write) uwtable
define dso_local void @reinit(ptr noundef writeonly captures(none) %0, i32 noundef %1) local_unnamed_addr #1 {
  %3 = tail call i32 @llvm.smax.i32(i32 %1, i32 0)
  %4 = zext nneg i32 %3 to i64
  %5 = icmp slt i32 %1, 8
  br i1 %5, label %22, label %6

6:                                                ; preds = %2
  %7 = add nuw nsw i64 %4, 1
  %8 = and i64 %7, 7
  %9 = icmp eq i64 %8, 0
  %10 = select i1 %9, i64 8, i64 %8
  %11 = sub nsw i64 %7, %10
  br label %12

12:                                               ; preds = %12, %6
  %13 = phi i64 [ 0, %6 ], [ %19, %12 ]
  %14 = phi <4 x i32> [ <i32 0, i32 1, i32 2, i32 3>, %6 ], [ %20, %12 ]
  %15 = getelementptr inbounds nuw i32, ptr %0, i64 %13
  %16 = add <4 x i32> %14, splat (i32 100)
  %17 = add <4 x i32> %14, splat (i32 104)
  %18 = getelementptr inbounds nuw i8, ptr %15, i64 16
  store <4 x i32> %16, ptr %15, align 4, !tbaa !9
  store <4 x i32> %17, ptr %18, align 4, !tbaa !9
  %19 = add nuw i64 %13, 8
  %20 = add <4 x i32> %14, splat (i32 8)
  %21 = icmp eq i64 %19, %11
  br i1 %21, label %22, label %12, !llvm.loop !10

22:                                               ; preds = %12, %2
  %23 = phi i64 [ 0, %2 ], [ %11, %12 ]
  br label %24

24:                                               ; preds = %22, %28
  %25 = phi i64 [ %32, %28 ], [ %23, %22 ]
  %26 = icmp eq i64 %25, %4
  br i1 %26, label %27, label %28

27:                                               ; preds = %24
  ret void

28:                                               ; preds = %24
  %29 = getelementptr inbounds nuw i32, ptr %0, i64 %25
  %30 = trunc i64 %25 to i32
  %31 = add i32 %30, 100
  call void @cds_store32(ptr %29)
  store i32 %31, ptr %29, align 4, !tbaa !9
  %32 = add nuw nsw i64 %25, 1
  br label %24, !llvm.loop !14
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #2

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #2

; Function Attrs: nofree noinline norecurse nosync nounwind sanitize_thread memory(argmem: write) uwtable
define dso_local void @fill(ptr noundef writeonly captures(none) %0, i32 noundef %1) local_unnamed_addr #1 {
  %3 = tail call i32 @llvm.smax.i32(i32 %1, i32 0)
  %4 = zext nneg i32 %3 to i64
  %5 = icmp slt i32 %1, 8
  br i1 %5, label %21, label %6

6:                                                ; preds = %2
  %7 = add nuw nsw i64 %4, 1
  %8 = and i64 %7, 7
  %9 = icmp eq i64 %8, 0
  %10 = select i1 %9, i64 8, i64 %8
  %11 = sub nsw i64 %7, %10
  br label %12

12:                                               ; preds = %12, %6
  %13 = phi i64 [ 0, %6 ], [ %18, %12 ]
  %14 = phi <4 x i32> [ <i32 0, i32 1, i32 2, i32 3>, %6 ], [ %19, %12 ]
  %15 = add <4 x i32> %14, splat (i32 4)
  %16 = getelementptr inbounds nuw i32, ptr %0, i64 %13
  %17 = getelementptr inbounds nuw i8, ptr %16, i64 16
  store <4 x i32> %14, ptr %16, align 4, !tbaa !5
  store <4 x i32> %15, ptr %17, align 4, !tbaa !5
  %18 = add nuw i64 %13, 8
  %19 = add <4 x i32> %14, splat (i32 8)
  %20 = icmp eq i64 %18, %11
  br i1 %20, label %21, label %12, !llvm.loop !15

21:                                               ; preds = %12, %2
  %22 = phi i64 [ 0, %2 ], [ %11, %12 ]
  br label %23

23:                                               ; preds = %21, %27
  %24 = phi i64 [ %30, %27 ], [ %22, %21 ]
  %25 = icmp eq i64 %24, %4
  br i1 %25, label %26, label %27

26:                                               ; preds = %23
  ret void

27:                                               ; preds = %23
  %28 = getelementptr inbounds nuw i32, ptr %0, i64 %24
  %29 = trunc nuw nsw i64 %24 to i32
  call void @cds_store32(ptr %28)
  store i32 %29, ptr %28, align 4, !tbaa !5
  %30 = add nuw nsw i64 %24, 1
  br label %23, !llvm.loop !16
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #3 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #8
  call void @cds_atomic_store32(ptr getelementptr inbounds nuw (i8, ptr @arr, i64 20), i32 1, i32 5, ptr @0)
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @thr, ptr noundef null) #8
  call void @reinit(ptr noundef nonnull @arr, i32 noundef 64)
  call void @fill(ptr noundef nonnull @plain, i32 noundef 64)
  %3 = call i32 @cds_atomic_load32(ptr getelementptr inbounds nuw (i8, ptr @arr, i64 20), i32 5, ptr @0)
  %4 = call i32 (ptr, ...) @printf(ptr noundef nonnull dereferenceable(1) @.str, i32 noundef %3)
  %5 = icmp eq i32 %3, 105
  call void @model_assert(i1 noundef zeroext %5, ptr noundef nonnull @.str.1, i32 noundef 19) #8
  call void @cds_load64(ptr %1)
  %6 = load i64, ptr %1, align 8, !tbaa !17
  %7 = call i32 @pthread_join(i64 noundef %6, ptr noundef null) #8
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #8
  call void @cds_func_exit(ptr @1)
  ret i32 0
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #4

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr noundef readonly captures(none), ...) local_unnamed_addr #5

declare void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #6

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #6

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.smax.i32(i32, i32) #7

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #8

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #8

; Function Attrs: nounwind
declare void @cds_store32(ptr) #8

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #8

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #8

; Function Attrs: nounwind
declare void @cds_load64(ptr) #8

attributes #0 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nofree noinline norecurse nosync nounwind sanitize_thread memory(argmem: write) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #3 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nofree nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #6 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #7 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #8 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = !{!6, !6, i64 0}
!6 = !{!"int", !7, i64 0}
!7 = !{!"omnipotent char", !8, i64 0}
!8 = !{!"Simple C/C++ TBAA"}
!9 = !{!7, !7, i64 0}
!10 = distinct !{!10, !11, !12, !13}
!11 = !{!"llvm.loop.mustprogress"}
!12 = !{!"llvm.loop.isvectorized", i32 1}
!13 = !{!"llvm.loop.unroll.runtime.disable"}
!14 = distinct !{!14, !11, !13, !12}
!15 = distinct !{!15, !11, !12, !13}
!16 = distinct !{!16, !11, !13, !12}
!17 = !{!18, !18, i64 0}
!18 = !{!"long", !7, i64 0}
