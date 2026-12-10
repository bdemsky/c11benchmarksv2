; ModuleID = 'f4.c'
source_filename = "f4.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@pub = dso_local local_unnamed_addr global ptr null, align 8
@done = dso_local local_unnamed_addr global i32 0, align 4
@.str = private unnamed_addr constant [24 x i8] c"atomic_load(&done) == 1\00", align 1
@.str.1 = private unnamed_addr constant [5 x i8] c"f4.c\00", align 1
@__PRETTY_FUNCTION__.main = private unnamed_addr constant [15 x i8] c"int main(void)\00", align 1
@flag = internal thread_local global i32 0, align 4
@0 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@1 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@2 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @0)
  %1 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #8
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #8
  br label %3

3:                                                ; preds = %3, %0
  %4 = call i64 @cds_atomic_load64(ptr @pub, i32 5, ptr @1)
  %5 = icmp eq i64 %4, 0
  br i1 %5, label %3, label %6, !llvm.loop !5

6:                                                ; preds = %3
  %7 = inttoptr i64 %4 to ptr
  call void @cds_volatile_store32(ptr %7, i32 1, ptr @1)
  call void @cds_load64(ptr %1)
  %8 = load i64, ptr %1, align 8, !tbaa !8
  %9 = call i32 @pthread_join(i64 noundef %8, ptr noundef null) #8
  %10 = call i32 @cds_atomic_load32(ptr @done, i32 5, ptr @1)
  %11 = icmp eq i32 %10, 1
  br i1 %11, label %13, label %12

12:                                               ; preds = %6
  call void @__assert_fail(ptr noundef nonnull @.str, ptr noundef nonnull @.str.1, i32 noundef 22, ptr noundef nonnull @__PRETTY_FUNCTION__.main) #9
  unreachable

13:                                               ; preds = %6
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #8
  call void @cds_func_exit(ptr @0)
  ret i32 0
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 {
  call void @cds_func_entry(ptr @2)
  %2 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @flag)
  %3 = tail call ptr @llvm.thread.pointer.p0()
  %4 = ptrtoint ptr %2 to i64
  %5 = ptrtoint ptr %3 to i64
  %6 = sub i64 %4, %5
  %7 = inttoptr i64 %6 to ptr addrspace(257)
  call void @cds_atomic_store64(ptr @pub, i64 %4, i32 5, ptr @1)
  br label %8

8:                                                ; preds = %8, %1
  %9 = load volatile i32, ptr addrspace(257) %7, align 4, !tbaa !12
  %10 = icmp eq i32 %9, 0
  br i1 %10, label %8, label %11, !llvm.loop !14

11:                                               ; preds = %8
  call void @cds_atomic_store32(ptr @done, i32 1, i32 5, ptr @1)
  call void @cds_func_exit(ptr @2)
  ret ptr null
}

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

; Function Attrs: cold noreturn nounwind
declare void @__assert_fail(ptr noundef, ptr noundef, i32 noundef, ptr noundef) local_unnamed_addr #5

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare nonnull ptr @llvm.threadlocal.address.p0(ptr nonnull) #6

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(none)
declare ptr @llvm.thread.pointer.p0() #7

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #8

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #8

; Function Attrs: nounwind
declare void @cds_volatile_store32(ptr, i32, ptr) #8

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #8

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #8

; Function Attrs: nounwind
declare void @cds_load64(ptr) #8

; Function Attrs: nounwind
declare i64 @cds_atomic_load64(ptr, i32, ptr) #8

; Function Attrs: nounwind
declare void @cds_atomic_store64(ptr, i64, i32, ptr) #8

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nofree norecurse nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { cold noreturn nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #6 = { mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #7 = { mustprogress nocallback nofree nosync nounwind willreturn memory(none) }
attributes #8 = { nounwind }
attributes #9 = { cold noreturn nounwind }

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
!12 = !{!13, !13, i64 0}
!13 = !{!"int", !10, i64 0}
!14 = distinct !{!14, !6, !7}
