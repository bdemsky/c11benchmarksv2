target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

define void @fts5MultiIterNext(ptr %0) {
  %2 = getelementptr i8, ptr %0, i64 60
  %3 = load i32, ptr %2, align 4
  %4 = icmp eq i32 %3, 0
  br i1 %4, label %5, label %common.ret

common.ret:                                       ; preds = %5, %1
  ret void

5:                                                ; preds = %1
  call void @fts5SegIterNextFrom(ptr %0)
  br label %common.ret
}

define void @fts5SegIterNextFrom(ptr %0) {
  br label %2

2:                                                ; preds = %7, %1
  %.0 = phi i32 [ 0, %1 ], [ %8, %7 ]
  %3 = call i32 @fts5DlidxIterEof(ptr %0)
  %.not = icmp eq i32 %3, 0
  br i1 %.not, label %4, label %.critedge

4:                                                ; preds = %2
  %5 = call i64 @fts5DlidxIterRowid()
  %6 = icmp slt i64 %5, 0
  br i1 %6, label %7, label %.critedge

7:                                                ; preds = %4
  %8 = load volatile i32, ptr null, align 4
  br label %2

.critedge:                                        ; preds = %4, %2
  %9 = icmp sgt i32 %.0, 0
  call void @llvm.assume(i1 %9)
  ret void
}

define i32 @fts5DlidxIterEof(ptr %0) {
  %2 = getelementptr i8, ptr %0, i64 60
  %3 = load i32, ptr %2, align 4
  %.not = icmp ne i32 %3, 0
  %4 = zext i1 %.not to i32
  ret i32 %4
}

declare i64 @fts5DlidxIterRowid()

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(inaccessiblemem: write)
declare void @llvm.assume(i1 noundef) #0

attributes #0 = { nocallback nofree nosync nounwind willreturn memory(inaccessiblemem: write) }
