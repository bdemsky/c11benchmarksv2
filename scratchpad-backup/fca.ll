; ModuleID = '/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/main0.c'
source_filename = "/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/main0.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

%struct.set_node = type { i32, i32, %struct.list_head }
%struct.list_head = type { ptr, ptr }
%struct.set_head = type { %struct.list_head }
%struct.message_metadata = type { ptr, ptr, ptr, i32 }
%struct.locked_val_msg = type { %struct.combine_message, i32, i32 }
%struct.combine_message = type { ptr, ptr, %struct.message_metadata }
%struct.combiner = type { ptr, ptr }

@tid = dso_local thread_local local_unnamed_addr global i32 0, align 4, !dbg !0
@free_index = dso_local local_unnamed_addr global [33 x i32] zeroinitializer, align 16, !dbg !92
@.str = private unnamed_addr constant [92 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../main.c\00", align 1, !dbg !68
@free_lists = dso_local global [33 x [32 x %struct.set_node]] zeroinitializer, align 16, !dbg !87
@gval = dso_local local_unnamed_addr global i32 0, align 4, !dbg !73
@num_run = dso_local local_unnamed_addr global i32 1, align 4, !dbg !75
@param = dso_local local_unnamed_addr global [33 x i32] zeroinitializer, align 16, !dbg !84
@myset = internal global %struct.set_head zeroinitializer, align 8, !dbg !99
@gtid = dso_local global i32 0, align 4, !dbg !95
@threads = dso_local global [33 x i64] zeroinitializer, align 16, !dbg !77
@0 = private unnamed_addr constant [422 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:162:3 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:101:38 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:64:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:57:2 ] ] ]\00", align 1
@1 = private unnamed_addr constant [422 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:163:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:101:38 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:64:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:57:2 ] ] ]\00", align 1
@2 = private unnamed_addr constant [422 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:167:3 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:101:38 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:64:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:57:2 ] ] ]\00", align 1
@3 = private unnamed_addr constant [207 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:83:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:58:2 ]\00", align 1
@4 = private unnamed_addr constant [207 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:85:7 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:58:2 ]\00", align 1
@5 = private unnamed_addr constant [208 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:86:15 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:58:2 ]\00", align 1
@6 = private unnamed_addr constant [208 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:84:17 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:58:2 ]\00", align 1
@7 = private unnamed_addr constant [207 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:91:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:58:2 ]\00", align 1
@8 = private unnamed_addr constant [17 x i8] c"message_combiner\00", align 1
@9 = private unnamed_addr constant [316 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:162:3 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:101:38 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:64:2 ] ]\00", align 1
@10 = private unnamed_addr constant [316 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:163:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:101:38 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:64:2 ] ]\00", align 1
@11 = private unnamed_addr constant [316 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:167:3 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:101:38 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:64:2 ] ]\00", align 1
@12 = private unnamed_addr constant [23 x i8] c"async_message_combiner\00", align 1
@13 = private unnamed_addr constant [101 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:83:2\00", align 1
@14 = private unnamed_addr constant [101 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:85:7\00", align 1
@15 = private unnamed_addr constant [102 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:86:15\00", align 1
@16 = private unnamed_addr constant [102 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:84:17\00", align 1
@17 = private unnamed_addr constant [101 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:91:2\00", align 1
@18 = private unnamed_addr constant [23 x i8] c"complete_async_message\00", align 1
@19 = private unnamed_addr constant [102 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:76:10\00", align 1
@20 = private unnamed_addr constant [21 x i8] c"async_message_status\00", align 1
@21 = private unnamed_addr constant [210 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:180:35 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:111:9 ]\00", align 1
@22 = private unnamed_addr constant [209 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:192:3 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:111:9 ]\00", align 1
@23 = private unnamed_addr constant [205 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:0 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:118:3 ]\00", align 1
@24 = private unnamed_addr constant [316 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:214:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:244:3 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:118:3 ] ]\00", align 1
@25 = private unnamed_addr constant [316 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:217:7 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:244:3 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:118:3 ] ]\00", align 1
@26 = private unnamed_addr constant [317 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:221:11 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:244:3 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:118:3 ] ]\00", align 1
@27 = private unnamed_addr constant [209 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:257:4 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:118:3 ]\00", align 1
@28 = private unnamed_addr constant [209 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:271:9 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:118:3 ]\00", align 1
@29 = private unnamed_addr constant [210 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:274:12 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:118:3 ]\00", align 1
@30 = private unnamed_addr constant [318 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:213:34 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:131:34 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:121:2 ] ]\00", align 1
@31 = private unnamed_addr constant [317 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:214:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:131:34 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:121:2 ] ]\00", align 1
@32 = private unnamed_addr constant [317 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:217:7 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:131:34 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:121:2 ] ]\00", align 1
@33 = private unnamed_addr constant [318 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:221:11 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:131:34 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:121:2 ] ]\00", align 1
@34 = private unnamed_addr constant [209 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:132:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:121:2 ]\00", align 1
@35 = private unnamed_addr constant [210 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:144:16 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:121:2 ]\00", align 1
@36 = private unnamed_addr constant [210 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:145:14 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:121:2 ]\00", align 1
@37 = private unnamed_addr constant [209 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:149:4 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:121:2 ]\00", align 1
@38 = private unnamed_addr constant [209 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:151:4 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:121:2 ]\00", align 1
@39 = private unnamed_addr constant [21 x i8] c"unlock_work_combiner\00", align 1
@40 = private unnamed_addr constant [99 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:85\00", align 1
@41 = private unnamed_addr constant [98 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../main.c:76:13\00", align 1
@42 = private unnamed_addr constant [524 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:162:3 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:101:38 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:64:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:57:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../main.c:88:3 ] ] ] ]\00", align 1
@43 = private unnamed_addr constant [524 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:163:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:101:38 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:64:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:57:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../main.c:88:3 ] ] ] ]\00", align 1
@44 = private unnamed_addr constant [524 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:167:3 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:101:38 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:64:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:57:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../main.c:88:3 ] ] ] ]\00", align 1
@45 = private unnamed_addr constant [309 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:83:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:58:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../main.c:88:3 ] ]\00", align 1
@46 = private unnamed_addr constant [309 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:85:7 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:58:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../main.c:88:3 ] ]\00", align 1
@47 = private unnamed_addr constant [310 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:86:15 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:58:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../main.c:88:3 ] ]\00", align 1
@48 = private unnamed_addr constant [310 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:84:17 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:58:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../main.c:88:3 ] ]\00", align 1
@49 = private unnamed_addr constant [309 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:91:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c:58:2 @[ /home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../main.c:88:3 ] ]\00", align 1
@50 = private unnamed_addr constant [9 x i8] c"thread_n\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local void @message_combiner(ptr noundef captures(none) %0, ptr noundef initializes((16, 24), (32, 44)) %1) local_unnamed_addr #0 !dbg !114 {
  call void @cds_func_entry(ptr @8), !dbg !121
    #dbg_value(ptr %0, !119, !DIExpression(), !122)
    #dbg_value(ptr %1, !120, !DIExpression(), !122)
  %3 = getelementptr inbounds nuw i8, ptr %1, i64 40, !dbg !121
    #dbg_value(ptr %0, !123, !DIExpression(), !127)
    #dbg_value(ptr %1, !126, !DIExpression(), !127)
  call void @cds_store32(ptr %3), !dbg !129
  store i32 0, ptr %3, align 8, !dbg !129, !tbaa !130
    #dbg_value(ptr %0, !138, !DIExpression(), !143)
    #dbg_value(ptr %1, !141, !DIExpression(), !143)
  %4 = getelementptr inbounds nuw i8, ptr %1, i64 16, !dbg !145
  %5 = getelementptr inbounds nuw i8, ptr %1, i64 32, !dbg !146
  call void @cds_store64(ptr %5), !dbg !147
  store ptr null, ptr %5, align 8, !dbg !147, !tbaa !148
    #dbg_value(ptr %0, !149, !DIExpression(), !156)
    #dbg_value(ptr %4, !154, !DIExpression(), !156)
  call void @cds_store64(ptr %4), !dbg !158
  store ptr null, ptr %4, align 8, !dbg !158, !tbaa !159
  %6 = ptrtoint ptr %4 to i64, !dbg !160
  %7 = call i64 @cds_atomic_exchange64(ptr %0, i64 %6, i32 3, ptr @0), !dbg !160
  %8 = inttoptr i64 %7 to ptr, !dbg !160
    #dbg_value(ptr %8, !155, !DIExpression(), !156)
  call void @cds_atomic_thread_fence(i32 2, ptr @1), !dbg !161
  %9 = getelementptr inbounds nuw i8, ptr %1, i64 24, !dbg !162
  call void @cds_store64(ptr %9), !dbg !163
  store ptr %8, ptr %9, align 8, !dbg !163, !tbaa !164
  %10 = icmp eq i64 %7, 0, !dbg !165
  br i1 %10, label %12, label %11, !dbg !165

11:                                               ; preds = %2
  call void @cds_atomic_store64(ptr %8, i64 %6, i32 3, ptr @2), !dbg !167
  br label %12, !dbg !169

12:                                               ; preds = %11, %2
  %13 = phi ptr [ null, %11 ], [ %4, %2 ], !dbg !156
    #dbg_value(ptr %13, !142, !DIExpression(), !143)
  %14 = icmp eq ptr %13, null, !dbg !170
  br i1 %14, label %16, label %15, !dbg !170

15:                                               ; preds = %12
  tail call fastcc void @unlock_work_combiner(ptr noundef %0, ptr noundef nonnull %13, ptr noundef nonnull %4), !dbg !172
  br label %16, !dbg !172

16:                                               ; preds = %12, %15
    #dbg_value(ptr %0, !173, !DIExpression(), !178)
    #dbg_value(ptr %1, !176, !DIExpression(), !178)
  call void @cds_atomic_store32(ptr %3, i32 1, i32 0, ptr @3), !dbg !180
  %17 = call i64 @cds_atomic_load64(ptr %5, i32 0, ptr @6), !dbg !181
  %18 = icmp eq i64 %17, 0, !dbg !182
  br i1 %18, label %19, label %31, !dbg !183

19:                                               ; preds = %16
  %20 = getelementptr inbounds nuw i8, ptr %0, i64 8
  br label %21, !dbg !183

21:                                               ; preds = %30, %19
  call void @cds_spin_start(), !dbg !184
  %22 = call i64 @cds_atomic_load64(ptr %20, i32 0, ptr @4), !dbg !184
  %23 = icmp eq i64 %22, 0, !dbg !184
  br i1 %23, label %27, label %24, !dbg !184

24:                                               ; preds = %21
  %25 = call i64 @cds_atomic_exchange64(ptr %20, i64 0, i32 0, ptr @5), !dbg !187
    #dbg_value(i64 %25, !177, !DIExpression(), !178)
  %26 = icmp eq i64 %25, 0, !dbg !190
  br i1 %26, label %27, label %31, !dbg !191

27:                                               ; preds = %24, %21
  %28 = call i64 @cds_atomic_load64(ptr %5, i32 0, ptr @6), !dbg !181
    #dbg_value(i64 %28, !177, !DIExpression(), !178)
  %29 = icmp eq i64 %28, 0, !dbg !182
  br i1 %29, label %30, label %31, !dbg !183, !llvm.loop !192

30:                                               ; preds = %27
  call void @cds_spin_block(ptr @40), !dbg !183
  br label %21, !dbg !183, !llvm.loop !192

31:                                               ; preds = %27, %24, %16
  %32 = phi i64 [ %17, %16 ], [ %28, %27 ], [ %25, %24 ]
    #dbg_value(i64 %32, !177, !DIExpression(), !178)
  call void @cds_atomic_thread_fence(i32 2, ptr @7), !dbg !196
  %33 = icmp eq i64 %32, 1, !dbg !197
  br i1 %33, label %36, label %34, !dbg !197

34:                                               ; preds = %31
  %35 = inttoptr i64 %32 to ptr, !dbg !178
    #dbg_value(ptr %35, !177, !DIExpression(), !178)
  tail call fastcc void @unlock_work_combiner(ptr noundef %0, ptr noundef nonnull %35, ptr noundef nonnull %4), !dbg !199
  br label %36, !dbg !199

36:                                               ; preds = %31, %34
  call void @cds_func_exit(ptr @8), !dbg !200
  ret void, !dbg !200
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local void @async_message_combiner(ptr noundef captures(none) %0, ptr noundef initializes((16, 24), (32, 44)) %1) local_unnamed_addr #0 !dbg !124 {
  call void @cds_func_entry(ptr @12), !dbg !201
    #dbg_value(ptr %0, !123, !DIExpression(), !202)
    #dbg_value(ptr %1, !126, !DIExpression(), !202)
  %3 = getelementptr inbounds nuw i8, ptr %1, i64 40, !dbg !201
  call void @cds_store32(ptr %3), !dbg !203
  store i32 0, ptr %3, align 8, !dbg !203, !tbaa !130
    #dbg_value(ptr %0, !138, !DIExpression(), !204)
    #dbg_value(ptr %1, !141, !DIExpression(), !204)
  %4 = getelementptr inbounds nuw i8, ptr %1, i64 16, !dbg !206
  %5 = getelementptr inbounds nuw i8, ptr %1, i64 32, !dbg !207
  call void @cds_store64(ptr %5), !dbg !208
  store ptr null, ptr %5, align 8, !dbg !208, !tbaa !148
    #dbg_value(ptr %0, !149, !DIExpression(), !209)
    #dbg_value(ptr %4, !154, !DIExpression(), !209)
  call void @cds_store64(ptr %4), !dbg !211
  store ptr null, ptr %4, align 8, !dbg !211, !tbaa !159
  %6 = ptrtoint ptr %4 to i64, !dbg !212
  %7 = call i64 @cds_atomic_exchange64(ptr %0, i64 %6, i32 3, ptr @9), !dbg !212
  %8 = inttoptr i64 %7 to ptr, !dbg !212
    #dbg_value(ptr %8, !155, !DIExpression(), !209)
  call void @cds_atomic_thread_fence(i32 2, ptr @10), !dbg !213
  %9 = getelementptr inbounds nuw i8, ptr %1, i64 24, !dbg !214
  call void @cds_store64(ptr %9), !dbg !215
  store ptr %8, ptr %9, align 8, !dbg !215, !tbaa !164
  %10 = icmp eq i64 %7, 0, !dbg !216
  br i1 %10, label %12, label %11, !dbg !216

11:                                               ; preds = %2
  call void @cds_atomic_store64(ptr %8, i64 %6, i32 3, ptr @11), !dbg !217
  br label %12, !dbg !218

12:                                               ; preds = %11, %2
  %13 = phi ptr [ null, %11 ], [ %4, %2 ], !dbg !209
    #dbg_value(ptr %13, !142, !DIExpression(), !204)
  %14 = icmp eq ptr %13, null, !dbg !219
  br i1 %14, label %16, label %15, !dbg !219

15:                                               ; preds = %12
  tail call fastcc void @unlock_work_combiner(ptr noundef %0, ptr noundef nonnull %13, ptr noundef nonnull %4), !dbg !220
  br label %16, !dbg !220

16:                                               ; preds = %12, %15
  call void @cds_func_exit(ptr @12), !dbg !221
  ret void, !dbg !221
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local void @complete_async_message(ptr noundef captures(none) %0, ptr noundef %1) local_unnamed_addr #0 !dbg !174 {
  call void @cds_func_entry(ptr @18), !dbg !222
    #dbg_value(ptr %0, !173, !DIExpression(), !223)
    #dbg_value(ptr %1, !176, !DIExpression(), !223)
  %3 = getelementptr inbounds nuw i8, ptr %1, i64 16, !dbg !222
  %4 = getelementptr inbounds nuw i8, ptr %1, i64 40, !dbg !224
  call void @cds_atomic_store32(ptr %4, i32 1, i32 0, ptr @13), !dbg !225
  %5 = getelementptr inbounds nuw i8, ptr %1, i64 32
  %6 = call i64 @cds_atomic_load64(ptr %5, i32 0, ptr @16), !dbg !226
  %7 = icmp eq i64 %6, 0, !dbg !227
  br i1 %7, label %8, label %20, !dbg !228

8:                                                ; preds = %2
  %9 = getelementptr inbounds nuw i8, ptr %0, i64 8
  br label %10, !dbg !228

10:                                               ; preds = %19, %8
  call void @cds_spin_start(), !dbg !229
  %11 = call i64 @cds_atomic_load64(ptr %9, i32 0, ptr @14), !dbg !229
  %12 = icmp eq i64 %11, 0, !dbg !229
  br i1 %12, label %16, label %13, !dbg !229

13:                                               ; preds = %10
  %14 = call i64 @cds_atomic_exchange64(ptr %9, i64 0, i32 0, ptr @15), !dbg !230
    #dbg_value(i64 %14, !177, !DIExpression(), !223)
  %15 = icmp eq i64 %14, 0, !dbg !231
  br i1 %15, label %16, label %20, !dbg !232

16:                                               ; preds = %13, %10
  %17 = call i64 @cds_atomic_load64(ptr %5, i32 0, ptr @16), !dbg !226
    #dbg_value(i64 %17, !177, !DIExpression(), !223)
  %18 = icmp eq i64 %17, 0, !dbg !227
  br i1 %18, label %19, label %20, !dbg !228, !llvm.loop !233

19:                                               ; preds = %16
  call void @cds_spin_block(ptr @40), !dbg !228
  br label %10, !dbg !228, !llvm.loop !233

20:                                               ; preds = %16, %13, %2
  %21 = phi i64 [ %6, %2 ], [ %17, %16 ], [ %14, %13 ]
    #dbg_value(i64 %21, !177, !DIExpression(), !223)
  call void @cds_atomic_thread_fence(i32 2, ptr @17), !dbg !235
  %22 = icmp eq i64 %21, 1, !dbg !236
  br i1 %22, label %25, label %23, !dbg !236

23:                                               ; preds = %20
  %24 = inttoptr i64 %21 to ptr, !dbg !223
    #dbg_value(ptr %24, !177, !DIExpression(), !223)
  tail call fastcc void @unlock_work_combiner(ptr noundef %0, ptr noundef nonnull %24, ptr noundef nonnull %3), !dbg !237
  br label %25, !dbg !237

25:                                               ; preds = %23, %20
  call void @cds_func_exit(ptr @18), !dbg !238
  ret void, !dbg !238
}

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(argmem: write) uwtable
define dso_local void @init_combiner(ptr noundef writeonly captures(none) initializes((0, 16)) %0) local_unnamed_addr #1 !dbg !239 {
    #dbg_value(ptr %0, !243, !DIExpression(), !244)
  %2 = call ptr @memset(ptr %0, i32 0, i64 16), !dbg !245
  ret void, !dbg !246
}

; Function Attrs: mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(argmem: readwrite) uwtable
define dso_local range(i32 0, 2) i32 @async_message_status(ptr noundef readonly captures(none) %0) local_unnamed_addr #2 !dbg !247 {
  call void @cds_func_entry(ptr @20), !dbg !252
    #dbg_value(ptr %0, !251, !DIExpression(), !253)
  %2 = getelementptr inbounds nuw i8, ptr %0, i64 32, !dbg !252
  %3 = call i64 @cds_atomic_load64(ptr %2, i32 0, ptr @19), !dbg !254
  %4 = icmp eq i64 %3, 0, !dbg !255
  %5 = zext i1 %4 to i32, !dbg !255
  call void @cds_func_exit(ptr @20), !dbg !256
  ret i32 %5, !dbg !256
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #3

; Function Attrs: nounwind sanitize_thread uwtable
define internal fastcc void @unlock_work_combiner(ptr noundef captures(none) %0, ptr noundef %1, ptr noundef %2) unnamed_addr #0 !dbg !257 {
  call void @cds_func_entry(ptr @39)
  %4 = alloca %struct.message_metadata, align 8, !DIAssignID !265
    #dbg_value(ptr %0, !261, !DIExpression(), !266)
    #dbg_value(ptr %1, !262, !DIExpression(), !266)
    #dbg_value(ptr %2, !263, !DIExpression(), !266)
    #dbg_value(i32 poison, !264, !DIExpression(), !266)
    #dbg_assign(i1 poison, !267, !DIExpression(), !265, ptr %4, !DIExpression(), !280)
    #dbg_value(ptr %1, !272, !DIExpression(), !280)
  call void @llvm.lifetime.start.p0(i64 32, ptr nonnull %4) #12, !dbg !282
    #dbg_value(ptr %4, !273, !DIExpression(), !280)
    #dbg_value(i32 0, !274, !DIExpression(), !280)
  br label %5, !dbg !283

5:                                                ; preds = %5, %3
  %6 = phi i1 [ false, %3 ], [ true, %5 ], !dbg !280
  %7 = phi ptr [ %4, %3 ], [ %8, %5 ], !dbg !280
  %8 = phi ptr [ %1, %3 ], [ %10, %5 ]
    #dbg_value(ptr %8, !272, !DIExpression(), !280)
    #dbg_value(ptr %7, !273, !DIExpression(), !280)
    #dbg_value(i32 poison, !274, !DIExpression(), !280)
  %9 = call i64 @cds_atomic_load64(ptr %8, i32 2, ptr @21), !dbg !284
  %10 = inttoptr i64 %9 to ptr, !dbg !284
    #dbg_value(ptr %10, !275, !DIExpression(), !285)
    #dbg_value(ptr %8, !278, !DIExpression(), !286)
  %11 = getelementptr inbounds i8, ptr %8, i64 -16, !dbg !287
    #dbg_value(ptr %11, !277, !DIExpression(), !285)
  %12 = getelementptr inbounds nuw i8, ptr %8, i64 8, !dbg !288
  call void @cds_store64(ptr %12), !dbg !289
  store ptr null, ptr %12, align 8, !dbg !289, !tbaa !164
  call void @cds_load64(ptr %11), !dbg !290
  %13 = load ptr, ptr %11, align 8, !dbg !290, !tbaa !291
  tail call void %13(ptr noundef nonnull %11) #12, !dbg !290
  %14 = getelementptr inbounds nuw i8, ptr %7, i64 16, !dbg !292
  call void @cds_atomic_store64(ptr %14, i64 1, i32 3, ptr @22), !dbg !293
    #dbg_value(ptr %8, !273, !DIExpression(), !280)
    #dbg_value(ptr %10, !272, !DIExpression(), !280)
  %15 = icmp eq i64 %9, 0, !dbg !294
  %16 = or i1 %6, %15, !dbg !295
  br i1 %16, label %17, label %5, !dbg !295

17:                                               ; preds = %5
  call void @llvm.lifetime.end.p0(i64 32, ptr nonnull %4) #12, !dbg !296
    #dbg_value(ptr %8, !262, !DIExpression(), !266)
  %18 = getelementptr inbounds nuw i8, ptr %2, i64 16, !dbg !297
  call void @cds_load64(ptr %18), !dbg !297
  %19 = load ptr, ptr %18, align 8, !dbg !297, !tbaa !299
  %20 = icmp ne ptr %19, null, !dbg !300
  %21 = icmp eq ptr %2, %8
  %22 = or i1 %21, %20, !dbg !301
  br i1 %22, label %58, label %23, !dbg !301

23:                                               ; preds = %17
    #dbg_value(ptr %0, !302, !DIExpression(), !319)
    #dbg_value(ptr %2, !308, !DIExpression(), !319)
    #dbg_value(ptr %2, !310, !DIExpression(), !322)
  %24 = getelementptr inbounds i8, ptr %2, i64 -16, !dbg !323
    #dbg_value(ptr %24, !309, !DIExpression(), !319)
  call void @cds_load64(ptr %24), !dbg !324
  %25 = load ptr, ptr %24, align 8, !dbg !324, !tbaa !291
  tail call void %25(ptr noundef nonnull %24) #12, !dbg !324
  call void @cds_store64(ptr %18), !dbg !325
  store ptr inttoptr (i64 1 to ptr), ptr %18, align 8, !dbg !325, !tbaa !299
  %26 = getelementptr inbounds nuw i8, ptr %2, i64 8, !dbg !326
  call void @cds_load64(ptr %26), !dbg !326
  %27 = load ptr, ptr %26, align 8, !dbg !326, !tbaa !164
    #dbg_value(ptr %27, !312, !DIExpression(), !319)
  %28 = icmp eq ptr %27, null, !dbg !327
  %29 = call i64 @cds_atomic_load64(ptr %2, i32 2, ptr @23), !dbg !328
  br i1 %28, label %30, label %42, !dbg !327

30:                                               ; preds = %23
    #dbg_value(ptr %0, !329, !DIExpression(), !339)
    #dbg_value(ptr %2, !334, !DIExpression(), !339)
    #dbg_value(i64 %29, !335, !DIExpression(), !339)
  call void @cds_atomic_thread_fence(i32 4, ptr @24), !dbg !342
  %31 = icmp eq i64 %29, 0, !dbg !343
  br i1 %31, label %32, label %58, !dbg !343

32:                                               ; preds = %30
    #dbg_value(ptr %2, !336, !DIExpression(), !344)
  %33 = ptrtoint ptr %2 to i64, !dbg !345
  %34 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 %33, i64 0, i32 0, i32 0, ptr @25), !dbg !345
  %35 = icmp eq i64 %34, %33, !dbg !345
  %36 = insertvalue { i64, i1 } undef, i64 %34, 0, !dbg !345
  %37 = insertvalue { i64, i1 } %36, i1 %35, 1, !dbg !345
  %38 = extractvalue { i64, i1 } %37, 1, !dbg !345
  br i1 %38, label %58, label %39, !dbg !345

39:                                               ; preds = %32
  %40 = call i64 @cds_atomic_load64(ptr %2, i32 2, ptr @26), !dbg !347
    #dbg_value(i64 %40, !335, !DIExpression(), !339)
  %41 = trunc i64 %40 to i32, !dbg !349
  tail call void @__VERIFIER_assume(i32 noundef %41) #12, !dbg !350
  br label %58

42:                                               ; preds = %23
    #dbg_value(i64 %29, !313, !DIExpression(), !351)
  %43 = trunc i64 %29 to i32, !dbg !352
  tail call void @__VERIFIER_assume(i32 noundef %43) #12, !dbg !353
  %44 = icmp eq i64 %29, 0, !dbg !354
  br i1 %44, label %46, label %45, !dbg !354

45:                                               ; preds = %42
  call void @cds_atomic_store64(ptr %27, i64 %29, i32 3, ptr @27), !dbg !355
  br label %58, !dbg !357

46:                                               ; preds = %42
  call void @cds_store64(ptr %27), !dbg !358
  store ptr null, ptr %27, align 8, !dbg !358, !tbaa !159
    #dbg_value(ptr %2, !316, !DIExpression(), !359)
  %47 = ptrtoint ptr %2 to i64, !dbg !360
  %48 = ptrtoint ptr %27 to i64, !dbg !360
  %49 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 %47, i64 %48, i32 3, i32 0, ptr @28), !dbg !360
  %50 = icmp eq i64 %49, %47, !dbg !360
  %51 = insertvalue { i64, i1 } undef, i64 %49, 0, !dbg !360
  %52 = insertvalue { i64, i1 } %51, i1 %50, 1, !dbg !360
  %53 = extractvalue { i64, i1 } %52, 1, !dbg !360
  br i1 %53, label %58, label %54, !dbg !362

54:                                               ; preds = %46
  %55 = call i64 @cds_atomic_load64(ptr %2, i32 2, ptr @29), !dbg !363
  %56 = inttoptr i64 %55 to ptr, !dbg !363
    #dbg_value(ptr %56, !313, !DIExpression(), !351)
  %57 = trunc i64 %55 to i32, !dbg !365
  tail call void @__VERIFIER_assume(i32 noundef %57) #12, !dbg !366
  call void @cds_store64(ptr %27), !dbg !367
  store ptr %56, ptr %27, align 8, !dbg !367, !tbaa !159
  br label %58, !dbg !368

58:                                               ; preds = %54, %46, %45, %39, %32, %30, %17
    #dbg_value(ptr %0, !369, !DIExpression(), !379)
    #dbg_value(ptr %8, !374, !DIExpression(), !379)
    #dbg_value(ptr %0, !329, !DIExpression(), !381)
    #dbg_value(ptr %8, !334, !DIExpression(), !381)
  %59 = call i64 @cds_atomic_load64(ptr %8, i32 2, ptr @30), !dbg !383
  %60 = inttoptr i64 %59 to ptr, !dbg !383
    #dbg_value(ptr %60, !335, !DIExpression(), !381)
  call void @cds_atomic_thread_fence(i32 4, ptr @31), !dbg !384
  %61 = icmp eq i64 %59, 0, !dbg !385
  br i1 %61, label %62, label %73, !dbg !385

62:                                               ; preds = %58
    #dbg_value(ptr %8, !336, !DIExpression(), !386)
  %63 = ptrtoint ptr %8 to i64, !dbg !387
  %64 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 %63, i64 0, i32 0, i32 0, ptr @32), !dbg !387
  %65 = icmp eq i64 %64, %63, !dbg !387
  %66 = insertvalue { i64, i1 } undef, i64 %64, 0, !dbg !387
  %67 = insertvalue { i64, i1 } %66, i1 %65, 1, !dbg !387
  %68 = extractvalue { i64, i1 } %67, 1, !dbg !387
  br i1 %68, label %73, label %69, !dbg !387

69:                                               ; preds = %62
  %70 = call i64 @cds_atomic_load64(ptr %8, i32 2, ptr @33), !dbg !388
  %71 = inttoptr i64 %70 to ptr, !dbg !388
    #dbg_value(ptr %71, !335, !DIExpression(), !381)
  %72 = trunc i64 %70 to i32, !dbg !389
  tail call void @__VERIFIER_assume(i32 noundef %72) #12, !dbg !390
  br label %73

73:                                               ; preds = %69, %62, %58
  %74 = phi ptr [ %60, %58 ], [ %71, %69 ], [ null, %62 ], !dbg !381
    #dbg_value(ptr %74, !335, !DIExpression(), !381)
    #dbg_value(ptr %74, !375, !DIExpression(), !379)
  %75 = getelementptr inbounds nuw i8, ptr %8, i64 16, !dbg !391
  call void @cds_atomic_store64(ptr %75, i64 1, i32 3, ptr @34), !dbg !392
  %76 = icmp eq ptr %74, null, !dbg !393
  br i1 %76, label %92, label %77, !dbg !393

77:                                               ; preds = %73, %82
  %78 = phi ptr [ %84, %82 ], [ %74, %73 ]
    #dbg_value(ptr %78, !376, !DIExpression(), !394)
  %79 = getelementptr inbounds nuw i8, ptr %78, i64 24, !dbg !395
  %80 = call i32 @cds_atomic_load32(ptr %79, i32 0, ptr @35), !dbg !398
  %81 = icmp eq i32 %80, 0, !dbg !399
  br i1 %81, label %82, label %86, !dbg !400

82:                                               ; preds = %77
  %83 = call i64 @cds_atomic_load64(ptr %78, i32 2, ptr @36), !dbg !401
  %84 = inttoptr i64 %83 to ptr, !dbg !401
    #dbg_value(ptr %84, !376, !DIExpression(), !394)
  %85 = icmp eq i64 %83, 0, !dbg !402
  br i1 %85, label %89, label %77, !dbg !403, !llvm.loop !404

86:                                               ; preds = %77
  %87 = getelementptr inbounds nuw i8, ptr %78, i64 16, !dbg !406
  %88 = ptrtoint ptr %74 to i64, !dbg !409
  call void @cds_atomic_store64(ptr %87, i64 %88, i32 3, ptr @37), !dbg !409
  br label %92, !dbg !410

89:                                               ; preds = %82
  %90 = getelementptr inbounds nuw i8, ptr %0, i64 8, !dbg !411
  %91 = ptrtoint ptr %74 to i64, !dbg !413
  call void @cds_atomic_store64(ptr %90, i64 %91, i32 3, ptr @38), !dbg !413
  br label %92

92:                                               ; preds = %73, %86, %89
  call void @cds_func_exit(ptr @39), !dbg !414
  ret void, !dbg !414
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #3

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(argmem: write) uwtable
define dso_local void @set_init(ptr noundef %0) local_unnamed_addr #1 !dbg !415 {
    #dbg_value(ptr %0, !420, !DIExpression(), !421)
    #dbg_value(ptr %0, !422, !DIExpression(), !427)
  call void @cds_store64(ptr %0), !dbg !429
  store ptr %0, ptr %0, align 8, !dbg !429, !tbaa !430
  %2 = getelementptr inbounds nuw i8, ptr %0, i64 8, !dbg !433
  call void @cds_store64(ptr %2), !dbg !434
  store ptr %0, ptr %2, align 8, !dbg !434, !tbaa !435
  ret void, !dbg !436
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef zeroext i1 @set_insert(ptr noundef %0, i32 noundef %1, i32 noundef %2) local_unnamed_addr #0 !dbg !437 {
    #dbg_value(ptr %0, !442, !DIExpression(), !446)
    #dbg_value(i32 %1, !443, !DIExpression(), !446)
    #dbg_value(i32 %2, !444, !DIExpression(), !446)
  call void @cds_load32(ptr %0), !dbg !447
  %4 = load i32, ptr %0, align 8, !dbg !447, !tbaa !449
  %5 = icmp ne i32 %1, %4, !dbg !451
  br i1 %5, label %6, label %23, !dbg !451

6:                                                ; preds = %3
    #dbg_value(i32 %1, !452, !DIExpression(), !459)
    #dbg_value(i32 %2, !457, !DIExpression(), !459)
  %7 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid), !dbg !461
  call void @cds_load32(ptr %7), !dbg !461
  %8 = load i32, ptr %7, align 4, !dbg !461, !tbaa !466
    #dbg_value(i32 %8, !458, !DIExpression(), !459)
  %9 = sext i32 %8 to i64, !dbg !467
  %10 = getelementptr inbounds [33 x i32], ptr @free_index, i64 0, i64 %9, !dbg !467
  call void @cds_load32(ptr %10), !dbg !467
  %11 = load i32, ptr %10, align 4, !dbg !467, !tbaa !466
  %12 = icmp ult i32 %11, 32, !dbg !467
  tail call void @model_assert(i1 noundef zeroext %12, ptr noundef nonnull @.str, i32 noundef 40) #12, !dbg !467
  %13 = load i32, ptr %10, align 4, !dbg !468, !tbaa !466
  %14 = zext i32 %13 to i64, !dbg !469
  %15 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %9, i64 %14, !dbg !469
  call void @cds_store32(ptr %15), !dbg !470
  store i32 %1, ptr %15, align 8, !dbg !470, !tbaa !449
  %16 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %9, i64 %14, i32 1, !dbg !471
  call void @cds_store32(ptr %16), !dbg !472
  store i32 %2, ptr %16, align 4, !dbg !472, !tbaa !473
  %17 = add i32 %13, 1, !dbg !474
  call void @cds_store32(ptr %10), !dbg !474
  store i32 %17, ptr %10, align 4, !dbg !474, !tbaa !466
    #dbg_value(ptr %15, !445, !DIExpression(), !446)
  %18 = getelementptr inbounds nuw i8, ptr %15, i64 8, !dbg !475
  %19 = getelementptr inbounds nuw i8, ptr %0, i64 8, !dbg !476
    #dbg_value(ptr %18, !477, !DIExpression(), !483)
    #dbg_value(ptr %19, !482, !DIExpression(), !483)
  %20 = getelementptr inbounds nuw i8, ptr %0, i64 16, !dbg !485
  %21 = load ptr, ptr %20, align 8, !dbg !485, !tbaa !435
    #dbg_value(ptr %18, !486, !DIExpression(), !493)
    #dbg_value(ptr %21, !491, !DIExpression(), !493)
    #dbg_value(ptr %19, !492, !DIExpression(), !493)
  call void @cds_store64(ptr %20), !dbg !495
  store ptr %18, ptr %20, align 8, !dbg !495, !tbaa !435
  call void @cds_store64(ptr %18), !dbg !496
  store ptr %19, ptr %18, align 8, !dbg !496, !tbaa !430
  %22 = getelementptr inbounds nuw i8, ptr %15, i64 16, !dbg !497
  call void @cds_store64(ptr %22), !dbg !498
  store ptr %21, ptr %22, align 8, !dbg !498, !tbaa !435
  call void @cds_store64(ptr %21), !dbg !499
  store ptr %18, ptr %21, align 8, !dbg !499, !tbaa !430
  br label %23

23:                                               ; preds = %3, %6
  ret i1 %5, !dbg !500
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef nonnull ptr @new_node(i32 noundef %0, i32 noundef %1) local_unnamed_addr #0 !dbg !453 {
    #dbg_value(i32 %0, !452, !DIExpression(), !501)
    #dbg_value(i32 %1, !457, !DIExpression(), !501)
  %3 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid), !dbg !502
  call void @cds_load32(ptr %3), !dbg !502
  %4 = load i32, ptr %3, align 4, !dbg !502, !tbaa !466
    #dbg_value(i32 %4, !458, !DIExpression(), !501)
  %5 = sext i32 %4 to i64, !dbg !504
  %6 = getelementptr inbounds [33 x i32], ptr @free_index, i64 0, i64 %5, !dbg !504
  call void @cds_load32(ptr %6), !dbg !504
  %7 = load i32, ptr %6, align 4, !dbg !504, !tbaa !466
  %8 = icmp ult i32 %7, 32, !dbg !504
  tail call void @model_assert(i1 noundef zeroext %8, ptr noundef nonnull @.str, i32 noundef 40) #12, !dbg !504
  %9 = load i32, ptr %6, align 4, !dbg !505, !tbaa !466
  %10 = zext i32 %9 to i64, !dbg !506
  %11 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %5, i64 %10, !dbg !506
  call void @cds_store32(ptr %11), !dbg !507
  store i32 %0, ptr %11, align 8, !dbg !507, !tbaa !449
  %12 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %5, i64 %10, i32 1, !dbg !508
  call void @cds_store32(ptr %12), !dbg !509
  store i32 %1, ptr %12, align 4, !dbg !509, !tbaa !473
  %13 = add i32 %9, 1, !dbg !510
  call void @cds_store32(ptr %6), !dbg !510
  store i32 %13, ptr %6, align 4, !dbg !510, !tbaa !466
  ret ptr %11, !dbg !511
}

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: readwrite, inaccessiblemem: none) uwtable
define dso_local noundef zeroext i1 @set_delete(ptr noundef captures(none) %0, i32 noundef %1) local_unnamed_addr #4 !dbg !512 {
    #dbg_value(ptr %0, !516, !DIExpression(), !518)
    #dbg_value(i32 %1, !517, !DIExpression(), !518)
  call void @cds_load32(ptr %0), !dbg !519
  %3 = load i32, ptr %0, align 8, !dbg !519, !tbaa !449
  %4 = icmp eq i32 %1, %3, !dbg !521
  br i1 %4, label %5, label %11, !dbg !521

5:                                                ; preds = %2
  %6 = getelementptr inbounds nuw i8, ptr %0, i64 8, !dbg !522
    #dbg_value(ptr %6, !523, !DIExpression(), !526)
  %7 = getelementptr inbounds nuw i8, ptr %0, i64 16, !dbg !528
  %8 = load ptr, ptr %7, align 8, !dbg !528, !tbaa !435
  %9 = load ptr, ptr %6, align 8, !dbg !529, !tbaa !430
    #dbg_value(ptr %8, !530, !DIExpression(), !534)
    #dbg_value(ptr %9, !533, !DIExpression(), !534)
  %10 = getelementptr inbounds nuw i8, ptr %9, i64 8, !dbg !536
  call void @cds_store64(ptr %10), !dbg !537
  store ptr %8, ptr %10, align 8, !dbg !537, !tbaa !435
  call void @cds_store64(ptr %8), !dbg !538
  store ptr %9, ptr %8, align 8, !dbg !538, !tbaa !430
  call void @cds_store64(ptr %6), !dbg !539
  store ptr inttoptr (i64 1638 to ptr), ptr %6, align 8, !dbg !539, !tbaa !430
  call void @cds_store64(ptr %7), !dbg !540
  store ptr inttoptr (i64 3735928559 to ptr), ptr %7, align 8, !dbg !540, !tbaa !435
  br label %11, !dbg !541

11:                                               ; preds = %2, %5
  ret i1 %4, !dbg !542
}

; Function Attrs: nofree norecurse nosync nounwind sanitize_thread memory(read, inaccessiblemem: none) uwtable
define dso_local noundef zeroext i1 @set_contains(ptr noundef readonly captures(address) %0, i32 noundef %1) local_unnamed_addr #5 !dbg !543 {
    #dbg_value(ptr %0, !547, !DIExpression(), !557)
    #dbg_value(i32 %1, !548, !DIExpression(), !557)
    #dbg_value(i32 %1, !549, !DIExpression(), !557)
    #dbg_value(ptr poison, !550, !DIExpression(DW_OP_constu, 8, DW_OP_minus, DW_OP_stack_value), !557)
  br label %3, !dbg !558

3:                                                ; preds = %11, %2
  %4 = phi ptr [ %0, %2 ], [ %5, %11 ]
  call void @cds_load64(ptr %4), !dbg !558
  %5 = load ptr, ptr %4, align 8, !dbg !558, !tbaa !559
    #dbg_value(ptr %5, !550, !DIExpression(DW_OP_constu, 8, DW_OP_minus, DW_OP_stack_value), !557)
  %6 = icmp eq ptr %5, %0, !dbg !560
  br i1 %6, label %13, label %7, !dbg !558

7:                                                ; preds = %3
  %8 = getelementptr inbounds i8, ptr %5, i64 -8, !dbg !558
    #dbg_value(ptr %8, !550, !DIExpression(), !557)
  call void @cds_load32(ptr %8), !dbg !561
  %9 = load i32, ptr %8, align 8, !dbg !561, !tbaa !449
  %10 = icmp eq i32 %9, %1, !dbg !564
  br i1 %10, label %13, label %11, !dbg !564

11:                                               ; preds = %7
  %12 = icmp sgt i32 %9, %1, !dbg !565
  br i1 %12, label %13, label %3, !dbg !565, !llvm.loop !567

13:                                               ; preds = %3, %11, %7
  %14 = phi i1 [ true, %7 ], [ false, %11 ], [ false, %3 ], !dbg !557
  ret i1 %14, !dbg !569
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef zeroext i1 @set_add(ptr noundef %0, i32 noundef %1) local_unnamed_addr #0 !dbg !570 {
    #dbg_value(ptr %0, !572, !DIExpression(), !583)
    #dbg_value(i32 %1, !573, !DIExpression(), !583)
    #dbg_value(i32 %1, !574, !DIExpression(), !583)
    #dbg_value(ptr poison, !575, !DIExpression(DW_OP_constu, 8, DW_OP_minus, DW_OP_stack_value), !583)
  br label %3, !dbg !584

3:                                                ; preds = %7, %2
  %4 = phi ptr [ %0, %2 ], [ %5, %7 ]
  call void @cds_load64(ptr %4), !dbg !584
  %5 = load ptr, ptr %4, align 8, !dbg !584, !tbaa !559
    #dbg_value(ptr %5, !575, !DIExpression(DW_OP_constu, 8, DW_OP_minus, DW_OP_stack_value), !583)
  %6 = icmp eq ptr %5, %0, !dbg !585
  br i1 %6, label %13, label %7, !dbg !584

7:                                                ; preds = %3
  %8 = getelementptr inbounds i8, ptr %5, i64 -8, !dbg !584
    #dbg_value(ptr %8, !575, !DIExpression(), !583)
  call void @cds_load32(ptr %8), !dbg !586
  %9 = load i32, ptr %8, align 8, !dbg !586, !tbaa !449
  %10 = icmp slt i32 %9, %1, !dbg !589
  br i1 %10, label %3, label %11, !dbg !589, !llvm.loop !590

11:                                               ; preds = %7
    #dbg_value(ptr %5, !442, !DIExpression(DW_OP_constu, 8, DW_OP_minus, DW_OP_stack_value), !592)
    #dbg_value(i32 %1, !443, !DIExpression(), !592)
    #dbg_value(i32 %1, !444, !DIExpression(), !592)
  %12 = icmp eq i32 %1, %9, !dbg !594
  br i1 %12, label %30, label %13, !dbg !594

13:                                               ; preds = %3, %11
  %14 = phi ptr [ %5, %11 ], [ %0, %3 ]
  %15 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid), !dbg !583
  call void @cds_load32(ptr %15), !dbg !583
  %16 = load i32, ptr %15, align 4, !dbg !583, !tbaa !466
  %17 = sext i32 %16 to i64, !dbg !583
  %18 = getelementptr inbounds [33 x i32], ptr @free_index, i64 0, i64 %17, !dbg !583
  call void @cds_load32(ptr %18), !dbg !583
  %19 = load i32, ptr %18, align 4, !dbg !583, !tbaa !466
  %20 = icmp ult i32 %19, 32, !dbg !583
  tail call void @model_assert(i1 noundef zeroext %20, ptr noundef nonnull @.str, i32 noundef 40) #12, !dbg !583
  %21 = load i32, ptr %18, align 4, !dbg !583, !tbaa !466
  %22 = zext i32 %21 to i64, !dbg !583
  %23 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %17, i64 %22, !dbg !583
  call void @cds_store32(ptr %23), !dbg !583
  store i32 %1, ptr %23, align 8, !dbg !583, !tbaa !449
  %24 = getelementptr inbounds [33 x [32 x %struct.set_node]], ptr @free_lists, i64 0, i64 %17, i64 %22, i32 1, !dbg !583
  call void @cds_store32(ptr %24), !dbg !583
  store i32 %1, ptr %24, align 4, !dbg !583, !tbaa !473
  %25 = add i32 %21, 1, !dbg !583
  call void @cds_store32(ptr %18), !dbg !583
  store i32 %25, ptr %18, align 4, !dbg !583, !tbaa !466
  %26 = getelementptr inbounds nuw i8, ptr %23, i64 8, !dbg !583
  %27 = getelementptr inbounds nuw i8, ptr %14, i64 8, !dbg !583
  %28 = load ptr, ptr %27, align 8, !dbg !583, !tbaa !435
  call void @cds_store64(ptr %27), !dbg !583
  store ptr %26, ptr %27, align 8, !dbg !583, !tbaa !435
  call void @cds_store64(ptr %26), !dbg !583
  store ptr %14, ptr %26, align 8, !dbg !583, !tbaa !430
  %29 = getelementptr inbounds nuw i8, ptr %23, i64 16, !dbg !583
  call void @cds_store64(ptr %29), !dbg !583
  store ptr %28, ptr %29, align 8, !dbg !583, !tbaa !435
  call void @cds_store64(ptr %28), !dbg !583
  store ptr %26, ptr %28, align 8, !dbg !583, !tbaa !430
  br label %30, !dbg !595

30:                                               ; preds = %13, %11
  %31 = phi i1 [ false, %11 ], [ true, %13 ], !dbg !583
  ret i1 %31, !dbg !595
}

; Function Attrs: nofree norecurse nosync nounwind sanitize_thread memory(readwrite, inaccessiblemem: none) uwtable
define dso_local noundef zeroext i1 @set_remove(ptr noundef readonly captures(address) %0, i32 noundef %1) local_unnamed_addr #6 !dbg !596 {
    #dbg_value(ptr %0, !598, !DIExpression(), !608)
    #dbg_value(i32 %1, !599, !DIExpression(), !608)
    #dbg_value(i32 %1, !600, !DIExpression(), !608)
    #dbg_value(ptr poison, !601, !DIExpression(DW_OP_constu, 8, DW_OP_minus, DW_OP_stack_value), !608)
  br label %3, !dbg !609

3:                                                ; preds = %7, %2
  %4 = phi ptr [ %0, %2 ], [ %5, %7 ]
  call void @cds_load64(ptr %4), !dbg !609
  %5 = load ptr, ptr %4, align 8, !dbg !609, !tbaa !559
    #dbg_value(ptr %5, !601, !DIExpression(DW_OP_constu, 8, DW_OP_minus, DW_OP_stack_value), !608)
  %6 = icmp eq ptr %5, %0, !dbg !610
  br i1 %6, label %18, label %7, !dbg !609

7:                                                ; preds = %3
  %8 = getelementptr inbounds i8, ptr %5, i64 -8, !dbg !609
    #dbg_value(ptr %8, !601, !DIExpression(), !608)
  call void @cds_load32(ptr %8), !dbg !611
  %9 = load i32, ptr %8, align 8, !dbg !611, !tbaa !449
  %10 = icmp slt i32 %9, %1, !dbg !614
  br i1 %10, label %3, label %11, !dbg !614, !llvm.loop !615

11:                                               ; preds = %7
    #dbg_value(ptr %5, !516, !DIExpression(DW_OP_constu, 8, DW_OP_minus, DW_OP_stack_value), !617)
    #dbg_value(i32 %1, !517, !DIExpression(), !617)
  %12 = icmp eq i32 %1, %9, !dbg !619
  br i1 %12, label %13, label %18, !dbg !619

13:                                               ; preds = %11
    #dbg_value(ptr %5, !523, !DIExpression(), !620)
  %14 = getelementptr inbounds nuw i8, ptr %5, i64 8, !dbg !622
  %15 = load ptr, ptr %14, align 8, !dbg !622, !tbaa !435
  %16 = load ptr, ptr %5, align 8, !dbg !623, !tbaa !430
    #dbg_value(ptr %15, !530, !DIExpression(), !624)
    #dbg_value(ptr %16, !533, !DIExpression(), !624)
  %17 = getelementptr inbounds nuw i8, ptr %16, i64 8, !dbg !626
  call void @cds_store64(ptr %17), !dbg !627
  store ptr %15, ptr %17, align 8, !dbg !627, !tbaa !435
  call void @cds_store64(ptr %15), !dbg !628
  store ptr %16, ptr %15, align 8, !dbg !628, !tbaa !430
  call void @cds_store64(ptr %5), !dbg !629
  store ptr inttoptr (i64 1638 to ptr), ptr %5, align 8, !dbg !629, !tbaa !430
  call void @cds_store64(ptr %14), !dbg !630
  store ptr inttoptr (i64 3735928559 to ptr), ptr %14, align 8, !dbg !630, !tbaa !435
  br label %18, !dbg !631

18:                                               ; preds = %3, %13, %11
  %19 = phi i1 [ false, %11 ], [ true, %13 ], [ false, %3 ], !dbg !608
  ret i1 %19, !dbg !632
}

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: none, inaccessiblemem: none) uwtable
define dso_local void @set_thread_num(i32 noundef %0) local_unnamed_addr #7 !dbg !633 {
    #dbg_value(i32 %0, !637, !DIExpression(), !638)
  %2 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid), !dbg !639
  call void @cds_store32(ptr %2), !dbg !640
  store i32 %0, ptr %2, align 4, !dbg !640, !tbaa !466
  ret void, !dbg !641
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare nonnull ptr @llvm.threadlocal.address.p0(ptr nonnull) #8

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(read, argmem: none, inaccessiblemem: none) uwtable
define dso_local i32 @get_thread_num() local_unnamed_addr #9 !dbg !462 {
  %1 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid), !dbg !642
  call void @cds_load32(ptr %1), !dbg !642
  %2 = load i32, ptr %1, align 4, !dbg !642, !tbaa !466
  ret i32 %2, !dbg !643
}

declare !dbg !644 void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #10

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local void @init() local_unnamed_addr #0 !dbg !650 {
  call void @cds_store32(ptr @param), !dbg !658
  store i32 0, ptr @param, align 16, !dbg !658, !tbaa !466
    #dbg_value(i32 1, !654, !DIExpression(), !659)
  br label %2, !dbg !660

1:                                                ; preds = %2
    #dbg_value(ptr @myset, !420, !DIExpression(), !661)
    #dbg_value(ptr @myset, !422, !DIExpression(), !663)
  call void @cds_store64(ptr @myset), !dbg !665
  store ptr @myset, ptr @myset, align 8, !dbg !665, !tbaa !430
  call void @cds_store64(ptr getelementptr inbounds nuw (i8, ptr @myset, i64 8)), !dbg !666
  store ptr @myset, ptr getelementptr inbounds nuw (i8, ptr @myset, i64 8), align 8, !dbg !666, !tbaa !435
    #dbg_value(i32 0, !656, !DIExpression(), !667)
  br label %9, !dbg !668

2:                                                ; preds = %0, %2
  %3 = phi i64 [ 1, %0 ], [ %6, %2 ]
    #dbg_value(i64 %3, !654, !DIExpression(), !659)
  %4 = getelementptr inbounds nuw [33 x i32], ptr @param, i64 0, i64 %3, !dbg !669
  %5 = trunc nuw nsw i64 %3 to i32, !dbg !671
  call void @cds_store32(ptr %4), !dbg !671
  store i32 %5, ptr %4, align 4, !dbg !671, !tbaa !466
  %6 = add nuw nsw i64 %3, 1, !dbg !672
    #dbg_value(i64 %6, !654, !DIExpression(), !659)
  %7 = icmp eq i64 %6, 3, !dbg !673
  br i1 %7, label %1, label %2, !dbg !660, !llvm.loop !674

8:                                                ; preds = %9
  ret void, !dbg !676

9:                                                ; preds = %1, %9
  %10 = phi i32 [ 0, %1 ], [ %13, %9 ]
    #dbg_value(i32 %10, !656, !DIExpression(), !667)
  %11 = sub nsw i32 0, %10, !dbg !677
  %12 = tail call zeroext i1 @set_add(ptr noundef nonnull @myset, i32 noundef %11), !dbg !679
  %13 = add nuw nsw i32 %10, 1, !dbg !680
    #dbg_value(i32 %13, !656, !DIExpression(), !667)
  %14 = icmp eq i32 %10, 0, !dbg !681
  br i1 %14, label %9, label %8, !dbg !668, !llvm.loop !682
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local void @add_set(ptr noundef captures(none) %0) #0 !dbg !684 {
    #dbg_value(ptr %0, !686, !DIExpression(), !688)
    #dbg_value(ptr %0, !687, !DIExpression(), !688)
  %2 = getelementptr inbounds nuw i8, ptr %0, i64 48, !dbg !689
  call void @cds_load32(ptr %2), !dbg !689
  %3 = load i32, ptr %2, align 8, !dbg !689, !tbaa !690
  %4 = tail call zeroext i1 @set_add(ptr noundef nonnull @myset, i32 noundef %3), !dbg !692
  %5 = getelementptr inbounds nuw i8, ptr %0, i64 52, !dbg !693
  %6 = load i32, ptr %5, align 4, !dbg !694, !tbaa !695
  %7 = add nsw i32 %6, 1, !dbg !694
  call void @cds_store32(ptr %5), !dbg !694
  store i32 %7, ptr %5, align 4, !dbg !694, !tbaa !695
  ret void, !dbg !696
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noalias noundef ptr @thread_n(ptr noundef captures(none) %0) #0 !dbg !697 {
  call void @cds_func_entry(ptr @50)
  %2 = alloca %struct.locked_val_msg, align 8, !DIAssignID !709
    #dbg_assign(i1 poison, !706, !DIExpression(), !709, ptr %2, !DIExpression(), !710)
    #dbg_value(ptr %0, !701, !DIExpression(), !711)
  %3 = call i32 @cds_atomic_fetch_add32(ptr @gtid, i32 1, i32 5, ptr @41), !dbg !712
    #dbg_value(i32 %3, !702, !DIExpression(), !711)
    #dbg_value(i32 %3, !637, !DIExpression(), !713)
  %4 = tail call align 4 ptr @llvm.threadlocal.address.p0(ptr align 4 @tid), !dbg !715
  call void @cds_store32(ptr %4), !dbg !716
  store i32 %3, ptr %4, align 4, !dbg !716, !tbaa !466
    #dbg_value(ptr %0, !703, !DIExpression(), !711)
    #dbg_value(i32 0, !704, !DIExpression(), !717)
  call void @cds_load32(ptr @num_run), !dbg !718
  %5 = load i32, ptr @num_run, align 4, !dbg !718, !tbaa !466
  %6 = icmp sgt i32 %5, 0, !dbg !719
  br i1 %6, label %7, label %17, !dbg !720

7:                                                ; preds = %1
  %8 = getelementptr inbounds nuw i8, ptr %2, i64 8
  %9 = getelementptr inbounds nuw i8, ptr %2, i64 52
  %10 = getelementptr inbounds nuw i8, ptr %2, i64 48
  %11 = getelementptr inbounds nuw i8, ptr %2, i64 40
  %12 = getelementptr inbounds nuw i8, ptr %2, i64 16
  %13 = getelementptr inbounds nuw i8, ptr %2, i64 32
  %14 = ptrtoint ptr %12 to i64
  %15 = getelementptr inbounds nuw i8, ptr %2, i64 24
  %16 = getelementptr inbounds nuw i8, ptr %0, i64 8
  br label %18, !dbg !720

17:                                               ; preds = %47, %1
  call void @cds_func_exit(ptr @50), !dbg !721
  ret ptr null, !dbg !721

18:                                               ; preds = %7, %47
  %19 = phi i32 [ 0, %7 ], [ %50, %47 ]
    #dbg_value(i32 %19, !704, !DIExpression(), !717)
  call void @llvm.lifetime.start.p0(i64 56, ptr nonnull %2) #12, !dbg !722
  store ptr @myset, ptr %8, align 8, !dbg !723, !tbaa !724, !DIAssignID !725
    #dbg_assign(ptr @myset, !706, !DIExpression(DW_OP_LLVM_fragment, 64, 64), !725, ptr %8, !DIExpression(), !710)
  store i32 0, ptr %9, align 4, !dbg !726, !tbaa !695, !DIAssignID !727
    #dbg_assign(i32 0, !706, !DIExpression(DW_OP_LLVM_fragment, 416, 32), !727, ptr %9, !DIExpression(), !710)
  call void @cds_load32(ptr %4), !dbg !728
  %20 = load i32, ptr %4, align 4, !dbg !728, !tbaa !466
  store i32 %20, ptr %10, align 8, !dbg !729, !tbaa !690, !DIAssignID !730
    #dbg_assign(i32 %20, !706, !DIExpression(DW_OP_LLVM_fragment, 384, 32), !730, ptr %10, !DIExpression(), !710)
  call void @cds_store64(ptr %2), !dbg !731
  store ptr @add_set, ptr %2, align 8, !dbg !731, !tbaa !732, !DIAssignID !733
    #dbg_assign(ptr @add_set, !706, !DIExpression(DW_OP_LLVM_fragment, 0, 64), !733, ptr %2, !DIExpression(), !710)
    #dbg_value(ptr %0, !119, !DIExpression(), !734)
    #dbg_value(ptr %2, !120, !DIExpression(), !734)
    #dbg_value(ptr %0, !123, !DIExpression(), !736)
    #dbg_value(ptr %2, !126, !DIExpression(), !736)
  store i32 0, ptr %11, align 8, !dbg !738, !tbaa !130, !DIAssignID !739
    #dbg_assign(i32 0, !706, !DIExpression(DW_OP_LLVM_fragment, 320, 32), !739, ptr %11, !DIExpression(), !710)
    #dbg_value(ptr %0, !138, !DIExpression(), !740)
    #dbg_value(ptr %2, !141, !DIExpression(), !740)
  store ptr null, ptr %13, align 8, !dbg !742, !tbaa !148, !DIAssignID !743
    #dbg_assign(ptr null, !706, !DIExpression(DW_OP_LLVM_fragment, 256, 64), !743, ptr %13, !DIExpression(), !710)
    #dbg_value(ptr %0, !149, !DIExpression(), !744)
    #dbg_value(ptr %12, !154, !DIExpression(), !744)
  call void @cds_store64(ptr %12), !dbg !746
  store ptr null, ptr %12, align 8, !dbg !746, !tbaa !159, !DIAssignID !747
    #dbg_assign(ptr null, !706, !DIExpression(DW_OP_LLVM_fragment, 128, 64), !747, ptr %12, !DIExpression(), !710)
  %21 = call i64 @cds_atomic_exchange64(ptr %0, i64 %14, i32 3, ptr @42), !dbg !748
  %22 = inttoptr i64 %21 to ptr, !dbg !748
    #dbg_value(ptr %22, !155, !DIExpression(), !744)
  call void @cds_atomic_thread_fence(i32 2, ptr @43), !dbg !749
  store ptr %22, ptr %15, align 8, !dbg !750, !tbaa !164, !DIAssignID !751
    #dbg_assign(ptr %22, !706, !DIExpression(DW_OP_LLVM_fragment, 192, 64), !751, ptr %15, !DIExpression(), !710)
  %23 = icmp eq i64 %21, 0, !dbg !752
  br i1 %23, label %25, label %24, !dbg !752

24:                                               ; preds = %18
  call void @cds_atomic_store64(ptr %22, i64 %14, i32 3, ptr @44), !dbg !753
  br label %25, !dbg !754

25:                                               ; preds = %24, %18
  %26 = phi ptr [ null, %24 ], [ %12, %18 ], !dbg !744
    #dbg_value(ptr %26, !142, !DIExpression(), !740)
  %27 = icmp eq ptr %26, null, !dbg !755
  br i1 %27, label %29, label %28, !dbg !755

28:                                               ; preds = %25
  call fastcc void @unlock_work_combiner(ptr noundef %0, ptr noundef nonnull %26, ptr noundef nonnull %12), !dbg !756
  br label %29, !dbg !756

29:                                               ; preds = %28, %25
    #dbg_value(ptr %0, !173, !DIExpression(), !757)
    #dbg_value(ptr %2, !176, !DIExpression(), !757)
  call void @cds_atomic_store32(ptr %11, i32 1, i32 0, ptr @45), !dbg !759
    #dbg_assign(i32 1, !706, !DIExpression(DW_OP_LLVM_fragment, 320, 32), !760, ptr %11, !DIExpression(), !710)
  %30 = call i64 @cds_atomic_load64(ptr %13, i32 0, ptr @48), !dbg !761
  %31 = icmp eq i64 %30, 0, !dbg !762
  br i1 %31, label %32, label %42, !dbg !763

32:                                               ; preds = %41, %29
  call void @cds_spin_start(), !dbg !764
  %33 = call i64 @cds_atomic_load64(ptr %16, i32 0, ptr @46), !dbg !764
  %34 = icmp eq i64 %33, 0, !dbg !764
  br i1 %34, label %38, label %35, !dbg !764

35:                                               ; preds = %32
  %36 = call i64 @cds_atomic_exchange64(ptr %16, i64 0, i32 0, ptr @47), !dbg !765
    #dbg_value(i64 %36, !177, !DIExpression(), !757)
  %37 = icmp eq i64 %36, 0, !dbg !766
  br i1 %37, label %38, label %42, !dbg !767

38:                                               ; preds = %35, %32
  %39 = call i64 @cds_atomic_load64(ptr %13, i32 0, ptr @48), !dbg !761
    #dbg_value(i64 %39, !177, !DIExpression(), !757)
  %40 = icmp eq i64 %39, 0, !dbg !762
  br i1 %40, label %41, label %42, !dbg !763, !llvm.loop !768

41:                                               ; preds = %38
  call void @cds_spin_block(ptr @40), !dbg !763
  br label %32, !dbg !763, !llvm.loop !768

42:                                               ; preds = %38, %35, %29
  %43 = phi i64 [ %30, %29 ], [ %39, %38 ], [ %36, %35 ]
    #dbg_value(i64 %43, !177, !DIExpression(), !757)
  call void @cds_atomic_thread_fence(i32 2, ptr @49), !dbg !770
  %44 = icmp eq i64 %43, 1, !dbg !771
  br i1 %44, label %47, label %45, !dbg !771

45:                                               ; preds = %42
  %46 = inttoptr i64 %43 to ptr, !dbg !757
    #dbg_value(ptr %46, !177, !DIExpression(), !757)
  call fastcc void @unlock_work_combiner(ptr noundef %0, ptr noundef nonnull %46, ptr noundef nonnull %12), !dbg !772
  br label %47, !dbg !772

47:                                               ; preds = %42, %45
  %48 = load i32, ptr %9, align 4, !dbg !773, !tbaa !695
  %49 = icmp eq i32 %48, 1, !dbg !773
  call void @model_assert(i1 noundef zeroext %49, ptr noundef nonnull @.str, i32 noundef 89) #12, !dbg !773
  call void @llvm.lifetime.end.p0(i64 56, ptr nonnull %2) #12, !dbg !774
  %50 = add nuw nsw i32 %19, 1, !dbg !775
    #dbg_value(i32 %50, !704, !DIExpression(), !717)
  call void @cds_load32(ptr @num_run), !dbg !718
  %51 = load i32, ptr @num_run, align 4, !dbg !718, !tbaa !466
  %52 = icmp slt i32 %50, %51, !dbg !719
  br i1 %52, label %18, label %17, !dbg !720, !llvm.loop !776
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main(i32 noundef %0, ptr noundef readnone captures(none) %1) local_unnamed_addr #0 !dbg !778 {
  %3 = alloca %struct.combiner, align 8, !DIAssignID !791
    #dbg_assign(i1 poison, !786, !DIExpression(), !791, ptr %3, !DIExpression(), !792)
    #dbg_value(i32 %0, !784, !DIExpression(), !792)
    #dbg_value(ptr %1, !785, !DIExpression(), !792)
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %3) #12, !dbg !793
  call void @cds_store32(ptr @param), !dbg !794
  store i32 0, ptr @param, align 16, !dbg !794, !tbaa !466
    #dbg_value(i32 1, !654, !DIExpression(), !796)
  br label %5, !dbg !797

4:                                                ; preds = %5
    #dbg_value(ptr @myset, !420, !DIExpression(), !798)
    #dbg_value(ptr @myset, !422, !DIExpression(), !800)
  call void @cds_store64(ptr @myset), !dbg !802
  store ptr @myset, ptr @myset, align 8, !dbg !802, !tbaa !430
  call void @cds_store64(ptr getelementptr inbounds nuw (i8, ptr @myset, i64 8)), !dbg !803
  store ptr @myset, ptr getelementptr inbounds nuw (i8, ptr @myset, i64 8), align 8, !dbg !803, !tbaa !435
    #dbg_value(i32 0, !656, !DIExpression(), !804)
  br label %11, !dbg !805

5:                                                ; preds = %5, %2
  %6 = phi i64 [ 1, %2 ], [ %9, %5 ]
    #dbg_value(i64 %6, !654, !DIExpression(), !796)
  %7 = getelementptr inbounds nuw [33 x i32], ptr @param, i64 0, i64 %6, !dbg !806
  %8 = trunc nuw nsw i64 %6 to i32, !dbg !807
  call void @cds_store32(ptr %7), !dbg !807
  store i32 %8, ptr %7, align 4, !dbg !807, !tbaa !466
  %9 = add nuw nsw i64 %6, 1, !dbg !808
    #dbg_value(i64 %9, !654, !DIExpression(), !796)
  %10 = icmp eq i64 %9, 3, !dbg !809
  br i1 %10, label %4, label %5, !dbg !797, !llvm.loop !810

11:                                               ; preds = %11, %4
  %12 = phi i32 [ 0, %4 ], [ %15, %11 ]
    #dbg_value(i32 %12, !656, !DIExpression(), !804)
  %13 = sub nsw i32 0, %12, !dbg !812
  %14 = tail call zeroext i1 @set_add(ptr noundef nonnull @myset, i32 noundef %13), !dbg !813
  %15 = add nuw nsw i32 %12, 1, !dbg !814
    #dbg_value(i32 %15, !656, !DIExpression(), !804)
  %16 = icmp eq i32 %12, 0, !dbg !815
  br i1 %16, label %11, label %17, !dbg !805, !llvm.loop !816

17:                                               ; preds = %11
    #dbg_value(ptr %3, !243, !DIExpression(), !818)
  %18 = call ptr @memset(ptr %3, i32 0, i64 16), !dbg !820
    #dbg_assign(i8 0, !786, !DIExpression(), !821, ptr %3, !DIExpression(), !792)
    #dbg_value(i32 1, !787, !DIExpression(), !822)
  br label %19, !dbg !823

19:                                               ; preds = %17, %19
  %20 = phi i64 [ 1, %17 ], [ %23, %19 ]
    #dbg_value(i64 %20, !787, !DIExpression(), !822)
  %21 = getelementptr inbounds nuw [33 x i64], ptr @threads, i64 0, i64 %20, !dbg !824
  %22 = call i32 @pthread_create(ptr noundef nonnull %21, ptr noundef null, ptr noundef nonnull @thread_n, ptr noundef nonnull %3) #12, !dbg !826
  %23 = add nuw nsw i64 %20, 1, !dbg !827
    #dbg_value(i64 %23, !787, !DIExpression(), !822)
  %24 = icmp eq i64 %23, 3, !dbg !828
  br i1 %24, label %26, label %19, !dbg !823, !llvm.loop !829

25:                                               ; preds = %26
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %3) #12, !dbg !831
  ret i32 0, !dbg !832

26:                                               ; preds = %19, %26
  %27 = phi i64 [ %31, %26 ], [ 1, %19 ]
    #dbg_value(i64 %27, !789, !DIExpression(), !833)
  %28 = getelementptr inbounds nuw [33 x i64], ptr @threads, i64 0, i64 %27, !dbg !834
  call void @cds_load64(ptr %28), !dbg !834
  %29 = load i64, ptr %28, align 8, !dbg !834, !tbaa !836
  %30 = call i32 @pthread_join(i64 noundef %29, ptr noundef null) #12, !dbg !838
  %31 = add nuw nsw i64 %27, 1, !dbg !839
    #dbg_value(i64 %31, !789, !DIExpression(), !833)
  %32 = icmp eq i64 %31, 3, !dbg !840
  br i1 %32, label %25, label %26, !dbg !841, !llvm.loop !842
}

; Function Attrs: nounwind
declare !dbg !844 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #11

declare !dbg !864 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #10

declare !dbg !868 void @__VERIFIER_assume(i32 noundef) local_unnamed_addr #10

declare void @cds_spin_block(ptr)

declare void @cds_spin_start()

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #12

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #12

; Function Attrs: nounwind
declare void @cds_load32(ptr) #12

; Function Attrs: nounwind
declare void @cds_store32(ptr) #12

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #12

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #12

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #12

; Function Attrs: nounwind
declare void @cds_load64(ptr) #12

; Function Attrs: nounwind
declare void @cds_store64(ptr) #12

; Function Attrs: nounwind
declare i64 @cds_atomic_load64(ptr, i32, ptr) #12

; Function Attrs: nounwind
declare void @cds_atomic_store64(ptr, i64, i32, ptr) #12

; Function Attrs: nounwind
declare i64 @cds_atomic_exchange64(ptr, i64, i32, ptr) #12

; Function Attrs: nounwind
declare i64 @cds_atomic_compare_exchange64_v1(ptr, i64, i64, i32, i32, ptr) #12

; Function Attrs: nounwind
declare void @cds_atomic_thread_fence(i32, ptr) #12

; Function Attrs: nounwind
declare ptr @memset(ptr, i32, i64) #12

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(argmem: write) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(argmem: readwrite) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #4 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: readwrite, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nofree norecurse nosync nounwind sanitize_thread memory(read, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #6 = { nofree norecurse nosync nounwind sanitize_thread memory(readwrite, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #7 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #8 = { mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #9 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(read, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #10 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #11 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #12 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!106, !107, !108, !109, !110, !111, !112}
!llvm.ident = !{!113}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "tid", scope: !2, file: !45, line: 23, type: !24, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, enums: !4, retainedTypes: !15, globals: !67, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/main0.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad", checksumkind: CSK_MD5, checksum: "cac57fa6671d3f4f55ffe1361308780f")
!4 = !{!5}
!5 = !DICompositeType(tag: DW_TAG_enumeration_type, name: "memory_order", file: !6, line: 68, baseType: !7, size: 32, elements: !8)
!6 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!7 = !DIBasicType(name: "unsigned int", size: 32, encoding: DW_ATE_unsigned)
!8 = !{!9, !10, !11, !12, !13, !14}
!9 = !DIEnumerator(name: "memory_order_relaxed", value: 0)
!10 = !DIEnumerator(name: "memory_order_consume", value: 1)
!11 = !DIEnumerator(name: "memory_order_acquire", value: 2)
!12 = !DIEnumerator(name: "memory_order_release", value: 3)
!13 = !DIEnumerator(name: "memory_order_acq_rel", value: 4)
!14 = !DIEnumerator(name: "memory_order_seq_cst", value: 5)
!15 = !{!16, !25, !38, !40, !43, !62, !58, !56}
!16 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !17, size: 64)
!17 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "message_metadata", file: !18, line: 25, size: 256, elements: !19)
!18 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.h", directory: "", checksumkind: CSK_MD5, checksum: "649458df3355bd989dde8f0378accc7e")
!19 = !{!20, !21, !22, !23}
!20 = !DIDerivedType(tag: DW_TAG_member, name: "next", scope: !17, file: !18, line: 26, baseType: !16, size: 64)
!21 = !DIDerivedType(tag: DW_TAG_member, name: "prev", scope: !17, file: !18, line: 27, baseType: !16, size: 64, offset: 64)
!22 = !DIDerivedType(tag: DW_TAG_member, name: "is_done", scope: !17, file: !18, line: 28, baseType: !16, size: 64, offset: 128)
!23 = !DIDerivedType(tag: DW_TAG_member, name: "blocking_status", scope: !17, file: !18, line: 29, baseType: !24, size: 32, offset: 192)
!24 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!25 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !26, size: 64)
!26 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "set_node", file: !27, line: 13, size: 192, elements: !28)
!27 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../set.c", directory: "", checksumkind: CSK_MD5, checksum: "2c37d08faa19bf8f0ea2837093d64ff5")
!28 = !{!29, !30, !31}
!29 = !DIDerivedType(tag: DW_TAG_member, name: "key", scope: !26, file: !27, line: 14, baseType: !24, size: 32)
!30 = !DIDerivedType(tag: DW_TAG_member, name: "val", scope: !26, file: !27, line: 15, baseType: !24, size: 32, offset: 32)
!31 = !DIDerivedType(tag: DW_TAG_member, name: "list", scope: !26, file: !27, line: 16, baseType: !32, size: 128, offset: 64)
!32 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "list_head", file: !33, line: 21, size: 128, elements: !34)
!33 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../list.h", directory: "", checksumkind: CSK_MD5, checksum: "aecd2a198ee14a8b12cbbb9d76327ab5")
!34 = !{!35, !37}
!35 = !DIDerivedType(tag: DW_TAG_member, name: "next", scope: !32, file: !33, line: 22, baseType: !36, size: 64)
!36 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !32, size: 64)
!37 = !DIDerivedType(tag: DW_TAG_member, name: "prev", scope: !32, file: !33, line: 23, baseType: !36, size: 64, offset: 64)
!38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !39, size: 64)
!39 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!40 = !DIDerivedType(tag: DW_TAG_typedef, name: "size_t", file: !41, line: 18, baseType: !42)
!41 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/__stddef_size_t.h", directory: "", checksumkind: CSK_MD5, checksum: "2c44e821a2b1951cde2eb0fb2e656867")
!42 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!43 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !44, size: 64)
!44 = !DIDerivedType(tag: DW_TAG_typedef, name: "locked_val_msg", file: !45, line: 50, baseType: !46)
!45 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../main.c", directory: "", checksumkind: CSK_MD5, checksum: "0163b16fe8beffa8cbf24f23f568eb9e")
!46 = distinct !DICompositeType(tag: DW_TAG_structure_type, file: !45, line: 46, size: 448, elements: !47)
!47 = !{!48, !60, !61}
!48 = !DIDerivedType(tag: DW_TAG_member, name: "msg", scope: !46, file: !45, line: 47, baseType: !49, size: 384)
!49 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "combine_message", file: !18, line: 33, size: 384, elements: !50)
!50 = !{!51, !57, !59}
!51 = !DIDerivedType(tag: DW_TAG_member, name: "operation", scope: !49, file: !18, line: 36, baseType: !52, size: 64)
!52 = !DIDerivedType(tag: DW_TAG_typedef, name: "combine_fn", file: !18, line: 17, baseType: !53)
!53 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !54, size: 64)
!54 = !DISubroutineType(types: !55)
!55 = !{null, !56}
!56 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !49, size: 64)
!57 = !DIDerivedType(tag: DW_TAG_member, name: "prefetch", scope: !49, file: !18, line: 39, baseType: !58, size: 64, offset: 64)
!58 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!59 = !DIDerivedType(tag: DW_TAG_member, name: "_meta", scope: !49, file: !18, line: 42, baseType: !17, size: 256, offset: 128)
!60 = !DIDerivedType(tag: DW_TAG_member, name: "to_add", scope: !46, file: !45, line: 48, baseType: !24, size: 32, offset: 384)
!61 = !DIDerivedType(tag: DW_TAG_member, name: "was_called", scope: !46, file: !45, line: 49, baseType: !24, size: 32, offset: 416)
!62 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !63, size: 64)
!63 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "combiner", file: !18, line: 20, size: 128, elements: !64)
!64 = !{!65, !66}
!65 = !DIDerivedType(tag: DW_TAG_member, name: "queue", scope: !63, file: !18, line: 21, baseType: !16, size: 64)
!66 = !DIDerivedType(tag: DW_TAG_member, name: "takeover", scope: !63, file: !18, line: 22, baseType: !16, size: 64, offset: 64)
!67 = !{!68, !73, !75, !77, !84, !87, !92, !0, !95, !99, !104}
!68 = !DIGlobalVariableExpression(var: !69, expr: !DIExpression())
!69 = distinct !DIGlobalVariable(scope: null, file: !45, line: 40, type: !70, isLocal: true, isDefinition: true)
!70 = !DICompositeType(tag: DW_TAG_array_type, baseType: !39, size: 736, elements: !71)
!71 = !{!72}
!72 = !DISubrange(count: 92)
!73 = !DIGlobalVariableExpression(var: !74, expr: !DIExpression())
!74 = distinct !DIGlobalVariable(name: "gval", scope: !2, file: !45, line: 53, type: !24, isLocal: false, isDefinition: true)
!75 = !DIGlobalVariableExpression(var: !76, expr: !DIExpression())
!76 = distinct !DIGlobalVariable(name: "num_run", scope: !2, file: !45, line: 54, type: !24, isLocal: false, isDefinition: true)
!77 = !DIGlobalVariableExpression(var: !78, expr: !DIExpression())
!78 = distinct !DIGlobalVariable(name: "threads", scope: !2, file: !45, line: 18, type: !79, isLocal: false, isDefinition: true)
!79 = !DICompositeType(tag: DW_TAG_array_type, baseType: !80, size: 2112, elements: !82)
!80 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !81, line: 27, baseType: !42)
!81 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!82 = !{!83}
!83 = !DISubrange(count: 33)
!84 = !DIGlobalVariableExpression(var: !85, expr: !DIExpression())
!85 = distinct !DIGlobalVariable(name: "param", scope: !2, file: !45, line: 19, type: !86, isLocal: false, isDefinition: true)
!86 = !DICompositeType(tag: DW_TAG_array_type, baseType: !24, size: 1056, elements: !82)
!87 = !DIGlobalVariableExpression(var: !88, expr: !DIExpression())
!88 = distinct !DIGlobalVariable(name: "free_lists", scope: !2, file: !45, line: 20, type: !89, isLocal: false, isDefinition: true)
!89 = !DICompositeType(tag: DW_TAG_array_type, baseType: !26, size: 202752, elements: !90)
!90 = !{!83, !91}
!91 = !DISubrange(count: 32)
!92 = !DIGlobalVariableExpression(var: !93, expr: !DIExpression())
!93 = distinct !DIGlobalVariable(name: "free_index", scope: !2, file: !45, line: 21, type: !94, isLocal: false, isDefinition: true)
!94 = !DICompositeType(tag: DW_TAG_array_type, baseType: !7, size: 1056, elements: !82)
!95 = !DIGlobalVariableExpression(var: !96, expr: !DIExpression())
!96 = distinct !DIGlobalVariable(name: "gtid", scope: !2, file: !45, line: 24, type: !97, isLocal: false, isDefinition: true)
!97 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !6, line: 104, baseType: !98)
!98 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !24)
!99 = !DIGlobalVariableExpression(var: !100, expr: !DIExpression())
!100 = distinct !DIGlobalVariable(name: "myset", scope: !2, file: !45, line: 52, type: !101, isLocal: true, isDefinition: true)
!101 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "set_head", file: !27, line: 19, size: 128, elements: !102)
!102 = !{!103}
!103 = !DIDerivedType(tag: DW_TAG_member, name: "list", scope: !101, file: !27, line: 20, baseType: !32, size: 128)
!104 = !DIGlobalVariableExpression(var: !105, expr: !DIExpression(DW_OP_constu, 3, DW_OP_stack_value))
!105 = distinct !DIGlobalVariable(name: "num_threads", scope: !2, file: !45, line: 16, type: !24, isLocal: true, isDefinition: true)
!106 = !{i32 7, !"Dwarf Version", i32 5}
!107 = !{i32 2, !"Debug Info Version", i32 3}
!108 = !{i32 1, !"wchar_size", i32 4}
!109 = !{i32 8, !"PIC Level", i32 2}
!110 = !{i32 7, !"PIE Level", i32 2}
!111 = !{i32 7, !"uwtable", i32 2}
!112 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!113 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!114 = distinct !DISubprogram(name: "message_combiner", scope: !115, file: !115, line: 54, type: !116, scopeLine: 55, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !118)
!115 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/../combiner.c", directory: "", checksumkind: CSK_MD5, checksum: "03791955108693255e2f8871aa66e65d")
!116 = !DISubroutineType(types: !117)
!117 = !{null, !62, !56}
!118 = !{!119, !120}
!119 = !DILocalVariable(name: "cmb", arg: 1, scope: !114, file: !115, line: 54, type: !62)
!120 = !DILocalVariable(name: "msg", arg: 2, scope: !114, file: !115, line: 54, type: !56)
!121 = !DILocation(line: 56, column: 13, scope: !114)
!122 = !DILocation(line: 0, scope: !114)
!123 = !DILocalVariable(name: "cmb", arg: 1, scope: !124, file: !115, line: 61, type: !62)
!124 = distinct !DISubprogram(name: "async_message_combiner", scope: !115, file: !115, line: 61, type: !116, scopeLine: 62, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !125)
!125 = !{!123, !126}
!126 = !DILocalVariable(name: "msg", arg: 2, scope: !124, file: !115, line: 61, type: !56)
!127 = !DILocation(line: 0, scope: !124, inlinedAt: !128)
!128 = distinct !DILocation(line: 57, column: 2, scope: !114)
!129 = !DILocation(line: 63, column: 29, scope: !124, inlinedAt: !128)
!130 = !{!131, !137, i64 40}
!131 = !{!"combine_message", !132, i64 0, !132, i64 8, !135, i64 16}
!132 = !{!"any pointer", !133, i64 0}
!133 = !{!"omnipotent char", !134, i64 0}
!134 = !{!"Simple C/C++ TBAA"}
!135 = !{!"message_metadata", !136, i64 0, !136, i64 8, !136, i64 16, !137, i64 24}
!136 = !{!"p1 _ZTS16message_metadata", !132, i64 0}
!137 = !{!"int", !133, i64 0}
!138 = !DILocalVariable(name: "cmb", arg: 1, scope: !139, file: !115, line: 96, type: !62)
!139 = distinct !DISubprogram(name: "send_async_message", scope: !115, file: !115, line: 96, type: !116, scopeLine: 98, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !140)
!140 = !{!138, !141, !142}
!141 = !DILocalVariable(name: "msg", arg: 2, scope: !139, file: !115, line: 97, type: !56)
!142 = !DILocalVariable(name: "start_at", scope: !139, file: !115, line: 101, type: !16)
!143 = !DILocation(line: 0, scope: !139, inlinedAt: !144)
!144 = distinct !DILocation(line: 64, column: 2, scope: !124, inlinedAt: !128)
!145 = !DILocation(line: 99, column: 7, scope: !139, inlinedAt: !144)
!146 = !DILocation(line: 99, column: 13, scope: !139, inlinedAt: !144)
!147 = !DILocation(line: 99, column: 21, scope: !139, inlinedAt: !144)
!148 = !{!131, !136, i64 32}
!149 = !DILocalVariable(name: "cmb", arg: 1, scope: !150, file: !115, line: 156, type: !62)
!150 = distinct !DISubprogram(name: "enter_combiner", scope: !115, file: !115, line: 156, type: !151, scopeLine: 158, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !153)
!151 = !DISubroutineType(types: !152)
!152 = !{!16, !62, !16}
!153 = !{!149, !154, !155}
!154 = !DILocalVariable(name: "msg", arg: 2, scope: !150, file: !115, line: 157, type: !16)
!155 = !DILocalVariable(name: "prev", scope: !150, file: !115, line: 161, type: !16)
!156 = !DILocation(line: 0, scope: !150, inlinedAt: !157)
!157 = distinct !DILocation(line: 101, column: 38, scope: !139, inlinedAt: !144)
!158 = !DILocation(line: 159, column: 12, scope: !150, inlinedAt: !157)
!159 = !{!135, !136, i64 0}
!160 = !DILocation(line: 162, column: 3, scope: !150, inlinedAt: !157)
!161 = !DILocation(line: 163, column: 2, scope: !150, inlinedAt: !157)
!162 = !DILocation(line: 165, column: 7, scope: !150, inlinedAt: !157)
!163 = !DILocation(line: 165, column: 12, scope: !150, inlinedAt: !157)
!164 = !{!135, !136, i64 8}
!165 = !DILocation(line: 166, column: 11, scope: !166, inlinedAt: !157)
!166 = distinct !DILexicalBlock(scope: !150, file: !115, line: 166, column: 6)
!167 = !DILocation(line: 167, column: 3, scope: !168, inlinedAt: !157)
!168 = distinct !DILexicalBlock(scope: !166, file: !115, line: 166, column: 20)
!169 = !DILocation(line: 168, column: 3, scope: !168, inlinedAt: !157)
!170 = !DILocation(line: 102, column: 6, scope: !171, inlinedAt: !144)
!171 = distinct !DILexicalBlock(scope: !139, file: !115, line: 102, column: 6)
!172 = !DILocation(line: 103, column: 3, scope: !171, inlinedAt: !144)
!173 = !DILocalVariable(name: "cmb", arg: 1, scope: !174, file: !115, line: 79, type: !62)
!174 = distinct !DISubprogram(name: "complete_async_message", scope: !115, file: !115, line: 79, type: !116, scopeLine: 80, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !175)
!175 = !{!173, !176, !177}
!176 = !DILocalVariable(name: "msg", arg: 2, scope: !174, file: !115, line: 79, type: !56)
!177 = !DILocalVariable(name: "val", scope: !174, file: !115, line: 81, type: !16)
!178 = !DILocation(line: 0, scope: !174, inlinedAt: !179)
!179 = distinct !DILocation(line: 58, column: 2, scope: !114)
!180 = !DILocation(line: 83, column: 2, scope: !174, inlinedAt: !179)
!181 = !DILocation(line: 84, column: 17, scope: !174, inlinedAt: !179)
!182 = !DILocation(line: 84, column: 9, scope: !174, inlinedAt: !179)
!183 = !DILocation(line: 84, column: 2, scope: !174, inlinedAt: !179)
!184 = !DILocation(line: 85, column: 7, scope: !185, inlinedAt: !179)
!185 = distinct !DILexicalBlock(scope: !186, file: !115, line: 85, column: 7)
!186 = distinct !DILexicalBlock(scope: !174, file: !115, line: 84, column: 64)
!187 = !DILocation(line: 86, column: 15, scope: !188, inlinedAt: !179)
!188 = distinct !DILexicalBlock(scope: !189, file: !115, line: 86, column: 8)
!189 = distinct !DILexicalBlock(scope: !185, file: !115, line: 85, column: 48)
!190 = !DILocation(line: 86, column: 13, scope: !188, inlinedAt: !179)
!191 = !DILocation(line: 86, column: 8, scope: !188, inlinedAt: !179)
!192 = distinct !{!192, !183, !193, !194, !195}
!193 = !DILocation(line: 90, column: 2, scope: !174, inlinedAt: !179)
!194 = !{!"llvm.loop.mustprogress"}
!195 = !{!"llvm.loop.unroll.disable"}
!196 = !DILocation(line: 91, column: 2, scope: !174, inlinedAt: !179)
!197 = !DILocation(line: 92, column: 10, scope: !198, inlinedAt: !179)
!198 = distinct !DILexicalBlock(scope: !174, file: !115, line: 92, column: 6)
!199 = !DILocation(line: 93, column: 3, scope: !198, inlinedAt: !179)
!200 = !DILocation(line: 59, column: 1, scope: !114)
!201 = !DILocation(line: 63, column: 13, scope: !124)
!202 = !DILocation(line: 0, scope: !124)
!203 = !DILocation(line: 63, column: 29, scope: !124)
!204 = !DILocation(line: 0, scope: !139, inlinedAt: !205)
!205 = distinct !DILocation(line: 64, column: 2, scope: !124)
!206 = !DILocation(line: 99, column: 7, scope: !139, inlinedAt: !205)
!207 = !DILocation(line: 99, column: 13, scope: !139, inlinedAt: !205)
!208 = !DILocation(line: 99, column: 21, scope: !139, inlinedAt: !205)
!209 = !DILocation(line: 0, scope: !150, inlinedAt: !210)
!210 = distinct !DILocation(line: 101, column: 38, scope: !139, inlinedAt: !205)
!211 = !DILocation(line: 159, column: 12, scope: !150, inlinedAt: !210)
!212 = !DILocation(line: 162, column: 3, scope: !150, inlinedAt: !210)
!213 = !DILocation(line: 163, column: 2, scope: !150, inlinedAt: !210)
!214 = !DILocation(line: 165, column: 7, scope: !150, inlinedAt: !210)
!215 = !DILocation(line: 165, column: 12, scope: !150, inlinedAt: !210)
!216 = !DILocation(line: 166, column: 11, scope: !166, inlinedAt: !210)
!217 = !DILocation(line: 167, column: 3, scope: !168, inlinedAt: !210)
!218 = !DILocation(line: 168, column: 3, scope: !168, inlinedAt: !210)
!219 = !DILocation(line: 102, column: 6, scope: !171, inlinedAt: !205)
!220 = !DILocation(line: 103, column: 3, scope: !171, inlinedAt: !205)
!221 = !DILocation(line: 65, column: 1, scope: !124)
!222 = !DILocation(line: 83, column: 25, scope: !174)
!223 = !DILocation(line: 0, scope: !174)
!224 = !DILocation(line: 83, column: 31, scope: !174)
!225 = !DILocation(line: 83, column: 2, scope: !174)
!226 = !DILocation(line: 84, column: 17, scope: !174)
!227 = !DILocation(line: 84, column: 9, scope: !174)
!228 = !DILocation(line: 84, column: 2, scope: !174)
!229 = !DILocation(line: 85, column: 7, scope: !185)
!230 = !DILocation(line: 86, column: 15, scope: !188)
!231 = !DILocation(line: 86, column: 13, scope: !188)
!232 = !DILocation(line: 86, column: 8, scope: !188)
!233 = distinct !{!233, !228, !234, !194, !195}
!234 = !DILocation(line: 90, column: 2, scope: !174)
!235 = !DILocation(line: 91, column: 2, scope: !174)
!236 = !DILocation(line: 92, column: 10, scope: !198)
!237 = !DILocation(line: 93, column: 3, scope: !198)
!238 = !DILocation(line: 94, column: 1, scope: !174)
!239 = distinct !DISubprogram(name: "init_combiner", scope: !115, file: !115, line: 67, type: !240, scopeLine: 68, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !242)
!240 = !DISubroutineType(types: !241)
!241 = !{null, !62}
!242 = !{!243}
!243 = !DILocalVariable(name: "cmb", arg: 1, scope: !239, file: !115, line: 67, type: !62)
!244 = !DILocation(line: 0, scope: !239)
!245 = !DILocation(line: 71, column: 16, scope: !239)
!246 = !DILocation(line: 72, column: 1, scope: !239)
!247 = distinct !DISubprogram(name: "async_message_status", scope: !115, file: !115, line: 74, type: !248, scopeLine: 75, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !250)
!248 = !DISubroutineType(types: !249)
!249 = !{!24, !56}
!250 = !{!251}
!251 = !DILocalVariable(name: "msg", arg: 1, scope: !247, file: !115, line: 74, type: !56)
!252 = !DILocation(line: 76, column: 38, scope: !247)
!253 = !DILocation(line: 0, scope: !247)
!254 = !DILocation(line: 76, column: 10, scope: !247)
!255 = !DILocation(line: 76, column: 9, scope: !247)
!256 = !DILocation(line: 76, column: 2, scope: !247)
!257 = distinct !DISubprogram(name: "unlock_work_combiner", scope: !115, file: !115, line: 106, type: !258, scopeLine: 110, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !260)
!258 = !DISubroutineType(cc: DW_CC_nocall, types: !259)
!259 = !{null, !62, !16, !16, !24}
!260 = !{!261, !262, !263, !264}
!261 = !DILocalVariable(name: "cmb", arg: 1, scope: !257, file: !115, line: 106, type: !62)
!262 = !DILocalVariable(name: "head", arg: 2, scope: !257, file: !115, line: 107, type: !16)
!263 = !DILocalVariable(name: "must_finish", arg: 3, scope: !257, file: !115, line: 108, type: !16)
!264 = !DILocalVariable(name: "do_work", arg: 4, scope: !257, file: !115, line: 109, type: !24)
!265 = distinct !DIAssignID()
!266 = !DILocation(line: 0, scope: !257)
!267 = !DILocalVariable(name: "dummy", scope: !268, file: !115, line: 175, type: !17)
!268 = distinct !DISubprogram(name: "perform_work", scope: !115, file: !115, line: 173, type: !269, scopeLine: 174, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !271)
!269 = !DISubroutineType(types: !270)
!270 = !{!16, !16}
!271 = !{!272, !267, !273, !274, !275, !277, !278}
!272 = !DILocalVariable(name: "head", arg: 1, scope: !268, file: !115, line: 173, type: !16)
!273 = !DILocalVariable(name: "prev", scope: !268, file: !115, line: 176, type: !16)
!274 = !DILocalVariable(name: "nrun", scope: !268, file: !115, line: 178, type: !24)
!275 = !DILocalVariable(name: "next", scope: !276, file: !115, line: 180, type: !16)
!276 = distinct !DILexicalBlock(scope: !268, file: !115, line: 179, column: 5)
!277 = !DILocalVariable(name: "cur_msg", scope: !276, file: !115, line: 181, type: !56)
!278 = !DILocalVariable(name: "__mptr", scope: !279, file: !115, line: 182, type: !16)
!279 = distinct !DILexicalBlock(scope: !276, file: !115, line: 182, column: 4)
!280 = !DILocation(line: 0, scope: !268, inlinedAt: !281)
!281 = distinct !DILocation(line: 111, column: 9, scope: !257)
!282 = !DILocation(line: 175, column: 2, scope: !268, inlinedAt: !281)
!283 = !DILocation(line: 179, column: 2, scope: !268, inlinedAt: !281)
!284 = !DILocation(line: 180, column: 35, scope: !276, inlinedAt: !281)
!285 = !DILocation(line: 0, scope: !276, inlinedAt: !281)
!286 = !DILocation(line: 0, scope: !279, inlinedAt: !281)
!287 = !DILocation(line: 182, column: 4, scope: !279, inlinedAt: !281)
!288 = !DILocation(line: 183, column: 9, scope: !276, inlinedAt: !281)
!289 = !DILocation(line: 183, column: 14, scope: !276, inlinedAt: !281)
!290 = !DILocation(line: 185, column: 3, scope: !276, inlinedAt: !281)
!291 = !{!131, !132, i64 0}
!292 = !DILocation(line: 192, column: 27, scope: !276, inlinedAt: !281)
!293 = !DILocation(line: 192, column: 3, scope: !276, inlinedAt: !281)
!294 = !DILocation(line: 195, column: 11, scope: !268, inlinedAt: !281)
!295 = !DILocation(line: 195, column: 16, scope: !268, inlinedAt: !281)
!296 = !DILocation(line: 197, column: 1, scope: !268, inlinedAt: !281)
!297 = !DILocation(line: 113, column: 19, scope: !298)
!298 = distinct !DILexicalBlock(scope: !257, file: !115, line: 113, column: 6)
!299 = !{!135, !136, i64 16}
!300 = !DILocation(line: 113, column: 27, scope: !298)
!301 = !DILocation(line: 113, column: 38, scope: !298)
!302 = !DILocalVariable(name: "queue", arg: 1, scope: !303, file: !115, line: 230, type: !306)
!303 = distinct !DISubprogram(name: "remove_from_queue", scope: !115, file: !115, line: 230, type: !304, scopeLine: 232, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !307)
!304 = !DISubroutineType(types: !305)
!305 = !{null, !306, !16}
!306 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !16, size: 64)
!307 = !{!302, !308, !309, !310, !312, !313, !316}
!308 = !DILocalVariable(name: "find", arg: 2, scope: !303, file: !115, line: 231, type: !16)
!309 = !DILocalVariable(name: "cur_msg", scope: !303, file: !115, line: 234, type: !56)
!310 = !DILocalVariable(name: "__mptr", scope: !311, file: !115, line: 235, type: !16)
!311 = distinct !DILexicalBlock(scope: !303, file: !115, line: 235, column: 3)
!312 = !DILocalVariable(name: "prev", scope: !303, file: !115, line: 240, type: !16)
!313 = !DILocalVariable(name: "next", scope: !314, file: !115, line: 246, type: !16)
!314 = distinct !DILexicalBlock(scope: !315, file: !115, line: 245, column: 9)
!315 = distinct !DILexicalBlock(scope: !303, file: !115, line: 242, column: 6)
!316 = !DILocalVariable(name: "tmp_find", scope: !317, file: !115, line: 264, type: !16)
!317 = distinct !DILexicalBlock(scope: !318, file: !115, line: 258, column: 10)
!318 = distinct !DILexicalBlock(scope: !314, file: !115, line: 251, column: 7)
!319 = !DILocation(line: 0, scope: !303, inlinedAt: !320)
!320 = distinct !DILocation(line: 118, column: 3, scope: !321)
!321 = distinct !DILexicalBlock(scope: !298, file: !115, line: 113, column: 62)
!322 = !DILocation(line: 0, scope: !311, inlinedAt: !320)
!323 = !DILocation(line: 235, column: 3, scope: !311, inlinedAt: !320)
!324 = !DILocation(line: 236, column: 2, scope: !303, inlinedAt: !320)
!325 = !DILocation(line: 237, column: 16, scope: !303, inlinedAt: !320)
!326 = !DILocation(line: 240, column: 40, scope: !303, inlinedAt: !320)
!327 = !DILocation(line: 242, column: 11, scope: !315, inlinedAt: !320)
!328 = !DILocation(line: 0, scope: !315, inlinedAt: !320)
!329 = !DILocalVariable(name: "queue", arg: 1, scope: !330, file: !115, line: 210, type: !306)
!330 = distinct !DISubprogram(name: "advance", scope: !115, file: !115, line: 210, type: !331, scopeLine: 212, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !333)
!331 = !DISubroutineType(types: !332)
!332 = !{!16, !306, !16}
!333 = !{!329, !334, !335, !336}
!334 = !DILocalVariable(name: "head", arg: 2, scope: !330, file: !115, line: 211, type: !16)
!335 = !DILocalVariable(name: "next", scope: !330, file: !115, line: 213, type: !16)
!336 = !DILocalVariable(name: "tmp_head", scope: !337, file: !115, line: 216, type: !16)
!337 = distinct !DILexicalBlock(scope: !338, file: !115, line: 215, column: 20)
!338 = distinct !DILexicalBlock(scope: !330, file: !115, line: 215, column: 6)
!339 = !DILocation(line: 0, scope: !330, inlinedAt: !340)
!340 = distinct !DILocation(line: 244, column: 3, scope: !341, inlinedAt: !320)
!341 = distinct !DILexicalBlock(scope: !315, file: !115, line: 242, column: 20)
!342 = !DILocation(line: 214, column: 2, scope: !330, inlinedAt: !340)
!343 = !DILocation(line: 215, column: 11, scope: !338, inlinedAt: !340)
!344 = !DILocation(line: 0, scope: !337, inlinedAt: !340)
!345 = !DILocation(line: 217, column: 7, scope: !346, inlinedAt: !340)
!346 = distinct !DILexicalBlock(scope: !337, file: !115, line: 217, column: 7)
!347 = !DILocation(line: 221, column: 11, scope: !348, inlinedAt: !340)
!348 = distinct !DILexicalBlock(scope: !346, file: !115, line: 220, column: 10)
!349 = !DILocation(line: 222, column: 22, scope: !348, inlinedAt: !340)
!350 = !DILocation(line: 222, column: 4, scope: !348, inlinedAt: !340)
!351 = !DILocation(line: 0, scope: !314, inlinedAt: !320)
!352 = !DILocation(line: 248, column: 21, scope: !314, inlinedAt: !320)
!353 = !DILocation(line: 248, column: 3, scope: !314, inlinedAt: !320)
!354 = !DILocation(line: 251, column: 7, scope: !318, inlinedAt: !320)
!355 = !DILocation(line: 257, column: 4, scope: !356, inlinedAt: !320)
!356 = distinct !DILexicalBlock(scope: !318, file: !115, line: 251, column: 13)
!357 = !DILocation(line: 258, column: 3, scope: !356, inlinedAt: !320)
!358 = !DILocation(line: 263, column: 15, scope: !317, inlinedAt: !320)
!359 = !DILocation(line: 0, scope: !317, inlinedAt: !320)
!360 = !DILocation(line: 271, column: 9, scope: !361, inlinedAt: !320)
!361 = distinct !DILexicalBlock(scope: !317, file: !115, line: 271, column: 8)
!362 = !DILocation(line: 271, column: 8, scope: !361, inlinedAt: !320)
!363 = !DILocation(line: 274, column: 12, scope: !364, inlinedAt: !320)
!364 = distinct !DILexicalBlock(scope: !361, file: !115, line: 272, column: 26)
!365 = !DILocation(line: 275, column: 23, scope: !364, inlinedAt: !320)
!366 = !DILocation(line: 275, column: 5, scope: !364, inlinedAt: !320)
!367 = !DILocation(line: 278, column: 16, scope: !364, inlinedAt: !320)
!368 = !DILocation(line: 279, column: 4, scope: !364, inlinedAt: !320)
!369 = !DILocalVariable(name: "cmb", arg: 1, scope: !370, file: !115, line: 124, type: !62)
!370 = distinct !DISubprogram(name: "notify_waiters", scope: !115, file: !115, line: 124, type: !371, scopeLine: 126, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !373)
!371 = !DISubroutineType(types: !372)
!372 = !{null, !62, !16}
!373 = !{!369, !374, !375, !376}
!374 = !DILocalVariable(name: "stop_at", arg: 2, scope: !370, file: !115, line: 125, type: !16)
!375 = !DILocalVariable(name: "next", scope: !370, file: !115, line: 131, type: !16)
!376 = !DILocalVariable(name: "cur", scope: !377, file: !115, line: 142, type: !16)
!377 = distinct !DILexicalBlock(scope: !378, file: !115, line: 133, column: 12)
!378 = distinct !DILexicalBlock(scope: !370, file: !115, line: 133, column: 6)
!379 = !DILocation(line: 0, scope: !370, inlinedAt: !380)
!380 = distinct !DILocation(line: 121, column: 2, scope: !257)
!381 = !DILocation(line: 0, scope: !330, inlinedAt: !382)
!382 = distinct !DILocation(line: 131, column: 34, scope: !370, inlinedAt: !380)
!383 = !DILocation(line: 213, column: 34, scope: !330, inlinedAt: !382)
!384 = !DILocation(line: 214, column: 2, scope: !330, inlinedAt: !382)
!385 = !DILocation(line: 215, column: 11, scope: !338, inlinedAt: !382)
!386 = !DILocation(line: 0, scope: !337, inlinedAt: !382)
!387 = !DILocation(line: 217, column: 7, scope: !346, inlinedAt: !382)
!388 = !DILocation(line: 221, column: 11, scope: !348, inlinedAt: !382)
!389 = !DILocation(line: 222, column: 22, scope: !348, inlinedAt: !382)
!390 = !DILocation(line: 222, column: 4, scope: !348, inlinedAt: !382)
!391 = !DILocation(line: 132, column: 29, scope: !370, inlinedAt: !380)
!392 = !DILocation(line: 132, column: 2, scope: !370, inlinedAt: !380)
!393 = !DILocation(line: 133, column: 6, scope: !378, inlinedAt: !380)
!394 = !DILocation(line: 0, scope: !377, inlinedAt: !380)
!395 = !DILocation(line: 144, column: 38, scope: !396, inlinedAt: !380)
!396 = distinct !DILexicalBlock(scope: !397, file: !115, line: 143, column: 3)
!397 = distinct !DILexicalBlock(scope: !377, file: !115, line: 143, column: 3)
!398 = !DILocation(line: 144, column: 16, scope: !396, inlinedAt: !380)
!399 = !DILocation(line: 144, column: 15, scope: !396, inlinedAt: !380)
!400 = !DILocation(line: 143, column: 3, scope: !397, inlinedAt: !380)
!401 = !DILocation(line: 145, column: 14, scope: !396, inlinedAt: !380)
!402 = !DILocation(line: 144, column: 8, scope: !396, inlinedAt: !380)
!403 = !DILocation(line: 144, column: 12, scope: !396, inlinedAt: !380)
!404 = distinct !{!404, !400, !405, !194, !195}
!405 = !DILocation(line: 146, column: 4, scope: !397, inlinedAt: !380)
!406 = !DILocation(line: 149, column: 27, scope: !407, inlinedAt: !380)
!407 = distinct !DILexicalBlock(scope: !408, file: !115, line: 148, column: 12)
!408 = distinct !DILexicalBlock(scope: !377, file: !115, line: 148, column: 7)
!409 = !DILocation(line: 149, column: 4, scope: !407, inlinedAt: !380)
!410 = !DILocation(line: 150, column: 3, scope: !407, inlinedAt: !380)
!411 = !DILocation(line: 151, column: 27, scope: !412, inlinedAt: !380)
!412 = distinct !DILexicalBlock(scope: !408, file: !115, line: 150, column: 10)
!413 = !DILocation(line: 151, column: 4, scope: !412, inlinedAt: !380)
!414 = !DILocation(line: 122, column: 1, scope: !257)
!415 = distinct !DISubprogram(name: "set_init", scope: !27, file: !27, line: 23, type: !416, scopeLine: 24, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !419)
!416 = !DISubroutineType(types: !417)
!417 = !{null, !418}
!418 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !101, size: 64)
!419 = !{!420}
!420 = !DILocalVariable(name: "set", arg: 1, scope: !415, file: !27, line: 23, type: !418)
!421 = !DILocation(line: 0, scope: !415)
!422 = !DILocalVariable(name: "list", arg: 1, scope: !423, file: !33, line: 31, type: !36)
!423 = distinct !DISubprogram(name: "INIT_LIST_HEAD", scope: !33, file: !33, line: 31, type: !424, scopeLine: 32, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !426)
!424 = !DISubroutineType(types: !425)
!425 = !{null, !36}
!426 = !{!422}
!427 = !DILocation(line: 0, scope: !423, inlinedAt: !428)
!428 = distinct !DILocation(line: 25, column: 2, scope: !415)
!429 = !DILocation(line: 33, column: 13, scope: !423, inlinedAt: !428)
!430 = !{!431, !432, i64 0}
!431 = !{!"list_head", !432, i64 0, !432, i64 8}
!432 = !{!"p1 _ZTS9list_head", !132, i64 0}
!433 = !DILocation(line: 34, column: 8, scope: !423, inlinedAt: !428)
!434 = !DILocation(line: 34, column: 13, scope: !423, inlinedAt: !428)
!435 = !{!431, !432, i64 8}
!436 = !DILocation(line: 26, column: 1, scope: !415)
!437 = distinct !DISubprogram(name: "set_insert", scope: !27, file: !27, line: 28, type: !438, scopeLine: 29, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !441)
!438 = !DISubroutineType(types: !439)
!439 = !{!440, !25, !24, !24}
!440 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
!441 = !{!442, !443, !444, !445}
!442 = !DILocalVariable(name: "curr", arg: 1, scope: !437, file: !27, line: 28, type: !25)
!443 = !DILocalVariable(name: "key", arg: 2, scope: !437, file: !27, line: 28, type: !24)
!444 = !DILocalVariable(name: "elem", arg: 3, scope: !437, file: !27, line: 28, type: !24)
!445 = !DILocalVariable(name: "node", scope: !437, file: !27, line: 33, type: !25)
!446 = !DILocation(line: 0, scope: !437)
!447 = !DILocation(line: 30, column: 19, scope: !448)
!448 = distinct !DILexicalBlock(scope: !437, file: !27, line: 30, column: 6)
!449 = !{!450, !137, i64 0}
!450 = !{!"set_node", !137, i64 0, !137, i64 4, !431, i64 8}
!451 = !DILocation(line: 30, column: 10, scope: !448)
!452 = !DILocalVariable(name: "key", arg: 1, scope: !453, file: !45, line: 36, type: !24)
!453 = distinct !DISubprogram(name: "new_node", scope: !45, file: !45, line: 36, type: !454, scopeLine: 37, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !456)
!454 = !DISubroutineType(types: !455)
!455 = !{!25, !24, !24}
!456 = !{!452, !457, !458}
!457 = !DILocalVariable(name: "elem", arg: 2, scope: !453, file: !45, line: 36, type: !24)
!458 = !DILocalVariable(name: "t", scope: !453, file: !45, line: 38, type: !24)
!459 = !DILocation(line: 0, scope: !453, inlinedAt: !460)
!460 = distinct !DILocation(line: 33, column: 26, scope: !437)
!461 = !DILocation(line: 33, column: 9, scope: !462, inlinedAt: !465)
!462 = distinct !DISubprogram(name: "get_thread_num", scope: !45, file: !45, line: 31, type: !463, scopeLine: 32, flags: DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2)
!463 = !DISubroutineType(types: !464)
!464 = !{!24}
!465 = distinct !DILocation(line: 38, column: 10, scope: !453, inlinedAt: !460)
!466 = !{!137, !137, i64 0}
!467 = !DILocation(line: 40, column: 2, scope: !453, inlinedAt: !460)
!468 = !DILocation(line: 41, column: 16, scope: !453, inlinedAt: !460)
!469 = !DILocation(line: 41, column: 2, scope: !453, inlinedAt: !460)
!470 = !DILocation(line: 41, column: 35, scope: !453, inlinedAt: !460)
!471 = !DILocation(line: 42, column: 31, scope: !453, inlinedAt: !460)
!472 = !DILocation(line: 42, column: 35, scope: !453, inlinedAt: !460)
!473 = !{!450, !137, i64 4}
!474 = !DILocation(line: 43, column: 37, scope: !453, inlinedAt: !460)
!475 = !DILocation(line: 34, column: 23, scope: !437)
!476 = !DILocation(line: 34, column: 36, scope: !437)
!477 = !DILocalVariable(name: "new", arg: 1, scope: !478, file: !33, line: 52, type: !36)
!478 = distinct !DISubprogram(name: "list_add_tail", scope: !33, file: !33, line: 52, type: !479, scopeLine: 53, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !481)
!479 = !DISubroutineType(types: !480)
!480 = !{null, !36, !36}
!481 = !{!477, !482}
!482 = !DILocalVariable(name: "head", arg: 2, scope: !478, file: !33, line: 52, type: !36)
!483 = !DILocation(line: 0, scope: !478, inlinedAt: !484)
!484 = distinct !DILocation(line: 34, column: 2, scope: !437)
!485 = !DILocation(line: 54, column: 24, scope: !478, inlinedAt: !484)
!486 = !DILocalVariable(name: "new", arg: 1, scope: !487, file: !33, line: 37, type: !36)
!487 = distinct !DISubprogram(name: "__list_add", scope: !33, file: !33, line: 37, type: !488, scopeLine: 40, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !490)
!488 = !DISubroutineType(types: !489)
!489 = !{null, !36, !36, !36}
!490 = !{!486, !491, !492}
!491 = !DILocalVariable(name: "prev", arg: 2, scope: !487, file: !33, line: 38, type: !36)
!492 = !DILocalVariable(name: "next", arg: 3, scope: !487, file: !33, line: 39, type: !36)
!493 = !DILocation(line: 0, scope: !487, inlinedAt: !494)
!494 = distinct !DILocation(line: 54, column: 2, scope: !478, inlinedAt: !484)
!495 = !DILocation(line: 41, column: 13, scope: !487, inlinedAt: !494)
!496 = !DILocation(line: 42, column: 12, scope: !487, inlinedAt: !494)
!497 = !DILocation(line: 43, column: 7, scope: !487, inlinedAt: !494)
!498 = !DILocation(line: 43, column: 12, scope: !487, inlinedAt: !494)
!499 = !DILocation(line: 44, column: 13, scope: !487, inlinedAt: !494)
!500 = !DILocation(line: 36, column: 1, scope: !437)
!501 = !DILocation(line: 0, scope: !453)
!502 = !DILocation(line: 33, column: 9, scope: !462, inlinedAt: !503)
!503 = distinct !DILocation(line: 38, column: 10, scope: !453)
!504 = !DILocation(line: 40, column: 2, scope: !453)
!505 = !DILocation(line: 41, column: 16, scope: !453)
!506 = !DILocation(line: 41, column: 2, scope: !453)
!507 = !DILocation(line: 41, column: 35, scope: !453)
!508 = !DILocation(line: 42, column: 31, scope: !453)
!509 = !DILocation(line: 42, column: 35, scope: !453)
!510 = !DILocation(line: 43, column: 37, scope: !453)
!511 = !DILocation(line: 43, column: 2, scope: !453)
!512 = distinct !DISubprogram(name: "set_delete", scope: !27, file: !27, line: 38, type: !513, scopeLine: 39, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !515)
!513 = !DISubroutineType(types: !514)
!514 = !{!440, !25, !24}
!515 = !{!516, !517}
!516 = !DILocalVariable(name: "curr", arg: 1, scope: !512, file: !27, line: 38, type: !25)
!517 = !DILocalVariable(name: "key", arg: 2, scope: !512, file: !27, line: 38, type: !24)
!518 = !DILocation(line: 0, scope: !512)
!519 = !DILocation(line: 40, column: 19, scope: !520)
!520 = distinct !DILexicalBlock(scope: !512, file: !27, line: 40, column: 6)
!521 = !DILocation(line: 40, column: 10, scope: !520)
!522 = !DILocation(line: 43, column: 18, scope: !512)
!523 = !DILocalVariable(name: "entry", arg: 1, scope: !524, file: !33, line: 63, type: !36)
!524 = distinct !DISubprogram(name: "list_del", scope: !33, file: !33, line: 63, type: !424, scopeLine: 64, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !525)
!525 = !{!523}
!526 = !DILocation(line: 0, scope: !524, inlinedAt: !527)
!527 = distinct !DILocation(line: 43, column: 2, scope: !512)
!528 = !DILocation(line: 65, column: 20, scope: !524, inlinedAt: !527)
!529 = !DILocation(line: 65, column: 33, scope: !524, inlinedAt: !527)
!530 = !DILocalVariable(name: "prev", arg: 1, scope: !531, file: !33, line: 57, type: !36)
!531 = distinct !DISubprogram(name: "__list_del", scope: !33, file: !33, line: 57, type: !479, scopeLine: 58, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !532)
!532 = !{!530, !533}
!533 = !DILocalVariable(name: "next", arg: 2, scope: !531, file: !33, line: 57, type: !36)
!534 = !DILocation(line: 0, scope: !531, inlinedAt: !535)
!535 = distinct !DILocation(line: 65, column: 2, scope: !524, inlinedAt: !527)
!536 = !DILocation(line: 59, column: 8, scope: !531, inlinedAt: !535)
!537 = !DILocation(line: 59, column: 13, scope: !531, inlinedAt: !535)
!538 = !DILocation(line: 60, column: 13, scope: !531, inlinedAt: !535)
!539 = !DILocation(line: 66, column: 14, scope: !524, inlinedAt: !527)
!540 = !DILocation(line: 67, column: 14, scope: !524, inlinedAt: !527)
!541 = !DILocation(line: 44, column: 2, scope: !512)
!542 = !DILocation(line: 45, column: 1, scope: !512)
!543 = distinct !DISubprogram(name: "set_contains", scope: !27, file: !27, line: 47, type: !544, scopeLine: 48, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !546)
!544 = !DISubroutineType(types: !545)
!545 = !{!440, !418, !24}
!546 = !{!547, !548, !549, !550, !551, !554}
!547 = !DILocalVariable(name: "set", arg: 1, scope: !543, file: !27, line: 47, type: !418)
!548 = !DILocalVariable(name: "elem", arg: 2, scope: !543, file: !27, line: 47, type: !24)
!549 = !DILocalVariable(name: "key", scope: !543, file: !27, line: 49, type: !24)
!550 = !DILocalVariable(name: "curr", scope: !543, file: !27, line: 50, type: !25)
!551 = !DILocalVariable(name: "__mptr", scope: !552, file: !27, line: 52, type: !36)
!552 = distinct !DILexicalBlock(scope: !553, file: !27, line: 52, column: 2)
!553 = distinct !DILexicalBlock(scope: !543, file: !27, line: 52, column: 2)
!554 = !DILocalVariable(name: "__mptr", scope: !555, file: !27, line: 52, type: !36)
!555 = distinct !DILexicalBlock(scope: !556, file: !27, line: 52, column: 2)
!556 = distinct !DILexicalBlock(scope: !553, file: !27, line: 52, column: 2)
!557 = !DILocation(line: 0, scope: !543)
!558 = !DILocation(line: 52, column: 2, scope: !553)
!559 = !{!432, !432, i64 0}
!560 = !DILocation(line: 52, column: 2, scope: !556)
!561 = !DILocation(line: 53, column: 13, scope: !562)
!562 = distinct !DILexicalBlock(scope: !563, file: !27, line: 53, column: 7)
!563 = distinct !DILexicalBlock(scope: !556, file: !27, line: 52, column: 46)
!564 = !DILocation(line: 53, column: 17, scope: !562)
!565 = !DILocation(line: 55, column: 17, scope: !566)
!566 = distinct !DILexicalBlock(scope: !563, file: !27, line: 55, column: 7)
!567 = distinct !{!567, !558, !568, !194, !195}
!568 = !DILocation(line: 57, column: 2, scope: !553)
!569 = !DILocation(line: 59, column: 1, scope: !543)
!570 = distinct !DISubprogram(name: "set_add", scope: !27, file: !27, line: 61, type: !544, scopeLine: 62, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !571)
!571 = !{!572, !573, !574, !575, !576, !579, !582}
!572 = !DILocalVariable(name: "set", arg: 1, scope: !570, file: !27, line: 61, type: !418)
!573 = !DILocalVariable(name: "elem", arg: 2, scope: !570, file: !27, line: 61, type: !24)
!574 = !DILocalVariable(name: "key", scope: !570, file: !27, line: 63, type: !24)
!575 = !DILocalVariable(name: "curr", scope: !570, file: !27, line: 64, type: !25)
!576 = !DILocalVariable(name: "__mptr", scope: !577, file: !27, line: 66, type: !36)
!577 = distinct !DILexicalBlock(scope: !578, file: !27, line: 66, column: 2)
!578 = distinct !DILexicalBlock(scope: !570, file: !27, line: 66, column: 2)
!579 = !DILocalVariable(name: "__mptr", scope: !580, file: !27, line: 66, type: !36)
!580 = distinct !DILexicalBlock(scope: !581, file: !27, line: 66, column: 2)
!581 = distinct !DILexicalBlock(scope: !578, file: !27, line: 66, column: 2)
!582 = !DILocalVariable(name: "node", scope: !570, file: !27, line: 70, type: !25)
!583 = !DILocation(line: 0, scope: !570)
!584 = !DILocation(line: 66, column: 2, scope: !578)
!585 = !DILocation(line: 66, column: 2, scope: !581)
!586 = !DILocation(line: 67, column: 13, scope: !587)
!587 = distinct !DILexicalBlock(scope: !588, file: !27, line: 67, column: 7)
!588 = distinct !DILexicalBlock(scope: !581, file: !27, line: 66, column: 46)
!589 = !DILocation(line: 67, column: 17, scope: !587)
!590 = distinct !{!590, !584, !591, !194, !195}
!591 = !DILocation(line: 69, column: 2, scope: !578)
!592 = !DILocation(line: 0, scope: !437, inlinedAt: !593)
!593 = distinct !DILocation(line: 68, column: 11, scope: !587)
!594 = !DILocation(line: 30, column: 10, scope: !448, inlinedAt: !593)
!595 = !DILocation(line: 73, column: 1, scope: !570)
!596 = distinct !DISubprogram(name: "set_remove", scope: !27, file: !27, line: 75, type: !544, scopeLine: 76, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !597)
!597 = !{!598, !599, !600, !601, !602, !605}
!598 = !DILocalVariable(name: "set", arg: 1, scope: !596, file: !27, line: 75, type: !418)
!599 = !DILocalVariable(name: "elem", arg: 2, scope: !596, file: !27, line: 75, type: !24)
!600 = !DILocalVariable(name: "key", scope: !596, file: !27, line: 77, type: !24)
!601 = !DILocalVariable(name: "curr", scope: !596, file: !27, line: 78, type: !25)
!602 = !DILocalVariable(name: "__mptr", scope: !603, file: !27, line: 80, type: !36)
!603 = distinct !DILexicalBlock(scope: !604, file: !27, line: 80, column: 2)
!604 = distinct !DILexicalBlock(scope: !596, file: !27, line: 80, column: 2)
!605 = !DILocalVariable(name: "__mptr", scope: !606, file: !27, line: 80, type: !36)
!606 = distinct !DILexicalBlock(scope: !607, file: !27, line: 80, column: 2)
!607 = distinct !DILexicalBlock(scope: !604, file: !27, line: 80, column: 2)
!608 = !DILocation(line: 0, scope: !596)
!609 = !DILocation(line: 80, column: 2, scope: !604)
!610 = !DILocation(line: 80, column: 2, scope: !607)
!611 = !DILocation(line: 81, column: 13, scope: !612)
!612 = distinct !DILexicalBlock(scope: !613, file: !27, line: 81, column: 7)
!613 = distinct !DILexicalBlock(scope: !607, file: !27, line: 80, column: 46)
!614 = !DILocation(line: 81, column: 17, scope: !612)
!615 = distinct !{!615, !609, !616, !194, !195}
!616 = !DILocation(line: 83, column: 2, scope: !604)
!617 = !DILocation(line: 0, scope: !512, inlinedAt: !618)
!618 = distinct !DILocation(line: 82, column: 11, scope: !612)
!619 = !DILocation(line: 40, column: 10, scope: !520, inlinedAt: !618)
!620 = !DILocation(line: 0, scope: !524, inlinedAt: !621)
!621 = distinct !DILocation(line: 43, column: 2, scope: !512, inlinedAt: !618)
!622 = !DILocation(line: 65, column: 20, scope: !524, inlinedAt: !621)
!623 = !DILocation(line: 65, column: 33, scope: !524, inlinedAt: !621)
!624 = !DILocation(line: 0, scope: !531, inlinedAt: !625)
!625 = distinct !DILocation(line: 65, column: 2, scope: !524, inlinedAt: !621)
!626 = !DILocation(line: 59, column: 8, scope: !531, inlinedAt: !625)
!627 = !DILocation(line: 59, column: 13, scope: !531, inlinedAt: !625)
!628 = !DILocation(line: 60, column: 13, scope: !531, inlinedAt: !625)
!629 = !DILocation(line: 66, column: 14, scope: !524, inlinedAt: !621)
!630 = !DILocation(line: 67, column: 14, scope: !524, inlinedAt: !621)
!631 = !DILocation(line: 44, column: 2, scope: !512, inlinedAt: !618)
!632 = !DILocation(line: 85, column: 1, scope: !596)
!633 = distinct !DISubprogram(name: "set_thread_num", scope: !45, file: !45, line: 26, type: !634, scopeLine: 27, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !636)
!634 = !DISubroutineType(types: !635)
!635 = !{null, !24}
!636 = !{!637}
!637 = !DILocalVariable(name: "i", arg: 1, scope: !633, file: !45, line: 26, type: !24)
!638 = !DILocation(line: 0, scope: !633)
!639 = !DILocation(line: 28, column: 2, scope: !633)
!640 = !DILocation(line: 28, column: 6, scope: !633)
!641 = !DILocation(line: 29, column: 1, scope: !633)
!642 = !DILocation(line: 33, column: 9, scope: !462)
!643 = !DILocation(line: 33, column: 2, scope: !462)
!644 = !DISubprogram(name: "model_assert", scope: !645, file: !645, line: 9, type: !646, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!645 = !DIFile(filename: "/home/bdemsky/mc/c11tester/test/trust/shim/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "5f971f71337ea65ed4eae6e2a2d73c56")
!646 = !DISubroutineType(types: !647)
!647 = !{null, !440, !648, !24}
!648 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !649, size: 64)
!649 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !39)
!650 = distinct !DISubprogram(name: "init", scope: !45, file: !45, line: 56, type: !651, scopeLine: 57, flags: DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !653)
!651 = !DISubroutineType(types: !652)
!652 = !{null}
!653 = !{!654, !656}
!654 = !DILocalVariable(name: "j", scope: !655, file: !45, line: 59, type: !24)
!655 = distinct !DILexicalBlock(scope: !650, file: !45, line: 59, column: 2)
!656 = !DILocalVariable(name: "i", scope: !657, file: !45, line: 63, type: !24)
!657 = distinct !DILexicalBlock(scope: !650, file: !45, line: 63, column: 2)
!658 = !DILocation(line: 58, column: 11, scope: !650)
!659 = !DILocation(line: 0, scope: !655)
!660 = !DILocation(line: 59, column: 2, scope: !655)
!661 = !DILocation(line: 0, scope: !415, inlinedAt: !662)
!662 = distinct !DILocation(line: 62, column: 2, scope: !650)
!663 = !DILocation(line: 0, scope: !423, inlinedAt: !664)
!664 = distinct !DILocation(line: 25, column: 2, scope: !415, inlinedAt: !662)
!665 = !DILocation(line: 33, column: 13, scope: !423, inlinedAt: !664)
!666 = !DILocation(line: 34, column: 13, scope: !423, inlinedAt: !664)
!667 = !DILocation(line: 0, scope: !657)
!668 = !DILocation(line: 63, column: 2, scope: !657)
!669 = !DILocation(line: 60, column: 3, scope: !670)
!670 = distinct !DILexicalBlock(scope: !655, file: !45, line: 59, column: 2)
!671 = !DILocation(line: 60, column: 12, scope: !670)
!672 = !DILocation(line: 59, column: 36, scope: !670)
!673 = !DILocation(line: 59, column: 20, scope: !670)
!674 = distinct !{!674, !660, !675, !194, !195}
!675 = !DILocation(line: 60, column: 14, scope: !655)
!676 = !DILocation(line: 65, column: 1, scope: !650)
!677 = !DILocation(line: 64, column: 19, scope: !678)
!678 = distinct !DILexicalBlock(scope: !657, file: !45, line: 63, column: 2)
!679 = !DILocation(line: 64, column: 3, scope: !678)
!680 = !DILocation(line: 63, column: 26, scope: !678)
!681 = !DILocation(line: 63, column: 20, scope: !678)
!682 = distinct !{!682, !668, !683, !194, !195}
!683 = !DILocation(line: 64, column: 21, scope: !657)
!684 = distinct !DISubprogram(name: "add_set", scope: !45, file: !45, line: 67, type: !54, scopeLine: 68, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !685)
!685 = !{!686, !687}
!686 = !DILocalVariable(name: "val", arg: 1, scope: !684, file: !45, line: 67, type: !56)
!687 = !DILocalVariable(name: "msg", scope: !684, file: !45, line: 69, type: !43)
!688 = !DILocation(line: 0, scope: !684)
!689 = !DILocation(line: 70, column: 23, scope: !684)
!690 = !{!691, !137, i64 48}
!691 = !{!"", !131, i64 0, !137, i64 48, !137, i64 52}
!692 = !DILocation(line: 70, column: 2, scope: !684)
!693 = !DILocation(line: 71, column: 7, scope: !684)
!694 = !DILocation(line: 71, column: 18, scope: !684)
!695 = !{!691, !137, i64 52}
!696 = !DILocation(line: 72, column: 1, scope: !684)
!697 = distinct !DISubprogram(name: "thread_n", scope: !45, file: !45, line: 74, type: !698, scopeLine: 75, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !700)
!698 = !DISubroutineType(types: !699)
!699 = !{!58, !58}
!700 = !{!701, !702, !703, !704, !706}
!701 = !DILocalVariable(name: "data", arg: 1, scope: !697, file: !45, line: 74, type: !58)
!702 = !DILocalVariable(name: "mtid", scope: !697, file: !45, line: 76, type: !24)
!703 = !DILocalVariable(name: "cmb", scope: !697, file: !45, line: 80, type: !62)
!704 = !DILocalVariable(name: "i", scope: !705, file: !45, line: 82, type: !24)
!705 = distinct !DILexicalBlock(scope: !697, file: !45, line: 82, column: 2)
!706 = !DILocalVariable(name: "m", scope: !707, file: !45, line: 83, type: !44)
!707 = distinct !DILexicalBlock(scope: !708, file: !45, line: 82, column: 36)
!708 = distinct !DILexicalBlock(scope: !705, file: !45, line: 82, column: 2)
!709 = distinct !DIAssignID()
!710 = !DILocation(line: 0, scope: !707)
!711 = !DILocation(line: 0, scope: !697)
!712 = !DILocation(line: 76, column: 13, scope: !697)
!713 = !DILocation(line: 0, scope: !633, inlinedAt: !714)
!714 = distinct !DILocation(line: 77, column: 2, scope: !697)
!715 = !DILocation(line: 28, column: 2, scope: !633, inlinedAt: !714)
!716 = !DILocation(line: 28, column: 6, scope: !633, inlinedAt: !714)
!717 = !DILocation(line: 0, scope: !705)
!718 = !DILocation(line: 82, column: 22, scope: !708)
!719 = !DILocation(line: 82, column: 20, scope: !708)
!720 = !DILocation(line: 82, column: 2, scope: !705)
!721 = !DILocation(line: 93, column: 2, scope: !697)
!722 = !DILocation(line: 83, column: 3, scope: !707)
!723 = !DILocation(line: 84, column: 18, scope: !707)
!724 = !{!691, !132, i64 8}
!725 = distinct !DIAssignID()
!726 = !DILocation(line: 85, column: 16, scope: !707)
!727 = distinct !DIAssignID()
!728 = !DILocation(line: 86, column: 14, scope: !707)
!729 = !DILocation(line: 86, column: 12, scope: !707)
!730 = distinct !DIAssignID()
!731 = !DILocation(line: 87, column: 19, scope: !707)
!732 = !{!691, !132, i64 0}
!733 = distinct !DIAssignID()
!734 = !DILocation(line: 0, scope: !114, inlinedAt: !735)
!735 = distinct !DILocation(line: 88, column: 3, scope: !707)
!736 = !DILocation(line: 0, scope: !124, inlinedAt: !737)
!737 = distinct !DILocation(line: 57, column: 2, scope: !114, inlinedAt: !735)
!738 = !DILocation(line: 63, column: 29, scope: !124, inlinedAt: !737)
!739 = distinct !DIAssignID()
!740 = !DILocation(line: 0, scope: !139, inlinedAt: !741)
!741 = distinct !DILocation(line: 64, column: 2, scope: !124, inlinedAt: !737)
!742 = !DILocation(line: 99, column: 21, scope: !139, inlinedAt: !741)
!743 = distinct !DIAssignID()
!744 = !DILocation(line: 0, scope: !150, inlinedAt: !745)
!745 = distinct !DILocation(line: 101, column: 38, scope: !139, inlinedAt: !741)
!746 = !DILocation(line: 159, column: 12, scope: !150, inlinedAt: !745)
!747 = distinct !DIAssignID()
!748 = !DILocation(line: 162, column: 3, scope: !150, inlinedAt: !745)
!749 = !DILocation(line: 163, column: 2, scope: !150, inlinedAt: !745)
!750 = !DILocation(line: 165, column: 12, scope: !150, inlinedAt: !745)
!751 = distinct !DIAssignID()
!752 = !DILocation(line: 166, column: 11, scope: !166, inlinedAt: !745)
!753 = !DILocation(line: 167, column: 3, scope: !168, inlinedAt: !745)
!754 = !DILocation(line: 168, column: 3, scope: !168, inlinedAt: !745)
!755 = !DILocation(line: 102, column: 6, scope: !171, inlinedAt: !741)
!756 = !DILocation(line: 103, column: 3, scope: !171, inlinedAt: !741)
!757 = !DILocation(line: 0, scope: !174, inlinedAt: !758)
!758 = distinct !DILocation(line: 58, column: 2, scope: !114, inlinedAt: !735)
!759 = !DILocation(line: 83, column: 2, scope: !174, inlinedAt: !758)
!760 = distinct !DIAssignID()
!761 = !DILocation(line: 84, column: 17, scope: !174, inlinedAt: !758)
!762 = !DILocation(line: 84, column: 9, scope: !174, inlinedAt: !758)
!763 = !DILocation(line: 84, column: 2, scope: !174, inlinedAt: !758)
!764 = !DILocation(line: 85, column: 7, scope: !185, inlinedAt: !758)
!765 = !DILocation(line: 86, column: 15, scope: !188, inlinedAt: !758)
!766 = !DILocation(line: 86, column: 13, scope: !188, inlinedAt: !758)
!767 = !DILocation(line: 86, column: 8, scope: !188, inlinedAt: !758)
!768 = distinct !{!768, !763, !769, !194, !195}
!769 = !DILocation(line: 90, column: 2, scope: !174, inlinedAt: !758)
!770 = !DILocation(line: 91, column: 2, scope: !174, inlinedAt: !758)
!771 = !DILocation(line: 92, column: 10, scope: !198, inlinedAt: !758)
!772 = !DILocation(line: 93, column: 3, scope: !198, inlinedAt: !758)
!773 = !DILocation(line: 89, column: 3, scope: !707)
!774 = !DILocation(line: 90, column: 2, scope: !708)
!775 = !DILocation(line: 82, column: 32, scope: !708)
!776 = distinct !{!776, !720, !777, !194, !195}
!777 = !DILocation(line: 90, column: 2, scope: !705)
!778 = distinct !DISubprogram(name: "main", scope: !779, file: !779, line: 10, type: !780, scopeLine: 11, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !783)
!779 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/data-structures/fcombiner-async/variants/main0.c", directory: "", checksumkind: CSK_MD5, checksum: "cac57fa6671d3f4f55ffe1361308780f")
!780 = !DISubroutineType(types: !781)
!781 = !{!24, !24, !782}
!782 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !38, size: 64)
!783 = !{!784, !785, !786, !787, !789}
!784 = !DILocalVariable(name: "argc", arg: 1, scope: !778, file: !779, line: 10, type: !24)
!785 = !DILocalVariable(name: "argv", arg: 2, scope: !778, file: !779, line: 10, type: !782)
!786 = !DILocalVariable(name: "cmb", scope: !778, file: !779, line: 12, type: !63)
!787 = !DILocalVariable(name: "i", scope: !788, file: !779, line: 18, type: !24)
!788 = distinct !DILexicalBlock(scope: !778, file: !779, line: 18, column: 2)
!789 = !DILocalVariable(name: "i", scope: !790, file: !779, line: 20, type: !24)
!790 = distinct !DILexicalBlock(scope: !778, file: !779, line: 20, column: 2)
!791 = distinct !DIAssignID()
!792 = !DILocation(line: 0, scope: !778)
!793 = !DILocation(line: 12, column: 2, scope: !778)
!794 = !DILocation(line: 58, column: 11, scope: !650, inlinedAt: !795)
!795 = distinct !DILocation(line: 15, column: 2, scope: !778)
!796 = !DILocation(line: 0, scope: !655, inlinedAt: !795)
!797 = !DILocation(line: 59, column: 2, scope: !655, inlinedAt: !795)
!798 = !DILocation(line: 0, scope: !415, inlinedAt: !799)
!799 = distinct !DILocation(line: 62, column: 2, scope: !650, inlinedAt: !795)
!800 = !DILocation(line: 0, scope: !423, inlinedAt: !801)
!801 = distinct !DILocation(line: 25, column: 2, scope: !415, inlinedAt: !799)
!802 = !DILocation(line: 33, column: 13, scope: !423, inlinedAt: !801)
!803 = !DILocation(line: 34, column: 13, scope: !423, inlinedAt: !801)
!804 = !DILocation(line: 0, scope: !657, inlinedAt: !795)
!805 = !DILocation(line: 63, column: 2, scope: !657, inlinedAt: !795)
!806 = !DILocation(line: 60, column: 3, scope: !670, inlinedAt: !795)
!807 = !DILocation(line: 60, column: 12, scope: !670, inlinedAt: !795)
!808 = !DILocation(line: 59, column: 36, scope: !670, inlinedAt: !795)
!809 = !DILocation(line: 59, column: 20, scope: !670, inlinedAt: !795)
!810 = distinct !{!810, !797, !811, !194, !195}
!811 = !DILocation(line: 60, column: 14, scope: !655, inlinedAt: !795)
!812 = !DILocation(line: 64, column: 19, scope: !678, inlinedAt: !795)
!813 = !DILocation(line: 64, column: 3, scope: !678, inlinedAt: !795)
!814 = !DILocation(line: 63, column: 26, scope: !678, inlinedAt: !795)
!815 = !DILocation(line: 63, column: 20, scope: !678, inlinedAt: !795)
!816 = distinct !{!816, !805, !817, !194, !195}
!817 = !DILocation(line: 64, column: 21, scope: !657, inlinedAt: !795)
!818 = !DILocation(line: 0, scope: !239, inlinedAt: !819)
!819 = distinct !DILocation(line: 16, column: 2, scope: !778)
!820 = !DILocation(line: 71, column: 16, scope: !239, inlinedAt: !819)
!821 = distinct !DIAssignID()
!822 = !DILocation(line: 0, scope: !788)
!823 = !DILocation(line: 18, column: 2, scope: !788)
!824 = !DILocation(line: 19, column: 19, scope: !825)
!825 = distinct !DILexicalBlock(scope: !788, file: !779, line: 18, column: 2)
!826 = !DILocation(line: 19, column: 3, scope: !825)
!827 = !DILocation(line: 18, column: 36, scope: !825)
!828 = !DILocation(line: 18, column: 20, scope: !825)
!829 = distinct !{!829, !823, !830, !194, !195}
!830 = !DILocation(line: 19, column: 51, scope: !788)
!831 = !DILocation(line: 24, column: 1, scope: !778)
!832 = !DILocation(line: 23, column: 2, scope: !778)
!833 = !DILocation(line: 0, scope: !790)
!834 = !DILocation(line: 21, column: 16, scope: !835)
!835 = distinct !DILexicalBlock(scope: !790, file: !779, line: 20, column: 2)
!836 = !{!837, !837, i64 0}
!837 = !{!"long", !133, i64 0}
!838 = !DILocation(line: 21, column: 3, scope: !835)
!839 = !DILocation(line: 20, column: 36, scope: !835)
!840 = !DILocation(line: 20, column: 20, scope: !835)
!841 = !DILocation(line: 20, column: 2, scope: !790)
!842 = distinct !{!842, !841, !843, !194, !195}
!843 = !DILocation(line: 21, column: 32, scope: !790)
!844 = !DISubprogram(name: "pthread_create", scope: !845, file: !845, line: 202, type: !846, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!845 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!846 = !DISubroutineType(types: !847)
!847 = !{!24, !848, !850, !862, !863}
!848 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !849)
!849 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !80, size: 64)
!850 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !851)
!851 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !852, size: 64)
!852 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !853)
!853 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !81, line: 62, baseType: !854)
!854 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !81, line: 56, size: 448, elements: !855)
!855 = !{!856, !860}
!856 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !854, file: !81, line: 58, baseType: !857, size: 448)
!857 = !DICompositeType(tag: DW_TAG_array_type, baseType: !39, size: 448, elements: !858)
!858 = !{!859}
!859 = !DISubrange(count: 56)
!860 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !854, file: !81, line: 59, baseType: !861, size: 64)
!861 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!862 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !698, size: 64)
!863 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !58)
!864 = !DISubprogram(name: "pthread_join", scope: !845, file: !845, line: 219, type: !865, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!865 = !DISubroutineType(types: !866)
!866 = !{!24, !80, !867}
!867 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !58, size: 64)
!868 = !DISubprogram(name: "__VERIFIER_assume", scope: !869, file: !869, line: 8, type: !634, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!869 = !DIFile(filename: "/home/bdemsky/mc/c11tester/test/trust/shim/genmc.h", directory: "", checksumkind: CSK_MD5, checksum: "4f26c009591a303c9697a119d4bcbcfb")
