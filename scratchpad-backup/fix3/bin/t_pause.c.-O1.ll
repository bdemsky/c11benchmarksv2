; ModuleID = 't_pause.c'
source_filename = "t_pause.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@lo = dso_local local_unnamed_addr global i32 0, align 4
@hi = dso_local local_unnamed_addr global i32 0, align 4
@flag = dso_local local_unnamed_addr global i32 0, align 4
@0 = private unnamed_addr constant [22 x i8] c"wait_range: spin loop\00", align 1
@1 = private unnamed_addr constant [11 x i8] c"wait_range\00", align 1
@2 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@3 = private unnamed_addr constant [13 x i8] c"t: spin loop\00", align 1
@4 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@5 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local range(i32 1, 0) i32 @wait_range() local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca [2 x i64], align 8
  br label %2

2:                                                ; preds = %7, %0
  call void @cds_spin_enter(i32 1, ptr %1)
  %3 = call i32 @cds_atomic_load32(ptr @lo, i32 5, ptr @4)
  %4 = call i32 @cds_atomic_load32(ptr @hi, i32 5, ptr @4)
  %5 = tail call i32 @llvm.umin.i32(i32 %3, i32 %4)
  %6 = icmp eq i32 %5, 0
  br i1 %6, label %7, label %8, !llvm.loop !5

7:                                                ; preds = %2
  call void @cds_spin_exit(ptr @0, ptr %1)
  br label %2, !llvm.loop !5

8:                                                ; preds = %2
  call void @cds_func_exit(ptr @1)
  ret i32 %5
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #2 {
  call void @cds_func_entry(ptr @2)
  %1 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #5
  call void @cds_atomic_store32(ptr @flag, i32 1, i32 5, ptr @4)
  call void @cds_load64(ptr %1)
  %3 = load i64, ptr %1, align 8, !tbaa !8
  %4 = call i32 @pthread_join(i64 noundef %3, ptr noundef null) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5
  call void @cds_func_exit(ptr @2)
  ret i32 0
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #3

; Function Attrs: nounwind sanitize_thread uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #2 {
  call void @cds_func_entry(ptr @5)
  %2 = alloca [2 x i64], align 8
  br label %3

3:                                                ; preds = %7, %1
  call void @cds_spin_enter(i32 1, ptr %2)
  %4 = call i32 @cds_atomic_load32(ptr @flag, i32 5, ptr @4)
  %5 = icmp eq i32 %4, 0
  br i1 %5, label %6, label %8

6:                                                ; preds = %3
  tail call void @llvm.x86.sse2.pause()
  br label %7

7:                                                ; preds = %6
  call void @cds_spin_exit(ptr @3, ptr %2)
  br label %3, !llvm.loop !12

8:                                                ; preds = %3
  call void @cds_func_exit(ptr @5)
  ret ptr null
}

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

; Function Attrs: nounwind
declare void @llvm.x86.sse2.pause() #5

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umin.i32(i32, i32) #6

; Function Attrs: nounwind
declare void @cds_spin_enter(i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_spin_exit(ptr, ptr) #5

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

attributes #0 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }
attributes #6 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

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
!12 = distinct !{!12, !6, !7}
