; ModuleID = 'sp.c'
source_filename = "sp.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

%union.pthread_mutex_t = type { %struct.__pthread_mutex_s }
%struct.__pthread_mutex_s = type { i32, i32, i32, i32, i32, i16, i16, %struct.__pthread_internal_list }
%struct.__pthread_internal_list = type { ptr, ptr }

@m1 = dso_local global %union.pthread_mutex_t zeroinitializer, align 8
@m2 = dso_local global %union.pthread_mutex_t zeroinitializer, align 8
@gm = dso_local local_unnamed_addr global ptr @m1, align 8
@stop = dso_local local_unnamed_addr global i32 0, align 4
@wrong = dso_local local_unnamed_addr global i32 0, align 4
@0 = private unnamed_addr constant [2 x i8] c"A\00", align 1
@1 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@2 = private unnamed_addr constant [2 x i8] c"B\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noalias noundef ptr @A(ptr readnone captures(none) %0) #0 {
  call void @cds_func_entry(ptr @0)
  br label %2

2:                                                ; preds = %5, %1
  %3 = call i32 @cds_atomic_load32(ptr @stop, i32 5, ptr @1)
  %4 = icmp eq i32 %3, 0
  br i1 %4, label %5, label %12

5:                                                ; preds = %2
  %6 = call i64 @cds_atomic_load64(ptr @gm, i32 5, ptr @1)
  %7 = inttoptr i64 %6 to ptr
  %8 = tail call i32 @pthread_mutex_lock(ptr noundef %7) #5
  %9 = call i64 @cds_atomic_load64(ptr @gm, i32 5, ptr @1)
  %10 = inttoptr i64 %9 to ptr
  %11 = tail call i32 @pthread_mutex_unlock(ptr noundef %10) #5
  br label %2, !llvm.loop !5

12:                                               ; preds = %2
  call void @cds_func_exit(ptr @0)
  ret ptr null
}

; Function Attrs: nounwind
declare i32 @pthread_mutex_lock(ptr noundef) local_unnamed_addr #1

; Function Attrs: nounwind
declare i32 @pthread_mutex_unlock(ptr noundef) local_unnamed_addr #1

; Function Attrs: mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @B(ptr readnone captures(none) %0) #2 {
  call void @cds_func_entry(ptr @2)
  call void @cds_atomic_store64(ptr @gm, i64 ptrtoint (ptr @m2 to i64), i32 5, ptr @1)
  call void @cds_atomic_store32(ptr @stop, i32 1, i32 5, ptr @1)
  call void @cds_func_exit(ptr @2)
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
  %5 = load i64, ptr %1, align 8, !tbaa !7
  %6 = call i32 @pthread_join(i64 noundef %5, ptr noundef null) #5
  call void @cds_load64(ptr %2)
  %7 = load i64, ptr %2, align 8, !tbaa !7
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #5
  %9 = call i32 @pthread_mutex_lock(ptr noundef nonnull @m1) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5
  ret i32 0
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #3

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #1

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #3

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #5

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_load64(ptr) #5

; Function Attrs: nounwind
declare i64 @cds_atomic_load64(ptr, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_atomic_store64(ptr, i64, i32, ptr) #5

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = distinct !{!5, !6}
!6 = !{!"llvm.loop.unroll.disable"}
!7 = !{!8, !8, i64 0}
!8 = !{!"long", !9, i64 0}
!9 = !{!"omnipotent char", !10, i64 0}
!10 = !{!"Simple C/C++ TBAA"}
