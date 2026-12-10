; ModuleID = 'inv.c'
source_filename = "inv.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@pos = dso_local global i32 0, align 4
@seq = dso_local global [64 x i32] zeroinitializer, align 16
@__const.main.fs = private unnamed_addr constant [8 x ptr] [ptr @f1, ptr @f2, ptr @f3, ptr @f4, ptr @f5, ptr @f6, ptr @f7, ptr @f8], align 16
@.str = private unnamed_addr constant [5 x i8] c"R%d \00", align 1
@.str.1 = private unnamed_addr constant [2 x i8] c"\0A\00", align 1
@0 = private unnamed_addr constant [3 x i8] c"f1\00", align 1
@1 = private unnamed_addr constant [3 x i8] c"f2\00", align 1
@2 = private unnamed_addr constant [3 x i8] c"f3\00", align 1
@3 = private unnamed_addr constant [3 x i8] c"f4\00", align 1
@4 = private unnamed_addr constant [3 x i8] c"f5\00", align 1
@5 = private unnamed_addr constant [3 x i8] c"f6\00", align 1
@6 = private unnamed_addr constant [3 x i8] c"f7\00", align 1
@7 = private unnamed_addr constant [3 x i8] c"f8\00", align 1
@8 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@9 = private unnamed_addr constant [5 x i8] c"main\00", align 1

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local i32 @f1() #0 {
  call void @cds_func_entry(ptr @0)
  br label %3

1:                                                ; preds = %3
  %2 = icmp eq i32 %9, 0
  br i1 %2, label %3, label %10

3:                                                ; preds = %0, %1
  %4 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %5 = add nsw i32 %4, 1
  call void @cds_volatile_store32(ptr @pos, i32 %5, ptr @8)
  %6 = and i32 %4, 63
  %7 = zext nneg i32 %6 to i64
  %8 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %7
  %9 = call i32 @cds_volatile_load32(ptr %8, ptr @8)
  br label %1, !llvm.loop !5

10:                                               ; preds = %1
  call void @cds_func_exit(ptr @0)
  ret i32 %9
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local i32 @f2() #0 {
  call void @cds_func_entry(ptr @1)
  br label %3

1:                                                ; preds = %3
  %2 = icmp eq i32 %10, 0
  br i1 %2, label %3, label %11

3:                                                ; preds = %0, %1
  %4 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %5 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %6 = add nsw i32 %5, 1
  call void @cds_volatile_store32(ptr @pos, i32 %6, ptr @8)
  %7 = and i32 %5, 63
  %8 = zext nneg i32 %7 to i64
  %9 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %8
  %10 = call i32 @cds_volatile_load32(ptr %9, ptr @8)
  br label %1, !llvm.loop !8

11:                                               ; preds = %1
  %12 = mul nsw i32 %10, 100
  %13 = add nsw i32 %12, %4
  call void @cds_func_exit(ptr @1)
  ret i32 %13
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local i32 @f3() #0 {
  call void @cds_func_entry(ptr @2)
  br label %1

1:                                                ; preds = %6, %0
  %2 = phi i32 [ 0, %0 ], [ %12, %6 ]
  %3 = phi i32 [ 7, %0 ], [ %4, %6 ]
  %4 = phi i32 [ 9, %0 ], [ %12, %6 ]
  %5 = icmp eq i32 %2, 3
  br i1 %5, label %13, label %6

6:                                                ; preds = %1
  %7 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %8 = add nsw i32 %7, 1
  call void @cds_volatile_store32(ptr @pos, i32 %8, ptr @8)
  %9 = and i32 %7, 63
  %10 = zext nneg i32 %9 to i64
  %11 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %10
  %12 = call i32 @cds_volatile_load32(ptr %11, ptr @8)
  br label %1, !llvm.loop !9

13:                                               ; preds = %1
  %14 = mul nsw i32 %3, 10
  %15 = add nsw i32 %14, %4
  call void @cds_func_exit(ptr @2)
  ret i32 %15
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local i32 @f4() #0 {
  call void @cds_func_entry(ptr @3)
  br label %1

1:                                                ; preds = %14, %0
  %2 = phi i32 [ 0, %0 ], [ %11, %14 ]
  %3 = phi i32 [ 0, %0 ], [ %15, %14 ]
  %4 = icmp eq i32 %2, 0
  br i1 %4, label %5, label %16

5:                                                ; preds = %1
  %6 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %7 = add nsw i32 %6, 1
  call void @cds_volatile_store32(ptr @pos, i32 %7, ptr @8)
  %8 = and i32 %6, 63
  %9 = zext nneg i32 %8 to i64
  %10 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %9
  %11 = call i32 @cds_volatile_load32(ptr %10, ptr @8)
  %12 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %13 = icmp sgt i32 %12, 40
  br i1 %13, label %16, label %14

14:                                               ; preds = %5
  %15 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  br label %1, !llvm.loop !10

16:                                               ; preds = %5, %1
  %17 = phi i32 [ %11, %5 ], [ %2, %1 ]
  %18 = add nsw i32 %17, %3
  call void @cds_func_exit(ptr @3)
  ret i32 %18
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local i32 @f5() #0 {
  call void @cds_func_entry(ptr @4)
  br label %1

1:                                                ; preds = %6, %0
  %2 = phi i32 [ 0, %0 ], [ %14, %6 ]
  %3 = phi i32 [ 1, %0 ], [ %15, %6 ]
  %4 = phi i32 [ undef, %0 ], [ %16, %6 ]
  %5 = icmp slt i32 %2, 2
  br i1 %5, label %6, label %17

6:                                                ; preds = %1
  %7 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %8 = add nsw i32 %7, 1
  call void @cds_volatile_store32(ptr @pos, i32 %8, ptr @8)
  %9 = and i32 %7, 63
  %10 = zext nneg i32 %9 to i64
  %11 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %10
  %12 = call i32 @cds_volatile_load32(ptr %11, ptr @8)
  %13 = icmp eq i32 %12, 9
  %14 = select i1 %13, i32 %2, i32 %12
  %15 = select i1 %13, i32 %3, i32 %2
  %16 = select i1 %13, i32 %3, i32 %4
  br i1 %13, label %20, label %1, !llvm.loop !11

17:                                               ; preds = %1
  %18 = mul nuw nsw i32 %2, 10
  %19 = add nsw i32 %18, %3
  br label %20

20:                                               ; preds = %6, %17
  %21 = phi i32 [ %19, %17 ], [ %16, %6 ]
  call void @cds_func_exit(ptr @4)
  ret i32 %21
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local range(i32 -2147483647, -2147483648) i32 @f6() #0 {
  call void @cds_func_entry(ptr @5)
  br label %1

1:                                                ; preds = %0, %8
  %2 = phi i32 [ 0, %0 ], [ %13, %8 ]
  %3 = phi i32 [ 5, %0 ], [ %14, %8 ]
  %4 = icmp eq i32 %2, 0
  br label %5

5:                                                ; preds = %1, %15
  %6 = phi i1 [ true, %15 ], [ %4, %1 ]
  %7 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  br i1 %6, label %8, label %15

8:                                                ; preds = %5
  %9 = add nsw i32 %7, 1
  call void @cds_volatile_store32(ptr @pos, i32 %9, ptr @8)
  %10 = and i32 %7, 63
  %11 = zext nneg i32 %10 to i64
  %12 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %11
  %13 = call i32 @cds_volatile_load32(ptr %12, ptr @8)
  %14 = add nsw i32 %13, 1
  br label %1, !llvm.loop !12

15:                                               ; preds = %5
  %16 = icmp slt i32 %7, 20
  br i1 %16, label %5, label %17, !llvm.loop !13

17:                                               ; preds = %15
  call void @cds_func_exit(ptr @5)
  ret i32 %3
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local i32 @f7() #0 {
  call void @cds_func_entry(ptr @6)
  br label %1

1:                                                ; preds = %17, %0
  %2 = phi i32 [ %14, %17 ], [ 0, %0 ]
  %3 = phi i32 [ %18, %17 ], [ 3, %0 ]
  br label %4

4:                                                ; preds = %1, %8
  %5 = phi i32 [ %14, %8 ], [ %2, %1 ]
  %6 = and i32 %5, 254
  %7 = icmp eq i32 %6, 0
  br i1 %7, label %8, label %19

8:                                                ; preds = %4
  %9 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %10 = add nsw i32 %9, 1
  call void @cds_volatile_store32(ptr @pos, i32 %10, ptr @8)
  %11 = and i32 %9, 63
  %12 = zext nneg i32 %11 to i64
  %13 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %12
  %14 = call i32 @cds_volatile_load32(ptr %13, ptr @8)
  %15 = and i32 %14, 255
  %16 = icmp eq i32 %15, 0
  br i1 %16, label %4, label %17, !llvm.loop !14

17:                                               ; preds = %8
  %18 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  br label %1, !llvm.loop !14

19:                                               ; preds = %4
  call void @cds_func_exit(ptr @6)
  ret i32 %3
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local range(i32 -2147483647, -2147483648) i32 @f8() #0 {
  call void @cds_func_entry(ptr @7)
  br label %3

1:                                                ; preds = %3
  %2 = icmp eq i32 %14, 0
  br i1 %2, label %3, label %16

3:                                                ; preds = %0, %1
  %4 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %5 = and i32 %4, 1
  %6 = icmp eq i32 %5, 0
  %7 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %8 = add nsw i32 %7, 1
  call void @cds_volatile_store32(ptr @pos, i32 %8, ptr @8)
  %9 = and i32 %7, 63
  %10 = zext nneg i32 %9 to i64
  %11 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %10
  %12 = call i32 @cds_volatile_load32(ptr %11, ptr @8)
  %13 = and i32 %12, 2
  %14 = select i1 %6, i32 %13, i32 %12
  %15 = sub nuw nsw i32 2, %5
  br label %1, !llvm.loop !15

16:                                               ; preds = %1
  %17 = add nsw i32 %15, %14
  call void @cds_func_exit(ptr @7)
  ret i32 %17
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #1 {
  call void @cds_func_entry(ptr @9)
  br label %1

1:                                                ; preds = %4, %0
  %2 = phi i64 [ %10, %4 ], [ 0, %0 ]
  %3 = icmp eq i64 %2, 64
  br i1 %3, label %11, label %4

4:                                                ; preds = %1
  %5 = trunc i64 %2 to i32
  %6 = mul i32 %5, 7
  %7 = add i32 %6, 3
  %8 = urem i32 %7, 5
  %9 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %2
  call void @cds_volatile_store32(ptr %9, i32 %8, ptr @8)
  %10 = add nuw nsw i64 %2, 1
  br label %1, !llvm.loop !16

11:                                               ; preds = %1, %22
  %12 = phi i64 [ %23, %22 ], [ 0, %1 ]
  %13 = icmp eq i64 %12, 8
  br i1 %13, label %17, label %14

14:                                               ; preds = %11
  %15 = getelementptr inbounds nuw [8 x ptr], ptr @__const.main.fs, i64 0, i64 %12
  %16 = trunc nuw nsw i64 %12 to i32
  br label %19

17:                                               ; preds = %11
  %18 = tail call i32 (i32, ptr, ...) @dprintf(i32 noundef 2, ptr noundef nonnull @.str.1) #3
  call void @cds_func_exit(ptr @9)
  ret i32 0

19:                                               ; preds = %14, %24
  %20 = phi i32 [ %30, %24 ], [ 0, %14 ]
  %21 = icmp eq i32 %20, 6
  br i1 %21, label %22, label %24

22:                                               ; preds = %19
  %23 = add nuw nsw i64 %12, 1
  br label %11, !llvm.loop !17

24:                                               ; preds = %19
  %25 = mul nuw nsw i32 %20, 3
  %26 = add nuw nsw i32 %25, %16
  call void @cds_volatile_store32(ptr @pos, i32 %26, ptr @8)
  %27 = load ptr, ptr %15, align 8, !tbaa !18
  %28 = tail call i32 %27() #3
  %29 = tail call i32 (i32, ptr, ...) @dprintf(i32 noundef 2, ptr noundef nonnull @.str, i32 noundef %28) #3
  %30 = add nuw nsw i32 %20, 1
  br label %19, !llvm.loop !22
}

declare i32 @dprintf(i32 noundef, ptr noundef, ...) local_unnamed_addr #2

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #3

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #3

; Function Attrs: nounwind
declare i32 @cds_volatile_load32(ptr, ptr) #3

; Function Attrs: nounwind
declare void @cds_volatile_store32(ptr, i32, ptr) #3

attributes #0 = { nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nounwind }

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
!8 = distinct !{!8, !6, !7}
!9 = distinct !{!9, !6, !7}
!10 = distinct !{!10, !6, !7}
!11 = distinct !{!11, !6, !7}
!12 = distinct !{!12, !6, !7}
!13 = distinct !{!13, !6, !7}
!14 = distinct !{!14, !6, !7}
!15 = distinct !{!15, !6, !7}
!16 = distinct !{!16, !6, !7}
!17 = distinct !{!17, !6, !7}
!18 = !{!19, !19, i64 0}
!19 = !{!"any pointer", !20, i64 0}
!20 = !{!"omnipotent char", !21, i64 0}
!21 = !{!"Simple C/C++ TBAA"}
!22 = distinct !{!22, !6, !7}
