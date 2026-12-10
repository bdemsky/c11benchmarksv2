; ModuleID = 'alloca.c'
source_filename = "alloca.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@.str = private unnamed_addr constant [14 x i8] c"iter %d v=%d\0A\00", align 1
@.str.1 = private unnamed_addr constant [9 x i8] c"alloca.c\00", align 1
@0 = private unnamed_addr constant [5 x i8] c"bump\00", align 1
@1 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@2 = private unnamed_addr constant [5 x i8] c"main\00", align 1

; Function Attrs: mustprogress nofree noinline norecurse nounwind sanitize_thread willreturn memory(argmem: readwrite) uwtable
define dso_local i32 @bump(ptr noundef captures(none) %0) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @0)
  %2 = call i32 @cds_atomic_fetch_add32(ptr %0, i32 1, i32 5, ptr @1)
  call void @cds_func_exit(ptr @0)
  ret i32 %2
}

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(none) uwtable
define dso_local noalias noundef ptr @thr(ptr readnone captures(none) %0) #1 {
  ret ptr null
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #2 {
  call void @cds_func_entry(ptr @2)
  %1 = alloca i64, align 8
  %2 = alloca i32, align 4
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #7
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @thr, ptr noundef null) #7
  br label %4

4:                                                ; preds = %10, %0
  %5 = phi i32 [ 0, %0 ], [ %15, %10 ]
  %6 = icmp eq i32 %5, 2
  br i1 %6, label %7, label %10

7:                                                ; preds = %4
  call void @cds_load64(ptr %1)
  %8 = load i64, ptr %1, align 8, !tbaa !5
  %9 = call i32 @pthread_join(i64 noundef %8, ptr noundef null) #7
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #7
  call void @cds_func_exit(ptr @2)
  ret i32 0

10:                                               ; preds = %4
  call void @llvm.lifetime.start.p0(i64 4, ptr nonnull %2) #7
  call void @cds_store32(ptr %2)
  store i32 0, ptr %2, align 4, !tbaa !9
  %11 = call i32 @bump(ptr noundef nonnull %2)
  %12 = call i32 @cds_atomic_load32(ptr %2, i32 5, ptr @1)
  %13 = call i32 (ptr, ...) @printf(ptr noundef nonnull dereferenceable(1) @.str, i32 noundef %5, i32 noundef %12)
  %14 = icmp eq i32 %12, 1
  call void @model_assert(i1 noundef zeroext %14, ptr noundef nonnull @.str.1, i32 noundef 15) #7
  call void @llvm.lifetime.end.p0(i64 4, ptr nonnull %2) #7
  %15 = add nuw nsw i32 %5, 1
  br label %4, !llvm.loop !10
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #3

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #4

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr noundef readonly captures(none), ...) local_unnamed_addr #5

declare void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #6

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #3

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #6

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #7

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #7

; Function Attrs: nounwind
declare void @cds_store32(ptr) #7

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #7

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #7

; Function Attrs: nounwind
declare void @cds_load64(ptr) #7

attributes #0 = { mustprogress nofree noinline norecurse nounwind sanitize_thread willreturn memory(argmem: readwrite) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nofree nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #6 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #7 = { nounwind }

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
!9 = !{!7, !7, i64 0}
!10 = distinct !{!10, !11, !12}
!11 = !{!"llvm.loop.mustprogress"}
!12 = !{!"llvm.loop.unroll.disable"}
