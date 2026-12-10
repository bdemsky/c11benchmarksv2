; ModuleID = 'np.c'
source_filename = "np.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

%struct.S = type { i32 }

@.str = private unnamed_addr constant [6 x i8] c"v=%d\0A\00", align 1
@.str.1 = private unnamed_addr constant [5 x i8] c"np.c\00", align 1
@g = dso_local global %struct.S zeroinitializer, align 4
@0 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@1 = private unnamed_addr constant [4 x i8] c"use\00", align 1

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(none) uwtable
define dso_local noalias noundef ptr @thr(ptr readnone captures(none) %0) #0 {
  ret ptr null
}

; Function Attrs: mustprogress nofree noinline norecurse nosync nounwind sanitize_thread willreturn memory(argmem: write) uwtable
define dso_local void @init(ptr noundef writeonly captures(none) initializes((0, 4)) %0) local_unnamed_addr #1 {
  call void @cds_store32(ptr %0)
  store i32 0, ptr %0, align 4, !tbaa !5
  ret void
}

; Function Attrs: noinline nounwind sanitize_thread uwtable
define dso_local void @use(ptr noundef captures(none) %0) local_unnamed_addr #2 {
  call void @cds_func_entry(ptr @1)
  %2 = call i32 @cds_atomic_fetch_add32(ptr %0, i32 1, i32 5, ptr @0)
  %3 = call i32 @cds_atomic_load32(ptr %0, i32 5, ptr @0)
  %4 = tail call i32 (ptr, ...) @printf(ptr noundef nonnull dereferenceable(1) @.str, i32 noundef %3)
  %5 = icmp eq i32 %3, 1
  tail call void @model_assert(i1 noundef zeroext %5, ptr noundef nonnull @.str.1, i32 noundef 8) #8
  call void @cds_func_exit(ptr @1)
  ret void
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #3

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr noundef readonly captures(none), ...) local_unnamed_addr #4

declare void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #5

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #3

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #6 {
  %1 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #8
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @thr, ptr noundef null) #8
  br label %3

3:                                                ; preds = %9, %0
  %4 = phi i32 [ 0, %0 ], [ %10, %9 ]
  %5 = icmp eq i32 %4, 2
  br i1 %5, label %6, label %9

6:                                                ; preds = %3
  %7 = load i64, ptr %1, align 8, !tbaa !8
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #8
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #8
  ret i32 0

9:                                                ; preds = %3
  call void @init(ptr noundef nonnull @g)
  call void @use(ptr noundef nonnull @g)
  %10 = add nuw nsw i32 %4, 1
  br label %3, !llvm.loop !10
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #7

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #5

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #8

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #8

; Function Attrs: nounwind
declare void @cds_store32(ptr) #8

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #8

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #8

attributes #0 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nofree noinline norecurse nosync nounwind sanitize_thread willreturn memory(argmem: write) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { noinline nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #4 = { nofree nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #6 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #7 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #8 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = !{!6, !6, i64 0}
!6 = !{!"omnipotent char", !7, i64 0}
!7 = !{!"Simple C/C++ TBAA"}
!8 = !{!9, !9, i64 0}
!9 = !{!"long", !6, i64 0}
!10 = distinct !{!10, !11, !12}
!11 = !{!"llvm.loop.mustprogress"}
!12 = !{!"llvm.loop.unroll.disable"}
