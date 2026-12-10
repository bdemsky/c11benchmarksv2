; ModuleID = 'lz.c'
source_filename = "lz.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

%union.pthread_mutex_t = type { %struct.__pthread_mutex_s }
%struct.__pthread_mutex_s = type { i32, i32, i32, i32, i32, i16, i16, %struct.__pthread_internal_list }
%struct.__pthread_internal_list = type { ptr, ptr }

@m = dso_local global %union.pthread_mutex_t zeroinitializer, align 8
@done = dso_local local_unnamed_addr global i32 0, align 4
@fin = dso_local local_unnamed_addr global i32 0, align 4
@.str = private unnamed_addr constant [5 x i8] c"lz.c\00", align 1
@0 = private unnamed_addr constant [17 x i8] c"A: lock zne loop\00", align 1
@1 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@2 = private unnamed_addr constant [2 x i8] c"A\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noalias noundef ptr @A(ptr readnone captures(none) %0) #0 {
  call void @cds_func_entry(ptr @2)
  br label %2

2:                                                ; preds = %7, %1
  %3 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull @m) #4
  call void @cds_load32(ptr @done)
  %4 = load i32, ptr @done, align 4, !tbaa !5
  %5 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull @m) #4
  %6 = icmp eq i32 %4, 0
  br i1 %6, label %7, label %8

7:                                                ; preds = %2
  call void @cds_zne_lock(ptr @0)
  br label %2

8:                                                ; preds = %2
  call void @cds_atomic_store32(ptr @fin, i32 1, i32 5, ptr @1)
  call void @cds_func_exit(ptr @2)
  ret ptr null
}

; Function Attrs: nounwind
declare i32 @pthread_mutex_lock(ptr noundef) local_unnamed_addr #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #2

; Function Attrs: nounwind
declare i32 @pthread_mutex_unlock(ptr noundef) local_unnamed_addr #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #2

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noalias noundef ptr @B(ptr readnone captures(none) %0) #0 {
  %2 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull @m) #4
  call void @cds_store32(ptr @done)
  store i32 1, ptr @done, align 4, !tbaa !5
  %3 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull @m) #4
  ret ptr null
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 {
  %1 = alloca i64, align 8
  %2 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #4
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #4
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @A, ptr noundef null) #4
  %4 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @B, ptr noundef null) #4
  call void @cds_load64(ptr %1)
  %5 = load i64, ptr %1, align 8, !tbaa !9
  %6 = call i32 @pthread_join(i64 noundef %5, ptr noundef null) #4
  call void @cds_load64(ptr %2)
  %7 = load i64, ptr %2, align 8, !tbaa !9
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #4
  call void @model_assert(i1 noundef zeroext false, ptr noundef nonnull @.str, i32 noundef 22) #4
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #4
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #4
  ret i32 0
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #1

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #3

declare void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #3

declare void @cds_zne_lock(ptr)

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #4

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #4

; Function Attrs: nounwind
declare void @cds_load32(ptr) #4

; Function Attrs: nounwind
declare void @cds_store32(ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_load64(ptr) #4

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #3 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind }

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
!9 = !{!10, !10, i64 0}
!10 = !{!"long", !7, i64 0}
