target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

%union.pthread_mutex_t = type { %struct.__pthread_mutex_s }
%struct.__pthread_mutex_s = type { i32, i32, i32, i32, i32, i16, i16, %struct.__pthread_internal_list }
%struct.__pthread_internal_list = type { ptr, ptr }

@mutex = dso_local global %union.pthread_mutex_t zeroinitializer, align 8
@x = dso_local local_unnamed_addr global i32 0, align 4
@0 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@1 = private unnamed_addr constant [9 x i8] c"thread_n\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noalias noundef ptr @thread_n(ptr readnone captures(none) %0) #0 {
  call void @cds_func_entry(ptr @1)
  %2 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull @mutex) #4
  %3 = call i32 @cds_atomic_load32(ptr @x, i32 0, ptr @0)
  %4 = add nsw i32 %3, 1
  call void @cds_atomic_store32(ptr @x, i32 %4, i32 0, ptr @0)
  %5 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull @mutex) #4
  call void @cds_func_exit(ptr @1)
  ret ptr null
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare i32 @pthread_mutex_lock(ptr noundef) local_unnamed_addr #2

; Function Attrs: nounwind
declare i32 @pthread_mutex_unlock(ptr noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 {
  %1 = alloca [6 x i64], align 16
  call void @llvm.lifetime.start.p0(i64 48, ptr nonnull %1) #4
  br label %2

2:                                                ; preds = %6, %0
  %3 = phi i64 [ %10, %6 ], [ 0, %0 ]
  %4 = icmp eq i64 %3, 6
  br i1 %4, label %5, label %6

5:                                                ; preds = %2
  call void @llvm.lifetime.end.p0(i64 48, ptr nonnull %1) #4
  ret i32 0

6:                                                ; preds = %2
  %7 = getelementptr inbounds nuw [6 x i64], ptr %1, i64 0, i64 %3
  %8 = call i32 @pthread_create(ptr noundef nonnull %7, ptr noundef null, ptr noundef nonnull @thread_n, ptr noundef null) #4
  %9 = icmp eq i32 %8, 0
  %10 = add nuw nsw i64 %3, 1
  br i1 %9, label %2, label %11, !llvm.loop !5

11:                                               ; preds = %6
  call void @abort() #5
  unreachable
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: cold nofree noreturn nounwind
declare void @abort() local_unnamed_addr #3

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #4

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #4

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { cold nofree noreturn nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind }
attributes #5 = { cold noreturn nounwind }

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
