; ModuleID = '/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin-load/variants/spin-load0.c'
source_filename = "/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin-load/variants/spin-load0.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@x = dso_local global i32 0, align 4
@0 = private unnamed_addr constant [20 x i8] c"thread_1: spin loop\00", align 1
@1 = private unnamed_addr constant [9 x i8] c"thread_1\00", align 1
@2 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@3 = private unnamed_addr constant [9 x i8] c"thread_2\00", align 1

; Function Attrs: nofree norecurse nounwind memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @thread_1(ptr readnone captures(none) %0) #0 {
  call void @cds_func_entry(ptr @1)
  %2 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @2)
  %3 = call i32 @cds_atomic_compare_exchange32_v1(ptr @x, i32 %2, i32 42, i32 5, i32 5, ptr @2)
  %4 = icmp eq i32 %3, %2
  %5 = insertvalue { i32, i1 } undef, i32 %3, 0
  %6 = insertvalue { i32, i1 } %5, i1 %4, 1
  %7 = icmp eq i32 %2, 17
  br i1 %7, label %12, label %8

8:                                                ; preds = %11, %1
  %9 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @2)
  %10 = icmp eq i32 %9, 17
  br i1 %10, label %12, label %11, !llvm.loop !5

11:                                               ; preds = %8
  call void @cds_spin_block(ptr @0)
  br label %8, !llvm.loop !5

12:                                               ; preds = %8, %1
  call void @cds_func_exit(ptr @1)
  ret ptr null
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nofree norecurse nounwind willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @thread_2(ptr readnone captures(none) %0) #2 {
  call void @cds_func_entry(ptr @3)
  call void @cds_atomic_store32(ptr @x, i32 17, i32 5, ptr @2)
  call void @cds_func_exit(ptr @3)
  ret ptr null
}

; Function Attrs: nounwind uwtable
define dso_local noundef i32 @main() local_unnamed_addr #3 {
  %1 = alloca i64, align 8
  %2 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #6
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #6
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @thread_1, ptr noundef null) #6
  %4 = icmp eq i32 %3, 0
  br i1 %4, label %6, label %5

5:                                                ; preds = %0
  call void @abort() #7
  unreachable

6:                                                ; preds = %0
  %7 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @thread_2, ptr noundef null) #6
  %8 = icmp eq i32 %7, 0
  br i1 %8, label %10, label %9

9:                                                ; preds = %6
  call void @abort() #7
  unreachable

10:                                               ; preds = %6
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #6
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #6
  ret i32 0
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #4

; Function Attrs: cold nofree noreturn nounwind
declare void @abort() local_unnamed_addr #5

declare void @cds_spin_block(ptr)

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #6

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #6

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #6

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #6

; Function Attrs: nounwind
declare i32 @cds_atomic_compare_exchange32_v1(ptr, i32, i32, i32, i32, ptr) #6

attributes #0 = { nofree norecurse nounwind memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { mustprogress nofree norecurse nounwind willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { cold nofree noreturn nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #6 = { nounwind }
attributes #7 = { cold noreturn nounwind }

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
