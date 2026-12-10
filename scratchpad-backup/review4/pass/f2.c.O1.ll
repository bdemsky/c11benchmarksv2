; ModuleID = 'f2.c'
source_filename = "f2.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@x = dso_local local_unnamed_addr global i32 0, align 4
@z = dso_local local_unnamed_addr global i32 0, align 4
@w = dso_local local_unnamed_addr global i32 0, align 4
@.str = private unnamed_addr constant [7 x i8] c"r != 4\00", align 1
@.str.1 = private unnamed_addr constant [5 x i8] c"f2.c\00", align 1
@__PRETTY_FUNCTION__.t = private unnamed_addr constant [16 x i8] c"void *t(void *)\00", align 1
@0 = private unnamed_addr constant [13 x i8] c"t: spin loop\00", align 1
@1 = private unnamed_addr constant [2 x i8] c"t\00", align 1
@2 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@3 = private unnamed_addr constant [2 x i8] c"u\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 {
  %1 = alloca i64, align 8
  %2 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #6
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #6
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #6
  %4 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @u, ptr noundef null) #6
  call void @cds_load64(ptr %1)
  %5 = load i64, ptr %1, align 8, !tbaa !5
  %6 = call i32 @pthread_join(i64 noundef %5, ptr noundef null) #6
  call void @cds_load64(ptr %2)
  %7 = load i64, ptr %2, align 8, !tbaa !5
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #6
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #6
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #6
  ret i32 0
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nounwind sanitize_thread uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #0 {
  call void @cds_func_entry(ptr @1)
  %2 = alloca [2 x i64], align 8
  %3 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @2)
  call void @cds_atomic_store32(ptr @w, i32 1, i32 5, ptr @2)
  br label %4

4:                                                ; preds = %16, %1
  %5 = phi i32 [ %3, %1 ], [ %11, %16 ]
  call void @cds_spin_enter(i32 1, ptr %2)
  %6 = icmp eq i32 %5, 5
  br i1 %6, label %20, label %7

7:                                                ; preds = %4
  %8 = call i32 @cds_atomic_load32(ptr @z, i32 5, ptr @2)
  %9 = icmp eq i32 %8, 0
  br i1 %9, label %10, label %17

10:                                               ; preds = %7
  %11 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @2)
  br label %12

12:                                               ; preds = %10
  %13 = icmp eq i32 %11, 5
  %14 = xor i1 %13, true
  br i1 %14, label %15, label %16

15:                                               ; preds = %12
  call void @cds_spin_exit(ptr @0, ptr %2)
  br label %16

16:                                               ; preds = %12, %15
  br label %4, !llvm.loop !9

17:                                               ; preds = %7
  %18 = icmp eq i32 %5, 4
  br i1 %18, label %19, label %20

19:                                               ; preds = %17
  tail call void @__assert_fail(ptr noundef nonnull @.str, ptr noundef nonnull @.str.1, i32 noundef 13, ptr noundef nonnull @__PRETTY_FUNCTION__.t) #7
  unreachable

20:                                               ; preds = %4, %17
  call void @cds_func_exit(ptr @1)
  ret ptr null
}

; Function Attrs: mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @u(ptr readnone captures(none) %0) #3 {
  call void @cds_func_entry(ptr @3)
  %2 = call i32 @cds_atomic_load32(ptr @w, i32 5, ptr @2)
  %3 = icmp eq i32 %2, 1
  br i1 %3, label %4, label %5

4:                                                ; preds = %1
  call void @cds_atomic_store32(ptr @x, i32 4, i32 5, ptr @2)
  br label %5

5:                                                ; preds = %4, %1
  call void @cds_atomic_store32(ptr @z, i32 1, i32 5, ptr @2)
  call void @cds_func_exit(ptr @3)
  ret ptr null
}

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: cold noreturn nounwind
declare void @__assert_fail(ptr noundef, ptr noundef, i32 noundef, ptr noundef) local_unnamed_addr #5

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #6

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #6

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #6

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #6

; Function Attrs: nounwind
declare void @cds_load64(ptr) #6

; Function Attrs: nounwind
declare void @cds_spin_enter(i32, ptr) #6

; Function Attrs: nounwind
declare void @cds_spin_exit(ptr, ptr) #6

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { cold noreturn nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #6 = { nounwind }
attributes #7 = { cold noreturn nounwind }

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
!9 = distinct !{!9, !10, !11}
!10 = !{!"llvm.loop.mustprogress"}
!11 = !{!"llvm.loop.unroll.disable"}
