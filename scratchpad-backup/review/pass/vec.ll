; ModuleID = 'vec.c'
source_filename = "vec.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

%struct.S = type { i64, i64 }

@s = dso_local global %struct.S zeroinitializer, align 8
@__const.main.q = private unnamed_addr constant [2 x i64] [i64 5, i64 7], align 16
@.str = private unnamed_addr constant [7 x i8] c"v=%ld\0A\00", align 1
@.str.1 = private unnamed_addr constant [6 x i8] c"vec.c\00", align 1
@0 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@1 = private unnamed_addr constant [5 x i8] c"main\00", align 1

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(none) uwtable
define dso_local noalias noundef ptr @thr(ptr readnone captures(none) %0) #0 {
  ret ptr null
}

; Function Attrs: mustprogress nofree noinline norecurse nosync nounwind sanitize_thread willreturn memory(argmem: readwrite) uwtable
define dso_local void @reinit(ptr noundef writeonly captures(none) initializes((0, 16)) %0, ptr noundef readonly captures(none) %1) local_unnamed_addr #1 {
  call void @cds_load64(ptr %1)
  %3 = load i64, ptr %1, align 8, !tbaa !5
  call void @cds_store64(ptr %0)
  store i64 %3, ptr %0, align 8, !tbaa !9
  %4 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %5 = getelementptr inbounds nuw i8, ptr %1, i64 8
  call void @cds_load64(ptr %5)
  %6 = load i64, ptr %5, align 8, !tbaa !5
  call void @cds_store64(ptr %4)
  store i64 %6, ptr %4, align 8, !tbaa !9
  ret void
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #2 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca i64, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #7
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @thr, ptr noundef null) #7
  call void @cds_atomic_store64(ptr @s, i64 1, i32 5, ptr @0)
  call void @cds_atomic_store64(ptr getelementptr inbounds nuw (i8, ptr @s, i64 8), i64 1, i32 5, ptr @0)
  call void @reinit(ptr noundef nonnull @s, ptr noundef nonnull @__const.main.q)
  %3 = call i64 @cds_atomic_load64(ptr @s, i32 5, ptr @0)
  %4 = call i32 (ptr, ...) @printf(ptr noundef nonnull dereferenceable(1) @.str, i64 noundef %3)
  %5 = icmp eq i64 %3, 5
  call void @model_assert(i1 noundef zeroext %5, ptr noundef nonnull @.str.1, i32 noundef 14) #7
  call void @cds_load64(ptr %1)
  %6 = load i64, ptr %1, align 8, !tbaa !5
  %7 = call i32 @pthread_join(i64 noundef %6, ptr noundef null) #7
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #7
  call void @cds_func_exit(ptr @1)
  ret i32 0
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #3

; Function Attrs: nounwind
declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #4

; Function Attrs: nofree nounwind
declare noundef i32 @printf(ptr noundef readonly captures(none), ...) local_unnamed_addr #5

declare void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #6

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #6

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #3

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #7

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #7

; Function Attrs: nounwind
declare void @cds_load64(ptr) #7

; Function Attrs: nounwind
declare void @cds_store64(ptr) #7

; Function Attrs: nounwind
declare i64 @cds_atomic_load64(ptr, i32, ptr) #7

; Function Attrs: nounwind
declare void @cds_atomic_store64(ptr, i64, i32, ptr) #7

attributes #0 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nofree noinline norecurse nosync nounwind sanitize_thread willreturn memory(argmem: readwrite) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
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
!5 = !{!6, !6, i64 0}
!6 = !{!"long", !7, i64 0}
!7 = !{!"omnipotent char", !8, i64 0}
!8 = !{!"Simple C/C++ TBAA"}
!9 = !{!7, !7, i64 0}
