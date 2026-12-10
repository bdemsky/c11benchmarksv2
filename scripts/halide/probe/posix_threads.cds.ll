; ModuleID = '/home/bdemsky/mc/benchmarks/src/halide/src/runtime/posix_threads.cpp'
source_filename = "/home/bdemsky/mc/benchmarks/src/halide/src/runtime/posix_threads.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-unknown-unknown"

%"struct.Halide::Runtime::Internal::Synchronization::hash_table" = type { [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"] }
%"struct.Halide::Runtime::Internal::Synchronization::hash_bucket" = type { %"class.Halide::Runtime::Internal::Synchronization::word_lock", ptr, ptr }
%"class.Halide::Runtime::Internal::Synchronization::word_lock" = type { i64 }
%"struct.Halide::Runtime::Internal::work_queue_t" = type { %struct.halide_mutex, i32, i32, ptr, i32, i32, i32, %"struct.Halide::Runtime::Internal::halide_cond_with_spinning", %"struct.Halide::Runtime::Internal::halide_cond_with_spinning", %"struct.Halide::Runtime::Internal::halide_cond_with_spinning", %"struct.Halide::Runtime::Internal::halide_cond_with_spinning", i32, i32, i32, [256 x ptr], i8, i8, i32, i32, [256 x i8] }
%struct.halide_mutex = type { [1 x i64] }
%"struct.Halide::Runtime::Internal::halide_cond_with_spinning" = type { %struct.halide_cond, i64 }
%struct.halide_cond = type { [1 x i64] }
%"struct.Halide::Runtime::Internal::Synchronization::word_lock_queue_data" = type { %"struct.Halide::Runtime::Internal::Synchronization::thread_parker", ptr, ptr, ptr }
%"struct.Halide::Runtime::Internal::Synchronization::thread_parker" = type <{ %struct.pthread_mutex_t, %struct.pthread_cond_t, i8, [7 x i8] }>
%struct.pthread_mutex_t = type { [8 x i64] }
%struct.pthread_cond_t = type { [8 x i64] }
%"struct.Halide::Runtime::Internal::Synchronization::queue_data" = type { %"struct.Halide::Runtime::Internal::Synchronization::thread_parker", i64, ptr, i64 }
%"struct.Halide::Runtime::Internal::Synchronization::validate_action" = type { i8, i64 }
%"struct.Halide::Runtime::Internal::Synchronization::bucket_pair" = type { ptr, ptr }
%"struct.Halide::Runtime::Internal::Synchronization::mutex_parking_control" = type { %"struct.Halide::Runtime::Internal::Synchronization::parking_control", ptr }
%"struct.Halide::Runtime::Internal::Synchronization::parking_control" = type { ptr }
%"struct.Halide::Runtime::Internal::Synchronization::broadcast_parking_control" = type { %"struct.Halide::Runtime::Internal::Synchronization::parking_control", ptr, ptr }
%"struct.Halide::Runtime::Internal::Synchronization::signal_parking_control" = type { %"struct.Halide::Runtime::Internal::Synchronization::parking_control", ptr, ptr }
%"struct.Halide::Runtime::Internal::Synchronization::wait_parking_control" = type { %"struct.Halide::Runtime::Internal::Synchronization::parking_control", ptr, ptr }
%struct.halide_semaphore_acquire_t = type { ptr, i32 }
%"struct.Halide::Runtime::Internal::work" = type { %struct.halide_parallel_task_t, ptr, ptr, ptr, i32, ptr, i32, ptr, i32, i32, i32, i8 }
%struct.halide_parallel_task_t = type { ptr, ptr, ptr, ptr, i32, i32, i32, i32, i8 }

$_ZN6Halide7Runtime8Internal15Synchronization21mutex_parking_control8validateERNS2_15validate_actionE = comdat any

$_ZN6Halide7Runtime8Internal15Synchronization15parking_control12before_sleepEv = comdat any

$_ZN6Halide7Runtime8Internal15Synchronization21mutex_parking_control6unparkEib = comdat any

$_ZN6Halide7Runtime8Internal15Synchronization15parking_control16requeue_callbackERKNS2_15validate_actionEbb = comdat any

$_ZN6Halide7Runtime8Internal15Synchronization15parking_control8validateERNS2_15validate_actionE = comdat any

$_ZN6Halide7Runtime8Internal15Synchronization15parking_control6unparkEib = comdat any

$_ZN6Halide7Runtime8Internal15Synchronization25broadcast_parking_control8validateERNS2_15validate_actionE = comdat any

$_ZN6Halide7Runtime8Internal15Synchronization25broadcast_parking_control16requeue_callbackERKNS2_15validate_actionEbb = comdat any

$_ZN6Halide7Runtime8Internal15Synchronization22signal_parking_control6unparkEib = comdat any

$_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control8validateERNS2_15validate_actionE = comdat any

$_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control12before_sleepEv = comdat any

$_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control6unparkEib = comdat any

$_ZTVN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE = comdat any

$_ZTVN6Halide7Runtime8Internal15Synchronization25broadcast_parking_controlE = comdat any

$_ZTVN6Halide7Runtime8Internal15Synchronization22signal_parking_controlE = comdat any

$_ZTVN6Halide7Runtime8Internal15Synchronization20wait_parking_controlE = comdat any

@.str = private unnamed_addr constant [129 x i8] c"/home/bdemsky/mc/benchmarks/src/halide/src/runtime/synchronization_common.h:251 halide_abort_if_false() failed: next != nullptr\0A\00", align 1
@_ZN6Halide7Runtime8Internal15Synchronization5tableE = weak global %"struct.Halide::Runtime::Internal::Synchronization::hash_table" zeroinitializer, align 8
@_ZN6Halide7Runtime8Internal16keep_awake_countE = weak global i32 0, align 4
@.str.1 = private unnamed_addr constant [15 x i8] c"HL_NUM_THREADS\00", align 1
@.str.2 = private unnamed_addr constant [14 x i8] c"HL_NUMTHREADS\00", align 1
@_ZN6Halide7Runtime8Internal10work_queueE = weak global %"struct.Halide::Runtime::Internal::work_queue_t" zeroinitializer, align 8
@_ZN6Halide7Runtime8Internal14custom_do_taskE = weak local_unnamed_addr global ptr @halide_default_do_task, align 8
@_ZN6Halide7Runtime8Internal19custom_do_loop_taskE = weak local_unnamed_addr global ptr @halide_default_do_loop_task, align 8
@_ZN6Halide7Runtime8Internal17custom_do_par_forE = weak local_unnamed_addr global ptr @halide_default_do_par_for, align 8
@_ZN6Halide7Runtime8Internal24custom_do_parallel_tasksE = weak local_unnamed_addr global ptr @halide_default_do_parallel_tasks, align 8
@_ZN6Halide7Runtime8Internal21custom_semaphore_initE = weak local_unnamed_addr global ptr @halide_default_semaphore_init, align 8
@_ZN6Halide7Runtime8Internal28custom_semaphore_try_acquireE = weak local_unnamed_addr global ptr @halide_default_semaphore_try_acquire, align 8
@_ZN6Halide7Runtime8Internal24custom_semaphore_releaseE = weak local_unnamed_addr global ptr @halide_default_semaphore_release, align 8
@.str.3 = private unnamed_addr constant [38 x i8] c"halide_set_num_threads: must be >= 0.\00", align 1
@.str.4 = private unnamed_addr constant [101 x i8] c"halide_thread_pool_keep_awake(false) called without a matching halide_thread_pool_keep_awake(true).\0A\00", align 1
@_ZTVN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE = linkonce_odr unnamed_addr constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr null, ptr @_ZN6Halide7Runtime8Internal15Synchronization21mutex_parking_control8validateERNS2_15validate_actionE, ptr @_ZN6Halide7Runtime8Internal15Synchronization15parking_control12before_sleepEv, ptr @_ZN6Halide7Runtime8Internal15Synchronization21mutex_parking_control6unparkEib, ptr @_ZN6Halide7Runtime8Internal15Synchronization15parking_control16requeue_callbackERKNS2_15validate_actionEbb] }, comdat, align 8
@_ZTVN6Halide7Runtime8Internal15Synchronization25broadcast_parking_controlE = linkonce_odr unnamed_addr constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr null, ptr @_ZN6Halide7Runtime8Internal15Synchronization25broadcast_parking_control8validateERNS2_15validate_actionE, ptr @_ZN6Halide7Runtime8Internal15Synchronization15parking_control12before_sleepEv, ptr @_ZN6Halide7Runtime8Internal15Synchronization15parking_control6unparkEib, ptr @_ZN6Halide7Runtime8Internal15Synchronization25broadcast_parking_control16requeue_callbackERKNS2_15validate_actionEbb] }, comdat, align 8
@_ZTVN6Halide7Runtime8Internal15Synchronization22signal_parking_controlE = linkonce_odr unnamed_addr constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr null, ptr @_ZN6Halide7Runtime8Internal15Synchronization15parking_control8validateERNS2_15validate_actionE, ptr @_ZN6Halide7Runtime8Internal15Synchronization15parking_control12before_sleepEv, ptr @_ZN6Halide7Runtime8Internal15Synchronization22signal_parking_control6unparkEib, ptr @_ZN6Halide7Runtime8Internal15Synchronization15parking_control16requeue_callbackERKNS2_15validate_actionEbb] }, comdat, align 8
@.str.5 = private unnamed_addr constant [123 x i8] c"/home/bdemsky/mc/benchmarks/src/halide/src/runtime/synchronization_common.h:861 halide_abort_if_false() failed: val & 0x1\0A\00", align 1
@_ZTVN6Halide7Runtime8Internal15Synchronization20wait_parking_controlE = linkonce_odr unnamed_addr constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr null, ptr @_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control8validateERNS2_15validate_actionE, ptr @_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control12before_sleepEv, ptr @_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control6unparkEib, ptr @_ZN6Halide7Runtime8Internal15Synchronization15parking_control16requeue_callbackERKNS2_15validate_actionEbb] }, comdat, align 8
@.str.6 = private unnamed_addr constant [185 x i8] c"/home/bdemsky/mc/benchmarks/src/halide/src/runtime/thread_pool_common.h:264 halide_abort_if_false() failed: bytes == limit && \22Logic error in thread pool work queue initialization.\\n\22\0A\00", align 1
@llvm.global_dtors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @halide_thread_pool_cleanup, ptr null }]
@0 = private unnamed_addr constant [78 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv: spin loop\00", align 1
@1 = private unnamed_addr constant [67 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv\00", align 1
@2 = private unnamed_addr constant [81 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv: spin loop\00", align 1
@3 = private unnamed_addr constant [70 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv\00", align 1
@4 = private unnamed_addr constant [60 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization11lock_bucketEm\00", align 1
@5 = private unnamed_addr constant [66 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization16lock_bucket_pairEmm\00", align 1
@6 = private unnamed_addr constant [85 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization18unlock_bucket_pairERNS2_11bucket_pairE\00", align 1
@7 = private unnamed_addr constant [69 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization15parking_control4parkEm\00", align 1
@8 = private unnamed_addr constant [76 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization15parking_control10unpark_oneEm\00", align 1
@9 = private unnamed_addr constant [82 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization15parking_control14unpark_requeueEmmm\00", align 1
@10 = private unnamed_addr constant [29 x i8] c"halide_mutex_lock: spin loop\00", align 1
@11 = private unnamed_addr constant [18 x i8] c"halide_mutex_lock\00", align 1
@12 = private unnamed_addr constant [20 x i8] c"halide_mutex_unlock\00", align 1
@13 = private unnamed_addr constant [22 x i8] c"halide_cond_broadcast\00", align 1
@14 = private unnamed_addr constant [19 x i8] c"halide_cond_signal\00", align 1
@15 = private unnamed_addr constant [28 x i8] c"halide_cond_wait: spin loop\00", align 1
@16 = private unnamed_addr constant [17 x i8] c"halide_cond_wait\00", align 1
@17 = private unnamed_addr constant [61 x i8] c"_ZN6Halide7Runtime8Internal19worker_thread_stallEPNS1_4workE\00", align 1
@18 = private unnamed_addr constant [50 x i8] c"_ZN6Halide7Runtime8Internal18worker_thread_idleEv\00", align 1
@19 = private unnamed_addr constant [66 x i8] c"_ZN6Halide7Runtime8Internal34worker_thread_blocked_on_semaphoreEv\00", align 1
@20 = private unnamed_addr constant [70 x i8] c"_ZN6Halide7Runtime8Internal28worker_thread_already_lockedEPNS1_4workE\00", align 1
@21 = private unnamed_addr constant [73 x i8] c"_ZN6Halide7Runtime8Internal27enqueue_work_already_lockedEiPNS1_4workES3_\00", align 1
@22 = private unnamed_addr constant [30 x i8] c"halide_default_semaphore_init\00", align 1
@23 = private unnamed_addr constant [48 x i8] c"halide_default_semaphore_try_acquire: spin loop\00", align 1
@24 = private unnamed_addr constant [37 x i8] c"halide_default_semaphore_try_acquire\00", align 1
@25 = private unnamed_addr constant [33 x i8] c"halide_default_semaphore_release\00", align 1
@26 = private unnamed_addr constant [28 x i8] c"halide_shutdown_thread_pool\00", align 1
@27 = private unnamed_addr constant [41 x i8] c"halide_thread_pool_keep_awake: spin loop\00", align 1
@28 = private unnamed_addr constant [30 x i8] c"halide_thread_pool_keep_awake\00", align 1
@29 = private unnamed_addr constant [101 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization21mutex_parking_control8validateERNS2_15validate_actionE\00", align 1
@30 = private unnamed_addr constant [78 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization21mutex_parking_control6unparkEib\00", align 1
@31 = private unnamed_addr constant [116 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization25broadcast_parking_control8validateERNS2_15validate_actionE: spin loop\00", align 1
@32 = private unnamed_addr constant [105 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization25broadcast_parking_control8validateERNS2_15validate_actionE\00", align 1
@33 = private unnamed_addr constant [117 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization25broadcast_parking_control16requeue_callbackERKNS2_15validate_actionEbb\00", align 1
@34 = private unnamed_addr constant [79 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization22signal_parking_control6unparkEib\00", align 1
@35 = private unnamed_addr constant [100 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control8validateERNS2_15validate_actionE\00", align 1
@36 = private unnamed_addr constant [83 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control12before_sleepEv\00", align 1
@37 = private unnamed_addr constant [1 x i8] zeroinitializer, align 1
@38 = private unnamed_addr constant [77 x i8] c"_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control6unparkEib\00", align 1

; Function Attrs: mustprogress nounwind sanitize_thread
define weak noundef ptr @_ZN6Halide7Runtime8Internal19spawn_thread_helperEPv(ptr noundef %0) #0 {
  call void @cds_load64(ptr %0)
  %2 = load ptr, ptr %0, align 8, !tbaa !4
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 8
  call void @cds_load64(ptr %3)
  %4 = load ptr, ptr %3, align 8, !tbaa !10
  tail call void %2(ptr noundef %4) #5
  ret ptr null
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nounwind sanitize_thread
define weak ptr @halide_spawn_thread(ptr noundef %0, ptr noundef %1) local_unnamed_addr #0 {
  %3 = tail call ptr @malloc(i64 noundef 24) #5
  call void @cds_store64(ptr %3)
  store ptr %0, ptr %3, align 8, !tbaa !4
  %4 = getelementptr inbounds nuw i8, ptr %3, i64 8
  call void @cds_store64(ptr %4)
  store ptr %1, ptr %4, align 8, !tbaa !10
  %5 = getelementptr inbounds nuw i8, ptr %3, i64 16
  call void @cds_store64(ptr %5)
  store i64 0, ptr %5, align 8, !tbaa !11
  %6 = tail call i32 @pthread_create(ptr noundef nonnull %5, ptr noundef null, ptr noundef nonnull @_ZN6Halide7Runtime8Internal19spawn_thread_helperEPv, ptr noundef nonnull %3) #5
  ret ptr %3
}

declare ptr @malloc(i64 noundef) local_unnamed_addr #2

declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @halide_join_thread(ptr noundef %0) local_unnamed_addr #0 {
  %2 = alloca ptr, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #4
  call void @cds_store64(ptr %2)
  store ptr null, ptr %2, align 8, !tbaa !12
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 16
  call void @cds_load64(ptr %3)
  %4 = load i64, ptr %3, align 8, !tbaa !11
  %5 = call i32 @pthread_join(i64 noundef %4, ptr noundef nonnull %2) #5
  call void @free(ptr noundef %0) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #4
  ret void
}

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #2

declare void @free(ptr noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %0) local_unnamed_addr #0 align 2 {
  call void @cds_func_entry(ptr @1)
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::word_lock_queue_data", align 8
  %3 = call i64 @cds_atomic_load64(ptr %0, i32 0, ptr @37)
  %4 = getelementptr inbounds nuw i8, ptr %2, i64 128
  %5 = getelementptr inbounds nuw i8, ptr %2, i64 64
  %6 = getelementptr inbounds nuw i8, ptr %2, i64 136
  %7 = getelementptr inbounds nuw i8, ptr %2, i64 144
  %8 = getelementptr inbounds nuw i8, ptr %2, i64 152
  %9 = ptrtoint ptr %2 to i64
  br label %10

10:                                               ; preds = %70, %1
  %11 = phi i64 [ %3, %1 ], [ %71, %70 ]
  %12 = phi i32 [ 40, %1 ], [ %72, %70 ]
  br label %13

13:                                               ; preds = %10, %26
  %14 = phi i64 [ %25, %26 ], [ %11, %10 ]
  call void @cds_spin_start()
  %15 = and i64 %14, 1
  %16 = icmp eq i64 %15, 0
  br i1 %16, label %17, label %27

17:                                               ; preds = %13
  %18 = or disjoint i64 %14, 1
  %19 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 %14, i64 %18, i32 2, i32 0, ptr @37)
  %20 = icmp eq i64 %19, %14
  %21 = insertvalue { i64, i1 } undef, i64 %19, 0
  %22 = insertvalue { i64, i1 } %21, i1 %20, 1
  %23 = extractvalue { i64, i1 } %22, 1
  br i1 %23, label %73, label %24

24:                                               ; preds = %17
  %25 = extractvalue { i64, i1 } %22, 0
  br label %26

26:                                               ; preds = %24
  call void @cds_spin_block(ptr @0)
  br label %13

27:                                               ; preds = %13
  %28 = icmp ugt i64 %14, 3
  %29 = icmp sgt i32 %12, 0
  %30 = select i1 %28, i1 %29, i1 false
  br i1 %30, label %31, label %36

31:                                               ; preds = %27
  %32 = add nsw i32 %12, -1
  %33 = icmp eq i32 %32, 0
  br i1 %33, label %36, label %34

34:                                               ; preds = %31
  call void @halide_thread_yield() #5
  %35 = call i64 @cds_atomic_load64(ptr %0, i32 0, ptr @37)
  br label %70

36:                                               ; preds = %31, %27
  %37 = phi i32 [ %12, %27 ], [ 0, %31 ]
  call void @llvm.lifetime.start.p0(i64 160, ptr nonnull %2) #4
  store i8 0, ptr %4, align 8, !tbaa !13
  %38 = call i32 @pthread_mutex_init(ptr noundef nonnull align 8 dereferenceable(160) %2, ptr noundef null) #5
  %39 = call i32 @pthread_cond_init(ptr noundef nonnull %5, ptr noundef null) #5
  store ptr null, ptr %6, align 8, !tbaa !18
  store ptr null, ptr %7, align 8, !tbaa !21
  store ptr null, ptr %8, align 8, !tbaa !22
  store i8 1, ptr %4, align 8, !tbaa !13
  %40 = and i64 %14, -4
  %41 = icmp eq i64 %40, 0
  br i1 %41, label %42, label %43

42:                                               ; preds = %36
  store ptr %2, ptr %8, align 8, !tbaa !22
  br label %45

43:                                               ; preds = %36
  %44 = inttoptr i64 %40 to ptr
  store ptr %44, ptr %6, align 8, !tbaa !18
  br label %45

45:                                               ; preds = %43, %42
  %46 = and i64 %14, 3
  %47 = or disjoint i64 %46, %9
  %48 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 %14, i64 %47, i32 3, i32 0, ptr @37)
  %49 = icmp eq i64 %48, %14
  %50 = insertvalue { i64, i1 } undef, i64 %48, 0
  %51 = insertvalue { i64, i1 } %50, i1 %49, 1
  %52 = extractvalue { i64, i1 } %51, 1
  br i1 %52, label %55, label %53

53:                                               ; preds = %45
  %54 = extractvalue { i64, i1 } %51, 0
  br label %65

55:                                               ; preds = %45
  %56 = call i32 @pthread_mutex_lock(ptr noundef nonnull align 8 dereferenceable(129) %2) #5
  br label %57

57:                                               ; preds = %60, %55
  %58 = load i8, ptr %4, align 8, !tbaa !13, !range !23, !noundef !24
  %59 = trunc nuw i8 %58 to i1
  br i1 %59, label %60, label %62

60:                                               ; preds = %57
  %61 = call i32 @pthread_cond_wait(ptr noundef nonnull %5, ptr noundef nonnull align 8 dereferenceable(129) %2) #5
  br label %57, !llvm.loop !25

62:                                               ; preds = %57
  %63 = call i32 @pthread_mutex_unlock(ptr noundef nonnull align 8 dereferenceable(129) %2) #5
  %64 = call i64 @cds_atomic_load64(ptr %0, i32 0, ptr @37)
  br label %65

65:                                               ; preds = %53, %62
  %66 = phi i64 [ %64, %62 ], [ %54, %53 ]
  %67 = phi i32 [ 40, %62 ], [ %37, %53 ]
  %68 = call i32 @pthread_cond_destroy(ptr noundef nonnull %5) #5
  %69 = call i32 @pthread_mutex_destroy(ptr noundef nonnull align 8 dereferenceable(160) %2) #5
  call void @llvm.lifetime.end.p0(i64 160, ptr nonnull %2) #4
  br label %70

70:                                               ; preds = %65, %34
  %71 = phi i64 [ %35, %34 ], [ %66, %65 ]
  %72 = phi i32 [ %32, %34 ], [ %67, %65 ]
  br label %10, !llvm.loop !27

73:                                               ; preds = %17
  call void @cds_func_exit(ptr @1)
  ret void
}

declare void @halide_thread_yield() local_unnamed_addr #2

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %0) local_unnamed_addr #0 align 2 {
  call void @cds_func_entry(ptr @3)
  %2 = call i64 @cds_atomic_load64(ptr %0, i32 0, ptr @37)
  br label %3

3:                                                ; preds = %17, %1
  %4 = phi i64 [ %2, %1 ], [ %16, %17 ]
  call void @cds_spin_start()
  %5 = and i64 %4, 2
  %6 = icmp ne i64 %5, 0
  %7 = icmp ult i64 %4, 4
  %8 = or i1 %7, %6
  br i1 %8, label %77, label %9

9:                                                ; preds = %3
  %10 = or disjoint i64 %4, 2
  %11 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 %4, i64 %10, i32 2, i32 0, ptr @37)
  %12 = icmp eq i64 %11, %4
  %13 = insertvalue { i64, i1 } undef, i64 %11, 0
  %14 = insertvalue { i64, i1 } %13, i1 %12, 1
  %15 = extractvalue { i64, i1 } %14, 1
  %16 = extractvalue { i64, i1 } %14, 0
  br i1 %15, label %18, label %17

17:                                               ; preds = %9
  call void @cds_spin_block(ptr @2)
  br label %3

18:                                               ; preds = %9, %48
  %19 = phi i64 [ %49, %48 ], [ %16, %9 ]
  %20 = and i64 %19, -4
  %21 = inttoptr i64 %20 to ptr
  %22 = getelementptr inbounds nuw i8, ptr %21, i64 152
  br label %23

23:                                               ; preds = %33, %18
  %24 = phi ptr [ %22, %18 ], [ %35, %33 ]
  %25 = phi ptr [ %21, %18 ], [ %30, %33 ]
  call void @cds_load64(ptr %24)
  %26 = load ptr, ptr %24, align 8, !tbaa !22
  %27 = icmp eq ptr %26, null
  br i1 %27, label %28, label %36

28:                                               ; preds = %23
  %29 = getelementptr inbounds nuw i8, ptr %25, i64 136
  call void @cds_load64(ptr %29)
  %30 = load ptr, ptr %29, align 8, !tbaa !18
  %31 = icmp eq ptr %30, null
  br i1 %31, label %32, label %33

32:                                               ; preds = %28
  tail call void @halide_print(ptr noundef null, ptr noundef nonnull @.str) #5
  tail call void @abort() #5
  br label %33

33:                                               ; preds = %32, %28
  %34 = getelementptr inbounds nuw i8, ptr %30, i64 144
  call void @cds_store64(ptr %34)
  store ptr %25, ptr %34, align 8, !tbaa !21
  %35 = getelementptr inbounds nuw i8, ptr %30, i64 152
  br label %23, !llvm.loop !28

36:                                               ; preds = %23
  call void @cds_store64(ptr %22)
  store ptr %26, ptr %22, align 8, !tbaa !22
  %37 = and i64 %19, 1
  %38 = icmp eq i64 %37, 0
  br i1 %38, label %50, label %39

39:                                               ; preds = %36
  %40 = and i64 %19, -3
  %41 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 %19, i64 %40, i32 4, i32 0, ptr @37)
  %42 = icmp eq i64 %41, %19
  %43 = insertvalue { i64, i1 } undef, i64 %41, 0
  %44 = insertvalue { i64, i1 } %43, i1 %42, 1
  %45 = extractvalue { i64, i1 } %44, 1
  br i1 %45, label %77, label %46

46:                                               ; preds = %39
  %47 = extractvalue { i64, i1 } %44, 0
  call void @cds_atomic_thread_fence(i32 2, ptr @37)
  br label %48

48:                                               ; preds = %54, %46
  %49 = phi i64 [ %47, %46 ], [ %55, %54 ]
  br label %18, !llvm.loop !29

50:                                               ; preds = %36
  %51 = getelementptr inbounds nuw i8, ptr %26, i64 144
  call void @cds_load64(ptr %51)
  %52 = load ptr, ptr %51, align 8, !tbaa !21
  %53 = icmp eq ptr %52, null
  br i1 %53, label %54, label %69

54:                                               ; preds = %50, %67
  %55 = phi i64 [ %65, %67 ], [ %19, %50 ]
  %56 = phi i1 [ %66, %67 ], [ false, %50 ]
  br i1 %56, label %48, label %57

57:                                               ; preds = %54
  %58 = and i64 %55, 1
  %59 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 %55, i64 %58, i32 4, i32 0, ptr @37)
  %60 = icmp eq i64 %59, %55
  %61 = insertvalue { i64, i1 } undef, i64 %59, 0
  %62 = insertvalue { i64, i1 } %61, i1 %60, 1
  %63 = extractvalue { i64, i1 } %62, 1
  br i1 %63, label %71, label %64

64:                                               ; preds = %57
  %65 = extractvalue { i64, i1 } %62, 0
  %66 = icmp ugt i64 %65, 3
  br i1 %66, label %68, label %67

67:                                               ; preds = %64, %68
  br label %54, !llvm.loop !30

68:                                               ; preds = %64
  call void @cds_atomic_thread_fence(i32 2, ptr @37)
  br label %67

69:                                               ; preds = %50
  call void @cds_store64(ptr %22)
  store ptr %52, ptr %22, align 8, !tbaa !22
  %70 = call i64 @cds_atomic_fetch_and64(ptr %0, i64 -3, i32 3, ptr @37)
  br label %71

71:                                               ; preds = %57, %69
  %72 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull align 8 dereferenceable(129) %26) #5
  %73 = getelementptr inbounds nuw i8, ptr %26, i64 128
  call void @cds_store8(ptr %73)
  store i8 0, ptr %73, align 8, !tbaa !13
  %74 = getelementptr inbounds nuw i8, ptr %26, i64 64
  %75 = tail call i32 @pthread_cond_signal(ptr noundef nonnull %74) #5
  %76 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull align 8 dereferenceable(129) %26) #5
  br label %77

77:                                               ; preds = %3, %39, %71
  call void @cds_func_exit(ptr @3)
  ret void
}

declare extern_weak void @halide_print(ptr noundef, ptr noundef) local_unnamed_addr #2

declare void @abort() local_unnamed_addr #2

; Function Attrs: mustprogress nounwind sanitize_thread
define weak noundef nonnull align 8 dereferenceable(24) ptr @_ZN6Halide7Runtime8Internal15Synchronization11lock_bucketEm(i64 noundef %0) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @4)
  %2 = mul i64 %0, -7046029254386353131
  %3 = lshr i64 %2, 54
  %4 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %3
  %5 = call i64 @cds_atomic_compare_exchange64_v1(ptr %4, i64 0, i64 1, i32 2, i32 0, ptr @37)
  %6 = icmp eq i64 %5, 0
  %7 = insertvalue { i64, i1 } undef, i64 %5, 0
  %8 = insertvalue { i64, i1 } %7, i1 %6, 1
  %9 = extractvalue { i64, i1 } %8, 1
  br i1 %9, label %11, label %10

10:                                               ; preds = %1
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %4) #6
  br label %11

11:                                               ; preds = %1, %10
  call void @cds_func_exit(ptr @4)
  ret ptr %4
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak { ptr, ptr } @_ZN6Halide7Runtime8Internal15Synchronization16lock_bucket_pairEmm(i64 noundef %0, i64 noundef %1) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @5)
  %3 = mul i64 %0, -7046029254386353131
  %4 = lshr i64 %3, 54
  %5 = mul i64 %1, -7046029254386353131
  %6 = lshr i64 %5, 54
  %7 = icmp eq i64 %4, %6
  br i1 %7, label %8, label %15

8:                                                ; preds = %2
  %9 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %4
  %10 = call i64 @cds_atomic_compare_exchange64_v1(ptr %9, i64 0, i64 1, i32 2, i32 0, ptr @37)
  %11 = icmp eq i64 %10, 0
  %12 = insertvalue { i64, i1 } undef, i64 %10, 0
  %13 = insertvalue { i64, i1 } %12, i1 %11, 1
  %14 = extractvalue { i64, i1 } %13, 1
  br i1 %14, label %51, label %47

15:                                               ; preds = %2
  %16 = icmp samesign ult i64 %4, %6
  br i1 %16, label %17, label %32

17:                                               ; preds = %15
  %18 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %4
  %19 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %6
  %20 = call i64 @cds_atomic_compare_exchange64_v1(ptr %18, i64 0, i64 1, i32 2, i32 0, ptr @37)
  %21 = icmp eq i64 %20, 0
  %22 = insertvalue { i64, i1 } undef, i64 %20, 0
  %23 = insertvalue { i64, i1 } %22, i1 %21, 1
  %24 = extractvalue { i64, i1 } %23, 1
  br i1 %24, label %26, label %25

25:                                               ; preds = %17
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %18) #6
  br label %26

26:                                               ; preds = %17, %25
  %27 = call i64 @cds_atomic_compare_exchange64_v1(ptr %19, i64 0, i64 1, i32 2, i32 0, ptr @37)
  %28 = icmp eq i64 %27, 0
  %29 = insertvalue { i64, i1 } undef, i64 %27, 0
  %30 = insertvalue { i64, i1 } %29, i1 %28, 1
  %31 = extractvalue { i64, i1 } %30, 1
  br i1 %31, label %51, label %47

32:                                               ; preds = %15
  %33 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %6
  %34 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %4
  %35 = call i64 @cds_atomic_compare_exchange64_v1(ptr %33, i64 0, i64 1, i32 2, i32 0, ptr @37)
  %36 = icmp eq i64 %35, 0
  %37 = insertvalue { i64, i1 } undef, i64 %35, 0
  %38 = insertvalue { i64, i1 } %37, i1 %36, 1
  %39 = extractvalue { i64, i1 } %38, 1
  br i1 %39, label %41, label %40

40:                                               ; preds = %32
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %33) #6
  br label %41

41:                                               ; preds = %32, %40
  %42 = call i64 @cds_atomic_compare_exchange64_v1(ptr %34, i64 0, i64 1, i32 2, i32 0, ptr @37)
  %43 = icmp eq i64 %42, 0
  %44 = insertvalue { i64, i1 } undef, i64 %42, 0
  %45 = insertvalue { i64, i1 } %44, i1 %43, 1
  %46 = extractvalue { i64, i1 } %45, 1
  br i1 %46, label %51, label %47

47:                                               ; preds = %41, %26, %8
  %48 = phi ptr [ %9, %8 ], [ %19, %26 ], [ %34, %41 ]
  %49 = phi ptr [ %9, %8 ], [ %19, %26 ], [ %33, %41 ]
  %50 = phi ptr [ %9, %8 ], [ %18, %26 ], [ %34, %41 ]
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %48) #6
  br label %51

51:                                               ; preds = %47, %41, %26, %8
  %52 = phi ptr [ %9, %8 ], [ %19, %26 ], [ %33, %41 ], [ %49, %47 ]
  %53 = phi ptr [ %9, %8 ], [ %18, %26 ], [ %34, %41 ], [ %50, %47 ]
  %54 = insertvalue { ptr, ptr } poison, ptr %53, 0
  %55 = insertvalue { ptr, ptr } %54, ptr %52, 1
  call void @cds_func_exit(ptr @5)
  ret { ptr, ptr } %55
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @_ZN6Halide7Runtime8Internal15Synchronization18unlock_bucket_pairERNS2_11bucket_pairE(ptr noundef nonnull align 8 dereferenceable(16) %0) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @6)
  call void @cds_load64(ptr %0)
  %2 = load ptr, ptr %0, align 8, !tbaa !31, !nonnull !24, !align !34
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 8
  call void @cds_load64(ptr %3)
  %4 = load ptr, ptr %3, align 8, !tbaa !35, !nonnull !24, !align !34
  %5 = icmp eq ptr %2, %4
  br i1 %5, label %6, label %12

6:                                                ; preds = %1
  %7 = call i64 @cds_atomic_fetch_and64(ptr %2, i64 -2, i32 3, ptr @37)
  %8 = and i64 %7, 2
  %9 = icmp ne i64 %8, 0
  %10 = icmp ult i64 %7, 4
  %11 = or i1 %10, %9
  br i1 %11, label %44, label %42

12:                                               ; preds = %1
  %13 = icmp ugt ptr %2, %4
  br i1 %13, label %14, label %28

14:                                               ; preds = %12
  %15 = call i64 @cds_atomic_fetch_and64(ptr %2, i64 -2, i32 3, ptr @37)
  %16 = and i64 %15, 2
  %17 = icmp ne i64 %16, 0
  %18 = icmp ult i64 %15, 4
  %19 = or i1 %18, %17
  br i1 %19, label %21, label %20

20:                                               ; preds = %14
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %2) #6
  br label %21

21:                                               ; preds = %14, %20
  call void @cds_load64(ptr %3)
  %22 = load ptr, ptr %3, align 8, !tbaa !35, !nonnull !24, !align !34
  %23 = call i64 @cds_atomic_fetch_and64(ptr %22, i64 -2, i32 3, ptr @37)
  %24 = and i64 %23, 2
  %25 = icmp ne i64 %24, 0
  %26 = icmp ult i64 %23, 4
  %27 = or i1 %26, %25
  br i1 %27, label %44, label %42

28:                                               ; preds = %12
  %29 = call i64 @cds_atomic_fetch_and64(ptr %4, i64 -2, i32 3, ptr @37)
  %30 = and i64 %29, 2
  %31 = icmp ne i64 %30, 0
  %32 = icmp ult i64 %29, 4
  %33 = or i1 %32, %31
  br i1 %33, label %35, label %34

34:                                               ; preds = %28
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %4) #6
  br label %35

35:                                               ; preds = %28, %34
  call void @cds_load64(ptr %0)
  %36 = load ptr, ptr %0, align 8, !tbaa !31, !nonnull !24, !align !34
  %37 = call i64 @cds_atomic_fetch_and64(ptr %36, i64 -2, i32 3, ptr @37)
  %38 = and i64 %37, 2
  %39 = icmp ne i64 %38, 0
  %40 = icmp ult i64 %37, 4
  %41 = or i1 %40, %39
  br i1 %41, label %44, label %42

42:                                               ; preds = %35, %21, %6
  %43 = phi ptr [ %2, %6 ], [ %22, %21 ], [ %36, %35 ]
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %43) #6
  br label %44

44:                                               ; preds = %42, %35, %21, %6
  call void @cds_func_exit(ptr @6)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control4parkEm(ptr noundef nonnull align 8 dereferenceable(8) %0, i64 noundef %1) local_unnamed_addr #0 align 2 {
  call void @cds_func_entry(ptr @7)
  %3 = alloca %"struct.Halide::Runtime::Internal::Synchronization::queue_data", align 8
  %4 = alloca %"struct.Halide::Runtime::Internal::Synchronization::validate_action", align 8
  call void @llvm.lifetime.start.p0(i64 160, ptr nonnull %3) #4
  %5 = getelementptr inbounds nuw i8, ptr %3, i64 128
  store i8 0, ptr %5, align 8, !tbaa !13
  %6 = call i32 @pthread_mutex_init(ptr noundef nonnull align 8 dereferenceable(160) %3, ptr noundef null) #5
  %7 = getelementptr inbounds nuw i8, ptr %3, i64 64
  %8 = call i32 @pthread_cond_init(ptr noundef nonnull %7, ptr noundef null) #5
  %9 = getelementptr inbounds nuw i8, ptr %3, i64 136
  store i64 0, ptr %9, align 8, !tbaa !36
  %10 = getelementptr inbounds nuw i8, ptr %3, i64 144
  store ptr null, ptr %10, align 8, !tbaa !39
  %11 = getelementptr inbounds nuw i8, ptr %3, i64 152
  store i64 0, ptr %11, align 8, !tbaa !40
  %12 = call noundef nonnull align 8 dereferenceable(24) ptr @_ZN6Halide7Runtime8Internal15Synchronization11lock_bucketEm(i64 noundef %1) #6
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %4) #4
  call void @cds_store8(ptr %4)
  store i8 0, ptr %4, align 8, !tbaa !41
  %13 = getelementptr inbounds nuw i8, ptr %4, i64 8
  store i64 0, ptr %13, align 8, !tbaa !43
  %14 = load ptr, ptr %0, align 8, !tbaa !44
  %15 = load ptr, ptr %14, align 8
  %16 = call noundef zeroext i1 %15(ptr noundef nonnull align 8 dereferenceable(8) %0, ptr noundef nonnull align 8 dereferenceable(16) %4) #5
  br i1 %16, label %26, label %17

17:                                               ; preds = %2
  %18 = call i64 @cds_atomic_fetch_and64(ptr %12, i64 -2, i32 3, ptr @37)
  %19 = and i64 %18, 2
  %20 = icmp ne i64 %19, 0
  %21 = icmp ult i64 %18, 4
  %22 = or i1 %21, %20
  br i1 %22, label %24, label %23

23:                                               ; preds = %17
  call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %12) #6
  br label %24

24:                                               ; preds = %17, %23
  %25 = load i64, ptr %13, align 8, !tbaa !43
  br label %56

26:                                               ; preds = %2
  store ptr null, ptr %10, align 8, !tbaa !39
  store i64 %1, ptr %9, align 8, !tbaa !36
  store i8 1, ptr %5, align 8, !tbaa !13
  %27 = getelementptr inbounds nuw i8, ptr %12, i64 8
  call void @cds_load64(ptr %27)
  %28 = load ptr, ptr %27, align 8, !tbaa !46
  %29 = icmp eq ptr %28, null
  br i1 %29, label %34, label %30

30:                                               ; preds = %26
  %31 = getelementptr inbounds nuw i8, ptr %12, i64 16
  call void @cds_load64(ptr %31)
  %32 = load ptr, ptr %31, align 8, !tbaa !49
  %33 = getelementptr inbounds nuw i8, ptr %32, i64 144
  call void @cds_store64(ptr %33)
  store ptr %3, ptr %33, align 8, !tbaa !39
  br label %35

34:                                               ; preds = %26
  call void @cds_store64(ptr %27)
  store ptr %3, ptr %27, align 8, !tbaa !46
  br label %35

35:                                               ; preds = %34, %30
  %36 = getelementptr inbounds nuw i8, ptr %12, i64 16
  call void @cds_store64(ptr %36)
  store ptr %3, ptr %36, align 8, !tbaa !49
  %37 = call i64 @cds_atomic_fetch_and64(ptr %12, i64 -2, i32 3, ptr @37)
  %38 = and i64 %37, 2
  %39 = icmp ne i64 %38, 0
  %40 = icmp ult i64 %37, 4
  %41 = or i1 %40, %39
  br i1 %41, label %43, label %42

42:                                               ; preds = %35
  call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %12) #6
  br label %43

43:                                               ; preds = %35, %42
  %44 = load ptr, ptr %0, align 8, !tbaa !44
  %45 = getelementptr inbounds nuw i8, ptr %44, i64 8
  %46 = load ptr, ptr %45, align 8
  call void %46(ptr noundef nonnull align 8 dereferenceable(8) %0) #5
  %47 = call i32 @pthread_mutex_lock(ptr noundef nonnull align 8 dereferenceable(129) %3) #5
  br label %48

48:                                               ; preds = %51, %43
  %49 = load i8, ptr %5, align 8, !tbaa !13, !range !23, !noundef !24
  %50 = trunc nuw i8 %49 to i1
  br i1 %50, label %51, label %53

51:                                               ; preds = %48
  %52 = call i32 @pthread_cond_wait(ptr noundef nonnull %7, ptr noundef nonnull align 8 dereferenceable(129) %3) #5
  br label %48, !llvm.loop !25

53:                                               ; preds = %48
  %54 = call i32 @pthread_mutex_unlock(ptr noundef nonnull align 8 dereferenceable(129) %3) #5
  %55 = load i64, ptr %11, align 8, !tbaa !40
  br label %56

56:                                               ; preds = %53, %24
  %57 = phi i64 [ %55, %53 ], [ %25, %24 ]
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %4) #4
  %58 = call i32 @pthread_cond_destroy(ptr noundef nonnull %7) #5
  %59 = call i32 @pthread_mutex_destroy(ptr noundef nonnull align 8 dereferenceable(160) %3) #5
  call void @llvm.lifetime.end.p0(i64 160, ptr nonnull %3) #4
  call void @cds_func_exit(ptr @7)
  ret i64 %57
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control10unpark_oneEm(ptr noundef nonnull align 8 dereferenceable(8) %0, i64 noundef %1) local_unnamed_addr #0 align 2 {
  call void @cds_func_entry(ptr @8)
  %3 = tail call noundef nonnull align 8 dereferenceable(24) ptr @_ZN6Halide7Runtime8Internal15Synchronization11lock_bucketEm(i64 noundef %1) #6
  %4 = getelementptr inbounds nuw i8, ptr %3, i64 8
  call void @cds_load64(ptr %4)
  %5 = load ptr, ptr %4, align 8, !tbaa !50
  %6 = getelementptr inbounds nuw i8, ptr %3, i64 16
  br label %7

7:                                                ; preds = %54, %2
  %8 = phi ptr [ %4, %2 ], [ %55, %54 ]
  %9 = phi ptr [ null, %2 ], [ %56, %54 ]
  %10 = phi ptr [ %5, %2 ], [ %57, %54 ]
  %11 = phi i64 [ undef, %2 ], [ %58, %54 ]
  %12 = icmp eq ptr %10, null
  br i1 %12, label %59, label %13

13:                                               ; preds = %7
  %14 = getelementptr inbounds nuw i8, ptr %10, i64 136
  %15 = call i64 @cds_atomic_load64(ptr %14, i32 0, ptr @37)
  %16 = icmp eq i64 %15, %1
  %17 = getelementptr inbounds nuw i8, ptr %10, i64 144
  call void @cds_load64(ptr %17)
  %18 = load ptr, ptr %17, align 8, !tbaa !39
  br i1 %16, label %19, label %54

19:                                               ; preds = %13
  call void @cds_store64(ptr %8)
  store ptr %18, ptr %8, align 8, !tbaa !50
  call void @cds_load64(ptr %6)
  %20 = load ptr, ptr %6, align 8, !tbaa !49
  %21 = icmp eq ptr %20, %10
  br i1 %21, label %22, label %23

22:                                               ; preds = %19
  call void @cds_store64(ptr %6)
  store ptr %9, ptr %6, align 8, !tbaa !49
  br label %34

23:                                               ; preds = %19, %28
  %24 = phi i1 [ %31, %28 ], [ false, %19 ]
  %25 = phi ptr [ %33, %28 ], [ %18, %19 ]
  %26 = icmp eq ptr %25, null
  %27 = select i1 %26, i1 true, i1 %24
  br i1 %27, label %34, label %28

28:                                               ; preds = %23
  %29 = getelementptr inbounds nuw i8, ptr %25, i64 136
  %30 = call i64 @cds_atomic_load64(ptr %29, i32 0, ptr @37)
  %31 = icmp eq i64 %30, %1
  %32 = getelementptr inbounds nuw i8, ptr %25, i64 144
  call void @cds_load64(ptr %32)
  %33 = load ptr, ptr %32, align 8, !tbaa !39
  br label %23, !llvm.loop !51

34:                                               ; preds = %23, %22
  %35 = phi i1 [ false, %22 ], [ %24, %23 ]
  %36 = load ptr, ptr %0, align 8, !tbaa !44
  %37 = getelementptr inbounds nuw i8, ptr %36, i64 16
  %38 = load ptr, ptr %37, align 8
  %39 = tail call noundef i64 %38(ptr noundef nonnull align 8 dereferenceable(8) %0, i32 noundef 1, i1 noundef zeroext %35) #5
  %40 = getelementptr inbounds nuw i8, ptr %10, i64 152
  call void @cds_store64(ptr %40)
  store i64 %39, ptr %40, align 8, !tbaa !40
  %41 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull align 8 dereferenceable(129) %10) #5
  %42 = call i64 @cds_atomic_fetch_and64(ptr %3, i64 -2, i32 3, ptr @37)
  %43 = and i64 %42, 2
  %44 = icmp ne i64 %43, 0
  %45 = icmp ult i64 %42, 4
  %46 = or i1 %45, %44
  br i1 %46, label %48, label %47

47:                                               ; preds = %34
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %3) #6
  br label %48

48:                                               ; preds = %34, %47
  %49 = getelementptr inbounds nuw i8, ptr %10, i64 128
  call void @cds_store8(ptr %49)
  store i8 0, ptr %49, align 8, !tbaa !13
  %50 = getelementptr inbounds nuw i8, ptr %10, i64 64
  %51 = tail call i32 @pthread_cond_signal(ptr noundef nonnull %50) #5
  %52 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull align 8 dereferenceable(129) %10) #5
  %53 = zext i1 %35 to i64
  br label %54

54:                                               ; preds = %13, %48
  %55 = phi ptr [ %8, %48 ], [ %17, %13 ]
  %56 = phi ptr [ %9, %48 ], [ %10, %13 ]
  %57 = phi ptr [ %10, %48 ], [ %18, %13 ]
  %58 = phi i64 [ %53, %48 ], [ %11, %13 ]
  br i1 %16, label %70, label %7, !llvm.loop !52

59:                                               ; preds = %7
  %60 = load ptr, ptr %0, align 8, !tbaa !44
  %61 = getelementptr inbounds nuw i8, ptr %60, i64 16
  %62 = load ptr, ptr %61, align 8
  %63 = tail call noundef i64 %62(ptr noundef nonnull align 8 dereferenceable(8) %0, i32 noundef 0, i1 noundef zeroext false) #5
  %64 = call i64 @cds_atomic_fetch_and64(ptr %3, i64 -2, i32 3, ptr @37)
  %65 = and i64 %64, 2
  %66 = icmp ne i64 %65, 0
  %67 = icmp ult i64 %64, 4
  %68 = or i1 %67, %66
  br i1 %68, label %70, label %69

69:                                               ; preds = %59
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %3) #6
  br label %70

70:                                               ; preds = %54, %69, %59
  %71 = phi i64 [ 0, %59 ], [ 0, %69 ], [ %58, %54 ]
  call void @cds_func_exit(ptr @8)
  ret i64 %71
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak noundef i32 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control14unpark_requeueEmmm(ptr noundef nonnull align 8 dereferenceable(8) %0, i64 noundef %1, i64 noundef %2, i64 noundef %3) local_unnamed_addr #0 align 2 {
  call void @cds_func_entry(ptr @9)
  %5 = alloca %"struct.Halide::Runtime::Internal::Synchronization::bucket_pair", align 8
  %6 = alloca %"struct.Halide::Runtime::Internal::Synchronization::validate_action", align 8
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %5) #4
  %7 = tail call { ptr, ptr } @_ZN6Halide7Runtime8Internal15Synchronization16lock_bucket_pairEmm(i64 noundef %1, i64 noundef %2) #6
  %8 = extractvalue { ptr, ptr } %7, 0
  call void @cds_store64(ptr %5)
  store ptr %8, ptr %5, align 8
  %9 = getelementptr inbounds nuw i8, ptr %5, i64 8
  %10 = extractvalue { ptr, ptr } %7, 1
  store ptr %10, ptr %9, align 8
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %6) #4
  call void @cds_store8(ptr %6)
  store i8 0, ptr %6, align 8, !tbaa !41
  %11 = getelementptr inbounds nuw i8, ptr %6, i64 8
  store i64 0, ptr %11, align 8, !tbaa !43
  %12 = load ptr, ptr %0, align 8, !tbaa !44
  %13 = load ptr, ptr %12, align 8
  %14 = call noundef zeroext i1 %13(ptr noundef nonnull align 8 dereferenceable(8) %0, ptr noundef nonnull align 8 dereferenceable(16) %6) #5
  br i1 %14, label %16, label %15

15:                                               ; preds = %4
  call void @_ZN6Halide7Runtime8Internal15Synchronization18unlock_bucket_pairERNS2_11bucket_pairE(ptr noundef nonnull align 8 dereferenceable(16) %5) #6
  br label %89

16:                                               ; preds = %4
  %17 = getelementptr inbounds nuw i8, ptr %8, i64 8
  call void @cds_load64(ptr %17)
  %18 = load ptr, ptr %17, align 8, !tbaa !50
  %19 = getelementptr inbounds nuw i8, ptr %8, i64 16
  br label %22

20:                                               ; preds = %38
  %21 = getelementptr inbounds nuw i8, ptr %35, i64 144
  br label %22, !llvm.loop !53

22:                                               ; preds = %20, %16
  %23 = phi ptr [ %17, %16 ], [ %21, %20 ]
  %24 = phi ptr [ null, %16 ], [ %35, %20 ]
  %25 = phi ptr [ %18, %16 ], [ %42, %20 ]
  %26 = phi ptr [ null, %16 ], [ %31, %20 ]
  %27 = phi ptr [ null, %16 ], [ %32, %20 ]
  %28 = phi ptr [ null, %16 ], [ %36, %20 ]
  br label %29

29:                                               ; preds = %22, %58
  %30 = phi ptr [ %25, %22 ], [ %42, %58 ]
  %31 = phi ptr [ %26, %22 ], [ %59, %58 ]
  %32 = phi ptr [ %27, %22 ], [ %35, %58 ]
  %33 = phi ptr [ %28, %22 ], [ %36, %58 ]
  br label %34

34:                                               ; preds = %29, %48
  %35 = phi ptr [ %42, %48 ], [ %30, %29 ]
  %36 = phi ptr [ %35, %48 ], [ %33, %29 ]
  %37 = icmp eq ptr %35, null
  br i1 %37, label %60, label %38

38:                                               ; preds = %34
  %39 = getelementptr inbounds nuw i8, ptr %35, i64 136
  %40 = call i64 @cds_atomic_load64(ptr %39, i32 0, ptr @37)
  %41 = getelementptr inbounds nuw i8, ptr %35, i64 144
  call void @cds_load64(ptr %41)
  %42 = load ptr, ptr %41, align 8, !tbaa !39
  %43 = icmp eq i64 %40, %1
  br i1 %43, label %44, label %20

44:                                               ; preds = %38
  call void @cds_store64(ptr %23)
  store ptr %42, ptr %23, align 8, !tbaa !50
  call void @cds_load64(ptr %19)
  %45 = load ptr, ptr %19, align 8, !tbaa !49
  %46 = icmp eq ptr %45, %35
  br i1 %46, label %47, label %48

47:                                               ; preds = %44
  call void @cds_store64(ptr %19)
  store ptr %24, ptr %19, align 8, !tbaa !49
  br label %48

48:                                               ; preds = %47, %44
  call void @cds_load8(ptr %6)
  %49 = load i8, ptr %6, align 8, !tbaa !41, !range !23, !noundef !24
  %50 = trunc nuw i8 %49 to i1
  %51 = icmp eq ptr %36, null
  %52 = and i1 %51, %50
  br i1 %52, label %34, label %53, !llvm.loop !53

53:                                               ; preds = %48
  %54 = getelementptr inbounds nuw i8, ptr %35, i64 136
  %55 = icmp eq ptr %31, null
  br i1 %55, label %58, label %56

56:                                               ; preds = %53
  %57 = getelementptr inbounds nuw i8, ptr %32, i64 144
  call void @cds_store64(ptr %57)
  store ptr %35, ptr %57, align 8, !tbaa !39
  br label %58

58:                                               ; preds = %53, %56
  %59 = phi ptr [ %31, %56 ], [ %35, %53 ]
  call void @cds_atomic_store64(ptr %54, i64 %2, i32 0, ptr @37)
  br label %29, !llvm.loop !53

60:                                               ; preds = %34
  %61 = icmp ne ptr %31, null
  br i1 %61, label %62, label %74

62:                                               ; preds = %60
  %63 = getelementptr inbounds nuw i8, ptr %32, i64 144
  call void @cds_store64(ptr %63)
  store ptr null, ptr %63, align 8, !tbaa !39
  %64 = getelementptr inbounds nuw i8, ptr %10, i64 8
  call void @cds_load64(ptr %64)
  %65 = load ptr, ptr %64, align 8, !tbaa !46
  %66 = icmp eq ptr %65, null
  br i1 %66, label %67, label %68

67:                                               ; preds = %62
  call void @cds_store64(ptr %64)
  store ptr %31, ptr %64, align 8, !tbaa !46
  br label %72

68:                                               ; preds = %62
  %69 = getelementptr inbounds nuw i8, ptr %10, i64 16
  call void @cds_load64(ptr %69)
  %70 = load ptr, ptr %69, align 8, !tbaa !49
  %71 = getelementptr inbounds nuw i8, ptr %70, i64 144
  call void @cds_store64(ptr %71)
  store ptr %31, ptr %71, align 8, !tbaa !39
  br label %72

72:                                               ; preds = %68, %67
  %73 = getelementptr inbounds nuw i8, ptr %10, i64 16
  call void @cds_store64(ptr %73)
  store ptr %32, ptr %73, align 8, !tbaa !49
  br label %74

74:                                               ; preds = %72, %60
  %75 = icmp ne ptr %36, null
  %76 = load ptr, ptr %0, align 8, !tbaa !44
  %77 = getelementptr inbounds nuw i8, ptr %76, i64 24
  %78 = load ptr, ptr %77, align 8
  call void %78(ptr noundef nonnull align 8 dereferenceable(8) %0, ptr noundef nonnull align 8 dereferenceable(16) %6, i1 noundef zeroext %75, i1 noundef zeroext %61) #5
  br i1 %75, label %80, label %79

79:                                               ; preds = %74
  call void @_ZN6Halide7Runtime8Internal15Synchronization18unlock_bucket_pairERNS2_11bucket_pairE(ptr noundef nonnull align 8 dereferenceable(16) %5) #6
  br label %89

80:                                               ; preds = %74
  %81 = getelementptr inbounds nuw i8, ptr %36, i64 152
  call void @cds_store64(ptr %81)
  store i64 %3, ptr %81, align 8, !tbaa !40
  %82 = call i32 @pthread_mutex_lock(ptr noundef nonnull align 8 dereferenceable(129) %36) #5
  call void @_ZN6Halide7Runtime8Internal15Synchronization18unlock_bucket_pairERNS2_11bucket_pairE(ptr noundef nonnull align 8 dereferenceable(16) %5) #6
  %83 = getelementptr inbounds nuw i8, ptr %36, i64 128
  call void @cds_store8(ptr %83)
  store i8 0, ptr %83, align 8, !tbaa !13
  %84 = getelementptr inbounds nuw i8, ptr %36, i64 64
  %85 = call i32 @pthread_cond_signal(ptr noundef nonnull %84) #5
  %86 = call i32 @pthread_mutex_unlock(ptr noundef nonnull align 8 dereferenceable(129) %36) #5
  call void @cds_load8(ptr %6)
  %87 = load i8, ptr %6, align 8, !tbaa !41, !range !23, !noundef !24
  %88 = zext nneg i8 %87 to i32
  br label %89

89:                                               ; preds = %79, %80, %15
  %90 = phi i32 [ 0, %15 ], [ 0, %79 ], [ %88, %80 ]
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %6) #4
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %5) #4
  call void @cds_func_exit(ptr @9)
  ret i32 %90
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @halide_mutex_lock(ptr noundef %0) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @11)
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::mutex_parking_control", align 8
  %3 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 0, i64 1, i32 2, i32 0, ptr @37)
  %4 = icmp eq i64 %3, 0
  %5 = insertvalue { i64, i1 } undef, i64 %3, 0
  %6 = insertvalue { i64, i1 } %5, i1 %4, 1
  %7 = extractvalue { i64, i1 } %6, 1
  br i1 %7, label %58, label %8

8:                                                ; preds = %1
  %9 = call i64 @cds_atomic_load64(ptr %0, i32 0, ptr @37)
  %10 = getelementptr inbounds nuw i8, ptr %2, i64 8
  %11 = ptrtoint ptr %0 to i64
  br label %12

12:                                               ; preds = %36, %8
  %13 = phi i64 [ %9, %8 ], [ %37, %36 ]
  %14 = phi i32 [ 40, %8 ], [ %38, %36 ]
  br label %15

15:                                               ; preds = %12, %28
  %16 = phi i64 [ %27, %28 ], [ %13, %12 ]
  call void @cds_spin_start()
  %17 = and i64 %16, 1
  %18 = icmp eq i64 %17, 0
  br i1 %18, label %19, label %29

19:                                               ; preds = %15
  %20 = or disjoint i64 %16, 1
  %21 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 %16, i64 %20, i32 2, i32 0, ptr @37)
  %22 = icmp eq i64 %21, %16
  %23 = insertvalue { i64, i1 } undef, i64 %21, 0
  %24 = insertvalue { i64, i1 } %23, i1 %22, 1
  %25 = extractvalue { i64, i1 } %24, 1
  br i1 %25, label %58, label %26

26:                                               ; preds = %19
  %27 = extractvalue { i64, i1 } %24, 0
  br label %28

28:                                               ; preds = %26
  call void @cds_spin_block(ptr @10)
  br label %15

29:                                               ; preds = %15
  %30 = icmp sgt i32 %14, 0
  br i1 %30, label %31, label %39

31:                                               ; preds = %29
  %32 = add nsw i32 %14, -1
  %33 = icmp eq i32 %32, 0
  br i1 %33, label %39, label %34

34:                                               ; preds = %31
  call void @halide_thread_yield() #5
  %35 = call i64 @cds_atomic_load64(ptr %0, i32 0, ptr @37)
  br label %36

36:                                               ; preds = %34, %55, %50
  %37 = phi i64 [ %51, %50 ], [ %56, %55 ], [ %35, %34 ]
  %38 = phi i32 [ %40, %50 ], [ 40, %55 ], [ %32, %34 ]
  br label %12, !llvm.loop !54

39:                                               ; preds = %29, %31
  %40 = phi i32 [ 0, %31 ], [ %14, %29 ]
  %41 = and i64 %16, 2
  %42 = icmp eq i64 %41, 0
  br i1 %42, label %43, label %52

43:                                               ; preds = %39
  %44 = or disjoint i64 %16, 2
  %45 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 %16, i64 %44, i32 0, i32 0, ptr @37)
  %46 = icmp eq i64 %45, %16
  %47 = insertvalue { i64, i1 } undef, i64 %45, 0
  %48 = insertvalue { i64, i1 } %47, i1 %46, 1
  %49 = extractvalue { i64, i1 } %48, 1
  br i1 %49, label %52, label %50

50:                                               ; preds = %43
  %51 = extractvalue { i64, i1 } %48, 0
  br label %36

52:                                               ; preds = %43, %39
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %2) #4
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE, i64 16), ptr %2, align 8, !tbaa !44
  store ptr %0, ptr %10, align 8, !tbaa !55
  %53 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control4parkEm(ptr noundef nonnull align 8 dereferenceable(8) %2, i64 noundef %11) #6
  %54 = icmp eq i64 %53, %11
  br i1 %54, label %57, label %55

55:                                               ; preds = %52
  %56 = call i64 @cds_atomic_load64(ptr %0, i32 0, ptr @37)
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %2) #4
  br label %36

57:                                               ; preds = %52
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %2) #4
  br label %58

58:                                               ; preds = %19, %57, %1
  call void @cds_func_exit(ptr @11)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @halide_mutex_unlock(ptr noundef %0) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @12)
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::mutex_parking_control", align 8
  %3 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 1, i64 0, i32 3, i32 0, ptr @37)
  %4 = icmp eq i64 %3, 1
  %5 = insertvalue { i64, i1 } undef, i64 %3, 0
  %6 = insertvalue { i64, i1 } %5, i1 %4, 1
  %7 = extractvalue { i64, i1 } %6, 1
  br i1 %7, label %18, label %8

8:                                                ; preds = %1
  %9 = call i64 @cds_atomic_compare_exchange64_v1(ptr %0, i64 1, i64 0, i32 3, i32 0, ptr @37)
  %10 = icmp eq i64 %9, 1
  %11 = insertvalue { i64, i1 } undef, i64 %9, 0
  %12 = insertvalue { i64, i1 } %11, i1 %10, 1
  %13 = extractvalue { i64, i1 } %12, 1
  br i1 %13, label %18, label %14

14:                                               ; preds = %8
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %2) #4
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE, i64 16), ptr %2, align 8, !tbaa !44
  %15 = getelementptr inbounds nuw i8, ptr %2, i64 8
  store ptr %0, ptr %15, align 8, !tbaa !55
  %16 = ptrtoint ptr %0 to i64
  %17 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control10unpark_oneEm(ptr noundef nonnull align 8 dereferenceable(8) %2, i64 noundef %16) #6
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %2) #4
  br label %18

18:                                               ; preds = %14, %8, %1
  call void @cds_func_exit(ptr @12)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @halide_cond_broadcast(ptr noundef %0) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @13)
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::broadcast_parking_control", align 8
  %3 = call i64 @cds_atomic_load64(ptr %0, i32 0, ptr @37)
  %4 = icmp eq i64 %3, 0
  br i1 %4, label %11, label %5

5:                                                ; preds = %1
  call void @llvm.lifetime.start.p0(i64 24, ptr nonnull %2) #4
  %6 = inttoptr i64 %3 to ptr
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization25broadcast_parking_controlE, i64 16), ptr %2, align 8, !tbaa !44
  %7 = getelementptr inbounds nuw i8, ptr %2, i64 8
  store ptr %0, ptr %7, align 8, !tbaa !59
  %8 = getelementptr inbounds nuw i8, ptr %2, i64 16
  store ptr %6, ptr %8, align 8, !tbaa !62
  %9 = ptrtoint ptr %0 to i64
  %10 = call noundef i32 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control14unpark_requeueEmmm(ptr noundef nonnull align 8 dereferenceable(8) %2, i64 noundef %9, i64 noundef %3, i64 noundef 0) #6
  call void @llvm.lifetime.end.p0(i64 24, ptr nonnull %2) #4
  br label %11

11:                                               ; preds = %1, %5
  call void @cds_func_exit(ptr @13)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @halide_cond_signal(ptr noundef %0) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @14)
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::signal_parking_control", align 8
  %3 = call i64 @cds_atomic_load64(ptr %0, i32 0, ptr @37)
  %4 = icmp eq i64 %3, 0
  br i1 %4, label %11, label %5

5:                                                ; preds = %1
  call void @llvm.lifetime.start.p0(i64 24, ptr nonnull %2) #4
  %6 = inttoptr i64 %3 to ptr
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization22signal_parking_controlE, i64 16), ptr %2, align 8, !tbaa !44
  %7 = getelementptr inbounds nuw i8, ptr %2, i64 8
  store ptr %0, ptr %7, align 8, !tbaa !63
  %8 = getelementptr inbounds nuw i8, ptr %2, i64 16
  store ptr %6, ptr %8, align 8, !tbaa !65
  %9 = ptrtoint ptr %0 to i64
  %10 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control10unpark_oneEm(ptr noundef nonnull align 8 dereferenceable(8) %2, i64 noundef %9) #6
  call void @llvm.lifetime.end.p0(i64 24, ptr nonnull %2) #4
  br label %11

11:                                               ; preds = %1, %5
  call void @cds_func_exit(ptr @14)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @halide_cond_wait(ptr noundef %0, ptr noundef %1) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @16)
  %3 = alloca %"struct.Halide::Runtime::Internal::Synchronization::mutex_parking_control", align 8
  %4 = alloca %"struct.Halide::Runtime::Internal::Synchronization::wait_parking_control", align 8
  call void @llvm.lifetime.start.p0(i64 24, ptr nonnull %4) #4
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization20wait_parking_controlE, i64 16), ptr %4, align 8, !tbaa !44
  %5 = getelementptr inbounds nuw i8, ptr %4, i64 8
  store ptr %0, ptr %5, align 8, !tbaa !66
  %6 = getelementptr inbounds nuw i8, ptr %4, i64 16
  store ptr %1, ptr %6, align 8, !tbaa !68
  %7 = ptrtoint ptr %0 to i64
  %8 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control4parkEm(ptr noundef nonnull align 8 dereferenceable(8) %4, i64 noundef %7) #6
  %9 = ptrtoint ptr %1 to i64
  %10 = icmp eq i64 %8, %9
  br i1 %10, label %66, label %11

11:                                               ; preds = %2
  %12 = call i64 @cds_atomic_compare_exchange64_v1(ptr %1, i64 0, i64 1, i32 2, i32 0, ptr @37)
  %13 = icmp eq i64 %12, 0
  %14 = insertvalue { i64, i1 } undef, i64 %12, 0
  %15 = insertvalue { i64, i1 } %14, i1 %13, 1
  %16 = extractvalue { i64, i1 } %15, 1
  br i1 %16, label %71, label %17

17:                                               ; preds = %11
  %18 = call i64 @cds_atomic_load64(ptr %1, i32 0, ptr @37)
  %19 = getelementptr inbounds nuw i8, ptr %3, i64 8
  br label %20

20:                                               ; preds = %44, %17
  %21 = phi i64 [ %18, %17 ], [ %45, %44 ]
  %22 = phi i32 [ 40, %17 ], [ %46, %44 ]
  br label %23

23:                                               ; preds = %20, %36
  %24 = phi i64 [ %35, %36 ], [ %21, %20 ]
  call void @cds_spin_start()
  %25 = and i64 %24, 1
  %26 = icmp eq i64 %25, 0
  br i1 %26, label %27, label %37

27:                                               ; preds = %23
  %28 = or disjoint i64 %24, 1
  %29 = call i64 @cds_atomic_compare_exchange64_v1(ptr %1, i64 %24, i64 %28, i32 2, i32 0, ptr @37)
  %30 = icmp eq i64 %29, %24
  %31 = insertvalue { i64, i1 } undef, i64 %29, 0
  %32 = insertvalue { i64, i1 } %31, i1 %30, 1
  %33 = extractvalue { i64, i1 } %32, 1
  br i1 %33, label %71, label %34

34:                                               ; preds = %27
  %35 = extractvalue { i64, i1 } %32, 0
  br label %36

36:                                               ; preds = %34
  call void @cds_spin_block(ptr @15)
  br label %23

37:                                               ; preds = %23
  %38 = icmp sgt i32 %22, 0
  br i1 %38, label %39, label %47

39:                                               ; preds = %37
  %40 = add nsw i32 %22, -1
  %41 = icmp eq i32 %40, 0
  br i1 %41, label %47, label %42

42:                                               ; preds = %39
  call void @halide_thread_yield() #5
  %43 = call i64 @cds_atomic_load64(ptr %1, i32 0, ptr @37)
  br label %44

44:                                               ; preds = %42, %63, %58
  %45 = phi i64 [ %59, %58 ], [ %64, %63 ], [ %43, %42 ]
  %46 = phi i32 [ %48, %58 ], [ 40, %63 ], [ %40, %42 ]
  br label %20, !llvm.loop !54

47:                                               ; preds = %37, %39
  %48 = phi i32 [ 0, %39 ], [ %22, %37 ]
  %49 = and i64 %24, 2
  %50 = icmp eq i64 %49, 0
  br i1 %50, label %51, label %60

51:                                               ; preds = %47
  %52 = or disjoint i64 %24, 2
  %53 = call i64 @cds_atomic_compare_exchange64_v1(ptr %1, i64 %24, i64 %52, i32 0, i32 0, ptr @37)
  %54 = icmp eq i64 %53, %24
  %55 = insertvalue { i64, i1 } undef, i64 %53, 0
  %56 = insertvalue { i64, i1 } %55, i1 %54, 1
  %57 = extractvalue { i64, i1 } %56, 1
  br i1 %57, label %60, label %58

58:                                               ; preds = %51
  %59 = extractvalue { i64, i1 } %56, 0
  br label %44

60:                                               ; preds = %51, %47
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %3) #4
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE, i64 16), ptr %3, align 8, !tbaa !44
  store ptr %1, ptr %19, align 8, !tbaa !55
  %61 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control4parkEm(ptr noundef nonnull align 8 dereferenceable(8) %3, i64 noundef %9) #6
  %62 = icmp eq i64 %61, %9
  br i1 %62, label %65, label %63

63:                                               ; preds = %60
  %64 = call i64 @cds_atomic_load64(ptr %1, i32 0, ptr @37)
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %3) #4
  br label %44

65:                                               ; preds = %60
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %3) #4
  br label %71

66:                                               ; preds = %2
  %67 = call i64 @cds_atomic_load64(ptr %1, i32 0, ptr @37)
  %68 = and i64 %67, 1
  %69 = icmp eq i64 %68, 0
  br i1 %69, label %70, label %71

70:                                               ; preds = %66
  call void @halide_print(ptr noundef null, ptr noundef nonnull @.str.5) #5
  call void @abort() #5
  br label %71

71:                                               ; preds = %27, %66, %70, %11, %65
  call void @llvm.lifetime.end.p0(i64 24, ptr nonnull %4) #4
  call void @cds_func_exit(ptr @16)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak ptr @halide_mutex_array_create(i64 noundef %0) local_unnamed_addr #0 {
  %2 = tail call ptr @halide_malloc(ptr noundef null, i64 noundef 8) #5
  %3 = icmp eq ptr %2, null
  br i1 %3, label %11, label %4

4:                                                ; preds = %1
  %5 = shl i64 %0, 3
  %6 = tail call ptr @halide_malloc(ptr noundef null, i64 noundef %5) #5
  call void @cds_store64(ptr %2)
  store ptr %6, ptr %2, align 8, !tbaa !69
  %7 = icmp eq ptr %6, null
  br i1 %7, label %8, label %9

8:                                                ; preds = %4
  tail call void @halide_free(ptr noundef null, ptr noundef nonnull %2) #5
  br label %11

9:                                                ; preds = %4
  %10 = tail call ptr @memset(ptr noundef nonnull %6, i32 noundef 0, i64 noundef %5) #5
  br label %11

11:                                               ; preds = %1, %9, %8
  %12 = phi ptr [ null, %8 ], [ %2, %9 ], [ null, %1 ]
  ret ptr %12
}

declare ptr @halide_malloc(ptr noundef, i64 noundef) local_unnamed_addr #2

declare void @halide_free(ptr noundef, ptr noundef) local_unnamed_addr #2

declare ptr @memset(ptr noundef, i32 noundef, i64 noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @halide_mutex_array_destroy(ptr noundef %0, ptr noundef %1) local_unnamed_addr #0 {
  call void @cds_load64(ptr %1)
  %3 = load ptr, ptr %1, align 8, !tbaa !69
  tail call void @halide_free(ptr noundef %0, ptr noundef %3) #5
  tail call void @halide_free(ptr noundef %0, ptr noundef nonnull %1) #5
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_mutex_array_lock(ptr noundef %0, i32 noundef %1) local_unnamed_addr #0 {
  call void @cds_load64(ptr %0)
  %3 = load ptr, ptr %0, align 8, !tbaa !69
  %4 = sext i32 %1 to i64
  %5 = getelementptr inbounds %struct.halide_mutex, ptr %3, i64 %4
  tail call void @halide_mutex_lock(ptr noundef %5) #6
  ret i32 0
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_mutex_array_unlock(ptr noundef %0, i32 noundef %1) local_unnamed_addr #0 {
  call void @cds_load64(ptr %0)
  %3 = load ptr, ptr %0, align 8, !tbaa !69
  %4 = sext i32 %1 to i64
  %5 = getelementptr inbounds %struct.halide_mutex, ptr %3, i64 %4
  tail call void @halide_mutex_unlock(ptr noundef %5) #6
  ret i32 0
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak noundef i32 @_ZN6Halide7Runtime8Internal27default_desired_num_threadsEv() local_unnamed_addr #0 {
  %1 = tail call ptr @getenv(ptr noundef nonnull @.str.1) #5
  %2 = icmp eq ptr %1, null
  br i1 %2, label %3, label %6

3:                                                ; preds = %0
  %4 = tail call ptr @getenv(ptr noundef nonnull @.str.2) #5
  %5 = icmp eq ptr %4, null
  br i1 %5, label %9, label %6

6:                                                ; preds = %0, %3
  %7 = phi ptr [ %4, %3 ], [ %1, %0 ]
  %8 = tail call i32 @atoi(ptr noundef nonnull %7) #5
  br label %11

9:                                                ; preds = %3
  %10 = tail call i32 @halide_host_cpu_count() #5
  br label %11

11:                                               ; preds = %9, %6
  %12 = phi i32 [ %8, %6 ], [ %10, %9 ]
  ret i32 %12
}

declare ptr @getenv(ptr noundef) local_unnamed_addr #2

declare i32 @atoi(ptr noundef) local_unnamed_addr #2

declare extern_weak i32 @halide_host_cpu_count() local_unnamed_addr #2

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @_ZN6Halide7Runtime8Internal19worker_thread_stallEPNS1_4workE(ptr noundef %0) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @17)
  %2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !72
  %3 = add nsw i32 %2, 1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108))
  store i32 %3, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !72
  %4 = getelementptr inbounds nuw i8, ptr %0, i64 124
  call void @cds_store8(ptr %4)
  store i8 1, ptr %4, align 4, !tbaa !79
  %5 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i32 0, ptr @37)
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %6

6:                                                ; preds = %14, %1
  %7 = phi i32 [ 0, %1 ], [ %17, %14 ]
  %8 = icmp samesign ult i32 %7, 40
  br i1 %8, label %14, label %9

9:                                                ; preds = %6
  %10 = icmp samesign ult i32 %7, 4096
  br i1 %10, label %11, label %19

11:                                               ; preds = %9
  %12 = call i32 @cds_atomic_load32(ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE, i32 0, ptr @37)
  %13 = icmp sgt i32 %12, 0
  br i1 %13, label %14, label %19

14:                                               ; preds = %11, %6
  tail call void @halide_thread_yield() #5
  %15 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i32 0, ptr @37)
  %16 = icmp eq i64 %15, %5
  %17 = add nuw nsw i32 %7, 1
  br i1 %16, label %6, label %18, !llvm.loop !84

18:                                               ; preds = %14
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %23

19:                                               ; preds = %11, %9
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %20 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i32 0, ptr @37)
  %21 = icmp eq i64 %20, %5
  br i1 %21, label %22, label %23

22:                                               ; preds = %19
  tail call void @halide_cond_wait(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72), ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %23

23:                                               ; preds = %18, %19, %22
  call void @cds_store8(ptr %4)
  store i8 0, ptr %4, align 4, !tbaa !79
  %24 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !72
  %25 = add nsw i32 %24, -1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108))
  store i32 %25, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !72
  call void @cds_func_exit(ptr @17)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @_ZN6Halide7Runtime8Internal18worker_thread_idleEv() local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @18)
  %1 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !85
  %2 = add nsw i32 %1, 1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104))
  store i32 %2, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !85
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28))
  %3 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !86
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 32))
  %4 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 32), align 8, !tbaa !87
  %5 = icmp sgt i32 %3, %4
  br i1 %5, label %6, label %29

6:                                                ; preds = %0
  %7 = add nsw i32 %3, -1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28))
  store i32 %7, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !86
  %8 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 64), i32 0, ptr @37)
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %9

9:                                                ; preds = %17, %6
  %10 = phi i32 [ 0, %6 ], [ %20, %17 ]
  %11 = icmp samesign ult i32 %10, 40
  br i1 %11, label %17, label %12

12:                                               ; preds = %9
  %13 = icmp samesign ult i32 %10, 4096
  br i1 %13, label %14, label %22

14:                                               ; preds = %12
  %15 = call i32 @cds_atomic_load32(ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE, i32 0, ptr @37)
  %16 = icmp sgt i32 %15, 0
  br i1 %16, label %17, label %22

17:                                               ; preds = %14, %9
  tail call void @halide_thread_yield() #5
  %18 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 64), i32 0, ptr @37)
  %19 = icmp eq i64 %18, %8
  %20 = add nuw nsw i32 %10, 1
  br i1 %19, label %9, label %21, !llvm.loop !84

21:                                               ; preds = %17
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %26

22:                                               ; preds = %14, %12
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %23 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 64), i32 0, ptr @37)
  %24 = icmp eq i64 %23, %8
  br i1 %24, label %25, label %26

25:                                               ; preds = %22
  tail call void @halide_cond_wait(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 56), ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %26

26:                                               ; preds = %21, %22, %25
  %27 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !86
  %28 = add nsw i32 %27, 1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28))
  store i32 %28, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !86
  br label %48

29:                                               ; preds = %0
  %30 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 48), i32 0, ptr @37)
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %31

31:                                               ; preds = %39, %29
  %32 = phi i32 [ 0, %29 ], [ %42, %39 ]
  %33 = icmp samesign ult i32 %32, 40
  br i1 %33, label %39, label %34

34:                                               ; preds = %31
  %35 = icmp samesign ult i32 %32, 4096
  br i1 %35, label %36, label %44

36:                                               ; preds = %34
  %37 = call i32 @cds_atomic_load32(ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE, i32 0, ptr @37)
  %38 = icmp sgt i32 %37, 0
  br i1 %38, label %39, label %44

39:                                               ; preds = %36, %31
  tail call void @halide_thread_yield() #5
  %40 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 48), i32 0, ptr @37)
  %41 = icmp eq i64 %40, %30
  %42 = add nuw nsw i32 %32, 1
  br i1 %41, label %31, label %43, !llvm.loop !84

43:                                               ; preds = %39
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %48

44:                                               ; preds = %36, %34
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %45 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 48), i32 0, ptr @37)
  %46 = icmp eq i64 %45, %30
  br i1 %46, label %47, label %48

47:                                               ; preds = %44
  tail call void @halide_cond_wait(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 40), ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %48

48:                                               ; preds = %47, %44, %43, %26
  %49 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !85
  %50 = add nsw i32 %49, -1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104))
  store i32 %50, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !85
  call void @cds_func_exit(ptr @18)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @_ZN6Halide7Runtime8Internal34worker_thread_blocked_on_semaphoreEv() local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @19)
  %1 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !85
  %2 = add nsw i32 %1, 1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104))
  store i32 %2, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !85
  %3 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !88
  %4 = add nsw i32 %3, 1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112))
  store i32 %4, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !88
  %5 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96), i32 0, ptr @37)
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %6

6:                                                ; preds = %14, %0
  %7 = phi i32 [ 0, %0 ], [ %17, %14 ]
  %8 = icmp samesign ult i32 %7, 40
  br i1 %8, label %14, label %9

9:                                                ; preds = %6
  %10 = icmp samesign ult i32 %7, 4096
  br i1 %10, label %11, label %19

11:                                               ; preds = %9
  %12 = call i32 @cds_atomic_load32(ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE, i32 0, ptr @37)
  %13 = icmp sgt i32 %12, 0
  br i1 %13, label %14, label %19

14:                                               ; preds = %11, %6
  tail call void @halide_thread_yield() #5
  %15 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96), i32 0, ptr @37)
  %16 = icmp eq i64 %15, %5
  %17 = add nuw nsw i32 %7, 1
  br i1 %16, label %6, label %18, !llvm.loop !84

18:                                               ; preds = %14
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %23

19:                                               ; preds = %11, %9
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %20 = call i64 @cds_atomic_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96), i32 0, ptr @37)
  %21 = icmp eq i64 %20, %5
  br i1 %21, label %22, label %23

22:                                               ; preds = %19
  tail call void @halide_cond_wait(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 88), ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %23

23:                                               ; preds = %18, %19, %22
  %24 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !88
  %25 = add nsw i32 %24, -1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112))
  store i32 %25, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !88
  %26 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !85
  %27 = add nsw i32 %26, -1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104))
  store i32 %27, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !85
  call void @cds_func_exit(ptr @19)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @_ZN6Halide7Runtime8Internal28worker_thread_already_lockedEPNS1_4workE(ptr noundef %0) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @20)
  %2 = getelementptr inbounds nuw i8, ptr %0, i64 112
  %3 = icmp eq ptr %0, null
  %4 = getelementptr inbounds nuw i8, ptr %0, i64 40
  %5 = getelementptr inbounds nuw i8, ptr %0, i64 116
  %6 = getelementptr inbounds nuw i8, ptr %0, i64 72
  br label %7

7:                                                ; preds = %48, %1
  %8 = phi i32 [ -1, %1 ], [ %49, %48 ]
  br i1 %3, label %12, label %9

9:                                                ; preds = %7
  call void @cds_load32(ptr %4)
  %10 = load i32, ptr %4, align 8, !tbaa !89
  %11 = icmp eq i32 %10, 0
  br i1 %11, label %15, label %20

12:                                               ; preds = %7
  call void @cds_load8(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2168))
  %13 = load i8, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2168), align 8, !tbaa !90, !range !23, !noundef !24
  %14 = trunc nuw i8 %13 to i1
  br i1 %14, label %336, label %18

15:                                               ; preds = %9
  call void @cds_load32(ptr %2)
  %16 = load i32, ptr %2, align 8, !tbaa !91
  %17 = icmp eq i32 %16, 0
  br i1 %17, label %336, label %20

18:                                               ; preds = %12
  call void @cds_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16))
  %19 = load ptr, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8, !tbaa !92
  br label %27

20:                                               ; preds = %9, %15
  call void @cds_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16))
  %21 = load ptr, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8, !tbaa !92
  call void @cds_load32(ptr %5)
  %22 = load i32, ptr %5, align 4, !tbaa !93
  %23 = icmp eq i32 %22, 0
  br i1 %23, label %37, label %24

24:                                               ; preds = %20
  call void @cds_load32(ptr %2)
  %25 = load i32, ptr %2, align 8, !tbaa !91
  %26 = icmp eq i32 %25, 0
  br i1 %26, label %29, label %27

27:                                               ; preds = %37, %18, %24
  %28 = phi ptr [ %21, %24 ], [ %19, %18 ], [ %21, %37 ]
  br label %50

29:                                               ; preds = %24, %29
  %30 = phi ptr [ %33, %29 ], [ getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), %24 ]
  %31 = phi ptr [ %34, %29 ], [ %21, %24 ]
  %32 = icmp eq ptr %31, %0
  %33 = getelementptr inbounds nuw i8, ptr %31, i64 64
  call void @cds_load64(ptr %33)
  %34 = load ptr, ptr %33, align 8, !tbaa !94
  br i1 %32, label %35, label %29, !llvm.loop !95

35:                                               ; preds = %29
  call void @cds_store64(ptr %30)
  store ptr %34, ptr %30, align 8, !tbaa !96
  %36 = getelementptr inbounds nuw i8, ptr %31, i64 40
  call void @cds_store32(ptr %36)
  store i32 0, ptr %36, align 8, !tbaa !89
  br label %48

37:                                               ; preds = %20, %42
  %38 = phi ptr [ %40, %42 ], [ %0, %20 ]
  %39 = getelementptr inbounds nuw i8, ptr %38, i64 88
  call void @cds_load64(ptr %39)
  %40 = load ptr, ptr %39, align 8, !tbaa !97
  %41 = icmp eq ptr %40, null
  br i1 %41, label %27, label %42

42:                                               ; preds = %37
  %43 = getelementptr inbounds nuw i8, ptr %40, i64 116
  call void @cds_load32(ptr %43)
  %44 = load i32, ptr %43, align 4, !tbaa !93
  %45 = icmp eq i32 %44, 0
  br i1 %45, label %37, label %46, !llvm.loop !98

46:                                               ; preds = %42
  call void @cds_store32(ptr %5)
  store i32 %44, ptr %5, align 4, !tbaa !93
  %47 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72)) #6
  br label %48

48:                                               ; preds = %46, %324, %327, %331, %334, %150, %153, %152, %35
  %49 = phi i32 [ %8, %35 ], [ %8, %46 ], [ %54, %152 ], [ %54, %153 ], [ %54, %150 ], [ %113, %334 ], [ %113, %331 ], [ %113, %327 ], [ %113, %324 ]
  br label %7, !llvm.loop !99

50:                                               ; preds = %27, %145
  %51 = phi i1 [ %146, %145 ], [ false, %27 ]
  %52 = phi ptr [ %147, %145 ], [ getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), %27 ]
  %53 = phi ptr [ %148, %145 ], [ %28, %27 ]
  %54 = phi i32 [ %113, %145 ], [ %8, %27 ]
  %55 = icmp eq ptr %53, null
  br i1 %55, label %149, label %56

56:                                               ; preds = %50
  %57 = getelementptr inbounds nuw i8, ptr %53, i64 88
  call void @cds_load64(ptr %57)
  %58 = load ptr, ptr %57, align 8, !tbaa !97
  %59 = icmp eq ptr %58, null
  br i1 %59, label %60, label %65

60:                                               ; preds = %56
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24))
  %61 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !100
  %62 = add nsw i32 %61, 1
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172))
  %63 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !101
  %64 = sub i32 %62, %63
  br label %80

65:                                               ; preds = %56
  %66 = getelementptr inbounds nuw i8, ptr %58, i64 112
  call void @cds_load32(ptr %66)
  %67 = load i32, ptr %66, align 8, !tbaa !91
  %68 = icmp eq i32 %67, 0
  %69 = getelementptr inbounds nuw i8, ptr %58, i64 44
  call void @cds_load32(ptr %69)
  %70 = load i32, ptr %69, align 4, !tbaa !102
  br i1 %68, label %71, label %75

71:                                               ; preds = %65
  %72 = getelementptr inbounds nuw i8, ptr %58, i64 96
  call void @cds_load32(ptr %72)
  %73 = load i32, ptr %72, align 8, !tbaa !103
  %74 = sub nsw i32 %70, %73
  br label %80

75:                                               ; preds = %65
  %76 = mul nsw i32 %70, %67
  %77 = getelementptr inbounds nuw i8, ptr %58, i64 96
  call void @cds_load32(ptr %77)
  %78 = load i32, ptr %77, align 8, !tbaa !103
  %79 = sub nsw i32 %76, %78
  br label %80

80:                                               ; preds = %71, %75, %60
  %81 = phi i32 [ %64, %60 ], [ %74, %71 ], [ %79, %75 ]
  %82 = getelementptr inbounds nuw i8, ptr %53, i64 44
  call void @cds_load32(ptr %82)
  %83 = load i32, ptr %82, align 4, !tbaa !102
  %84 = icmp slt i32 %81, %83
  %85 = select i1 %84, i1 true, i1 %51
  br i1 %3, label %111, label %86

86:                                               ; preds = %80
  %87 = getelementptr inbounds nuw i8, ptr %53, i64 72
  call void @cds_load64(ptr %87)
  %88 = load ptr, ptr %87, align 8, !tbaa !104
  call void @cds_load64(ptr %6)
  %89 = load ptr, ptr %6, align 8, !tbaa !104
  %90 = icmp eq ptr %88, %89
  br i1 %90, label %111, label %91

91:                                               ; preds = %86
  %92 = icmp eq i32 %83, 0
  br i1 %92, label %93, label %111

93:                                               ; preds = %91
  %94 = icmp slt i32 %54, 0
  br i1 %94, label %99, label %95

95:                                               ; preds = %93
  %96 = zext nneg i32 %54 to i64
  %97 = getelementptr inbounds nuw [256 x i8], ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2180), i64 0, i64 %96
  call void @cds_load8(ptr %97)
  %98 = load i8, ptr %97, align 1, !tbaa !105
  br label %107

99:                                               ; preds = %93
  %100 = tail call i32 @halide_current_thread_id() #5
  %101 = mul i32 %100, -1640531535
  %102 = lshr i32 %101, 24
  %103 = zext nneg i32 %102 to i64
  %104 = getelementptr inbounds nuw [256 x i8], ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2180), i64 0, i64 %103
  %105 = load i8, ptr %104, align 1, !tbaa !105
  %106 = add i8 %105, 1
  call void @cds_store8(ptr %104)
  store i8 %106, ptr %104, align 1, !tbaa !105
  br label %107

107:                                              ; preds = %95, %99
  %108 = phi i8 [ %106, %99 ], [ %98, %95 ]
  %109 = phi i32 [ %102, %99 ], [ %54, %95 ]
  %110 = icmp ugt i8 %108, 1
  br label %111

111:                                              ; preds = %80, %107, %91, %86
  %112 = phi i1 [ false, %86 ], [ %110, %107 ], [ true, %91 ], [ false, %80 ]
  %113 = phi i32 [ %54, %86 ], [ %109, %107 ], [ %54, %91 ], [ %54, %80 ]
  %114 = getelementptr inbounds nuw i8, ptr %53, i64 48
  call void @cds_load8(ptr %114)
  %115 = load i8, ptr %114, align 8, !tbaa !106, !range !23, !noundef !24
  %116 = trunc nuw i8 %115 to i1
  br i1 %116, label %117, label %121

117:                                              ; preds = %111
  %118 = getelementptr inbounds nuw i8, ptr %53, i64 112
  call void @cds_load32(ptr %118)
  %119 = load i32, ptr %118, align 8, !tbaa !91
  %120 = icmp ne i32 %119, 0
  br label %121

121:                                              ; preds = %117, %111
  %122 = phi i1 [ false, %111 ], [ %120, %117 ]
  %123 = select i1 %84, i1 true, i1 %112
  %124 = select i1 %123, i1 true, i1 %122
  br i1 %124, label %145, label %125

125:                                              ; preds = %121
  %126 = getelementptr inbounds nuw i8, ptr %53, i64 120
  %127 = getelementptr inbounds nuw i8, ptr %53, i64 32
  %128 = getelementptr inbounds nuw i8, ptr %53, i64 24
  call void @cds_load32(ptr %126)
  %129 = load i32, ptr %126, align 8, !tbaa !107
  br label %130

130:                                              ; preds = %125, %142
  %131 = phi i32 [ %129, %125 ], [ %144, %142 ]
  call void @cds_load32(ptr %127)
  %132 = load i32, ptr %127, align 8, !tbaa !108
  %133 = icmp slt i32 %131, %132
  br i1 %133, label %134, label %154

134:                                              ; preds = %130
  call void @cds_load64(ptr %128)
  %135 = load ptr, ptr %128, align 8, !tbaa !109
  %136 = sext i32 %131 to i64
  %137 = getelementptr inbounds %struct.halide_semaphore_acquire_t, ptr %135, i64 %136
  call void @cds_load64(ptr %137)
  %138 = load ptr, ptr %137, align 8, !tbaa !110
  %139 = getelementptr inbounds nuw i8, ptr %137, i64 8
  call void @cds_load32(ptr %139)
  %140 = load i32, ptr %139, align 8, !tbaa !113
  %141 = tail call zeroext i1 @halide_default_semaphore_try_acquire(ptr noundef %138, i32 noundef %140) #6
  br i1 %141, label %142, label %145

142:                                              ; preds = %134
  %143 = load i32, ptr %126, align 8, !tbaa !107
  %144 = add nsw i32 %143, 1
  call void @cds_store32(ptr %126)
  store i32 %144, ptr %126, align 8, !tbaa !107
  br label %130, !llvm.loop !114

145:                                              ; preds = %134, %121
  %146 = phi i1 [ %85, %121 ], [ true, %134 ]
  %147 = getelementptr inbounds nuw i8, ptr %53, i64 64
  call void @cds_load64(ptr %147)
  %148 = load ptr, ptr %147, align 8, !tbaa !94
  br label %50

149:                                              ; preds = %50
  br i1 %3, label %151, label %150

150:                                              ; preds = %149
  tail call void @_ZN6Halide7Runtime8Internal19worker_thread_stallEPNS1_4workE(ptr noundef nonnull %0) #6
  br label %48

151:                                              ; preds = %149
  br i1 %51, label %152, label %153

152:                                              ; preds = %151
  tail call void @_ZN6Halide7Runtime8Internal34worker_thread_blocked_on_semaphoreEv() #6
  br label %48

153:                                              ; preds = %151
  tail call void @_ZN6Halide7Runtime8Internal18worker_thread_idleEv() #6
  br label %48

154:                                              ; preds = %130
  %155 = getelementptr inbounds nuw i8, ptr %53, i64 88
  %156 = getelementptr inbounds nuw i8, ptr %53, i64 44
  %157 = getelementptr inbounds nuw i8, ptr %53, i64 48
  call void @cds_store32(ptr %126)
  store i32 0, ptr %126, align 8, !tbaa !107
  %158 = getelementptr inbounds nuw i8, ptr %53, i64 112
  %159 = load i32, ptr %158, align 8, !tbaa !91
  %160 = add nsw i32 %159, 1
  call void @cds_store32(ptr %158)
  store i32 %160, ptr %158, align 8, !tbaa !91
  call void @cds_load64(ptr %155)
  %161 = load ptr, ptr %155, align 8, !tbaa !97
  %162 = icmp eq ptr %161, null
  call void @cds_load32(ptr %156)
  %163 = load i32, ptr %156, align 4, !tbaa !102
  br i1 %162, label %164, label %167

164:                                              ; preds = %154
  %165 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !101
  %166 = add nsw i32 %165, %163
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172))
  store i32 %166, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !101
  br label %171

167:                                              ; preds = %154
  %168 = getelementptr inbounds nuw i8, ptr %161, i64 96
  %169 = load i32, ptr %168, align 8, !tbaa !103
  %170 = add nsw i32 %169, %163
  call void @cds_store32(ptr %168)
  store i32 %170, ptr %168, align 8, !tbaa !103
  br label %171

171:                                              ; preds = %167, %164
  call void @cds_load8(ptr %157)
  %172 = load i8, ptr %157, align 8, !tbaa !106, !range !23, !noundef !24
  %173 = trunc nuw i8 %172 to i1
  br i1 %173, label %174, label %231

174:                                              ; preds = %171
  %175 = getelementptr inbounds nuw i8, ptr %53, i64 64
  call void @cds_load64(ptr %175)
  %176 = load ptr, ptr %175, align 8, !tbaa !94
  call void @cds_store64(ptr %52)
  store ptr %176, ptr %52, align 8, !tbaa !96
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %177 = getelementptr inbounds nuw i8, ptr %53, i64 40
  %178 = getelementptr inbounds nuw i8, ptr %53, i64 104
  %179 = getelementptr inbounds nuw i8, ptr %53, i64 36
  %180 = getelementptr inbounds nuw i8, ptr %53, i64 8
  br label %181

181:                                              ; preds = %212, %174
  %182 = phi i32 [ 0, %174 ], [ %218, %212 ]
  %183 = phi i32 [ 0, %174 ], [ %219, %212 ]
  %184 = phi i32 [ 1, %174 ], [ 0, %212 ]
  %185 = icmp eq i32 %182, 0
  br i1 %185, label %186, label %220

186:                                              ; preds = %181, %208
  %187 = phi i32 [ %209, %208 ], [ %184, %181 ]
  call void @cds_load32(ptr %177)
  %188 = load i32, ptr %177, align 8, !tbaa !89
  %189 = sub nsw i32 %188, %183
  %190 = icmp sgt i32 %189, %187
  br i1 %190, label %191, label %210

191:                                              ; preds = %186
  call void @cds_load32(ptr %126)
  %192 = load i32, ptr %126, align 8, !tbaa !107
  br label %193

193:                                              ; preds = %191, %205
  %194 = phi i32 [ %192, %191 ], [ %207, %205 ]
  call void @cds_load32(ptr %127)
  %195 = load i32, ptr %127, align 8, !tbaa !108
  %196 = icmp slt i32 %194, %195
  br i1 %196, label %197, label %208

197:                                              ; preds = %193
  call void @cds_load64(ptr %128)
  %198 = load ptr, ptr %128, align 8, !tbaa !109
  %199 = sext i32 %194 to i64
  %200 = getelementptr inbounds %struct.halide_semaphore_acquire_t, ptr %198, i64 %199
  call void @cds_load64(ptr %200)
  %201 = load ptr, ptr %200, align 8, !tbaa !110
  %202 = getelementptr inbounds nuw i8, ptr %200, i64 8
  call void @cds_load32(ptr %202)
  %203 = load i32, ptr %202, align 8, !tbaa !113
  %204 = tail call zeroext i1 @halide_default_semaphore_try_acquire(ptr noundef %201, i32 noundef %203) #6
  br i1 %204, label %205, label %210

205:                                              ; preds = %197
  %206 = load i32, ptr %126, align 8, !tbaa !107
  %207 = add nsw i32 %206, 1
  call void @cds_store32(ptr %126)
  store i32 %207, ptr %126, align 8, !tbaa !107
  br label %193, !llvm.loop !114

208:                                              ; preds = %193
  call void @cds_store32(ptr %126)
  store i32 0, ptr %126, align 8, !tbaa !107
  %209 = add nuw nsw i32 %187, 1
  br label %186, !llvm.loop !115

210:                                              ; preds = %186, %197
  %211 = icmp eq i32 %187, 0
  br i1 %211, label %220, label %212

212:                                              ; preds = %210
  call void @cds_load64(ptr %178)
  %213 = load ptr, ptr %178, align 8, !tbaa !116
  call void @cds_load64(ptr %53)
  %214 = load ptr, ptr %53, align 8, !tbaa !117
  call void @cds_load32(ptr %179)
  %215 = load i32, ptr %179, align 4, !tbaa !118
  %216 = add nsw i32 %215, %183
  call void @cds_load64(ptr %180)
  %217 = load ptr, ptr %180, align 8, !tbaa !119
  %218 = tail call i32 @halide_do_loop_task(ptr noundef %213, ptr noundef %214, i32 noundef %216, i32 noundef %187, ptr noundef %217, ptr noundef nonnull %53) #6
  %219 = add nuw nsw i32 %187, %183
  br label %181, !llvm.loop !120

220:                                              ; preds = %210, %181
  %221 = phi i32 [ 0, %210 ], [ %182, %181 ]
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %222 = load i32, ptr %179, align 4, !tbaa !118
  %223 = add nsw i32 %222, %183
  call void @cds_store32(ptr %179)
  store i32 %223, ptr %179, align 4, !tbaa !118
  %224 = load i32, ptr %177, align 8, !tbaa !89
  %225 = sub nsw i32 %224, %183
  call void @cds_store32(ptr %177)
  store i32 %225, ptr %177, align 8, !tbaa !89
  br i1 %185, label %227, label %226

226:                                              ; preds = %220
  call void @cds_store32(ptr %177)
  store i32 0, ptr %177, align 8, !tbaa !89
  br label %258

227:                                              ; preds = %220
  %228 = icmp sgt i32 %225, 0
  br i1 %228, label %229, label %277

229:                                              ; preds = %227
  %230 = load ptr, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8, !tbaa !92
  call void @cds_store64(ptr %175)
  store ptr %230, ptr %175, align 8, !tbaa !94
  call void @cds_store64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16))
  store ptr %53, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8, !tbaa !92
  br label %277

231:                                              ; preds = %171
  call void @cds_load64(ptr %53)
  %232 = load ptr, ptr %53, align 8, !tbaa !12
  %233 = getelementptr inbounds nuw i8, ptr %53, i64 8
  call void @cds_load64(ptr %233)
  %234 = load ptr, ptr %233, align 8, !tbaa !121
  %235 = getelementptr inbounds nuw i8, ptr %53, i64 36
  %236 = load i32, ptr %235, align 4, !tbaa !122
  %237 = getelementptr inbounds nuw i8, ptr %53, i64 40
  %238 = getelementptr inbounds nuw i8, ptr %53, i64 56
  call void @cds_load64(ptr %238)
  %239 = load ptr, ptr %238, align 8, !tbaa !12
  %240 = getelementptr inbounds nuw i8, ptr %53, i64 104
  call void @cds_load64(ptr %240)
  %241 = load ptr, ptr %240, align 8, !tbaa !12
  %242 = add nsw i32 %236, 1
  call void @cds_store32(ptr %235)
  store i32 %242, ptr %235, align 4, !tbaa !118
  %243 = load i32, ptr %237, align 8, !tbaa !89
  %244 = add nsw i32 %243, -1
  call void @cds_store32(ptr %237)
  store i32 %244, ptr %237, align 8, !tbaa !89
  %245 = icmp eq i32 %244, 0
  br i1 %245, label %246, label %249

246:                                              ; preds = %231
  %247 = getelementptr inbounds nuw i8, ptr %53, i64 64
  call void @cds_load64(ptr %247)
  %248 = load ptr, ptr %247, align 8, !tbaa !94
  call void @cds_store64(ptr %52)
  store ptr %248, ptr %52, align 8, !tbaa !96
  br label %249

249:                                              ; preds = %246, %231
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %250 = icmp eq ptr %239, null
  br i1 %250, label %253, label %251

251:                                              ; preds = %249
  %252 = tail call i32 @halide_do_task(ptr noundef %241, ptr noundef nonnull %239, i32 noundef %236, ptr noundef %234) #6
  br label %255

253:                                              ; preds = %249
  %254 = tail call i32 @halide_do_loop_task(ptr noundef %241, ptr noundef %232, i32 noundef %236, i32 noundef 1, ptr noundef %234, ptr noundef nonnull %53) #6
  br label %255

255:                                              ; preds = %251, %253
  %256 = phi i32 [ %252, %251 ], [ %254, %253 ]
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %257 = icmp eq i32 %256, 0
  br i1 %257, label %277, label %258

258:                                              ; preds = %226, %255
  %259 = phi i32 [ %221, %226 ], [ %256, %255 ]
  %260 = getelementptr inbounds nuw i8, ptr %53, i64 116
  call void @cds_store32(ptr %260)
  store i32 %259, ptr %260, align 4, !tbaa !93
  %261 = getelementptr inbounds nuw i8, ptr %53, i64 80
  call void @cds_load32(ptr %261)
  %262 = load i32, ptr %261, align 8, !tbaa !123
  %263 = getelementptr inbounds nuw i8, ptr %53, i64 72
  %264 = tail call i32 @llvm.smax.i32(i32 %262, i32 0)
  %265 = zext nneg i32 %264 to i64
  br label %266

266:                                              ; preds = %275, %258
  %267 = phi i64 [ %276, %275 ], [ 0, %258 ]
  %268 = icmp eq i64 %267, %265
  br i1 %268, label %277, label %269

269:                                              ; preds = %266
  call void @cds_load64(ptr %263)
  %270 = load ptr, ptr %263, align 8, !tbaa !104
  %271 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %270, i64 %267, i32 9
  call void @cds_load32(ptr %271)
  %272 = load i32, ptr %271, align 4, !tbaa !93
  %273 = icmp eq i32 %272, 0
  br i1 %273, label %274, label %275

274:                                              ; preds = %269
  call void @cds_store32(ptr %271)
  store i32 %259, ptr %271, align 4, !tbaa !93
  br label %275

275:                                              ; preds = %274, %269
  %276 = add nuw nsw i64 %267, 1
  br label %266, !llvm.loop !124

277:                                              ; preds = %266, %229, %227, %255
  %278 = phi i8 [ 0, %255 ], [ 0, %227 ], [ 0, %229 ], [ 1, %266 ]
  call void @cds_load64(ptr %155)
  %279 = load ptr, ptr %155, align 8, !tbaa !97
  %280 = icmp eq ptr %279, null
  call void @cds_load32(ptr %156)
  %281 = load i32, ptr %156, align 4, !tbaa !102
  br i1 %280, label %282, label %285

282:                                              ; preds = %277
  %283 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !101
  %284 = sub nsw i32 %283, %281
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172))
  store i32 %284, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !101
  br label %289

285:                                              ; preds = %277
  %286 = getelementptr inbounds nuw i8, ptr %279, i64 96
  %287 = load i32, ptr %286, align 8, !tbaa !103
  %288 = sub nsw i32 %287, %281
  call void @cds_store32(ptr %286)
  store i32 %288, ptr %286, align 8, !tbaa !103
  br label %289

289:                                              ; preds = %285, %282
  %290 = icmp eq i32 %281, 0
  br i1 %290, label %305, label %291

291:                                              ; preds = %289
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112))
  %292 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !88
  %293 = icmp eq i32 %292, 0
  br i1 %293, label %296, label %294

294:                                              ; preds = %291
  %295 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 88)) #6
  br label %296

296:                                              ; preds = %294, %291
  %297 = trunc nuw i8 %278 to i1
  br i1 %297, label %298, label %301

298:                                              ; preds = %296
  %299 = load i32, ptr %158, align 8, !tbaa !91
  %300 = add nsw i32 %299, -1
  call void @cds_store32(ptr %158)
  store i32 %300, ptr %158, align 8, !tbaa !91
  br label %334

301:                                              ; preds = %296
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108))
  %302 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !72
  %303 = icmp ne i32 %302, 0
  %304 = zext i1 %303 to i8
  br label %305

305:                                              ; preds = %301, %289
  %306 = phi i8 [ %278, %289 ], [ %304, %301 ]
  %307 = load i32, ptr %158, align 8, !tbaa !91
  %308 = add nsw i32 %307, -1
  call void @cds_store32(ptr %158)
  store i32 %308, ptr %158, align 8, !tbaa !91
  %309 = trunc nuw i8 %306 to i1
  br i1 %309, label %334, label %310

310:                                              ; preds = %305
  %311 = icmp eq i32 %308, 0
  br i1 %311, label %312, label %324

312:                                              ; preds = %310
  %313 = getelementptr inbounds nuw i8, ptr %53, i64 40
  call void @cds_load32(ptr %313)
  %314 = load i32, ptr %313, align 8, !tbaa !89
  %315 = icmp eq i32 %314, 0
  br i1 %315, label %320, label %316

316:                                              ; preds = %312
  %317 = getelementptr inbounds nuw i8, ptr %53, i64 116
  call void @cds_load32(ptr %317)
  %318 = load i32, ptr %317, align 4, !tbaa !93
  %319 = icmp eq i32 %318, 0
  br i1 %319, label %324, label %320

320:                                              ; preds = %316, %312
  %321 = getelementptr inbounds nuw i8, ptr %53, i64 124
  call void @cds_load8(ptr %321)
  %322 = load i8, ptr %321, align 4, !tbaa !79, !range !23, !noundef !24
  %323 = trunc nuw i8 %322 to i1
  br i1 %323, label %334, label %324

324:                                              ; preds = %320, %316, %310
  call void @cds_load8(ptr %157)
  %325 = load i8, ptr %157, align 8, !tbaa !106, !range !23, !noundef !24
  %326 = trunc nuw i8 %325 to i1
  br i1 %326, label %327, label %48

327:                                              ; preds = %324
  %328 = getelementptr inbounds nuw i8, ptr %53, i64 40
  call void @cds_load32(ptr %328)
  %329 = load i32, ptr %328, align 8, !tbaa !89
  %330 = icmp sgt i32 %329, 0
  br i1 %330, label %331, label %48

331:                                              ; preds = %327
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108))
  %332 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !72
  %333 = icmp eq i32 %332, 0
  br i1 %333, label %48, label %334

334:                                              ; preds = %298, %331, %320, %305
  %335 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72)) #6
  br label %48

336:                                              ; preds = %12, %15
  %337 = icmp sgt i32 %8, -1
  br i1 %337, label %338, label %343

338:                                              ; preds = %336
  %339 = zext nneg i32 %8 to i64
  %340 = getelementptr inbounds nuw [256 x i8], ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2180), i64 0, i64 %339
  %341 = load i8, ptr %340, align 1, !tbaa !105
  %342 = add i8 %341, -1
  call void @cds_store8(ptr %340)
  store i8 %342, ptr %340, align 1, !tbaa !105
  br label %343

343:                                              ; preds = %338, %336
  call void @cds_func_exit(ptr @20)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_do_loop_task(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4, ptr noundef %5) local_unnamed_addr #0 {
  call void @cds_load64(ptr @_ZN6Halide7Runtime8Internal19custom_do_loop_taskE)
  %7 = load ptr, ptr @_ZN6Halide7Runtime8Internal19custom_do_loop_taskE, align 8, !tbaa !12
  %8 = tail call noundef i32 %7(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4, ptr noundef %5) #5
  ret i32 %8
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_do_task(ptr noundef %0, ptr noundef %1, i32 noundef %2, ptr noundef %3) local_unnamed_addr #0 {
  call void @cds_load64(ptr @_ZN6Halide7Runtime8Internal14custom_do_taskE)
  %5 = load ptr, ptr @_ZN6Halide7Runtime8Internal14custom_do_taskE, align 8, !tbaa !12
  %6 = tail call noundef i32 %5(ptr noundef %0, ptr noundef %1, i32 noundef %2, ptr noundef %3) #5
  ret i32 %6
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @_ZN6Halide7Runtime8Internal13worker_threadEPv(ptr noundef %0) #0 {
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  tail call void @_ZN6Halide7Runtime8Internal28worker_thread_already_lockedEPNS1_4workE(ptr noundef %0) #6
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak noundef i32 @_ZN6Halide7Runtime8Internal27enqueue_work_already_lockedEiPNS1_4workES3_(i32 noundef %0, ptr noundef %1, ptr noundef %2) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @21)
  call void @cds_load8(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2169))
  %4 = load i8, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2169), align 1, !tbaa !125, !range !23, !noundef !24
  %5 = trunc nuw i8 %4 to i1
  br i1 %5, label %36, label %6

6:                                                ; preds = %3, %21
  %7 = phi i64 [ %25, %21 ], [ 12, %3 ]
  %8 = icmp eq i64 %7, 2440
  br i1 %8, label %27, label %9

9:                                                ; preds = %6
  %10 = getelementptr inbounds nuw i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 %7
  call void @cds_load8(ptr %10)
  %11 = load i8, ptr %10, align 4, !tbaa !105
  %12 = icmp eq i8 %11, 0
  br i1 %12, label %13, label %26, !llvm.loop !126

13:                                               ; preds = %9
  %14 = getelementptr inbounds i8, ptr getelementptr inbounds (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 1), i64 %7
  call void @cds_load8(ptr %14)
  %15 = load i8, ptr %14, align 1, !tbaa !105
  %16 = icmp eq i8 %15, 0
  br i1 %16, label %17, label %26, !llvm.loop !126

17:                                               ; preds = %13
  %18 = getelementptr inbounds i8, ptr getelementptr inbounds (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2), i64 %7
  call void @cds_load8(ptr %18)
  %19 = load i8, ptr %18, align 2, !tbaa !105
  %20 = icmp eq i8 %19, 0
  br i1 %20, label %21, label %26, !llvm.loop !126

21:                                               ; preds = %17
  %22 = getelementptr inbounds i8, ptr getelementptr inbounds (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 3), i64 %7
  call void @cds_load8(ptr %22)
  %23 = load i8, ptr %22, align 1, !tbaa !105
  %24 = icmp eq i8 %23, 0
  %25 = add nuw nsw i64 %7, 4
  br i1 %24, label %6, label %26, !llvm.loop !126

26:                                               ; preds = %21, %17, %13, %9
  tail call void @halide_print(ptr noundef null, ptr noundef nonnull @.str.6) #5
  tail call void @abort() #5
  br label %27

27:                                               ; preds = %6, %26
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8))
  %28 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !127
  %29 = icmp eq i32 %28, 0
  br i1 %29, label %30, label %32

30:                                               ; preds = %27
  %31 = tail call noundef i32 @_ZN6Halide7Runtime8Internal27default_desired_num_threadsEv() #6
  br label %32

32:                                               ; preds = %30, %27
  %33 = phi i32 [ %31, %30 ], [ %28, %27 ]
  %34 = tail call i32 @llvm.smax.i32(i32 %33, i32 1)
  %35 = tail call i32 @llvm.umin.i32(i32 %34, i32 256)
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8))
  store i32 %35, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !127
  call void @cds_store8(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2169))
  store i8 1, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2169), align 1, !tbaa !125
  br label %36

36:                                               ; preds = %32, %3
  %37 = tail call i32 @llvm.smax.i32(i32 %0, i32 0)
  %38 = zext nneg i32 %37 to i64
  br label %39

39:                                               ; preds = %73, %36
  %40 = phi i64 [ %75, %73 ], [ 0, %36 ]
  %41 = phi i32 [ %74, %73 ], [ -1, %36 ]
  %42 = phi i1 [ %58, %73 ], [ false, %36 ]
  %43 = phi i8 [ %63, %73 ], [ 0, %36 ]
  %44 = phi i8 [ %59, %73 ], [ 0, %36 ]
  %45 = phi i32 [ %57, %73 ], [ 0, %36 ]
  %46 = icmp eq i64 %40, %38
  br i1 %46, label %47, label %52

47:                                               ; preds = %39
  %48 = icmp eq ptr %2, null
  %49 = trunc nuw i8 %43 to i1
  %50 = trunc nuw i8 %44 to i1
  %51 = select i1 %49, i1 true, i1 %50
  br i1 %48, label %76, label %109

52:                                               ; preds = %39
  %53 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %1, i64 %40
  %54 = getelementptr inbounds nuw i8, ptr %53, i64 44
  call void @cds_load32(ptr %54)
  %55 = load i32, ptr %54, align 4, !tbaa !102
  %56 = icmp eq i32 %55, 0
  %57 = add nsw i32 %55, %45
  %58 = select i1 %56, i1 true, i1 %42
  %59 = select i1 %56, i8 %44, i8 1
  %60 = getelementptr inbounds nuw i8, ptr %53, i64 32
  call void @cds_load32(ptr %60)
  %61 = load i32, ptr %60, align 8, !tbaa !108
  %62 = icmp eq i32 %61, 0
  %63 = select i1 %62, i8 %43, i8 1
  %64 = getelementptr inbounds nuw i8, ptr %53, i64 48
  call void @cds_load8(ptr %64)
  %65 = load i8, ptr %64, align 8, !tbaa !106, !range !23, !noundef !24
  %66 = trunc nuw i8 %65 to i1
  br i1 %66, label %67, label %69

67:                                               ; preds = %52
  %68 = add nsw i32 %41, 1
  br label %73

69:                                               ; preds = %52
  %70 = getelementptr inbounds nuw i8, ptr %53, i64 40
  call void @cds_load32(ptr %70)
  %71 = load i32, ptr %70, align 8, !tbaa !89
  %72 = add nsw i32 %71, %41
  br label %73

73:                                               ; preds = %67, %69
  %74 = phi i32 [ %68, %67 ], [ %72, %69 ]
  %75 = add nuw nsw i64 %40, 1
  br label %39, !llvm.loop !128

76:                                               ; preds = %47
  %77 = add nsw i32 %45, 1
  %78 = select i1 %51, i32 %77, i32 %45
  %79 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !129
  %80 = add nsw i32 %79, %78
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176))
  store i32 %80, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !129
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24))
  %81 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !100
  br label %82

82:                                               ; preds = %97, %76
  %83 = phi i32 [ %102, %97 ], [ %81, %76 ]
  %84 = icmp slt i32 %83, 256
  br i1 %84, label %85, label %105

85:                                               ; preds = %82
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8))
  %86 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !127
  %87 = add nsw i32 %86, -1
  %88 = icmp slt i32 %83, %87
  br i1 %88, label %97, label %89

89:                                               ; preds = %85
  %90 = add nsw i32 %83, 1
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172))
  %91 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !101
  %92 = sub nsw i32 %90, %91
  %93 = icmp slt i32 %92, %78
  br i1 %93, label %97, label %94

94:                                               ; preds = %89
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176))
  %95 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !129
  %96 = icmp slt i32 %90, %95
  br i1 %96, label %97, label %105

97:                                               ; preds = %89, %85, %94
  %98 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !86
  %99 = add nsw i32 %98, 1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28))
  store i32 %99, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !86
  %100 = tail call ptr @halide_spawn_thread(ptr noundef nonnull @_ZN6Halide7Runtime8Internal13worker_threadEPv, ptr noundef null) #6
  %101 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !100
  %102 = add nsw i32 %101, 1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24))
  store i32 %102, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !100
  %103 = sext i32 %101 to i64
  %104 = getelementptr inbounds [256 x ptr], ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 120), i64 0, i64 %103
  call void @cds_store64(ptr %104)
  store ptr %100, ptr %104, align 8, !tbaa !130
  br label %82, !llvm.loop !132

105:                                              ; preds = %94, %82
  br i1 %51, label %106, label %114

106:                                              ; preds = %105
  %107 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !101
  %108 = add nsw i32 %107, 1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172))
  store i32 %108, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !101
  br label %114

109:                                              ; preds = %47
  br i1 %51, label %110, label %114

110:                                              ; preds = %109
  %111 = getelementptr inbounds nuw i8, ptr %2, i64 96
  %112 = load i32, ptr %111, align 8, !tbaa !103
  %113 = add nsw i32 %112, 1
  call void @cds_store32(ptr %111)
  store i32 %113, ptr %111, align 8, !tbaa !103
  br label %114

114:                                              ; preds = %109, %105, %110, %106
  %115 = phi i32 [ %77, %106 ], [ 0, %110 ], [ %45, %105 ], [ 0, %109 ]
  call void @cds_load64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16))
  %116 = load ptr, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8
  %117 = zext i32 %0 to i64
  br label %118

118:                                              ; preds = %127, %114
  %119 = phi i64 [ %128, %127 ], [ %117, %114 ]
  %120 = phi ptr [ %129, %127 ], [ %116, %114 ]
  %121 = trunc nuw i64 %119 to i32
  %122 = icmp sgt i32 %121, 0
  br i1 %122, label %127, label %123

123:                                              ; preds = %118
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108))
  %124 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !72
  %125 = icmp eq i32 %124, 0
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24))
  %126 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !100
  br i1 %125, label %134, label %139

127:                                              ; preds = %118
  %128 = add nsw i64 %119, -1
  %129 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %1, i64 %128
  %130 = getelementptr inbounds nuw i8, ptr %129, i64 64
  call void @cds_store64(ptr %130)
  store ptr %120, ptr %130, align 8, !tbaa !94
  %131 = getelementptr inbounds nuw i8, ptr %129, i64 72
  call void @cds_store64(ptr %131)
  store ptr %1, ptr %131, align 8, !tbaa !104
  %132 = getelementptr inbounds nuw i8, ptr %129, i64 80
  call void @cds_store32(ptr %132)
  store i32 %0, ptr %132, align 8, !tbaa !123
  %133 = getelementptr inbounds nuw i8, ptr %129, i64 96
  call void @cds_store32(ptr %133)
  store i32 0, ptr %133, align 8, !tbaa !103
  call void @cds_store64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16))
  store ptr %129, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8, !tbaa !92
  br label %118, !llvm.loop !133

134:                                              ; preds = %123
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104))
  %135 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !85
  %136 = icmp slt i32 %135, %126
  %137 = icmp sgt i32 %41, %135
  %138 = select i1 %136, i1 true, i1 %137
  br i1 %138, label %139, label %140

139:                                              ; preds = %123, %134
  br label %140

140:                                              ; preds = %134, %139
  %141 = phi i32 [ %126, %139 ], [ %41, %134 ]
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 32))
  store i32 %141, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 32), align 8, !tbaa !87
  %142 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 48), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 40)) #6
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 32))
  %143 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 32), align 8, !tbaa !87
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28))
  %144 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !86
  %145 = icmp sgt i32 %143, %144
  br i1 %145, label %146, label %150

146:                                              ; preds = %140
  %147 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 64), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 56)) #6
  br i1 %42, label %148, label %150

148:                                              ; preds = %146
  %149 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72)) #6
  br label %150

150:                                              ; preds = %146, %148, %140
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112))
  %151 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !88
  %152 = icmp eq i32 %151, 0
  br i1 %152, label %155, label %153

153:                                              ; preds = %150
  %154 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 88)) #6
  br label %155

155:                                              ; preds = %153, %150
  %156 = trunc nuw i8 %43 to i1
  %157 = trunc nuw i8 %44 to i1
  %158 = select i1 %156, i1 true, i1 %157
  br i1 %158, label %159, label %167

159:                                              ; preds = %155
  br i1 %48, label %164, label %160

160:                                              ; preds = %159
  %161 = getelementptr inbounds nuw i8, ptr %2, i64 96
  %162 = load i32, ptr %161, align 8, !tbaa !103
  %163 = add nsw i32 %162, -1
  call void @cds_store32(ptr %161)
  store i32 %163, ptr %161, align 8, !tbaa !103
  br label %167

164:                                              ; preds = %159
  %165 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !101
  %166 = add nsw i32 %165, -1
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172))
  store i32 %166, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !101
  br label %167

167:                                              ; preds = %155, %160, %164
  call void @cds_func_exit(ptr @21)
  ret i32 %115
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_default_do_task(ptr noundef %0, ptr noundef %1, i32 noundef %2, ptr noundef %3) #0 {
  %5 = tail call noundef i32 %1(ptr noundef %0, i32 noundef %2, ptr noundef %3) #5
  ret i32 %5
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_default_do_loop_task(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4, ptr noundef %5) #0 {
  %7 = tail call noundef i32 %1(ptr noundef %0, i32 noundef %2, i32 noundef %3, ptr noundef %4, ptr noundef %5) #5
  ret i32 %7
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_default_do_par_for(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4) #0 {
  %6 = alloca %"struct.Halide::Runtime::Internal::work", align 8
  %7 = icmp slt i32 %3, 1
  br i1 %7, label %30, label %8

8:                                                ; preds = %5
  call void @llvm.lifetime.start.p0(i64 128, ptr nonnull %6) #4
  call void @cds_store64(ptr %6)
  store ptr null, ptr %6, align 8, !tbaa !117
  %9 = getelementptr inbounds nuw i8, ptr %6, i64 36
  store i32 %2, ptr %9, align 4, !tbaa !118
  %10 = getelementptr inbounds nuw i8, ptr %6, i64 40
  store i32 %3, ptr %10, align 8, !tbaa !89
  %11 = getelementptr inbounds nuw i8, ptr %6, i64 48
  store i8 0, ptr %11, align 8, !tbaa !106
  %12 = getelementptr inbounds nuw i8, ptr %6, i64 24
  store ptr null, ptr %12, align 8, !tbaa !109
  %13 = getelementptr inbounds nuw i8, ptr %6, i64 32
  store i32 0, ptr %13, align 8, !tbaa !108
  %14 = getelementptr inbounds nuw i8, ptr %6, i64 8
  store ptr %4, ptr %14, align 8, !tbaa !119
  %15 = getelementptr inbounds nuw i8, ptr %6, i64 44
  store i32 0, ptr %15, align 4, !tbaa !102
  %16 = getelementptr inbounds nuw i8, ptr %6, i64 16
  store ptr null, ptr %16, align 8, !tbaa !134
  %17 = getelementptr inbounds nuw i8, ptr %6, i64 56
  store ptr %1, ptr %17, align 8, !tbaa !135
  %18 = getelementptr inbounds nuw i8, ptr %6, i64 104
  store ptr %0, ptr %18, align 8, !tbaa !116
  %19 = getelementptr inbounds nuw i8, ptr %6, i64 116
  store i32 0, ptr %19, align 4, !tbaa !93
  %20 = getelementptr inbounds nuw i8, ptr %6, i64 112
  store i32 0, ptr %20, align 8, !tbaa !91
  %21 = getelementptr inbounds nuw i8, ptr %6, i64 120
  store i32 0, ptr %21, align 8, !tbaa !107
  %22 = getelementptr inbounds nuw i8, ptr %6, i64 124
  store i8 0, ptr %22, align 4, !tbaa !79
  %23 = getelementptr inbounds nuw i8, ptr %6, i64 72
  store ptr %6, ptr %23, align 8, !tbaa !104
  %24 = getelementptr inbounds nuw i8, ptr %6, i64 80
  store i32 0, ptr %24, align 8, !tbaa !123
  %25 = getelementptr inbounds nuw i8, ptr %6, i64 88
  store ptr null, ptr %25, align 8, !tbaa !97
  call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %26 = call noundef i32 @_ZN6Halide7Runtime8Internal27enqueue_work_already_lockedEiPNS1_4workES3_(i32 noundef 1, ptr noundef nonnull %6, ptr noundef null) #6
  call void @_ZN6Halide7Runtime8Internal28worker_thread_already_lockedEPNS1_4workE(ptr noundef nonnull %6) #6
  %27 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !129
  %28 = sub nsw i32 %27, %26
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176))
  store i32 %28, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !129
  call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %29 = load i32, ptr %19, align 4, !tbaa !93
  call void @llvm.lifetime.end.p0(i64 128, ptr nonnull %6) #4
  br label %30

30:                                               ; preds = %5, %8
  %31 = phi i32 [ %29, %8 ], [ 0, %5 ]
  ret i32 %31
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_default_do_parallel_tasks(ptr noundef %0, i32 noundef %1, ptr noundef %2, ptr noundef %3) #0 {
  %5 = sext i32 %1 to i64
  %6 = shl nsw i64 %5, 7
  %7 = alloca i8, i64 %6, align 16
  %8 = tail call i32 @llvm.smax.i32(i32 %1, i32 0)
  %9 = zext nneg i32 %8 to i64
  br label %10

10:                                               ; preds = %33, %4
  %11 = phi i64 [ %35, %33 ], [ 0, %4 ]
  %12 = phi i32 [ %34, %33 ], [ 0, %4 ]
  %13 = icmp eq i64 %11, %9
  br i1 %13, label %14, label %16

14:                                               ; preds = %10
  %15 = icmp eq i32 %12, 0
  br i1 %15, label %54, label %36

16:                                               ; preds = %10
  %17 = getelementptr inbounds nuw %struct.halide_parallel_task_t, ptr %2, i64 %11
  %18 = getelementptr inbounds nuw i8, ptr %17, i64 40
  call void @cds_load32(ptr %18)
  %19 = load i32, ptr %18, align 8, !tbaa !136
  %20 = icmp slt i32 %19, 1
  br i1 %20, label %33, label %21

21:                                               ; preds = %16
  %22 = add nsw i32 %12, 1
  %23 = sext i32 %12 to i64
  %24 = getelementptr inbounds %"struct.Halide::Runtime::Internal::work", ptr %7, i64 %23
  %25 = call ptr @memcpy(ptr %24, ptr %17, i64 56)
  %26 = getelementptr inbounds nuw i8, ptr %24, i64 56
  store ptr null, ptr %26, align 8, !tbaa !135
  %27 = getelementptr inbounds nuw i8, ptr %24, i64 104
  store ptr %0, ptr %27, align 8, !tbaa !116
  %28 = getelementptr inbounds nuw i8, ptr %24, i64 116
  store i32 0, ptr %28, align 4, !tbaa !93
  %29 = getelementptr inbounds nuw i8, ptr %24, i64 112
  store i32 0, ptr %29, align 16, !tbaa !91
  %30 = getelementptr inbounds nuw i8, ptr %24, i64 120
  store i32 0, ptr %30, align 8, !tbaa !107
  %31 = getelementptr inbounds nuw i8, ptr %24, i64 124
  store i8 0, ptr %31, align 4, !tbaa !79
  %32 = getelementptr inbounds nuw i8, ptr %24, i64 88
  store ptr %3, ptr %32, align 8, !tbaa !97
  br label %33

33:                                               ; preds = %16, %21
  %34 = phi i32 [ %12, %16 ], [ %22, %21 ]
  %35 = add nuw nsw i64 %11, 1
  br label %10, !llvm.loop !137

36:                                               ; preds = %14
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %37 = call noundef i32 @_ZN6Halide7Runtime8Internal27enqueue_work_already_lockedEiPNS1_4workES3_(i32 noundef %12, ptr noundef nonnull %7, ptr noundef %3) #6
  %38 = call i32 @llvm.smax.i32(i32 %12, i32 0)
  %39 = zext nneg i32 %38 to i64
  br label %40

40:                                               ; preds = %47, %36
  %41 = phi i64 [ %53, %47 ], [ 0, %36 ]
  %42 = phi i32 [ %52, %47 ], [ 0, %36 ]
  %43 = icmp eq i64 %41, %39
  br i1 %43, label %44, label %47

44:                                               ; preds = %40
  %45 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !129
  %46 = sub nsw i32 %45, %37
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176))
  store i32 %46, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !129
  call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %54

47:                                               ; preds = %40
  %48 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %7, i64 %41
  call void @_ZN6Halide7Runtime8Internal28worker_thread_already_lockedEPNS1_4workE(ptr noundef nonnull %48) #6
  %49 = getelementptr inbounds nuw i8, ptr %48, i64 116
  %50 = load i32, ptr %49, align 4, !tbaa !93
  %51 = icmp eq i32 %50, 0
  %52 = select i1 %51, i32 %42, i32 %50
  %53 = add nuw nsw i64 %41, 1
  br label %40, !llvm.loop !138

54:                                               ; preds = %14, %44
  %55 = phi i32 [ %42, %44 ], [ 0, %14 ]
  ret i32 %55
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_default_semaphore_init(ptr noundef %0, i32 noundef %1) #0 {
  call void @cds_func_entry(ptr @22)
  call void @cds_atomic_store32(ptr %0, i32 %1, i32 3, ptr @37)
  call void @cds_func_exit(ptr @22)
  ret i32 %1
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak zeroext i1 @halide_default_semaphore_try_acquire(ptr noundef %0, i32 noundef %1) #0 {
  call void @cds_func_entry(ptr @24)
  %3 = icmp eq i32 %1, 0
  br i1 %3, label %19, label %4

4:                                                ; preds = %2
  %5 = call i32 @cds_atomic_load32(ptr %0, i32 2, ptr @37)
  br label %6

6:                                                ; preds = %18, %4
  %7 = phi i32 [ %5, %4 ], [ %17, %18 ]
  call void @cds_spin_start()
  %8 = sub nsw i32 %7, %1
  %9 = icmp sgt i32 %8, -1
  br i1 %9, label %10, label %19

10:                                               ; preds = %6
  %11 = call i32 @cds_atomic_compare_exchange32_v1(ptr %0, i32 %7, i32 %8, i32 4, i32 0, ptr @37)
  %12 = icmp eq i32 %11, %7
  %13 = insertvalue { i32, i1 } undef, i32 %11, 0
  %14 = insertvalue { i32, i1 } %13, i1 %12, 1
  %15 = extractvalue { i32, i1 } %14, 1
  br i1 %15, label %19, label %16

16:                                               ; preds = %10
  %17 = extractvalue { i32, i1 } %14, 0
  br label %18

18:                                               ; preds = %16
  call void @cds_spin_block(ptr @23)
  br label %6

19:                                               ; preds = %10, %6, %2
  %20 = phi i1 [ true, %2 ], [ %9, %6 ], [ %9, %10 ]
  call void @cds_func_exit(ptr @24)
  ret i1 %20
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_default_semaphore_release(ptr noundef %0, i32 noundef %1) #0 {
  call void @cds_func_entry(ptr @25)
  %3 = call i32 @cds_atomic_fetch_add32(ptr %0, i32 %1, i32 4, ptr @37)
  %4 = icmp eq i32 %1, 0
  br i1 %4, label %16, label %5

5:                                                ; preds = %2
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112))
  %6 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !88
  %7 = icmp eq i32 %6, 0
  br i1 %7, label %10, label %8

8:                                                ; preds = %5
  %9 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 88)) #6
  br label %10

10:                                               ; preds = %8, %5
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108))
  %11 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !72
  %12 = icmp eq i32 %11, 0
  br i1 %12, label %15, label %13

13:                                               ; preds = %10
  %14 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72)) #6
  br label %15

15:                                               ; preds = %13, %10
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %16

16:                                               ; preds = %15, %2
  %17 = add nsw i32 %3, %1
  call void @cds_func_exit(ptr @25)
  ret i32 %17
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @halide_thread_pool_cleanup() #0 {
  tail call void @halide_shutdown_thread_pool() #6
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @halide_shutdown_thread_pool() local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @26)
  call void @cds_load8(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2169))
  %1 = load i8, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2169), align 1, !tbaa !125, !range !23, !noundef !24
  %2 = trunc nuw i8 %1 to i1
  br i1 %2, label %3, label %19

3:                                                ; preds = %0
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  call void @cds_store8(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2168))
  store i8 1, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2168), align 8, !tbaa !90
  %4 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72)) #6
  %5 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 48), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 40)) #6
  %6 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 64), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 56)) #6
  %7 = call i64 @cds_atomic_fetch_add64(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96), i64 1, i32 4, ptr @37)
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 88)) #6
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %8

8:                                                ; preds = %15, %3
  %9 = phi i64 [ %18, %15 ], [ 0, %3 ]
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24))
  %10 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !100
  %11 = sext i32 %10 to i64
  %12 = icmp slt i64 %9, %11
  br i1 %12, label %15, label %13

13:                                               ; preds = %8
  %14 = tail call ptr @memset(ptr noundef nonnull getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 12), i32 noundef 0, i64 noundef 2428) #5
  br label %19

15:                                               ; preds = %8
  %16 = getelementptr inbounds nuw [256 x ptr], ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 120), i64 0, i64 %9
  call void @cds_load64(ptr %16)
  %17 = load ptr, ptr %16, align 8, !tbaa !130
  tail call void @halide_join_thread(ptr noundef %17) #6
  %18 = add nuw nsw i64 %9, 1
  br label %8, !llvm.loop !139

19:                                               ; preds = %13, %0
  call void @cds_func_exit(ptr @26)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_set_num_threads(i32 noundef %0) local_unnamed_addr #0 {
  %2 = icmp slt i32 %0, 0
  br i1 %2, label %3, label %4

3:                                                ; preds = %1
  tail call void @halide_error(ptr noundef null, ptr noundef nonnull @.str.3) #5
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  br label %8

4:                                                ; preds = %1
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  %5 = icmp eq i32 %0, 0
  br i1 %5, label %6, label %8

6:                                                ; preds = %4
  %7 = tail call noundef i32 @_ZN6Halide7Runtime8Internal27default_desired_num_threadsEv() #6
  br label %8

8:                                                ; preds = %3, %6, %4
  %9 = phi i32 [ %7, %6 ], [ %0, %4 ], [ %0, %3 ]
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8))
  %10 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !127
  %11 = tail call i32 @llvm.smax.i32(i32 %9, i32 1)
  %12 = tail call i32 @llvm.umin.i32(i32 %11, i32 256)
  call void @cds_store32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8))
  store i32 %12, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !127
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  ret i32 %10
}

declare extern_weak void @halide_error(ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_get_num_threads() local_unnamed_addr #0 {
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  call void @cds_load32(ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8))
  %1 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !127
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #6
  ret i32 %1
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_thread_pool_keep_awake(i1 noundef zeroext %0) local_unnamed_addr #0 {
  call void @cds_func_entry(ptr @28)
  br i1 %0, label %2, label %5

2:                                                ; preds = %1
  %3 = call i32 @cds_atomic_fetch_add32(ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE, i32 1, i32 5, ptr @37)
  %4 = add i32 %3, 1
  br label %21

5:                                                ; preds = %1
  %6 = call i32 @cds_atomic_load32(ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE, i32 0, ptr @37)
  br label %7

7:                                                ; preds = %20, %5
  %8 = phi i32 [ %6, %5 ], [ %19, %20 ]
  call void @cds_spin_start()
  %9 = icmp slt i32 %8, 1
  br i1 %9, label %10, label %11

10:                                               ; preds = %7
  tail call void @halide_error(ptr noundef null, ptr noundef nonnull @.str.4) #5
  br label %21

11:                                               ; preds = %7
  %12 = add nsw i32 %8, -1
  %13 = call i32 @cds_atomic_compare_exchange32_v1(ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE, i32 %8, i32 %12, i32 4, i32 0, ptr @37)
  %14 = icmp eq i32 %13, %8
  %15 = insertvalue { i32, i1 } undef, i32 %13, 0
  %16 = insertvalue { i32, i1 } %15, i1 %14, 1
  %17 = extractvalue { i32, i1 } %16, 1
  br i1 %17, label %21, label %18

18:                                               ; preds = %11
  %19 = extractvalue { i32, i1 } %16, 0
  br label %20

20:                                               ; preds = %18
  call void @cds_spin_block(ptr @27)
  br label %7

21:                                               ; preds = %11, %10, %2
  %22 = phi i32 [ %4, %2 ], [ -1, %10 ], [ %12, %11 ]
  call void @cds_func_exit(ptr @28)
  ret i32 %22
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak ptr @halide_set_custom_do_task(ptr noundef %0) local_unnamed_addr #0 {
  %2 = load ptr, ptr @_ZN6Halide7Runtime8Internal14custom_do_taskE, align 8, !tbaa !12
  call void @cds_store64(ptr @_ZN6Halide7Runtime8Internal14custom_do_taskE)
  store ptr %0, ptr @_ZN6Halide7Runtime8Internal14custom_do_taskE, align 8, !tbaa !12
  ret ptr %2
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak ptr @halide_set_custom_do_loop_task(ptr noundef %0) local_unnamed_addr #0 {
  %2 = load ptr, ptr @_ZN6Halide7Runtime8Internal19custom_do_loop_taskE, align 8, !tbaa !12
  call void @cds_store64(ptr @_ZN6Halide7Runtime8Internal19custom_do_loop_taskE)
  store ptr %0, ptr @_ZN6Halide7Runtime8Internal19custom_do_loop_taskE, align 8, !tbaa !12
  ret ptr %2
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak ptr @halide_set_custom_do_par_for(ptr noundef %0) local_unnamed_addr #0 {
  %2 = load ptr, ptr @_ZN6Halide7Runtime8Internal17custom_do_par_forE, align 8, !tbaa !12
  call void @cds_store64(ptr @_ZN6Halide7Runtime8Internal17custom_do_par_forE)
  store ptr %0, ptr @_ZN6Halide7Runtime8Internal17custom_do_par_forE, align 8, !tbaa !12
  ret ptr %2
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak void @halide_set_custom_parallel_runtime(ptr noundef %0, ptr noundef %1, ptr noundef %2, ptr noundef %3, ptr noundef %4, ptr noundef %5, ptr noundef %6) local_unnamed_addr #0 {
  call void @cds_store64(ptr @_ZN6Halide7Runtime8Internal17custom_do_par_forE)
  store ptr %0, ptr @_ZN6Halide7Runtime8Internal17custom_do_par_forE, align 8, !tbaa !12
  call void @cds_store64(ptr @_ZN6Halide7Runtime8Internal14custom_do_taskE)
  store ptr %1, ptr @_ZN6Halide7Runtime8Internal14custom_do_taskE, align 8, !tbaa !12
  call void @cds_store64(ptr @_ZN6Halide7Runtime8Internal19custom_do_loop_taskE)
  store ptr %2, ptr @_ZN6Halide7Runtime8Internal19custom_do_loop_taskE, align 8, !tbaa !12
  call void @cds_store64(ptr @_ZN6Halide7Runtime8Internal24custom_do_parallel_tasksE)
  store ptr %3, ptr @_ZN6Halide7Runtime8Internal24custom_do_parallel_tasksE, align 8, !tbaa !12
  call void @cds_store64(ptr @_ZN6Halide7Runtime8Internal21custom_semaphore_initE)
  store ptr %4, ptr @_ZN6Halide7Runtime8Internal21custom_semaphore_initE, align 8, !tbaa !12
  call void @cds_store64(ptr @_ZN6Halide7Runtime8Internal28custom_semaphore_try_acquireE)
  store ptr %5, ptr @_ZN6Halide7Runtime8Internal28custom_semaphore_try_acquireE, align 8, !tbaa !12
  call void @cds_store64(ptr @_ZN6Halide7Runtime8Internal24custom_semaphore_releaseE)
  store ptr %6, ptr @_ZN6Halide7Runtime8Internal24custom_semaphore_releaseE, align 8, !tbaa !12
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_do_par_for(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4) local_unnamed_addr #0 {
  call void @cds_load64(ptr @_ZN6Halide7Runtime8Internal17custom_do_par_forE)
  %6 = load ptr, ptr @_ZN6Halide7Runtime8Internal17custom_do_par_forE, align 8, !tbaa !12
  %7 = tail call noundef i32 %6(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4) #5
  ret i32 %7
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_do_parallel_tasks(ptr noundef %0, i32 noundef %1, ptr noundef %2, ptr noundef %3) local_unnamed_addr #0 {
  call void @cds_load64(ptr @_ZN6Halide7Runtime8Internal24custom_do_parallel_tasksE)
  %5 = load ptr, ptr @_ZN6Halide7Runtime8Internal24custom_do_parallel_tasksE, align 8, !tbaa !12
  %6 = tail call noundef i32 %5(ptr noundef %0, i32 noundef %1, ptr noundef %2, ptr noundef %3) #5
  ret i32 %6
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_semaphore_init(ptr noundef %0, i32 noundef %1) local_unnamed_addr #0 {
  call void @cds_load64(ptr @_ZN6Halide7Runtime8Internal21custom_semaphore_initE)
  %3 = load ptr, ptr @_ZN6Halide7Runtime8Internal21custom_semaphore_initE, align 8, !tbaa !12
  %4 = tail call noundef i32 %3(ptr noundef %0, i32 noundef %1) #5
  ret i32 %4
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak i32 @halide_semaphore_release(ptr noundef %0, i32 noundef %1) local_unnamed_addr #0 {
  call void @cds_load64(ptr @_ZN6Halide7Runtime8Internal24custom_semaphore_releaseE)
  %3 = load ptr, ptr @_ZN6Halide7Runtime8Internal24custom_semaphore_releaseE, align 8, !tbaa !12
  %4 = tail call noundef i32 %3(ptr noundef %0, i32 noundef %1) #5
  ret i32 %4
}

; Function Attrs: mustprogress nounwind sanitize_thread
define weak zeroext i1 @halide_semaphore_try_acquire(ptr noundef %0, i32 noundef %1) local_unnamed_addr #0 {
  call void @cds_load64(ptr @_ZN6Halide7Runtime8Internal28custom_semaphore_try_acquireE)
  %3 = load ptr, ptr @_ZN6Halide7Runtime8Internal28custom_semaphore_try_acquireE, align 8, !tbaa !12
  %4 = tail call noundef zeroext i1 %3(ptr noundef %0, i32 noundef %1) #5
  ret i1 %4
}

declare i32 @pthread_mutex_init(ptr noundef, ptr noundef) local_unnamed_addr #2

declare i32 @pthread_cond_init(ptr noundef, ptr noundef) local_unnamed_addr #2

declare i32 @pthread_mutex_lock(ptr noundef) local_unnamed_addr #2

declare i32 @pthread_cond_wait(ptr noundef, ptr noundef) local_unnamed_addr #2

declare i32 @pthread_mutex_unlock(ptr noundef) local_unnamed_addr #2

declare i32 @pthread_cond_destroy(ptr noundef) local_unnamed_addr #2

declare i32 @pthread_mutex_destroy(ptr noundef) local_unnamed_addr #2

declare i32 @pthread_cond_signal(ptr noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr noundef zeroext i1 @_ZN6Halide7Runtime8Internal15Synchronization21mutex_parking_control8validateERNS2_15validate_actionE(ptr noundef nonnull align 8 dereferenceable(16) %0, ptr noundef nonnull align 8 dereferenceable(16) %1) unnamed_addr #0 comdat align 2 {
  call void @cds_func_entry(ptr @29)
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 8
  call void @cds_load64(ptr %3)
  %4 = load ptr, ptr %3, align 8, !tbaa !55
  %5 = call i64 @cds_atomic_load64(ptr %4, i32 0, ptr @37)
  %6 = icmp eq i64 %5, 3
  call void @cds_func_exit(ptr @29)
  ret i1 %6
}

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr void @_ZN6Halide7Runtime8Internal15Synchronization15parking_control12before_sleepEv(ptr noundef nonnull align 8 dereferenceable(8) %0) unnamed_addr #0 comdat align 2 {
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization21mutex_parking_control6unparkEib(ptr noundef nonnull align 8 dereferenceable(16) %0, i32 noundef %1, i1 noundef zeroext %2) unnamed_addr #0 comdat align 2 {
  call void @cds_func_entry(ptr @30)
  %4 = select i1 %2, i64 2, i64 0
  %5 = getelementptr inbounds nuw i8, ptr %0, i64 8
  call void @cds_load64(ptr %5)
  %6 = load ptr, ptr %5, align 8, !tbaa !55
  call void @cds_atomic_store64(ptr %6, i64 %4, i32 3, ptr @37)
  call void @cds_func_exit(ptr @30)
  ret i64 0
}

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr void @_ZN6Halide7Runtime8Internal15Synchronization15parking_control16requeue_callbackERKNS2_15validate_actionEbb(ptr noundef nonnull align 8 dereferenceable(8) %0, ptr noundef nonnull align 8 dereferenceable(16) %1, i1 noundef zeroext %2, i1 noundef zeroext %3) unnamed_addr #0 comdat align 2 {
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr noundef zeroext i1 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control8validateERNS2_15validate_actionE(ptr noundef nonnull align 8 dereferenceable(8) %0, ptr noundef nonnull align 8 dereferenceable(16) %1) unnamed_addr #0 comdat align 2 {
  ret i1 true
}

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control6unparkEib(ptr noundef nonnull align 8 dereferenceable(8) %0, i32 noundef %1, i1 noundef zeroext %2) unnamed_addr #0 comdat align 2 {
  ret i64 0
}

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr noundef zeroext i1 @_ZN6Halide7Runtime8Internal15Synchronization25broadcast_parking_control8validateERNS2_15validate_actionE(ptr noundef nonnull align 8 dereferenceable(24) %0, ptr noundef nonnull align 8 dereferenceable(16) %1) unnamed_addr #0 comdat align 2 {
  call void @cds_func_entry(ptr @32)
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 8
  call void @cds_load64(ptr %3)
  %4 = load ptr, ptr %3, align 8, !tbaa !59
  %5 = call i64 @cds_atomic_load64(ptr %4, i32 0, ptr @37)
  %6 = getelementptr inbounds nuw i8, ptr %0, i64 16
  call void @cds_load64(ptr %6)
  %7 = load ptr, ptr %6, align 8, !tbaa !62
  %8 = ptrtoint ptr %7 to i64
  %9 = icmp eq i64 %5, %8
  br i1 %9, label %10, label %29

10:                                               ; preds = %2
  call void @cds_atomic_store64(ptr %4, i64 0, i32 0, ptr @37)
  call void @cds_load64(ptr %6)
  %11 = load ptr, ptr %6, align 8, !tbaa !62
  %12 = call i64 @cds_atomic_load64(ptr %11, i32 0, ptr @37)
  br label %13

13:                                               ; preds = %26, %10
  %14 = phi i64 [ %12, %10 ], [ %25, %26 ]
  call void @cds_spin_start()
  %15 = and i64 %14, 1
  %16 = icmp eq i64 %15, 0
  br i1 %16, label %27, label %17

17:                                               ; preds = %13
  %18 = or i64 %14, 2
  %19 = call i64 @cds_atomic_compare_exchange64_v1(ptr %11, i64 %14, i64 %18, i32 0, i32 0, ptr @37)
  %20 = icmp eq i64 %19, %14
  %21 = insertvalue { i64, i1 } undef, i64 %19, 0
  %22 = insertvalue { i64, i1 } %21, i1 %20, 1
  %23 = extractvalue { i64, i1 } %22, 1
  br i1 %23, label %27, label %24

24:                                               ; preds = %17
  %25 = extractvalue { i64, i1 } %22, 0
  br label %26

26:                                               ; preds = %24
  call void @cds_spin_block(ptr @31)
  br label %13

27:                                               ; preds = %17, %13
  %28 = phi i8 [ 0, %17 ], [ 1, %13 ]
  call void @cds_store8(ptr %1)
  store i8 %28, ptr %1, align 8, !tbaa !41
  br label %29

29:                                               ; preds = %2, %27
  call void @cds_func_exit(ptr @32)
  ret i1 %9
}

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr void @_ZN6Halide7Runtime8Internal15Synchronization25broadcast_parking_control16requeue_callbackERKNS2_15validate_actionEbb(ptr noundef nonnull align 8 dereferenceable(24) %0, ptr noundef nonnull align 8 dereferenceable(16) %1, i1 noundef zeroext %2, i1 noundef zeroext %3) unnamed_addr #0 comdat align 2 {
  call void @cds_func_entry(ptr @33)
  call void @cds_load8(ptr %1)
  %5 = load i8, ptr %1, align 8, !tbaa !41, !range !23, !noundef !24
  %6 = trunc nuw i8 %5 to i1
  %7 = and i1 %3, %6
  br i1 %7, label %8, label %12

8:                                                ; preds = %4
  %9 = getelementptr inbounds nuw i8, ptr %0, i64 16
  call void @cds_load64(ptr %9)
  %10 = load ptr, ptr %9, align 8, !tbaa !62
  %11 = call i64 @cds_atomic_fetch_or64(ptr %10, i64 2, i32 0, ptr @37)
  br label %12

12:                                               ; preds = %4, %8
  call void @cds_func_exit(ptr @33)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization22signal_parking_control6unparkEib(ptr noundef nonnull align 8 dereferenceable(24) %0, i32 noundef %1, i1 noundef zeroext %2) unnamed_addr #0 comdat align 2 {
  call void @cds_func_entry(ptr @34)
  br i1 %2, label %7, label %4

4:                                                ; preds = %3
  %5 = getelementptr inbounds nuw i8, ptr %0, i64 8
  call void @cds_load64(ptr %5)
  %6 = load ptr, ptr %5, align 8, !tbaa !63
  call void @cds_atomic_store64(ptr %6, i64 0, i32 0, ptr @37)
  br label %7

7:                                                ; preds = %4, %3
  call void @cds_func_exit(ptr @34)
  ret i64 0
}

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr noundef zeroext i1 @_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control8validateERNS2_15validate_actionE(ptr noundef nonnull align 8 dereferenceable(24) %0, ptr noundef nonnull align 8 dereferenceable(16) %1) unnamed_addr #0 comdat align 2 {
  call void @cds_func_entry(ptr @35)
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 8
  call void @cds_load64(ptr %3)
  %4 = load ptr, ptr %3, align 8, !tbaa !66
  %5 = call i64 @cds_atomic_load64(ptr %4, i32 0, ptr @37)
  %6 = icmp eq i64 %5, 0
  %7 = getelementptr inbounds nuw i8, ptr %0, i64 16
  call void @cds_load64(ptr %7)
  %8 = load ptr, ptr %7, align 8, !tbaa !68
  %9 = ptrtoint ptr %8 to i64
  br i1 %6, label %10, label %11

10:                                               ; preds = %2
  call void @cds_atomic_store64(ptr %4, i64 %9, i32 0, ptr @37)
  br label %15

11:                                               ; preds = %2
  %12 = icmp eq i64 %5, %9
  br i1 %12, label %15, label %13

13:                                               ; preds = %11
  %14 = getelementptr inbounds nuw i8, ptr %1, i64 8
  call void @cds_store64(ptr %14)
  store i64 %9, ptr %14, align 8, !tbaa !43
  br label %15

15:                                               ; preds = %10, %11, %13
  %16 = phi i1 [ false, %13 ], [ true, %11 ], [ true, %10 ]
  call void @cds_func_exit(ptr @35)
  ret i1 %16
}

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr void @_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control12before_sleepEv(ptr noundef nonnull align 8 dereferenceable(24) %0) unnamed_addr #0 comdat align 2 {
  call void @cds_func_entry(ptr @36)
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::mutex_parking_control", align 8
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 16
  call void @cds_load64(ptr %3)
  %4 = load ptr, ptr %3, align 8, !tbaa !68
  %5 = call i64 @cds_atomic_compare_exchange64_v1(ptr %4, i64 1, i64 0, i32 3, i32 0, ptr @37)
  %6 = icmp eq i64 %5, 1
  %7 = insertvalue { i64, i1 } undef, i64 %5, 0
  %8 = insertvalue { i64, i1 } %7, i1 %6, 1
  %9 = extractvalue { i64, i1 } %8, 1
  br i1 %9, label %20, label %10

10:                                               ; preds = %1
  %11 = call i64 @cds_atomic_compare_exchange64_v1(ptr %4, i64 1, i64 0, i32 3, i32 0, ptr @37)
  %12 = icmp eq i64 %11, 1
  %13 = insertvalue { i64, i1 } undef, i64 %11, 0
  %14 = insertvalue { i64, i1 } %13, i1 %12, 1
  %15 = extractvalue { i64, i1 } %14, 1
  br i1 %15, label %20, label %16

16:                                               ; preds = %10
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %2) #4
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE, i64 16), ptr %2, align 8, !tbaa !44
  %17 = getelementptr inbounds nuw i8, ptr %2, i64 8
  store ptr %4, ptr %17, align 8, !tbaa !55
  %18 = ptrtoint ptr %4 to i64
  %19 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control10unpark_oneEm(ptr noundef nonnull align 8 dereferenceable(8) %2, i64 noundef %18) #6
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %2) #4
  br label %20

20:                                               ; preds = %16, %10, %1
  call void @cds_func_exit(ptr @36)
  ret void
}

; Function Attrs: mustprogress nounwind sanitize_thread
define linkonce_odr noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control6unparkEib(ptr noundef nonnull align 8 dereferenceable(24) %0, i32 noundef %1, i1 noundef zeroext %2) unnamed_addr #0 comdat align 2 {
  call void @cds_func_entry(ptr @38)
  br i1 %2, label %7, label %4

4:                                                ; preds = %3
  %5 = getelementptr inbounds nuw i8, ptr %0, i64 8
  call void @cds_load64(ptr %5)
  %6 = load ptr, ptr %5, align 8, !tbaa !66
  call void @cds_atomic_store64(ptr %6, i64 0, i32 0, ptr @37)
  br label %7

7:                                                ; preds = %4, %3
  call void @cds_func_exit(ptr @38)
  ret i64 0
}

declare extern_weak i32 @halide_current_thread_id() local_unnamed_addr #2

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.smax.i32(i32, i32) #3

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umin.i32(i32, i32) #3

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #4

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #4

; Function Attrs: nounwind
declare void @cds_load8(ptr) #4

; Function Attrs: nounwind
declare void @cds_store8(ptr) #4

; Function Attrs: nounwind
declare void @cds_load32(ptr) #4

; Function Attrs: nounwind
declare void @cds_store32(ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_compare_exchange32_v1(ptr, i32, i32, i32, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_load64(ptr) #4

; Function Attrs: nounwind
declare void @cds_store64(ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_load64(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_store64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_add64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_and64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_or64(ptr, i64, i32, ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_compare_exchange64_v1(ptr, i64, i64, i32, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_thread_fence(i32, ptr) #4

; Function Attrs: nounwind
declare ptr @memcpy(ptr, ptr, i64) #4

declare void @cds_spin_block(ptr)

declare void @cds_spin_start()

attributes #0 = { mustprogress nounwind sanitize_thread "frame-pointer"="all" "min-legal-vector-width"="0" "no-builtins" "no-jump-tables"="true" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { "frame-pointer"="all" "no-builtins" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #4 = { nounwind }
attributes #5 = { nobuiltin nounwind "no-builtins" }
attributes #6 = { nobuiltin "no-builtins" }

!llvm.module.flags = !{!0, !1, !2}
!llvm.ident = !{!3}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 1}
!2 = !{i32 7, !"frame-pointer", i32 2}
!3 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!4 = !{!5, !6, i64 0}
!5 = !{!"_ZTSN6Halide7Runtime8Internal14spawned_threadE", !6, i64 0, !6, i64 8, !9, i64 16}
!6 = !{!"any pointer", !7, i64 0}
!7 = !{!"omnipotent char", !8, i64 0}
!8 = !{!"Simple C++ TBAA"}
!9 = !{!"long", !7, i64 0}
!10 = !{!5, !6, i64 8}
!11 = !{!5, !9, i64 16}
!12 = !{!6, !6, i64 0}
!13 = !{!14, !17, i64 128}
!14 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization13thread_parkerE", !15, i64 0, !16, i64 64, !17, i64 128}
!15 = !{!"_ZTS15pthread_mutex_t", !7, i64 0}
!16 = !{!"_ZTS14pthread_cond_t", !7, i64 0}
!17 = !{!"bool", !7, i64 0}
!18 = !{!19, !20, i64 136}
!19 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization20word_lock_queue_dataE", !14, i64 0, !20, i64 136, !20, i64 144, !20, i64 152}
!20 = !{!"p1 _ZTSN6Halide7Runtime8Internal15Synchronization20word_lock_queue_dataE", !6, i64 0}
!21 = !{!19, !20, i64 144}
!22 = !{!19, !20, i64 152}
!23 = !{i8 0, i8 2}
!24 = !{}
!25 = distinct !{!25, !26}
!26 = !{!"llvm.loop.mustprogress"}
!27 = distinct !{!27, !26}
!28 = distinct !{!28, !26}
!29 = distinct !{!29, !26}
!30 = distinct !{!30, !26}
!31 = !{!32, !33, i64 0}
!32 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization11bucket_pairE", !33, i64 0, !33, i64 8}
!33 = !{!"p1 _ZTSN6Halide7Runtime8Internal15Synchronization11hash_bucketE", !6, i64 0}
!34 = !{i64 8}
!35 = !{!32, !33, i64 8}
!36 = !{!37, !9, i64 136}
!37 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization10queue_dataE", !14, i64 0, !9, i64 136, !38, i64 144, !9, i64 152}
!38 = !{!"p1 _ZTSN6Halide7Runtime8Internal15Synchronization10queue_dataE", !6, i64 0}
!39 = !{!37, !38, i64 144}
!40 = !{!37, !9, i64 152}
!41 = !{!42, !17, i64 0}
!42 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization15validate_actionE", !17, i64 0, !9, i64 8}
!43 = !{!42, !9, i64 8}
!44 = !{!45, !45, i64 0}
!45 = !{!"vtable pointer", !8, i64 0}
!46 = !{!47, !38, i64 8}
!47 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization11hash_bucketE", !48, i64 0, !38, i64 8, !38, i64 16}
!48 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization9word_lockE", !9, i64 0}
!49 = !{!47, !38, i64 16}
!50 = !{!38, !38, i64 0}
!51 = distinct !{!51, !26}
!52 = distinct !{!52, !26}
!53 = distinct !{!53, !26}
!54 = distinct !{!54, !26}
!55 = !{!56, !58, i64 8}
!56 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE", !57, i64 0, !58, i64 8}
!57 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization15parking_controlE"}
!58 = !{!"p1 long", !6, i64 0}
!59 = !{!60, !58, i64 8}
!60 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization25broadcast_parking_controlE", !57, i64 0, !58, i64 8, !61, i64 16}
!61 = !{!"p1 _ZTSN6Halide7Runtime8Internal15Synchronization10fast_mutexE", !6, i64 0}
!62 = !{!60, !61, i64 16}
!63 = !{!64, !58, i64 8}
!64 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization22signal_parking_controlE", !57, i64 0, !58, i64 8, !61, i64 16}
!65 = !{!64, !61, i64 16}
!66 = !{!67, !58, i64 8}
!67 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization20wait_parking_controlE", !57, i64 0, !58, i64 8, !61, i64 16}
!68 = !{!67, !61, i64 16}
!69 = !{!70, !71, i64 0}
!70 = !{!"_ZTS18halide_mutex_array", !71, i64 0}
!71 = !{!"p1 _ZTS12halide_mutex", !6, i64 0}
!72 = !{!73, !75, i64 108}
!73 = !{!"_ZTSN6Halide7Runtime8Internal12work_queue_tE", !74, i64 0, !75, i64 8, !75, i64 12, !76, i64 16, !75, i64 24, !75, i64 28, !75, i64 32, !77, i64 40, !77, i64 56, !77, i64 72, !77, i64 88, !75, i64 104, !75, i64 108, !75, i64 112, !7, i64 120, !17, i64 2168, !17, i64 2169, !75, i64 2172, !75, i64 2176, !7, i64 2180}
!74 = !{!"_ZTS12halide_mutex", !7, i64 0}
!75 = !{!"int", !7, i64 0}
!76 = !{!"p1 _ZTSN6Halide7Runtime8Internal4workE", !6, i64 0}
!77 = !{!"_ZTSN6Halide7Runtime8Internal25halide_cond_with_spinningE", !78, i64 0, !9, i64 8}
!78 = !{!"_ZTS11halide_cond", !7, i64 0}
!79 = !{!80, !17, i64 124}
!80 = !{!"_ZTSN6Halide7Runtime8Internal4workE", !81, i64 0, !6, i64 56, !76, i64 64, !76, i64 72, !75, i64 80, !76, i64 88, !75, i64 96, !6, i64 104, !75, i64 112, !75, i64 116, !75, i64 120, !17, i64 124}
!81 = !{!"_ZTS22halide_parallel_task_t", !6, i64 0, !82, i64 8, !82, i64 16, !83, i64 24, !75, i64 32, !75, i64 36, !75, i64 40, !75, i64 44, !17, i64 48}
!82 = !{!"p1 omnipotent char", !6, i64 0}
!83 = !{!"p1 _ZTS26halide_semaphore_acquire_t", !6, i64 0}
!84 = distinct !{!84, !26}
!85 = !{!73, !75, i64 104}
!86 = !{!73, !75, i64 28}
!87 = !{!73, !75, i64 32}
!88 = !{!73, !75, i64 112}
!89 = !{!80, !75, i64 40}
!90 = !{!73, !17, i64 2168}
!91 = !{!80, !75, i64 112}
!92 = !{!73, !76, i64 16}
!93 = !{!80, !75, i64 116}
!94 = !{!80, !76, i64 64}
!95 = distinct !{!95, !26}
!96 = !{!76, !76, i64 0}
!97 = !{!80, !76, i64 88}
!98 = distinct !{!98, !26}
!99 = distinct !{!99, !26}
!100 = !{!73, !75, i64 24}
!101 = !{!73, !75, i64 2172}
!102 = !{!80, !75, i64 44}
!103 = !{!80, !75, i64 96}
!104 = !{!80, !76, i64 72}
!105 = !{!7, !7, i64 0}
!106 = !{!80, !17, i64 48}
!107 = !{!80, !75, i64 120}
!108 = !{!80, !75, i64 32}
!109 = !{!80, !83, i64 24}
!110 = !{!111, !112, i64 0}
!111 = !{!"_ZTS26halide_semaphore_acquire_t", !112, i64 0, !75, i64 8}
!112 = !{!"p1 _ZTS18halide_semaphore_t", !6, i64 0}
!113 = !{!111, !75, i64 8}
!114 = distinct !{!114, !26}
!115 = distinct !{!115, !26}
!116 = !{!80, !6, i64 104}
!117 = !{!80, !6, i64 0}
!118 = !{!80, !75, i64 36}
!119 = !{!80, !82, i64 8}
!120 = distinct !{!120, !26}
!121 = !{!82, !82, i64 0}
!122 = !{!75, !75, i64 0}
!123 = !{!80, !75, i64 80}
!124 = distinct !{!124, !26}
!125 = !{!73, !17, i64 2169}
!126 = distinct !{!126, !26}
!127 = !{!73, !75, i64 8}
!128 = distinct !{!128, !26}
!129 = !{!73, !75, i64 2176}
!130 = !{!131, !131, i64 0}
!131 = !{!"p1 _ZTS13halide_thread", !6, i64 0}
!132 = distinct !{!132, !26}
!133 = distinct !{!133, !26}
!134 = !{!80, !82, i64 16}
!135 = !{!80, !6, i64 56}
!136 = !{!81, !75, i64 40}
!137 = distinct !{!137, !26}
!138 = distinct !{!138, !26}
!139 = distinct !{!139, !26}
