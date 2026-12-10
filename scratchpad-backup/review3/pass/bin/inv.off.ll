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
  br label %1

1:                                                ; preds = %0, %1
  %2 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %3 = add nsw i32 %2, 1
  call void @cds_volatile_store32(ptr @pos, i32 %3, ptr @8)
  %4 = and i32 %2, 63
  %5 = zext nneg i32 %4 to i64
  %6 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %5
  %7 = call i32 @cds_volatile_load32(ptr %6, ptr @8)
  %8 = icmp eq i32 %7, 0
  br i1 %8, label %1, label %9, !llvm.loop !5

9:                                                ; preds = %1
  call void @cds_func_exit(ptr @0)
  ret i32 %7
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local i32 @f2() #0 {
  call void @cds_func_entry(ptr @1)
  br label %1

1:                                                ; preds = %0, %1
  %2 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %3 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %4 = add nsw i32 %3, 1
  call void @cds_volatile_store32(ptr @pos, i32 %4, ptr @8)
  %5 = and i32 %3, 63
  %6 = zext nneg i32 %5 to i64
  %7 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %6
  %8 = call i32 @cds_volatile_load32(ptr %7, ptr @8)
  %9 = icmp eq i32 %8, 0
  br i1 %9, label %1, label %10, !llvm.loop !8

10:                                               ; preds = %1
  %11 = mul nsw i32 %8, 100
  %12 = add nsw i32 %11, %2
  call void @cds_func_exit(ptr @1)
  ret i32 %12
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local i32 @f3() #0 {
  call void @cds_func_entry(ptr @2)
  br label %1

1:                                                ; preds = %0, %1
  %2 = phi i32 [ 9, %0 ], [ %8, %1 ]
  %3 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %4 = add nsw i32 %3, 1
  call void @cds_volatile_store32(ptr @pos, i32 %4, ptr @8)
  %5 = and i32 %3, 63
  %6 = zext nneg i32 %5 to i64
  %7 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %6
  %8 = call i32 @cds_volatile_load32(ptr %7, ptr @8)
  %9 = icmp eq i32 %8, 3
  br i1 %9, label %10, label %1, !llvm.loop !9

10:                                               ; preds = %1
  %11 = mul nsw i32 %2, 10
  %12 = add nsw i32 %11, %8
  call void @cds_func_exit(ptr @2)
  ret i32 %12
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local i32 @f4() #0 {
  call void @cds_func_entry(ptr @3)
  %1 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %2 = add nsw i32 %1, 1
  call void @cds_volatile_store32(ptr @pos, i32 %2, ptr @8)
  %3 = and i32 %1, 63
  %4 = zext nneg i32 %3 to i64
  %5 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %4
  %6 = call i32 @cds_volatile_load32(ptr %5, ptr @8)
  %7 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %8 = icmp sgt i32 %7, 40
  br i1 %8, label %23, label %18

9:                                                ; preds = %18
  %10 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %11 = add nsw i32 %10, 1
  call void @cds_volatile_store32(ptr @pos, i32 %11, ptr @8)
  %12 = and i32 %10, 63
  %13 = zext nneg i32 %12 to i64
  %14 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %13
  %15 = call i32 @cds_volatile_load32(ptr %14, ptr @8)
  %16 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %17 = icmp sgt i32 %16, 40
  br i1 %17, label %23, label %18, !llvm.loop !10

18:                                               ; preds = %0, %9
  %19 = phi i32 [ %15, %9 ], [ %6, %0 ]
  %20 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %21 = icmp eq i32 %19, 0
  br i1 %21, label %9, label %22, !llvm.loop !10

22:                                               ; preds = %18
  br label %23, !llvm.loop !10

23:                                               ; preds = %9, %22, %0
  %24 = phi i32 [ %19, %22 ], [ %6, %0 ], [ %15, %9 ]
  %25 = phi i32 [ %20, %22 ], [ 0, %0 ], [ %20, %9 ]
  %26 = add nsw i32 %24, %25
  call void @cds_func_exit(ptr @3)
  ret i32 %26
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

1:                                                ; preds = %9, %0
  %2 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %3 = add nsw i32 %2, 1
  call void @cds_volatile_store32(ptr @pos, i32 %3, ptr @8)
  %4 = and i32 %2, 63
  %5 = zext nneg i32 %4 to i64
  %6 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %5
  %7 = call i32 @cds_volatile_load32(ptr %6, ptr @8)
  %8 = icmp eq i32 %7, 0
  br i1 %8, label %9, label %10

9:                                                ; preds = %1, %10
  br label %1, !llvm.loop !12

10:                                               ; preds = %1
  %11 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %12 = icmp slt i32 %11, 20
  br i1 %12, label %9, label %13

13:                                               ; preds = %10
  %14 = add nsw i32 %7, 1
  call void @cds_func_exit(ptr @5)
  ret i32 %14
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local i32 @f7() #0 {
  call void @cds_func_entry(ptr @6)
  br label %1

1:                                                ; preds = %0, %13
  %2 = phi i32 [ 3, %0 ], [ %14, %13 ]
  %3 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %4 = add nsw i32 %3, 1
  call void @cds_volatile_store32(ptr @pos, i32 %4, ptr @8)
  %5 = and i32 %3, 63
  %6 = zext nneg i32 %5 to i64
  %7 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %6
  %8 = call i32 @cds_volatile_load32(ptr %7, ptr @8)
  %9 = and i32 %8, 255
  %10 = icmp eq i32 %9, 0
  br i1 %10, label %13, label %11

11:                                               ; preds = %1
  %12 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  br label %13

13:                                               ; preds = %1, %11
  %14 = phi i32 [ %12, %11 ], [ %2, %1 ]
  %15 = and i32 %8, 254
  %16 = icmp eq i32 %15, 0
  br i1 %16, label %1, label %17, !llvm.loop !13

17:                                               ; preds = %13
  call void @cds_func_exit(ptr @6)
  ret i32 %14
}

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none) uwtable
define dso_local range(i32 -2147483647, -2147483648) i32 @f8() #0 {
  call void @cds_func_entry(ptr @7)
  br label %1

1:                                                ; preds = %0, %1
  %2 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %3 = and i32 %2, 1
  %4 = icmp eq i32 %3, 0
  %5 = call i32 @cds_volatile_load32(ptr @pos, ptr @8)
  %6 = add nsw i32 %5, 1
  call void @cds_volatile_store32(ptr @pos, i32 %6, ptr @8)
  %7 = and i32 %5, 63
  %8 = zext nneg i32 %7 to i64
  %9 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %8
  %10 = call i32 @cds_volatile_load32(ptr %9, ptr @8)
  %11 = and i32 %10, 2
  %12 = select i1 %4, i32 %11, i32 %10
  %13 = icmp eq i32 %12, 0
  br i1 %13, label %1, label %14, !llvm.loop !14

14:                                               ; preds = %1
  %15 = sub nuw i32 %12, %3
  %16 = add i32 %15, 2
  call void @cds_func_exit(ptr @7)
  ret i32 %16
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #1 {
  call void @cds_func_entry(ptr @9)
  br label %1

1:                                                ; preds = %0, %1
  %2 = phi i64 [ 0, %0 ], [ %8, %1 ]
  %3 = trunc i64 %2 to i32
  %4 = mul i32 %3, 7
  %5 = add i32 %4, 3
  %6 = urem i32 %5, 5
  %7 = getelementptr inbounds nuw [64 x i32], ptr @seq, i64 0, i64 %2
  call void @cds_volatile_store32(ptr %7, i32 %6, ptr @8)
  %8 = add nuw nsw i64 %2, 1
  %9 = icmp eq i64 %8, 64
  br i1 %9, label %10, label %1, !llvm.loop !15

10:                                               ; preds = %1, %16
  %11 = phi i64 [ %17, %16 ], [ 0, %1 ]
  %12 = getelementptr inbounds nuw [8 x ptr], ptr @__const.main.fs, i64 0, i64 %11
  %13 = trunc nuw nsw i64 %11 to i32
  br label %19

14:                                               ; preds = %16
  %15 = tail call i32 (i32, ptr, ...) @dprintf(i32 noundef 2, ptr noundef nonnull @.str.1) #3
  call void @cds_func_exit(ptr @9)
  ret i32 0

16:                                               ; preds = %19
  %17 = add nuw nsw i64 %11, 1
  %18 = icmp eq i64 %17, 8
  br i1 %18, label %14, label %10, !llvm.loop !16

19:                                               ; preds = %10, %19
  %20 = phi i32 [ 0, %10 ], [ %26, %19 ]
  %21 = mul nuw nsw i32 %20, 3
  %22 = add nuw nsw i32 %21, %13
  call void @cds_volatile_store32(ptr @pos, i32 %22, ptr @8)
  %23 = load ptr, ptr %12, align 8, !tbaa !17
  %24 = tail call i32 %23() #3
  %25 = tail call i32 (i32, ptr, ...) @dprintf(i32 noundef 2, ptr noundef nonnull @.str, i32 noundef %24) #3
  %26 = add nuw nsw i32 %20, 1
  %27 = icmp eq i32 %26, 6
  br i1 %27, label %16, label %19, !llvm.loop !21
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
!17 = !{!18, !18, i64 0}
!18 = !{!"any pointer", !19, i64 0}
!19 = !{!"omnipotent char", !20, i64 0}
!20 = !{!"Simple C/C++ TBAA"}
!21 = distinct !{!21, !6, !7}
