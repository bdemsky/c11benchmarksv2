; ModuleID = 'inv.c'
source_filename = "inv.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@y = dso_local local_unnamed_addr global i32 0, align 4
@z = dso_local local_unnamed_addr global i32 0, align 4
@x = dso_local local_unnamed_addr global i32 0, align 4
@.str = private unnamed_addr constant [6 x i8] c"n=%d\0A\00", align 1
@.str.1 = private unnamed_addr constant [6 x i8] c"inv.c\00", align 1
@0 = private unnamed_addr constant [13 x i8] c"f: spin loop\00", align 1
@1 = private unnamed_addr constant [2 x i8] c"f\00", align 1
@2 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@3 = private unnamed_addr constant [5 x i8] c"main\00", align 1

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local i32 @f() local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @1)
  br label %4

1:                                                ; preds = %7
  %2 = icmp eq i32 %9, 0
  br i1 %2, label %3, label %10

3:                                                ; preds = %1
  call void @cds_spin_block(ptr @0)
  br label %4

4:                                                ; preds = %3, %0
  call void @cds_spin_start()
  %5 = call i32 @cds_atomic_load32(ptr @y, i32 5, ptr @2)
  %6 = icmp eq i32 %5, 0
  br i1 %6, label %7, label %10

7:                                                ; preds = %4
  %8 = call i32 @cds_atomic_load32(ptr @z, i32 5, ptr @2)
  %9 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @2)
  br label %1, !llvm.loop !5

10:                                               ; preds = %4, %1
  call void @cds_func_exit(ptr @1)
  ret i32 %8
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(none) uwtable
define dso_local noalias noundef ptr @B(ptr readnone captures(none) %0) #2 {
  ret ptr null
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #3 {
  call void @cds_func_entry(ptr @3)
  %1 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #7
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @B, ptr noundef null) #7
  call void @cds_atomic_store32(ptr @y, i32 1, i32 5, ptr @2)
  call void @cds_atomic_store32(ptr @z, i32 7, i32 5, ptr @2)
  %3 = call i32 @f()
  %4 = call i32 (ptr, ...) @printf(ptr noundef nonnull dereferenceable(1) @.str, i32 noundef %3)
  %5 = icmp eq i32 %3, 0
  call void @model_assert(i1 noundef zeroext %5, ptr noundef nonnull @.str.1, i32 noundef 22) #7
  call void @cds_load64(ptr %1)
  %6 = load i64, ptr %1, align 8, !tbaa !8
  %7 = call i32 @pthread_join(i64 noundef %6, ptr noundef null) #7
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #7
  call void @cds_func_exit(ptr @3)
  ret i32 0
}

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #4

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr noundef readonly captures(none), ...) local_unnamed_addr #5

declare void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #6

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #6

declare void @cds_spin_block(ptr)

declare void @cds_spin_start()

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #7

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #7

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #7

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #7

; Function Attrs: nounwind
declare void @cds_load64(ptr) #7

attributes #0 = { nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nofree nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #6 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #7 = { nounwind }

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
