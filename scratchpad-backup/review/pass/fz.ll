; ModuleID = 'fz.c'
source_filename = "fz.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@c = dso_local global i32 0, align 4
@data = dso_local local_unnamed_addr global i32 0, align 4
@.str = private unnamed_addr constant [5 x i8] c"fz.c\00", align 1
@0 = private unnamed_addr constant [16 x i8] c"A: fai zne loop\00", align 1
@1 = private unnamed_addr constant [13 x i8] c"A: spin loop\00", align 1
@2 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@3 = private unnamed_addr constant [2 x i8] c"A\00", align 1

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @A(ptr readnone captures(none) %0) #0 {
  call void @cds_func_entry(ptr @3)
  br label %2

2:                                                ; preds = %7, %1
  call void @cds_spin_start()
  %3 = call i32 @cds_atomic_fetch_add32(ptr @c, i32 1, i32 5, ptr @2)
  %4 = icmp eq i32 %3, 0
  br i1 %4, label %8, label %5

5:                                                ; preds = %2
  call void @cds_zne_fai(ptr @c, ptr @0)
  %6 = call i32 @cds_atomic_fetch_sub32(ptr @c, i32 1, i32 5, ptr @2)
  br label %7

7:                                                ; preds = %5
  call void @cds_spin_block(ptr @1)
  br label %2, !llvm.loop !5

8:                                                ; preds = %2
  %9 = load i32, ptr @data, align 4, !tbaa !7
  %10 = add nsw i32 %9, 1
  call void @cds_store32(ptr @data)
  store i32 %10, ptr @data, align 4, !tbaa !7
  %11 = call i32 @cds_atomic_fetch_sub32(ptr @c, i32 1, i32 5, ptr @2)
  call void @cds_func_exit(ptr @3)
  ret ptr null
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #1 {
  %1 = alloca i64, align 8
  %2 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #5
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @A, ptr noundef null) #5
  %4 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @A, ptr noundef null) #5
  call void @cds_load64(ptr %1)
  %5 = load i64, ptr %1, align 8, !tbaa !11
  %6 = call i32 @pthread_join(i64 noundef %5, ptr noundef null) #5
  call void @cds_load64(ptr %2)
  %7 = load i64, ptr %2, align 8, !tbaa !11
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #5
  call void @cds_load32(ptr @data)
  %9 = load i32, ptr @data, align 4, !tbaa !7
  %10 = icmp eq i32 %9, 2
  call void @model_assert(i1 noundef zeroext %10, ptr noundef nonnull @.str, i32 noundef 18) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5
  ret i32 0
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #2

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #3

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

declare void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #4

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #2

declare void @cds_spin_block(ptr)

declare void @cds_spin_start()

declare void @cds_zne_fai(ptr, ptr)

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #5

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #5

; Function Attrs: nounwind
declare void @cds_load32(ptr) #5

; Function Attrs: nounwind
declare void @cds_store32(ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_sub32(ptr, i32, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_load64(ptr) #5

attributes #0 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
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
!8 = !{!"int", !9, i64 0}
!9 = !{!"omnipotent char", !10, i64 0}
!10 = !{!"Simple C/C++ TBAA"}
!11 = !{!12, !12, i64 0}
!12 = !{!"long", !9, i64 0}
