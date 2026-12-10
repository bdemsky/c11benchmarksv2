target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

%struct.set_node = type { i32, i32, %union.pthread_mutex_t, %struct.list_head }
%union.pthread_mutex_t = type { %struct.__pthread_mutex_s }
%struct.__pthread_mutex_s = type { i32, i32, i32, i32, i32, i16, i16, %struct.__pthread_internal_list }
%struct.__pthread_internal_list = type { ptr, ptr }
%struct.list_head = type { ptr, ptr }
%struct.set_head = type { %union.pthread_mutex_t, %struct.list_head }

@tid = dso_local thread_local local_unnamed_addr global i32 0, align 4
@free_index = dso_local local_unnamed_addr global [33 x i32] zeroinitializer, align 16
@.str = private unnamed_addr constant [75 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/lapor/fine-set/variants/../main.c\00", align 1
@free_lists = dso_local global [33 x [32 x %struct.set_node]] zeroinitializer, align 16
@param = dso_local global [33 x i32] zeroinitializer, align 16
@myset = internal global %struct.set_head zeroinitializer, align 8
@threads = dso_local global [33 x i64] zeroinitializer, align 16

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(argmem: write) uwtable
define dso_local void @set_init(ptr noundef %0) local_unnamed_addr #0 {
  %2 = getelementptr inbounds nuw i8, ptr %0, i64 40
  call void @cds_store64(ptr %2)
  store ptr %2, ptr %2, align 8, !tbaa !5
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 48
  call void @cds_store64(ptr %3)
  store ptr %2, ptr %3, align 8, !tbaa !11
  ret void
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef zeroext i1 @insert(ptr noundef %0, i32 noundef %1, i32 noundef %2) local_unnamed_addr #1 {
  call void @cds_load32(ptr %0)
  %4 = load i32, ptr %0, align 8, !tbaa !12
  %5 = icmp ne i32 %1, %4
  br i1 %5, label %6, label %23

6:                                                ; preds = %3
  %7 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid)
  call void @cds_load32(ptr %7)
  %8 = load i32, ptr %7, align 4, !tbaa !15
  %9 = sext i32 %8 to i64
  %10 = getelementptr inbounds [33 x i32], ptr @free_index, i64 0, i64 %9
  call void @cds_load32(ptr %10)
  %11 = load i32, ptr %10, align 4, !tbaa !15
  %12 = icmp ult i32 %11, 32
  tail call void @model_assert(i1 noundef zeroext %12, ptr noundef nonnull @.str, i32 noundef 53) #9
  %13 = load i32, ptr %10, align 4, !tbaa !15
  %14 = zext i32 %13 to i64
  %15 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %9, i64 %14
  call void @cds_store32(ptr %15)
  store i32 %1, ptr %15, align 16, !tbaa !12
  %16 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %9, i64 %14, i32 1
  call void @cds_store32(ptr %16)
  store i32 %2, ptr %16, align 4, !tbaa !16
  %17 = add i32 %13, 1
  call void @cds_store32(ptr %10)
  store i32 %17, ptr %10, align 4, !tbaa !15
  %18 = getelementptr inbounds nuw i8, ptr %15, i64 48
  %19 = getelementptr inbounds nuw i8, ptr %0, i64 48
  %20 = getelementptr inbounds nuw i8, ptr %0, i64 56
  %21 = load ptr, ptr %20, align 8, !tbaa !11
  call void @cds_store64(ptr %20)
  store ptr %18, ptr %20, align 8, !tbaa !11
  call void @cds_store64(ptr %18)
  store ptr %19, ptr %18, align 16, !tbaa !5
  %22 = getelementptr inbounds nuw i8, ptr %15, i64 56
  call void @cds_store64(ptr %22)
  store ptr %21, ptr %22, align 8, !tbaa !11
  call void @cds_store64(ptr %21)
  store ptr %18, ptr %21, align 8, !tbaa !5
  br label %23

23:                                               ; preds = %3, %6
  ret i1 %5
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef nonnull ptr @new_node(i32 noundef %0, i32 noundef %1) local_unnamed_addr #1 {
  %3 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid)
  call void @cds_load32(ptr %3)
  %4 = load i32, ptr %3, align 4, !tbaa !15
  %5 = sext i32 %4 to i64
  %6 = getelementptr inbounds [33 x i32], ptr @free_index, i64 0, i64 %5
  call void @cds_load32(ptr %6)
  %7 = load i32, ptr %6, align 4, !tbaa !15
  %8 = icmp ult i32 %7, 32
  tail call void @model_assert(i1 noundef zeroext %8, ptr noundef nonnull @.str, i32 noundef 53) #9
  %9 = load i32, ptr %6, align 4, !tbaa !15
  %10 = zext i32 %9 to i64
  %11 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %5, i64 %10
  call void @cds_store32(ptr %11)
  store i32 %0, ptr %11, align 16, !tbaa !12
  %12 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %5, i64 %10, i32 1
  call void @cds_store32(ptr %12)
  store i32 %1, ptr %12, align 4, !tbaa !16
  %13 = add i32 %9, 1
  call void @cds_store32(ptr %6)
  store i32 %13, ptr %6, align 4, !tbaa !15
  ret ptr %11
}

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: readwrite, inaccessiblemem: none) uwtable
define dso_local noundef zeroext i1 @delete(ptr noundef captures(none) %0, i32 noundef %1) local_unnamed_addr #2 {
  call void @cds_load32(ptr %0)
  %3 = load i32, ptr %0, align 8, !tbaa !12
  %4 = icmp eq i32 %1, %3
  br i1 %4, label %5, label %11

5:                                                ; preds = %2
  %6 = getelementptr inbounds nuw i8, ptr %0, i64 48
  %7 = getelementptr inbounds nuw i8, ptr %0, i64 56
  %8 = load ptr, ptr %7, align 8, !tbaa !11
  %9 = load ptr, ptr %6, align 8, !tbaa !5
  %10 = getelementptr inbounds nuw i8, ptr %9, i64 8
  call void @cds_store64(ptr %10)
  store ptr %8, ptr %10, align 8, !tbaa !11
  call void @cds_store64(ptr %8)
  store ptr %9, ptr %8, align 8, !tbaa !5
  call void @cds_store64(ptr %6)
  store ptr inttoptr (i64 1638 to ptr), ptr %6, align 8, !tbaa !5
  call void @cds_store64(ptr %7)
  store ptr inttoptr (i64 3735928559 to ptr), ptr %7, align 8, !tbaa !11
  br label %11

11:                                               ; preds = %2, %5
  ret i1 %4
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local zeroext i1 @contains(ptr noundef %0, i32 noundef %1) local_unnamed_addr #1 {
  %3 = tail call i32 @pthread_mutex_lock(ptr noundef %0) #9
  %4 = getelementptr inbounds nuw i8, ptr %0, i64 40
  call void @cds_load64(ptr %4)
  %5 = load ptr, ptr %4, align 8, !tbaa !5
  %6 = icmp eq ptr %5, %4
  br i1 %6, label %23, label %7

7:                                                ; preds = %2, %17
  %8 = phi ptr [ %9, %17 ], [ %4, %2 ]
  call void @cds_load64(ptr %8)
  %9 = load ptr, ptr %8, align 8, !tbaa !17
  %10 = icmp eq ptr %9, %4
  br i1 %10, label %23, label %11

11:                                               ; preds = %7
  %12 = getelementptr inbounds i8, ptr %9, i64 -48
  %13 = getelementptr inbounds i8, ptr %9, i64 -40
  %14 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull %13) #9
  call void @cds_load32(ptr %12)
  %15 = load i32, ptr %12, align 8, !tbaa !12
  %16 = icmp slt i32 %15, %1
  br i1 %16, label %17, label %20

17:                                               ; preds = %11
  %18 = getelementptr inbounds i8, ptr %8, i64 -40
  %19 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull %18) #9
  br label %7, !llvm.loop !18

20:                                               ; preds = %11
  %21 = icmp eq i32 %15, %1
  %22 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull %13) #9
  br label %23

23:                                               ; preds = %7, %2, %20
  %24 = phi i1 [ false, %2 ], [ %21, %20 ], [ false, %7 ]
  %25 = phi ptr [ %4, %2 ], [ %8, %20 ], [ %8, %7 ]
  %26 = getelementptr inbounds i8, ptr %25, i64 -40
  %27 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull %26) #9
  ret i1 %24
}

; Function Attrs: nounwind
declare i32 @pthread_mutex_lock(ptr noundef) local_unnamed_addr #3

; Function Attrs: nounwind
declare i32 @pthread_mutex_unlock(ptr noundef) local_unnamed_addr #3

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef zeroext i1 @add(ptr noundef %0, i32 noundef %1) local_unnamed_addr #1 {
  %3 = tail call i32 @pthread_mutex_lock(ptr noundef %0) #9
  %4 = getelementptr inbounds nuw i8, ptr %0, i64 40
  call void @cds_load64(ptr %4)
  %5 = load ptr, ptr %4, align 8, !tbaa !5
  %6 = icmp eq ptr %5, %4
  br i1 %6, label %7, label %23

7:                                                ; preds = %2
  %8 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid)
  call void @cds_load32(ptr %8)
  %9 = load i32, ptr %8, align 4, !tbaa !15
  %10 = sext i32 %9 to i64
  %11 = getelementptr inbounds [33 x i32], ptr @free_index, i64 0, i64 %10
  call void @cds_load32(ptr %11)
  %12 = load i32, ptr %11, align 4, !tbaa !15
  %13 = icmp ult i32 %12, 32
  tail call void @model_assert(i1 noundef zeroext %13, ptr noundef nonnull @.str, i32 noundef 53) #9
  %14 = load i32, ptr %11, align 4, !tbaa !15
  %15 = zext i32 %14 to i64
  %16 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %10, i64 %15
  call void @cds_store32(ptr %16)
  store i32 %1, ptr %16, align 16, !tbaa !12
  %17 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %10, i64 %15, i32 1
  call void @cds_store32(ptr %17)
  store i32 %1, ptr %17, align 4, !tbaa !16
  %18 = add i32 %14, 1
  call void @cds_store32(ptr %11)
  store i32 %18, ptr %11, align 4, !tbaa !15
  %19 = getelementptr inbounds nuw i8, ptr %16, i64 48
  %20 = load ptr, ptr %4, align 8, !tbaa !5
  %21 = getelementptr inbounds nuw i8, ptr %20, i64 8
  call void @cds_store64(ptr %21)
  store ptr %19, ptr %21, align 8, !tbaa !11
  call void @cds_store64(ptr %19)
  store ptr %20, ptr %19, align 16, !tbaa !5
  %22 = getelementptr inbounds nuw i8, ptr %16, i64 56
  call void @cds_store64(ptr %22)
  store ptr %4, ptr %22, align 8, !tbaa !11
  call void @cds_store64(ptr %4)
  store ptr %19, ptr %4, align 8, !tbaa !5
  br label %74

23:                                               ; preds = %2, %53
  %24 = phi ptr [ %25, %53 ], [ %4, %2 ]
  call void @cds_load64(ptr %24)
  %25 = load ptr, ptr %24, align 8, !tbaa !17
  %26 = icmp eq ptr %25, %4
  br i1 %26, label %56, label %27

27:                                               ; preds = %23
  %28 = getelementptr inbounds i8, ptr %25, i64 -48
  %29 = getelementptr inbounds i8, ptr %25, i64 -40
  %30 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull %29) #9
  call void @cds_load32(ptr %28)
  %31 = load i32, ptr %28, align 8, !tbaa !12
  %32 = icmp slt i32 %31, %1
  br i1 %32, label %53, label %33

33:                                               ; preds = %27
  %34 = icmp ne i32 %1, %31
  br i1 %34, label %35, label %51

35:                                               ; preds = %33
  %36 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid)
  call void @cds_load32(ptr %36)
  %37 = load i32, ptr %36, align 4, !tbaa !15
  %38 = sext i32 %37 to i64
  %39 = getelementptr inbounds [33 x i32], ptr @free_index, i64 0, i64 %38
  call void @cds_load32(ptr %39)
  %40 = load i32, ptr %39, align 4, !tbaa !15
  %41 = icmp ult i32 %40, 32
  tail call void @model_assert(i1 noundef zeroext %41, ptr noundef nonnull @.str, i32 noundef 53) #9
  %42 = load i32, ptr %39, align 4, !tbaa !15
  %43 = zext i32 %42 to i64
  %44 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %38, i64 %43
  call void @cds_store32(ptr %44)
  store i32 %1, ptr %44, align 16, !tbaa !12
  %45 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %38, i64 %43, i32 1
  call void @cds_store32(ptr %45)
  store i32 %1, ptr %45, align 4, !tbaa !16
  %46 = add i32 %42, 1
  call void @cds_store32(ptr %39)
  store i32 %46, ptr %39, align 4, !tbaa !15
  %47 = getelementptr inbounds nuw i8, ptr %44, i64 48
  %48 = getelementptr inbounds nuw i8, ptr %25, i64 8
  %49 = load ptr, ptr %48, align 8, !tbaa !11
  call void @cds_store64(ptr %48)
  store ptr %47, ptr %48, align 8, !tbaa !11
  call void @cds_store64(ptr %47)
  store ptr %25, ptr %47, align 16, !tbaa !5
  %50 = getelementptr inbounds nuw i8, ptr %44, i64 56
  call void @cds_store64(ptr %50)
  store ptr %49, ptr %50, align 8, !tbaa !11
  call void @cds_store64(ptr %49)
  store ptr %47, ptr %49, align 8, !tbaa !5
  br label %51

51:                                               ; preds = %33, %35
  %52 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull %29) #9
  br label %74

53:                                               ; preds = %27
  %54 = getelementptr inbounds i8, ptr %24, i64 -40
  %55 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull %54) #9
  br label %23, !llvm.loop !21

56:                                               ; preds = %23
  %57 = tail call i32 @pthread_mutex_lock(ptr noundef %0) #9
  %58 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid)
  call void @cds_load32(ptr %58)
  %59 = load i32, ptr %58, align 4, !tbaa !15
  %60 = sext i32 %59 to i64
  %61 = getelementptr inbounds [33 x i32], ptr @free_index, i64 0, i64 %60
  call void @cds_load32(ptr %61)
  %62 = load i32, ptr %61, align 4, !tbaa !15
  %63 = icmp ult i32 %62, 32
  tail call void @model_assert(i1 noundef zeroext %63, ptr noundef nonnull @.str, i32 noundef 53) #9
  %64 = load i32, ptr %61, align 4, !tbaa !15
  %65 = zext i32 %64 to i64
  %66 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %60, i64 %65
  call void @cds_store32(ptr %66)
  store i32 %1, ptr %66, align 16, !tbaa !12
  %67 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %60, i64 %65, i32 1
  call void @cds_store32(ptr %67)
  store i32 %1, ptr %67, align 4, !tbaa !16
  %68 = add i32 %64, 1
  call void @cds_store32(ptr %61)
  store i32 %68, ptr %61, align 4, !tbaa !15
  %69 = getelementptr inbounds nuw i8, ptr %66, i64 48
  %70 = getelementptr inbounds nuw i8, ptr %0, i64 48
  %71 = load ptr, ptr %70, align 8, !tbaa !11
  call void @cds_store64(ptr %70)
  store ptr %69, ptr %70, align 8, !tbaa !11
  call void @cds_store64(ptr %69)
  store ptr %4, ptr %69, align 16, !tbaa !5
  %72 = getelementptr inbounds nuw i8, ptr %66, i64 56
  call void @cds_store64(ptr %72)
  store ptr %71, ptr %72, align 8, !tbaa !11
  call void @cds_store64(ptr %71)
  store ptr %69, ptr %71, align 8, !tbaa !5
  %73 = tail call i32 @pthread_mutex_unlock(ptr noundef %0) #9
  br label %74

74:                                               ; preds = %7, %51, %56
  %75 = phi i1 [ true, %7 ], [ %34, %51 ], [ true, %56 ]
  %76 = phi ptr [ %4, %7 ], [ %24, %51 ], [ %24, %56 ]
  %77 = getelementptr inbounds i8, ptr %76, i64 -40
  %78 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull %77) #9
  ret i1 %75
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef zeroext i1 @remove(ptr noundef %0, i32 noundef %1) local_unnamed_addr #1 {
  %3 = tail call i32 @pthread_mutex_lock(ptr noundef %0) #9
  %4 = getelementptr inbounds nuw i8, ptr %0, i64 40
  call void @cds_load64(ptr %4)
  %5 = load ptr, ptr %4, align 8, !tbaa !5
  %6 = icmp eq ptr %5, %4
  br i1 %6, label %29, label %7

7:                                                ; preds = %2, %26
  %8 = phi ptr [ %9, %26 ], [ %4, %2 ]
  call void @cds_load64(ptr %8)
  %9 = load ptr, ptr %8, align 8, !tbaa !17
  %10 = icmp eq ptr %9, %4
  br i1 %10, label %29, label %11

11:                                               ; preds = %7
  %12 = getelementptr inbounds i8, ptr %9, i64 -48
  %13 = getelementptr inbounds i8, ptr %9, i64 -40
  %14 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull %13) #9
  call void @cds_load32(ptr %12)
  %15 = load i32, ptr %12, align 8, !tbaa !12
  %16 = icmp slt i32 %15, %1
  br i1 %16, label %26, label %17

17:                                               ; preds = %11
  %18 = icmp eq i32 %1, %15
  br i1 %18, label %19, label %24

19:                                               ; preds = %17
  %20 = getelementptr inbounds nuw i8, ptr %9, i64 8
  %21 = load ptr, ptr %20, align 8, !tbaa !11
  %22 = load ptr, ptr %9, align 8, !tbaa !5
  %23 = getelementptr inbounds nuw i8, ptr %22, i64 8
  call void @cds_store64(ptr %23)
  store ptr %21, ptr %23, align 8, !tbaa !11
  call void @cds_store64(ptr %21)
  store ptr %22, ptr %21, align 8, !tbaa !5
  call void @cds_store64(ptr %9)
  store ptr inttoptr (i64 1638 to ptr), ptr %9, align 8, !tbaa !5
  call void @cds_store64(ptr %20)
  store ptr inttoptr (i64 3735928559 to ptr), ptr %20, align 8, !tbaa !11
  br label %24

24:                                               ; preds = %17, %19
  %25 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull %13) #9
  br label %29

26:                                               ; preds = %11
  %27 = getelementptr inbounds i8, ptr %8, i64 -40
  %28 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull %27) #9
  br label %7, !llvm.loop !22

29:                                               ; preds = %7, %2, %24
  %30 = phi i1 [ false, %2 ], [ %18, %24 ], [ false, %7 ]
  %31 = phi ptr [ %4, %2 ], [ %8, %24 ], [ %8, %7 ]
  %32 = getelementptr inbounds i8, ptr %31, i64 -40
  %33 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull %32) #9
  ret i1 %30
}

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: none, inaccessiblemem: none) uwtable
define dso_local void @set_thread_num(i32 noundef %0) local_unnamed_addr #4 {
  %2 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid)
  call void @cds_store32(ptr %2)
  store i32 %0, ptr %2, align 4, !tbaa !15
  ret void
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare nonnull ptr @llvm.threadlocal.address.p0(ptr nonnull) #5

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(read, argmem: none, inaccessiblemem: none) uwtable
define dso_local i32 @get_thread_num() local_unnamed_addr #6 {
  %1 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid)
  call void @cds_load32(ptr %1)
  %2 = load i32, ptr %1, align 4, !tbaa !15
  ret i32 %2
}

declare void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #7

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local void @init() local_unnamed_addr #1 {
  br label %1

1:                                                ; preds = %5, %0
  %2 = phi i64 [ %8, %5 ], [ 0, %0 ]
  %3 = icmp eq i64 %2, 3
  br i1 %3, label %4, label %5

4:                                                ; preds = %1
  call void @cds_store64(ptr getelementptr inbounds nuw (i8, ptr @myset, i64 40))
  store ptr getelementptr inbounds nuw (i8, ptr @myset, i64 40), ptr getelementptr inbounds nuw (i8, ptr @myset, i64 40), align 8, !tbaa !5
  call void @cds_store64(ptr getelementptr inbounds nuw (i8, ptr @myset, i64 48))
  store ptr getelementptr inbounds nuw (i8, ptr @myset, i64 40), ptr getelementptr inbounds nuw (i8, ptr @myset, i64 48), align 8, !tbaa !11
  br label %9

5:                                                ; preds = %1
  %6 = getelementptr inbounds nuw [33 x i32], ptr @param, i64 0, i64 %2
  %7 = trunc nuw nsw i64 %2 to i32
  call void @cds_store32(ptr %6)
  store i32 %7, ptr %6, align 4, !tbaa !15
  %8 = add nuw nsw i64 %2, 1
  br label %1, !llvm.loop !23

9:                                                ; preds = %18, %4
  %10 = phi i32 [ 0, %4 ], [ %19, %18 ]
  %11 = icmp eq i32 %10, 8
  br i1 %11, label %12, label %13

12:                                               ; preds = %9
  ret void

13:                                               ; preds = %9
  %14 = and i32 %10, 1
  %15 = icmp eq i32 %14, 0
  br i1 %15, label %16, label %18

16:                                               ; preds = %13
  %17 = tail call zeroext i1 @add(ptr noundef nonnull @myset, i32 noundef %10)
  br label %18

18:                                               ; preds = %13, %16
  %19 = add nuw nsw i32 %10, 1
  br label %9, !llvm.loop !24
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noalias noundef ptr @thread_add(ptr noundef readonly captures(none) %0) #1 {
  call void @cds_load32(ptr %0)
  %2 = load i32, ptr %0, align 4, !tbaa !15
  %3 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid)
  call void @cds_store32(ptr %3)
  store i32 %2, ptr %3, align 4, !tbaa !15
  %4 = mul nsw i32 %2, 7
  %5 = srem i32 %4, 12
  %6 = tail call zeroext i1 @add(ptr noundef nonnull @myset, i32 noundef %5)
  ret ptr null
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noalias noundef ptr @thread_seek(ptr noundef readonly captures(none) %0) local_unnamed_addr #1 {
  call void @cds_load32(ptr %0)
  %2 = load i32, ptr %0, align 4, !tbaa !15
  %3 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid)
  call void @cds_store32(ptr %3)
  store i32 %2, ptr %3, align 4, !tbaa !15
  %4 = mul nsw i32 %2, 7
  %5 = srem i32 %4, 12
  %6 = tail call zeroext i1 @contains(ptr noundef nonnull @myset, i32 noundef %5)
  ret ptr null
}

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(none) uwtable
define dso_local noalias noundef ptr @thread_del(ptr noundef readnone captures(none) %0) local_unnamed_addr #8 {
  ret ptr null
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #1 {
  br label %1

1:                                                ; preds = %5, %0
  %2 = phi i64 [ %8, %5 ], [ 0, %0 ]
  %3 = icmp eq i64 %2, 3
  br i1 %3, label %4, label %5

4:                                                ; preds = %1
  call void @cds_store64(ptr getelementptr inbounds nuw (i8, ptr @myset, i64 40))
  store ptr getelementptr inbounds nuw (i8, ptr @myset, i64 40), ptr getelementptr inbounds nuw (i8, ptr @myset, i64 40), align 8, !tbaa !5
  call void @cds_store64(ptr getelementptr inbounds nuw (i8, ptr @myset, i64 48))
  store ptr getelementptr inbounds nuw (i8, ptr @myset, i64 40), ptr getelementptr inbounds nuw (i8, ptr @myset, i64 48), align 8, !tbaa !11
  br label %9

5:                                                ; preds = %1
  %6 = getelementptr inbounds nuw [33 x i32], ptr @param, i64 0, i64 %2
  %7 = trunc nuw nsw i64 %2 to i32
  call void @cds_store32(ptr %6)
  store i32 %7, ptr %6, align 4, !tbaa !15
  %8 = add nuw nsw i64 %2, 1
  br label %1, !llvm.loop !23

9:                                                ; preds = %17, %4
  %10 = phi i32 [ 0, %4 ], [ %18, %17 ]
  %11 = icmp eq i32 %10, 8
  br i1 %11, label %19, label %12

12:                                               ; preds = %9
  %13 = and i32 %10, 1
  %14 = icmp eq i32 %13, 0
  br i1 %14, label %15, label %17

15:                                               ; preds = %12
  %16 = tail call zeroext i1 @add(ptr noundef nonnull @myset, i32 noundef %10)
  br label %17

17:                                               ; preds = %15, %12
  %18 = add nuw nsw i32 %10, 1
  br label %9, !llvm.loop !24

19:                                               ; preds = %9, %22
  %20 = phi i64 [ %26, %22 ], [ 1, %9 ]
  %21 = icmp eq i64 %20, 3
  br i1 %21, label %27, label %22

22:                                               ; preds = %19
  %23 = getelementptr inbounds nuw [33 x i64], ptr @threads, i64 0, i64 %20
  %24 = getelementptr inbounds nuw [33 x i32], ptr @param, i64 0, i64 %20
  %25 = tail call i32 @pthread_create(ptr noundef nonnull %23, ptr noundef null, ptr noundef nonnull @thread_add, ptr noundef nonnull %24) #9
  %26 = add nuw nsw i64 %20, 1
  br label %19, !llvm.loop !25

27:                                               ; preds = %19, %30
  %28 = phi i64 [ %34, %30 ], [ 1, %19 ]
  %29 = icmp eq i64 %28, 3
  br i1 %29, label %35, label %30

30:                                               ; preds = %27
  %31 = getelementptr inbounds nuw [33 x i64], ptr @threads, i64 0, i64 %28
  call void @cds_load64(ptr %31)
  %32 = load i64, ptr %31, align 8, !tbaa !26
  %33 = tail call i32 @pthread_join(i64 noundef %32, ptr noundef null) #9
  %34 = add nuw nsw i64 %28, 1
  br label %27, !llvm.loop !28

35:                                               ; preds = %27
  ret i32 0
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #3

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #7

; Function Attrs: nounwind
declare void @cds_load32(ptr) #9

; Function Attrs: nounwind
declare void @cds_store32(ptr) #9

; Function Attrs: nounwind
declare void @cds_load64(ptr) #9

; Function Attrs: nounwind
declare void @cds_store64(ptr) #9

attributes #0 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(argmem: write) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: readwrite, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #6 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(read, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #7 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #8 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #9 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = !{!6, !7, i64 0}
!6 = !{!"list_head", !7, i64 0, !7, i64 8}
!7 = !{!"p1 _ZTS9list_head", !8, i64 0}
!8 = !{!"any pointer", !9, i64 0}
!9 = !{!"omnipotent char", !10, i64 0}
!10 = !{!"Simple C/C++ TBAA"}
!11 = !{!6, !7, i64 8}
!12 = !{!13, !14, i64 0}
!13 = !{!"set_node", !14, i64 0, !14, i64 4, !9, i64 8, !6, i64 48}
!14 = !{!"int", !9, i64 0}
!15 = !{!14, !14, i64 0}
!16 = !{!13, !14, i64 4}
!17 = !{!7, !7, i64 0}
!18 = distinct !{!18, !19, !20}
!19 = !{!"llvm.loop.mustprogress"}
!20 = !{!"llvm.loop.unroll.disable"}
!21 = distinct !{!21, !19, !20}
!22 = distinct !{!22, !19, !20}
!23 = distinct !{!23, !19, !20}
!24 = distinct !{!24, !19, !20}
!25 = distinct !{!25, !19, !20}
!26 = !{!27, !27, i64 0}
!27 = !{!"long", !9, i64 0}
!28 = distinct !{!28, !19, !20}
