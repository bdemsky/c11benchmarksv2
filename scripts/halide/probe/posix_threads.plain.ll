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

; Function Attrs: mustprogress nounwind
define weak noundef ptr @_ZN6Halide7Runtime8Internal19spawn_thread_helperEPv(ptr noundef %0) #0 {
  %2 = load ptr, ptr %0, align 8, !tbaa !4
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %4 = load ptr, ptr %3, align 8, !tbaa !10
  tail call void %2(ptr noundef %4) #5
  ret ptr null
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nounwind
define weak ptr @halide_spawn_thread(ptr noundef %0, ptr noundef %1) local_unnamed_addr #0 {
  %3 = tail call ptr @malloc(i64 noundef 24) #5
  store ptr %0, ptr %3, align 8, !tbaa !4
  %4 = getelementptr inbounds nuw i8, ptr %3, i64 8
  store ptr %1, ptr %4, align 8, !tbaa !10
  %5 = getelementptr inbounds nuw i8, ptr %3, i64 16
  store i64 0, ptr %5, align 8, !tbaa !11
  %6 = tail call i32 @pthread_create(ptr noundef nonnull %5, ptr noundef null, ptr noundef nonnull @_ZN6Halide7Runtime8Internal19spawn_thread_helperEPv, ptr noundef nonnull %3) #5
  ret ptr %3
}

declare ptr @malloc(i64 noundef) local_unnamed_addr #2

declare i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nounwind
define weak void @halide_join_thread(ptr noundef %0) local_unnamed_addr #0 {
  %2 = alloca ptr, align 8
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #6
  store ptr null, ptr %2, align 8, !tbaa !12
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 16
  %4 = load i64, ptr %3, align 8, !tbaa !11
  %5 = call i32 @pthread_join(i64 noundef %4, ptr noundef nonnull %2) #5
  call void @free(ptr noundef %0) #5
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #6
  ret void
}

declare i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #2

declare void @free(ptr noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nounwind
define weak void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %0) local_unnamed_addr #0 align 2 {
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::word_lock_queue_data", align 8
  %3 = load atomic i64, ptr %0 monotonic, align 8
  %4 = getelementptr inbounds nuw i8, ptr %2, i64 128
  %5 = getelementptr inbounds nuw i8, ptr %2, i64 64
  %6 = getelementptr inbounds nuw i8, ptr %2, i64 136
  %7 = getelementptr inbounds nuw i8, ptr %2, i64 144
  %8 = getelementptr inbounds nuw i8, ptr %2, i64 152
  %9 = ptrtoint ptr %2 to i64
  br label %10

10:                                               ; preds = %66, %1
  %11 = phi i64 [ %3, %1 ], [ %67, %66 ]
  %12 = phi i32 [ 40, %1 ], [ %68, %66 ]
  %13 = and i64 %11, 1
  %14 = icmp eq i64 %13, 0
  br i1 %14, label %15, label %24

15:                                               ; preds = %10, %20
  %16 = phi i64 [ %21, %20 ], [ %11, %10 ]
  %17 = or disjoint i64 %16, 1
  %18 = cmpxchg weak ptr %0, i64 %16, i64 %17 acquire monotonic, align 8
  %19 = extractvalue { i64, i1 } %18, 1
  br i1 %19, label %69, label %20

20:                                               ; preds = %15
  %21 = extractvalue { i64, i1 } %18, 0
  %22 = and i64 %21, 1
  %23 = icmp eq i64 %22, 0
  br i1 %23, label %15, label %24

24:                                               ; preds = %20, %10
  %25 = phi i64 [ %11, %10 ], [ %21, %20 ]
  %26 = icmp ugt i64 %25, 3
  %27 = icmp sgt i32 %12, 0
  %28 = select i1 %26, i1 %27, i1 false
  br i1 %28, label %29, label %34

29:                                               ; preds = %24
  %30 = add nsw i32 %12, -1
  %31 = icmp eq i32 %30, 0
  br i1 %31, label %34, label %32

32:                                               ; preds = %29
  call void @halide_thread_yield() #5
  %33 = load atomic i64, ptr %0 monotonic, align 8
  br label %66

34:                                               ; preds = %29, %24
  %35 = phi i32 [ %12, %24 ], [ 0, %29 ]
  call void @llvm.lifetime.start.p0(i64 160, ptr nonnull %2) #6
  store i8 0, ptr %4, align 8, !tbaa !13
  %36 = call i32 @pthread_mutex_init(ptr noundef nonnull align 8 dereferenceable(160) %2, ptr noundef null) #5
  %37 = call i32 @pthread_cond_init(ptr noundef nonnull %5, ptr noundef null) #5
  store ptr null, ptr %6, align 8, !tbaa !18
  store ptr null, ptr %7, align 8, !tbaa !21
  store ptr null, ptr %8, align 8, !tbaa !22
  store i8 1, ptr %4, align 8, !tbaa !13
  %38 = and i64 %25, -4
  %39 = icmp eq i64 %38, 0
  br i1 %39, label %40, label %41

40:                                               ; preds = %34
  store ptr %2, ptr %8, align 8, !tbaa !22
  br label %43

41:                                               ; preds = %34
  %42 = inttoptr i64 %38 to ptr
  store ptr %42, ptr %6, align 8, !tbaa !18
  br label %43

43:                                               ; preds = %41, %40
  %44 = and i64 %25, 3
  %45 = or disjoint i64 %44, %9
  %46 = cmpxchg weak ptr %0, i64 %25, i64 %45 release monotonic, align 8
  %47 = extractvalue { i64, i1 } %46, 1
  br i1 %47, label %50, label %48

48:                                               ; preds = %43
  %49 = extractvalue { i64, i1 } %46, 0
  br label %61

50:                                               ; preds = %43
  %51 = call i32 @pthread_mutex_lock(ptr noundef nonnull align 8 dereferenceable(129) %2) #5
  %52 = load i8, ptr %4, align 8, !tbaa !13, !range !23, !noundef !24
  %53 = trunc nuw i8 %52 to i1
  br i1 %53, label %54, label %58

54:                                               ; preds = %50, %54
  %55 = call i32 @pthread_cond_wait(ptr noundef nonnull %5, ptr noundef nonnull align 8 dereferenceable(129) %2) #5
  %56 = load i8, ptr %4, align 8, !tbaa !13, !range !23, !noundef !24
  %57 = trunc nuw i8 %56 to i1
  br i1 %57, label %54, label %58, !llvm.loop !25

58:                                               ; preds = %54, %50
  %59 = call i32 @pthread_mutex_unlock(ptr noundef nonnull align 8 dereferenceable(129) %2) #5
  %60 = load atomic i64, ptr %0 monotonic, align 8
  br label %61

61:                                               ; preds = %48, %58
  %62 = phi i64 [ %60, %58 ], [ %49, %48 ]
  %63 = phi i32 [ 40, %58 ], [ %35, %48 ]
  %64 = call i32 @pthread_cond_destroy(ptr noundef nonnull %5) #5
  %65 = call i32 @pthread_mutex_destroy(ptr noundef nonnull align 8 dereferenceable(160) %2) #5
  call void @llvm.lifetime.end.p0(i64 160, ptr nonnull %2) #6
  br label %66

66:                                               ; preds = %61, %32
  %67 = phi i64 [ %33, %32 ], [ %62, %61 ]
  %68 = phi i32 [ %30, %32 ], [ %63, %61 ]
  br label %10, !llvm.loop !27

69:                                               ; preds = %15
  ret void
}

declare void @halide_thread_yield() local_unnamed_addr #2

; Function Attrs: mustprogress nounwind
define weak void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %0) local_unnamed_addr #0 align 2 {
  %2 = load atomic i64, ptr %0 monotonic, align 8
  br label %3

3:                                                ; preds = %9, %1
  %4 = phi i64 [ %2, %1 ], [ %13, %9 ]
  %5 = and i64 %4, 2
  %6 = icmp ne i64 %5, 0
  %7 = icmp ult i64 %4, 4
  %8 = or i1 %7, %6
  br i1 %8, label %64, label %9

9:                                                ; preds = %3
  %10 = or disjoint i64 %4, 2
  %11 = cmpxchg weak ptr %0, i64 %4, i64 %10 acquire monotonic, align 8
  %12 = extractvalue { i64, i1 } %11, 1
  %13 = extractvalue { i64, i1 } %11, 0
  br i1 %12, label %14, label %3

14:                                               ; preds = %9, %62
  %15 = phi i64 [ %63, %62 ], [ %13, %9 ]
  %16 = and i64 %15, -4
  %17 = inttoptr i64 %16 to ptr
  %18 = getelementptr inbounds nuw i8, ptr %17, i64 152
  %19 = load ptr, ptr %18, align 8, !tbaa !22
  %20 = icmp eq ptr %19, null
  br i1 %20, label %21, label %32

21:                                               ; preds = %14, %27
  %22 = phi ptr [ %24, %27 ], [ %17, %14 ]
  %23 = getelementptr inbounds nuw i8, ptr %22, i64 136
  %24 = load ptr, ptr %23, align 8, !tbaa !18
  %25 = icmp eq ptr %24, null
  br i1 %25, label %26, label %27

26:                                               ; preds = %21
  tail call void @halide_print(ptr noundef null, ptr noundef nonnull @.str) #5
  tail call void @abort() #5
  br label %27

27:                                               ; preds = %26, %21
  %28 = getelementptr inbounds nuw i8, ptr %24, i64 144
  store ptr %22, ptr %28, align 8, !tbaa !21
  %29 = getelementptr inbounds nuw i8, ptr %24, i64 152
  %30 = load ptr, ptr %29, align 8, !tbaa !22
  %31 = icmp eq ptr %30, null
  br i1 %31, label %21, label %32, !llvm.loop !28

32:                                               ; preds = %27, %14
  %33 = phi ptr [ %19, %14 ], [ %30, %27 ]
  store ptr %33, ptr %18, align 8, !tbaa !22
  %34 = and i64 %15, 1
  %35 = icmp eq i64 %34, 0
  br i1 %35, label %42, label %36

36:                                               ; preds = %32
  %37 = and i64 %15, -3
  %38 = cmpxchg weak ptr %0, i64 %15, i64 %37 acq_rel monotonic, align 8
  %39 = extractvalue { i64, i1 } %38, 1
  br i1 %39, label %64, label %40

40:                                               ; preds = %36
  %41 = extractvalue { i64, i1 } %38, 0
  br label %62, !llvm.loop !29

42:                                               ; preds = %32
  %43 = getelementptr inbounds nuw i8, ptr %33, i64 144
  %44 = load ptr, ptr %43, align 8, !tbaa !21
  %45 = icmp eq ptr %44, null
  br i1 %45, label %46, label %54

46:                                               ; preds = %42, %51
  %47 = phi i64 [ %52, %51 ], [ %15, %42 ]
  %48 = and i64 %47, 1
  %49 = cmpxchg weak ptr %0, i64 %47, i64 %48 acq_rel monotonic, align 8
  %50 = extractvalue { i64, i1 } %49, 1
  br i1 %50, label %56, label %51

51:                                               ; preds = %46
  %52 = extractvalue { i64, i1 } %49, 0
  %53 = icmp ugt i64 %52, 3
  br i1 %53, label %62, label %46, !llvm.loop !30

54:                                               ; preds = %42
  store ptr %44, ptr %18, align 8, !tbaa !22
  %55 = atomicrmw and ptr %0, i64 -3 release, align 8
  br label %56

56:                                               ; preds = %46, %54
  %57 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull align 8 dereferenceable(129) %33) #5
  %58 = getelementptr inbounds nuw i8, ptr %33, i64 128
  store i8 0, ptr %58, align 8, !tbaa !13
  %59 = getelementptr inbounds nuw i8, ptr %33, i64 64
  %60 = tail call i32 @pthread_cond_signal(ptr noundef nonnull %59) #5
  %61 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull align 8 dereferenceable(129) %33) #5
  br label %64

62:                                               ; preds = %51, %40
  %63 = phi i64 [ %41, %40 ], [ %52, %51 ]
  fence acquire
  br label %14

64:                                               ; preds = %3, %36, %56
  ret void
}

declare extern_weak void @halide_print(ptr noundef, ptr noundef) local_unnamed_addr #2

declare void @abort() local_unnamed_addr #2

; Function Attrs: mustprogress nounwind
define weak noundef nonnull align 8 dereferenceable(24) ptr @_ZN6Halide7Runtime8Internal15Synchronization11lock_bucketEm(i64 noundef %0) local_unnamed_addr #0 {
  %2 = mul i64 %0, -7046029254386353131
  %3 = lshr i64 %2, 54
  %4 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %3
  %5 = cmpxchg weak ptr %4, i64 0, i64 1 acquire monotonic, align 8
  %6 = extractvalue { i64, i1 } %5, 1
  br i1 %6, label %8, label %7

7:                                                ; preds = %1
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %4) #7
  br label %8

8:                                                ; preds = %1, %7
  ret ptr %4
}

; Function Attrs: mustprogress nounwind
define weak { ptr, ptr } @_ZN6Halide7Runtime8Internal15Synchronization16lock_bucket_pairEmm(i64 noundef %0, i64 noundef %1) local_unnamed_addr #0 {
  %3 = mul i64 %0, -7046029254386353131
  %4 = lshr i64 %3, 54
  %5 = mul i64 %1, -7046029254386353131
  %6 = lshr i64 %5, 54
  %7 = icmp eq i64 %4, %6
  br i1 %7, label %8, label %12

8:                                                ; preds = %2
  %9 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %4
  %10 = cmpxchg weak ptr %9, i64 0, i64 1 acquire monotonic, align 8
  %11 = extractvalue { i64, i1 } %10, 1
  br i1 %11, label %36, label %32

12:                                               ; preds = %2
  %13 = icmp samesign ult i64 %4, %6
  br i1 %13, label %14, label %23

14:                                               ; preds = %12
  %15 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %4
  %16 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %6
  %17 = cmpxchg weak ptr %15, i64 0, i64 1 acquire monotonic, align 8
  %18 = extractvalue { i64, i1 } %17, 1
  br i1 %18, label %20, label %19

19:                                               ; preds = %14
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %15) #7
  br label %20

20:                                               ; preds = %14, %19
  %21 = cmpxchg weak ptr %16, i64 0, i64 1 acquire monotonic, align 8
  %22 = extractvalue { i64, i1 } %21, 1
  br i1 %22, label %36, label %32

23:                                               ; preds = %12
  %24 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %6
  %25 = getelementptr inbounds nuw [1024 x %"struct.Halide::Runtime::Internal::Synchronization::hash_bucket"], ptr @_ZN6Halide7Runtime8Internal15Synchronization5tableE, i64 0, i64 %4
  %26 = cmpxchg weak ptr %24, i64 0, i64 1 acquire monotonic, align 8
  %27 = extractvalue { i64, i1 } %26, 1
  br i1 %27, label %29, label %28

28:                                               ; preds = %23
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %24) #7
  br label %29

29:                                               ; preds = %23, %28
  %30 = cmpxchg weak ptr %25, i64 0, i64 1 acquire monotonic, align 8
  %31 = extractvalue { i64, i1 } %30, 1
  br i1 %31, label %36, label %32

32:                                               ; preds = %29, %20, %8
  %33 = phi ptr [ %9, %8 ], [ %16, %20 ], [ %25, %29 ]
  %34 = phi ptr [ %9, %8 ], [ %16, %20 ], [ %24, %29 ]
  %35 = phi ptr [ %9, %8 ], [ %15, %20 ], [ %25, %29 ]
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock9lock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %33) #7
  br label %36

36:                                               ; preds = %32, %29, %20, %8
  %37 = phi ptr [ %9, %8 ], [ %16, %20 ], [ %24, %29 ], [ %34, %32 ]
  %38 = phi ptr [ %9, %8 ], [ %15, %20 ], [ %25, %29 ], [ %35, %32 ]
  %39 = insertvalue { ptr, ptr } poison, ptr %38, 0
  %40 = insertvalue { ptr, ptr } %39, ptr %37, 1
  ret { ptr, ptr } %40
}

; Function Attrs: mustprogress nounwind
define weak void @_ZN6Halide7Runtime8Internal15Synchronization18unlock_bucket_pairERNS2_11bucket_pairE(ptr noundef nonnull align 8 dereferenceable(16) %0) local_unnamed_addr #0 {
  %2 = load ptr, ptr %0, align 8, !tbaa !31, !nonnull !24, !align !34
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %4 = load ptr, ptr %3, align 8, !tbaa !35, !nonnull !24, !align !34
  %5 = icmp eq ptr %2, %4
  br i1 %5, label %6, label %12

6:                                                ; preds = %1
  %7 = atomicrmw and ptr %2, i64 -2 release, align 8
  %8 = and i64 %7, 2
  %9 = icmp eq i64 %8, 0
  %10 = icmp ugt i64 %7, 3
  %11 = and i1 %10, %9
  br i1 %11, label %42, label %44

12:                                               ; preds = %1
  %13 = icmp ugt ptr %2, %4
  br i1 %13, label %14, label %28

14:                                               ; preds = %12
  %15 = atomicrmw and ptr %2, i64 -2 release, align 8
  %16 = and i64 %15, 2
  %17 = icmp eq i64 %16, 0
  %18 = icmp ugt i64 %15, 3
  %19 = and i1 %18, %17
  br i1 %19, label %20, label %21

20:                                               ; preds = %14
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %2) #7
  br label %21

21:                                               ; preds = %14, %20
  %22 = load ptr, ptr %3, align 8, !tbaa !35, !nonnull !24, !align !34
  %23 = atomicrmw and ptr %22, i64 -2 release, align 8
  %24 = and i64 %23, 2
  %25 = icmp eq i64 %24, 0
  %26 = icmp ugt i64 %23, 3
  %27 = and i1 %26, %25
  br i1 %27, label %42, label %44

28:                                               ; preds = %12
  %29 = atomicrmw and ptr %4, i64 -2 release, align 8
  %30 = and i64 %29, 2
  %31 = icmp eq i64 %30, 0
  %32 = icmp ugt i64 %29, 3
  %33 = and i1 %32, %31
  br i1 %33, label %34, label %35

34:                                               ; preds = %28
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %4) #7
  br label %35

35:                                               ; preds = %28, %34
  %36 = load ptr, ptr %0, align 8, !tbaa !31, !nonnull !24, !align !34
  %37 = atomicrmw and ptr %36, i64 -2 release, align 8
  %38 = and i64 %37, 2
  %39 = icmp eq i64 %38, 0
  %40 = icmp ugt i64 %37, 3
  %41 = and i1 %40, %39
  br i1 %41, label %42, label %44

42:                                               ; preds = %35, %21, %6
  %43 = phi ptr [ %2, %6 ], [ %22, %21 ], [ %36, %35 ]
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %43) #7
  br label %44

44:                                               ; preds = %42, %35, %21, %6
  ret void
}

; Function Attrs: mustprogress nounwind
define weak noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control4parkEm(ptr noundef nonnull align 8 dereferenceable(8) %0, i64 noundef %1) local_unnamed_addr #0 align 2 {
  %3 = alloca %"struct.Halide::Runtime::Internal::Synchronization::queue_data", align 8
  %4 = alloca %"struct.Halide::Runtime::Internal::Synchronization::validate_action", align 8
  call void @llvm.lifetime.start.p0(i64 160, ptr nonnull %3) #6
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
  %12 = call noundef nonnull align 8 dereferenceable(24) ptr @_ZN6Halide7Runtime8Internal15Synchronization11lock_bucketEm(i64 noundef %1) #7
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %4) #6
  store i8 0, ptr %4, align 8, !tbaa !41
  %13 = getelementptr inbounds nuw i8, ptr %4, i64 8
  store i64 0, ptr %13, align 8, !tbaa !43
  %14 = load ptr, ptr %0, align 8, !tbaa !44
  %15 = load ptr, ptr %14, align 8
  %16 = call noundef zeroext i1 %15(ptr noundef nonnull align 8 dereferenceable(8) %0, ptr noundef nonnull align 8 dereferenceable(16) %4) #5
  br i1 %16, label %26, label %17

17:                                               ; preds = %2
  %18 = atomicrmw and ptr %12, i64 -2 release, align 8
  %19 = and i64 %18, 2
  %20 = icmp eq i64 %19, 0
  %21 = icmp ugt i64 %18, 3
  %22 = and i1 %21, %20
  br i1 %22, label %23, label %24

23:                                               ; preds = %17
  call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %12) #7
  br label %24

24:                                               ; preds = %17, %23
  %25 = load i64, ptr %13, align 8, !tbaa !43
  br label %57

26:                                               ; preds = %2
  store ptr null, ptr %10, align 8, !tbaa !39
  store i64 %1, ptr %9, align 8, !tbaa !36
  store i8 1, ptr %5, align 8, !tbaa !13
  %27 = getelementptr inbounds nuw i8, ptr %12, i64 8
  %28 = load ptr, ptr %27, align 8, !tbaa !46
  %29 = icmp eq ptr %28, null
  br i1 %29, label %34, label %30

30:                                               ; preds = %26
  %31 = getelementptr inbounds nuw i8, ptr %12, i64 16
  %32 = load ptr, ptr %31, align 8, !tbaa !49
  %33 = getelementptr inbounds nuw i8, ptr %32, i64 144
  store ptr %3, ptr %33, align 8, !tbaa !39
  br label %35

34:                                               ; preds = %26
  store ptr %3, ptr %27, align 8, !tbaa !46
  br label %35

35:                                               ; preds = %34, %30
  %36 = getelementptr inbounds nuw i8, ptr %12, i64 16
  store ptr %3, ptr %36, align 8, !tbaa !49
  %37 = atomicrmw and ptr %12, i64 -2 release, align 8
  %38 = and i64 %37, 2
  %39 = icmp eq i64 %38, 0
  %40 = icmp ugt i64 %37, 3
  %41 = and i1 %40, %39
  br i1 %41, label %42, label %43

42:                                               ; preds = %35
  call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %12) #7
  br label %43

43:                                               ; preds = %35, %42
  %44 = load ptr, ptr %0, align 8, !tbaa !44
  %45 = getelementptr inbounds nuw i8, ptr %44, i64 8
  %46 = load ptr, ptr %45, align 8
  call void %46(ptr noundef nonnull align 8 dereferenceable(8) %0) #5
  %47 = call i32 @pthread_mutex_lock(ptr noundef nonnull align 8 dereferenceable(129) %3) #5
  %48 = load i8, ptr %5, align 8, !tbaa !13, !range !23, !noundef !24
  %49 = trunc nuw i8 %48 to i1
  br i1 %49, label %50, label %54

50:                                               ; preds = %43, %50
  %51 = call i32 @pthread_cond_wait(ptr noundef nonnull %7, ptr noundef nonnull align 8 dereferenceable(129) %3) #5
  %52 = load i8, ptr %5, align 8, !tbaa !13, !range !23, !noundef !24
  %53 = trunc nuw i8 %52 to i1
  br i1 %53, label %50, label %54, !llvm.loop !25

54:                                               ; preds = %50, %43
  %55 = call i32 @pthread_mutex_unlock(ptr noundef nonnull align 8 dereferenceable(129) %3) #5
  %56 = load i64, ptr %11, align 8, !tbaa !40
  br label %57

57:                                               ; preds = %54, %24
  %58 = phi i64 [ %56, %54 ], [ %25, %24 ]
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %4) #6
  %59 = call i32 @pthread_cond_destroy(ptr noundef nonnull %7) #5
  %60 = call i32 @pthread_mutex_destroy(ptr noundef nonnull align 8 dereferenceable(160) %3) #5
  call void @llvm.lifetime.end.p0(i64 160, ptr nonnull %3) #6
  ret i64 %58
}

; Function Attrs: mustprogress nounwind
define weak noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control10unpark_oneEm(ptr noundef nonnull align 8 dereferenceable(8) %0, i64 noundef %1) local_unnamed_addr #0 align 2 {
  %3 = tail call noundef nonnull align 8 dereferenceable(24) ptr @_ZN6Halide7Runtime8Internal15Synchronization11lock_bucketEm(i64 noundef %1) #7
  %4 = getelementptr inbounds nuw i8, ptr %3, i64 8
  %5 = getelementptr inbounds nuw i8, ptr %3, i64 16
  %6 = load ptr, ptr %4, align 8, !tbaa !50
  %7 = icmp eq ptr %6, null
  br i1 %7, label %48, label %8

8:                                                ; preds = %2, %46
  %9 = phi ptr [ %16, %46 ], [ %6, %2 ]
  %10 = phi ptr [ %9, %46 ], [ null, %2 ]
  %11 = phi ptr [ %15, %46 ], [ %4, %2 ]
  %12 = getelementptr inbounds nuw i8, ptr %9, i64 136
  %13 = load atomic i64, ptr %12 monotonic, align 8
  %14 = icmp eq i64 %13, %1
  %15 = getelementptr inbounds nuw i8, ptr %9, i64 144
  %16 = load ptr, ptr %15, align 8, !tbaa !50
  br i1 %14, label %17, label %46

17:                                               ; preds = %8
  store ptr %16, ptr %11, align 8, !tbaa !50
  %18 = load ptr, ptr %5, align 8, !tbaa !49
  %19 = icmp eq ptr %18, %9
  br i1 %19, label %22, label %20

20:                                               ; preds = %17
  %21 = icmp eq ptr %16, null
  br i1 %21, label %32, label %23

22:                                               ; preds = %17
  store ptr %10, ptr %5, align 8, !tbaa !49
  br label %32

23:                                               ; preds = %20, %23
  %24 = phi ptr [ %29, %23 ], [ %16, %20 ]
  %25 = getelementptr inbounds nuw i8, ptr %24, i64 136
  %26 = load atomic i64, ptr %25 monotonic, align 8
  %27 = icmp eq i64 %26, %1
  %28 = getelementptr inbounds nuw i8, ptr %24, i64 144
  %29 = load ptr, ptr %28, align 8, !tbaa !39
  %30 = icmp eq ptr %29, null
  %31 = select i1 %30, i1 true, i1 %27
  br i1 %31, label %32, label %23, !llvm.loop !51

32:                                               ; preds = %23, %20, %22
  %33 = phi i1 [ false, %22 ], [ false, %20 ], [ %27, %23 ]
  %34 = load ptr, ptr %0, align 8, !tbaa !44
  %35 = getelementptr inbounds nuw i8, ptr %34, i64 16
  %36 = load ptr, ptr %35, align 8
  %37 = tail call noundef i64 %36(ptr noundef nonnull align 8 dereferenceable(8) %0, i32 noundef 1, i1 noundef zeroext %33) #5
  %38 = getelementptr inbounds nuw i8, ptr %9, i64 152
  store i64 %37, ptr %38, align 8, !tbaa !40
  %39 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull align 8 dereferenceable(129) %9) #5
  %40 = atomicrmw and ptr %3, i64 -2 release, align 8
  %41 = and i64 %40, 2
  %42 = icmp eq i64 %41, 0
  %43 = icmp ugt i64 %40, 3
  %44 = and i1 %43, %42
  br i1 %44, label %45, label %59

45:                                               ; preds = %32
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %3) #7
  br label %59

46:                                               ; preds = %8
  %47 = icmp eq ptr %16, null
  br i1 %47, label %48, label %8

48:                                               ; preds = %46, %2
  %49 = load ptr, ptr %0, align 8, !tbaa !44
  %50 = getelementptr inbounds nuw i8, ptr %49, i64 16
  %51 = load ptr, ptr %50, align 8
  %52 = tail call noundef i64 %51(ptr noundef nonnull align 8 dereferenceable(8) %0, i32 noundef 0, i1 noundef zeroext false) #5
  %53 = atomicrmw and ptr %3, i64 -2 release, align 8
  %54 = and i64 %53, 2
  %55 = icmp eq i64 %54, 0
  %56 = icmp ugt i64 %53, 3
  %57 = and i1 %56, %55
  br i1 %57, label %58, label %65

58:                                               ; preds = %48
  tail call void @_ZN6Halide7Runtime8Internal15Synchronization9word_lock11unlock_fullEv(ptr noundef nonnull align 8 dereferenceable(8) %3) #7
  br label %65

59:                                               ; preds = %45, %32
  %60 = getelementptr inbounds nuw i8, ptr %9, i64 128
  store i8 0, ptr %60, align 8, !tbaa !13
  %61 = getelementptr inbounds nuw i8, ptr %9, i64 64
  %62 = tail call i32 @pthread_cond_signal(ptr noundef nonnull %61) #5
  %63 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull align 8 dereferenceable(129) %9) #5
  %64 = zext i1 %33 to i64
  br label %65

65:                                               ; preds = %59, %58, %48
  %66 = phi i64 [ 0, %48 ], [ 0, %58 ], [ %64, %59 ]
  ret i64 %66
}

; Function Attrs: mustprogress nounwind
define weak noundef i32 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control14unpark_requeueEmmm(ptr noundef nonnull align 8 dereferenceable(8) %0, i64 noundef %1, i64 noundef %2, i64 noundef %3) local_unnamed_addr #0 align 2 {
  %5 = alloca %"struct.Halide::Runtime::Internal::Synchronization::bucket_pair", align 8
  %6 = alloca %"struct.Halide::Runtime::Internal::Synchronization::validate_action", align 8
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %5) #6
  %7 = tail call { ptr, ptr } @_ZN6Halide7Runtime8Internal15Synchronization16lock_bucket_pairEmm(i64 noundef %1, i64 noundef %2) #7
  %8 = extractvalue { ptr, ptr } %7, 0
  store ptr %8, ptr %5, align 8
  %9 = getelementptr inbounds nuw i8, ptr %5, i64 8
  %10 = extractvalue { ptr, ptr } %7, 1
  store ptr %10, ptr %9, align 8
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %6) #6
  store i8 0, ptr %6, align 8, !tbaa !41
  %11 = getelementptr inbounds nuw i8, ptr %6, i64 8
  store i64 0, ptr %11, align 8, !tbaa !43
  %12 = load ptr, ptr %0, align 8, !tbaa !44
  %13 = load ptr, ptr %12, align 8
  %14 = call noundef zeroext i1 %13(ptr noundef nonnull align 8 dereferenceable(8) %0, ptr noundef nonnull align 8 dereferenceable(16) %6) #5
  br i1 %14, label %16, label %15

15:                                               ; preds = %4
  call void @_ZN6Halide7Runtime8Internal15Synchronization18unlock_bucket_pairERNS2_11bucket_pairE(ptr noundef nonnull align 8 dereferenceable(16) %5) #7
  br label %89

16:                                               ; preds = %4
  %17 = getelementptr inbounds nuw i8, ptr %8, i64 8
  %18 = load ptr, ptr %17, align 8, !tbaa !50
  %19 = icmp eq ptr %18, null
  br i1 %19, label %70, label %20

20:                                               ; preds = %16
  %21 = getelementptr inbounds nuw i8, ptr %8, i64 16
  br label %22

22:                                               ; preds = %20, %49
  %23 = phi ptr [ %54, %49 ], [ null, %20 ]
  %24 = phi ptr [ %53, %49 ], [ null, %20 ]
  %25 = phi ptr [ %52, %49 ], [ null, %20 ]
  %26 = phi ptr [ %32, %49 ], [ %18, %20 ]
  %27 = phi ptr [ %51, %49 ], [ null, %20 ]
  %28 = phi ptr [ %50, %49 ], [ %17, %20 ]
  %29 = getelementptr inbounds nuw i8, ptr %26, i64 136
  %30 = load atomic i64, ptr %29 monotonic, align 8
  %31 = getelementptr inbounds nuw i8, ptr %26, i64 144
  %32 = load ptr, ptr %31, align 8, !tbaa !39
  %33 = icmp eq i64 %30, %1
  br i1 %33, label %34, label %49

34:                                               ; preds = %22
  store ptr %32, ptr %28, align 8, !tbaa !50
  %35 = load ptr, ptr %21, align 8, !tbaa !49
  %36 = icmp eq ptr %35, %26
  br i1 %36, label %37, label %38

37:                                               ; preds = %34
  store ptr %27, ptr %21, align 8, !tbaa !49
  br label %38

38:                                               ; preds = %37, %34
  %39 = load i8, ptr %6, align 8, !tbaa !41, !range !23, !noundef !24
  %40 = trunc nuw i8 %39 to i1
  %41 = icmp eq ptr %23, null
  %42 = select i1 %40, i1 %41, i1 false
  br i1 %42, label %49, label %43

43:                                               ; preds = %38
  %44 = icmp eq ptr %25, null
  br i1 %44, label %47, label %45

45:                                               ; preds = %43
  %46 = getelementptr inbounds nuw i8, ptr %24, i64 144
  store ptr %26, ptr %46, align 8, !tbaa !39
  br label %47

47:                                               ; preds = %43, %45
  %48 = phi ptr [ %25, %45 ], [ %26, %43 ]
  store atomic i64 %2, ptr %29 monotonic, align 8
  br label %49

49:                                               ; preds = %22, %47, %38
  %50 = phi ptr [ %28, %38 ], [ %28, %47 ], [ %31, %22 ]
  %51 = phi ptr [ %27, %38 ], [ %27, %47 ], [ %26, %22 ]
  %52 = phi ptr [ %25, %38 ], [ %48, %47 ], [ %25, %22 ]
  %53 = phi ptr [ %24, %38 ], [ %26, %47 ], [ %24, %22 ]
  %54 = phi ptr [ %26, %38 ], [ %23, %47 ], [ %23, %22 ]
  %55 = icmp eq ptr %32, null
  br i1 %55, label %56, label %22, !llvm.loop !52

56:                                               ; preds = %49
  %57 = icmp eq ptr %52, null
  br i1 %57, label %70, label %58

58:                                               ; preds = %56
  %59 = getelementptr inbounds nuw i8, ptr %53, i64 144
  store ptr null, ptr %59, align 8, !tbaa !39
  %60 = getelementptr inbounds nuw i8, ptr %10, i64 8
  %61 = load ptr, ptr %60, align 8, !tbaa !46
  %62 = icmp eq ptr %61, null
  br i1 %62, label %63, label %64

63:                                               ; preds = %58
  store ptr %52, ptr %60, align 8, !tbaa !46
  br label %68

64:                                               ; preds = %58
  %65 = getelementptr inbounds nuw i8, ptr %10, i64 16
  %66 = load ptr, ptr %65, align 8, !tbaa !49
  %67 = getelementptr inbounds nuw i8, ptr %66, i64 144
  store ptr %52, ptr %67, align 8, !tbaa !39
  br label %68

68:                                               ; preds = %64, %63
  %69 = getelementptr inbounds nuw i8, ptr %10, i64 16
  store ptr %53, ptr %69, align 8, !tbaa !49
  br label %70

70:                                               ; preds = %16, %68, %56
  %71 = phi i1 [ true, %68 ], [ false, %56 ], [ false, %16 ]
  %72 = phi ptr [ %54, %68 ], [ %54, %56 ], [ null, %16 ]
  %73 = icmp ne ptr %72, null
  %74 = load ptr, ptr %0, align 8, !tbaa !44
  %75 = getelementptr inbounds nuw i8, ptr %74, i64 24
  %76 = load ptr, ptr %75, align 8
  call void %76(ptr noundef nonnull align 8 dereferenceable(8) %0, ptr noundef nonnull align 8 dereferenceable(16) %6, i1 noundef zeroext %73, i1 noundef zeroext %71) #5
  br i1 %73, label %77, label %84

77:                                               ; preds = %70
  %78 = getelementptr inbounds nuw i8, ptr %72, i64 152
  store i64 %3, ptr %78, align 8, !tbaa !40
  %79 = call i32 @pthread_mutex_lock(ptr noundef nonnull align 8 dereferenceable(129) %72) #5
  call void @_ZN6Halide7Runtime8Internal15Synchronization18unlock_bucket_pairERNS2_11bucket_pairE(ptr noundef nonnull align 8 dereferenceable(16) %5) #7
  %80 = getelementptr inbounds nuw i8, ptr %72, i64 128
  store i8 0, ptr %80, align 8, !tbaa !13
  %81 = getelementptr inbounds nuw i8, ptr %72, i64 64
  %82 = call i32 @pthread_cond_signal(ptr noundef nonnull %81) #5
  %83 = call i32 @pthread_mutex_unlock(ptr noundef nonnull align 8 dereferenceable(129) %72) #5
  br label %85

84:                                               ; preds = %70
  call void @_ZN6Halide7Runtime8Internal15Synchronization18unlock_bucket_pairERNS2_11bucket_pairE(ptr noundef nonnull align 8 dereferenceable(16) %5) #7
  br label %85

85:                                               ; preds = %84, %77
  %86 = load i8, ptr %6, align 8, !range !23
  %87 = zext nneg i8 %86 to i32
  %88 = select i1 %73, i32 %87, i32 0
  br label %89

89:                                               ; preds = %85, %15
  %90 = phi i32 [ %88, %85 ], [ 0, %15 ]
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %6) #6
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %5) #6
  ret i32 %90
}

; Function Attrs: mustprogress nounwind
define weak void @halide_mutex_lock(ptr noundef %0) local_unnamed_addr #0 {
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::mutex_parking_control", align 8
  %3 = cmpxchg weak ptr %0, i64 0, i64 1 acquire monotonic, align 8
  %4 = extractvalue { i64, i1 } %3, 1
  br i1 %4, label %50, label %5

5:                                                ; preds = %1
  %6 = load atomic i64, ptr %0 monotonic, align 8
  %7 = getelementptr inbounds nuw i8, ptr %2, i64 8
  %8 = ptrtoint ptr %0 to i64
  br label %9

9:                                                ; preds = %31, %5
  %10 = phi i64 [ %6, %5 ], [ %32, %31 ]
  %11 = phi i32 [ 40, %5 ], [ %33, %31 ]
  %12 = and i64 %10, 1
  %13 = icmp eq i64 %12, 0
  br i1 %13, label %14, label %23

14:                                               ; preds = %9, %19
  %15 = phi i64 [ %20, %19 ], [ %10, %9 ]
  %16 = or disjoint i64 %15, 1
  %17 = cmpxchg weak ptr %0, i64 %15, i64 %16 acquire monotonic, align 8
  %18 = extractvalue { i64, i1 } %17, 1
  br i1 %18, label %50, label %19

19:                                               ; preds = %14
  %20 = extractvalue { i64, i1 } %17, 0
  %21 = and i64 %20, 1
  %22 = icmp eq i64 %21, 0
  br i1 %22, label %14, label %23

23:                                               ; preds = %19, %9
  %24 = phi i64 [ %10, %9 ], [ %20, %19 ]
  %25 = icmp sgt i32 %11, 0
  br i1 %25, label %26, label %34

26:                                               ; preds = %23
  %27 = add nsw i32 %11, -1
  %28 = icmp eq i32 %27, 0
  br i1 %28, label %34, label %29

29:                                               ; preds = %26
  call void @halide_thread_yield() #5
  %30 = load atomic i64, ptr %0 monotonic, align 8
  br label %31

31:                                               ; preds = %29, %47, %42
  %32 = phi i64 [ %43, %42 ], [ %48, %47 ], [ %30, %29 ]
  %33 = phi i32 [ %35, %42 ], [ 40, %47 ], [ %27, %29 ]
  br label %9, !llvm.loop !53

34:                                               ; preds = %23, %26
  %35 = phi i32 [ 0, %26 ], [ %11, %23 ]
  %36 = and i64 %24, 2
  %37 = icmp eq i64 %36, 0
  br i1 %37, label %38, label %44

38:                                               ; preds = %34
  %39 = or disjoint i64 %24, 2
  %40 = cmpxchg weak ptr %0, i64 %24, i64 %39 monotonic monotonic, align 8
  %41 = extractvalue { i64, i1 } %40, 1
  br i1 %41, label %44, label %42

42:                                               ; preds = %38
  %43 = extractvalue { i64, i1 } %40, 0
  br label %31

44:                                               ; preds = %38, %34
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %2) #6
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE, i64 16), ptr %2, align 8, !tbaa !44
  store ptr %0, ptr %7, align 8, !tbaa !54
  %45 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control4parkEm(ptr noundef nonnull align 8 dereferenceable(8) %2, i64 noundef %8) #7
  %46 = icmp eq i64 %45, %8
  br i1 %46, label %49, label %47

47:                                               ; preds = %44
  %48 = load atomic i64, ptr %0 monotonic, align 8
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %2) #6
  br label %31

49:                                               ; preds = %44
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %2) #6
  br label %50

50:                                               ; preds = %14, %49, %1
  ret void
}

; Function Attrs: mustprogress nounwind
define weak void @halide_mutex_unlock(ptr noundef %0) local_unnamed_addr #0 {
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::mutex_parking_control", align 8
  %3 = cmpxchg weak ptr %0, i64 1, i64 0 release monotonic, align 8
  %4 = extractvalue { i64, i1 } %3, 1
  br i1 %4, label %12, label %5

5:                                                ; preds = %1
  %6 = cmpxchg ptr %0, i64 1, i64 0 release monotonic, align 8
  %7 = extractvalue { i64, i1 } %6, 1
  br i1 %7, label %12, label %8

8:                                                ; preds = %5
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %2) #6
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE, i64 16), ptr %2, align 8, !tbaa !44
  %9 = getelementptr inbounds nuw i8, ptr %2, i64 8
  store ptr %0, ptr %9, align 8, !tbaa !54
  %10 = ptrtoint ptr %0 to i64
  %11 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control10unpark_oneEm(ptr noundef nonnull align 8 dereferenceable(8) %2, i64 noundef %10) #7
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %2) #6
  br label %12

12:                                               ; preds = %8, %5, %1
  ret void
}

; Function Attrs: mustprogress nounwind
define weak void @halide_cond_broadcast(ptr noundef %0) local_unnamed_addr #0 {
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::broadcast_parking_control", align 8
  %3 = load atomic i64, ptr %0 monotonic, align 8
  %4 = icmp eq i64 %3, 0
  br i1 %4, label %11, label %5

5:                                                ; preds = %1
  call void @llvm.lifetime.start.p0(i64 24, ptr nonnull %2) #6
  %6 = inttoptr i64 %3 to ptr
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization25broadcast_parking_controlE, i64 16), ptr %2, align 8, !tbaa !44
  %7 = getelementptr inbounds nuw i8, ptr %2, i64 8
  store ptr %0, ptr %7, align 8, !tbaa !58
  %8 = getelementptr inbounds nuw i8, ptr %2, i64 16
  store ptr %6, ptr %8, align 8, !tbaa !61
  %9 = ptrtoint ptr %0 to i64
  %10 = call noundef i32 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control14unpark_requeueEmmm(ptr noundef nonnull align 8 dereferenceable(8) %2, i64 noundef %9, i64 noundef %3, i64 noundef 0) #7
  call void @llvm.lifetime.end.p0(i64 24, ptr nonnull %2) #6
  br label %11

11:                                               ; preds = %1, %5
  ret void
}

; Function Attrs: mustprogress nounwind
define weak void @halide_cond_signal(ptr noundef %0) local_unnamed_addr #0 {
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::signal_parking_control", align 8
  %3 = load atomic i64, ptr %0 monotonic, align 8
  %4 = icmp eq i64 %3, 0
  br i1 %4, label %11, label %5

5:                                                ; preds = %1
  call void @llvm.lifetime.start.p0(i64 24, ptr nonnull %2) #6
  %6 = inttoptr i64 %3 to ptr
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization22signal_parking_controlE, i64 16), ptr %2, align 8, !tbaa !44
  %7 = getelementptr inbounds nuw i8, ptr %2, i64 8
  store ptr %0, ptr %7, align 8, !tbaa !62
  %8 = getelementptr inbounds nuw i8, ptr %2, i64 16
  store ptr %6, ptr %8, align 8, !tbaa !64
  %9 = ptrtoint ptr %0 to i64
  %10 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control10unpark_oneEm(ptr noundef nonnull align 8 dereferenceable(8) %2, i64 noundef %9) #7
  call void @llvm.lifetime.end.p0(i64 24, ptr nonnull %2) #6
  br label %11

11:                                               ; preds = %1, %5
  ret void
}

; Function Attrs: mustprogress nounwind
define weak void @halide_cond_wait(ptr noundef %0, ptr noundef %1) local_unnamed_addr #0 {
  %3 = alloca %"struct.Halide::Runtime::Internal::Synchronization::mutex_parking_control", align 8
  %4 = alloca %"struct.Halide::Runtime::Internal::Synchronization::wait_parking_control", align 8
  call void @llvm.lifetime.start.p0(i64 24, ptr nonnull %4) #6
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization20wait_parking_controlE, i64 16), ptr %4, align 8, !tbaa !44
  %5 = getelementptr inbounds nuw i8, ptr %4, i64 8
  store ptr %0, ptr %5, align 8, !tbaa !65
  %6 = getelementptr inbounds nuw i8, ptr %4, i64 16
  store ptr %1, ptr %6, align 8, !tbaa !67
  %7 = ptrtoint ptr %0 to i64
  %8 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control4parkEm(ptr noundef nonnull align 8 dereferenceable(8) %4, i64 noundef %7) #7
  %9 = ptrtoint ptr %1 to i64
  %10 = icmp eq i64 %8, %9
  br i1 %10, label %58, label %11

11:                                               ; preds = %2
  %12 = cmpxchg weak ptr %1, i64 0, i64 1 acquire monotonic, align 8
  %13 = extractvalue { i64, i1 } %12, 1
  br i1 %13, label %63, label %14

14:                                               ; preds = %11
  %15 = load atomic i64, ptr %1 monotonic, align 8
  %16 = getelementptr inbounds nuw i8, ptr %3, i64 8
  br label %17

17:                                               ; preds = %39, %14
  %18 = phi i64 [ %15, %14 ], [ %40, %39 ]
  %19 = phi i32 [ 40, %14 ], [ %41, %39 ]
  %20 = and i64 %18, 1
  %21 = icmp eq i64 %20, 0
  br i1 %21, label %22, label %31

22:                                               ; preds = %17, %27
  %23 = phi i64 [ %28, %27 ], [ %18, %17 ]
  %24 = or disjoint i64 %23, 1
  %25 = cmpxchg weak ptr %1, i64 %23, i64 %24 acquire monotonic, align 8
  %26 = extractvalue { i64, i1 } %25, 1
  br i1 %26, label %63, label %27

27:                                               ; preds = %22
  %28 = extractvalue { i64, i1 } %25, 0
  %29 = and i64 %28, 1
  %30 = icmp eq i64 %29, 0
  br i1 %30, label %22, label %31

31:                                               ; preds = %27, %17
  %32 = phi i64 [ %18, %17 ], [ %28, %27 ]
  %33 = icmp sgt i32 %19, 0
  br i1 %33, label %34, label %42

34:                                               ; preds = %31
  %35 = add nsw i32 %19, -1
  %36 = icmp eq i32 %35, 0
  br i1 %36, label %42, label %37

37:                                               ; preds = %34
  call void @halide_thread_yield() #5
  %38 = load atomic i64, ptr %1 monotonic, align 8
  br label %39

39:                                               ; preds = %37, %55, %50
  %40 = phi i64 [ %51, %50 ], [ %56, %55 ], [ %38, %37 ]
  %41 = phi i32 [ %43, %50 ], [ 40, %55 ], [ %35, %37 ]
  br label %17, !llvm.loop !53

42:                                               ; preds = %31, %34
  %43 = phi i32 [ 0, %34 ], [ %19, %31 ]
  %44 = and i64 %32, 2
  %45 = icmp eq i64 %44, 0
  br i1 %45, label %46, label %52

46:                                               ; preds = %42
  %47 = or disjoint i64 %32, 2
  %48 = cmpxchg weak ptr %1, i64 %32, i64 %47 monotonic monotonic, align 8
  %49 = extractvalue { i64, i1 } %48, 1
  br i1 %49, label %52, label %50

50:                                               ; preds = %46
  %51 = extractvalue { i64, i1 } %48, 0
  br label %39

52:                                               ; preds = %46, %42
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %3) #6
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE, i64 16), ptr %3, align 8, !tbaa !44
  store ptr %1, ptr %16, align 8, !tbaa !54
  %53 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control4parkEm(ptr noundef nonnull align 8 dereferenceable(8) %3, i64 noundef %9) #7
  %54 = icmp eq i64 %53, %9
  br i1 %54, label %57, label %55

55:                                               ; preds = %52
  %56 = load atomic i64, ptr %1 monotonic, align 8
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %3) #6
  br label %39

57:                                               ; preds = %52
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %3) #6
  br label %63

58:                                               ; preds = %2
  %59 = load atomic i64, ptr %1 monotonic, align 8
  %60 = and i64 %59, 1
  %61 = icmp eq i64 %60, 0
  br i1 %61, label %62, label %63

62:                                               ; preds = %58
  call void @halide_print(ptr noundef null, ptr noundef nonnull @.str.5) #5
  call void @abort() #5
  br label %63

63:                                               ; preds = %22, %58, %62, %11, %57
  call void @llvm.lifetime.end.p0(i64 24, ptr nonnull %4) #6
  ret void
}

; Function Attrs: mustprogress nounwind
define weak ptr @halide_mutex_array_create(i64 noundef %0) local_unnamed_addr #0 {
  %2 = tail call ptr @halide_malloc(ptr noundef null, i64 noundef 8) #5
  %3 = icmp eq ptr %2, null
  br i1 %3, label %11, label %4

4:                                                ; preds = %1
  %5 = shl i64 %0, 3
  %6 = tail call ptr @halide_malloc(ptr noundef null, i64 noundef %5) #5
  store ptr %6, ptr %2, align 8, !tbaa !68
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

; Function Attrs: mustprogress nounwind
define weak void @halide_mutex_array_destroy(ptr noundef %0, ptr noundef %1) local_unnamed_addr #0 {
  %3 = load ptr, ptr %1, align 8, !tbaa !68
  tail call void @halide_free(ptr noundef %0, ptr noundef %3) #5
  tail call void @halide_free(ptr noundef %0, ptr noundef nonnull %1) #5
  ret void
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_mutex_array_lock(ptr noundef %0, i32 noundef %1) local_unnamed_addr #0 {
  %3 = load ptr, ptr %0, align 8, !tbaa !68
  %4 = sext i32 %1 to i64
  %5 = getelementptr inbounds %struct.halide_mutex, ptr %3, i64 %4
  tail call void @halide_mutex_lock(ptr noundef %5) #7
  ret i32 0
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_mutex_array_unlock(ptr noundef %0, i32 noundef %1) local_unnamed_addr #0 {
  %3 = load ptr, ptr %0, align 8, !tbaa !68
  %4 = sext i32 %1 to i64
  %5 = getelementptr inbounds %struct.halide_mutex, ptr %3, i64 %4
  tail call void @halide_mutex_unlock(ptr noundef %5) #7
  ret i32 0
}

; Function Attrs: mustprogress nounwind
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

; Function Attrs: mustprogress nounwind
define weak void @_ZN6Halide7Runtime8Internal19worker_thread_stallEPNS1_4workE(ptr noundef %0) local_unnamed_addr #0 {
  %2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !71
  %3 = add nsw i32 %2, 1
  store i32 %3, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !71
  %4 = getelementptr inbounds nuw i8, ptr %0, i64 124
  store i8 1, ptr %4, align 4, !tbaa !78
  %5 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80) monotonic, align 8
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %6

6:                                                ; preds = %14, %1
  %7 = phi i32 [ 0, %1 ], [ %17, %14 ]
  %8 = icmp samesign ult i32 %7, 40
  br i1 %8, label %14, label %9

9:                                                ; preds = %6
  %10 = icmp samesign ult i32 %7, 4096
  br i1 %10, label %11, label %19

11:                                               ; preds = %9
  %12 = load atomic i32, ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE monotonic, align 4
  %13 = icmp sgt i32 %12, 0
  br i1 %13, label %14, label %19

14:                                               ; preds = %11, %6
  tail call void @halide_thread_yield() #5
  %15 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80) monotonic, align 8
  %16 = icmp eq i64 %15, %5
  %17 = add nuw nsw i32 %7, 1
  br i1 %16, label %6, label %18, !llvm.loop !83

18:                                               ; preds = %14
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %23

19:                                               ; preds = %11, %9
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %20 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80) monotonic, align 8
  %21 = icmp eq i64 %20, %5
  br i1 %21, label %22, label %23

22:                                               ; preds = %19
  tail call void @halide_cond_wait(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72), ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %23

23:                                               ; preds = %18, %19, %22
  store i8 0, ptr %4, align 4, !tbaa !78
  %24 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !71
  %25 = add nsw i32 %24, -1
  store i32 %25, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !71
  ret void
}

; Function Attrs: mustprogress nounwind
define weak void @_ZN6Halide7Runtime8Internal18worker_thread_idleEv() local_unnamed_addr #0 {
  %1 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !84
  %2 = add nsw i32 %1, 1
  store i32 %2, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !84
  %3 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !85
  %4 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 32), align 8, !tbaa !86
  %5 = icmp sgt i32 %3, %4
  br i1 %5, label %6, label %29

6:                                                ; preds = %0
  %7 = add nsw i32 %3, -1
  store i32 %7, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !85
  %8 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 64) monotonic, align 8
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %9

9:                                                ; preds = %17, %6
  %10 = phi i32 [ 0, %6 ], [ %20, %17 ]
  %11 = icmp samesign ult i32 %10, 40
  br i1 %11, label %17, label %12

12:                                               ; preds = %9
  %13 = icmp samesign ult i32 %10, 4096
  br i1 %13, label %14, label %22

14:                                               ; preds = %12
  %15 = load atomic i32, ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE monotonic, align 4
  %16 = icmp sgt i32 %15, 0
  br i1 %16, label %17, label %22

17:                                               ; preds = %14, %9
  tail call void @halide_thread_yield() #5
  %18 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 64) monotonic, align 8
  %19 = icmp eq i64 %18, %8
  %20 = add nuw nsw i32 %10, 1
  br i1 %19, label %9, label %21, !llvm.loop !83

21:                                               ; preds = %17
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %26

22:                                               ; preds = %14, %12
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %23 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 64) monotonic, align 8
  %24 = icmp eq i64 %23, %8
  br i1 %24, label %25, label %26

25:                                               ; preds = %22
  tail call void @halide_cond_wait(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 56), ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %26

26:                                               ; preds = %21, %22, %25
  %27 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !85
  %28 = add nsw i32 %27, 1
  store i32 %28, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !85
  br label %48

29:                                               ; preds = %0
  %30 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 48) monotonic, align 8
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %31

31:                                               ; preds = %39, %29
  %32 = phi i32 [ 0, %29 ], [ %42, %39 ]
  %33 = icmp samesign ult i32 %32, 40
  br i1 %33, label %39, label %34

34:                                               ; preds = %31
  %35 = icmp samesign ult i32 %32, 4096
  br i1 %35, label %36, label %44

36:                                               ; preds = %34
  %37 = load atomic i32, ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE monotonic, align 4
  %38 = icmp sgt i32 %37, 0
  br i1 %38, label %39, label %44

39:                                               ; preds = %36, %31
  tail call void @halide_thread_yield() #5
  %40 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 48) monotonic, align 8
  %41 = icmp eq i64 %40, %30
  %42 = add nuw nsw i32 %32, 1
  br i1 %41, label %31, label %43, !llvm.loop !83

43:                                               ; preds = %39
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %48

44:                                               ; preds = %36, %34
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %45 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 48) monotonic, align 8
  %46 = icmp eq i64 %45, %30
  br i1 %46, label %47, label %48

47:                                               ; preds = %44
  tail call void @halide_cond_wait(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 40), ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %48

48:                                               ; preds = %47, %44, %43, %26
  %49 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !84
  %50 = add nsw i32 %49, -1
  store i32 %50, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !84
  ret void
}

; Function Attrs: mustprogress nounwind
define weak void @_ZN6Halide7Runtime8Internal34worker_thread_blocked_on_semaphoreEv() local_unnamed_addr #0 {
  %1 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !84
  %2 = add nsw i32 %1, 1
  store i32 %2, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !84
  %3 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !87
  %4 = add nsw i32 %3, 1
  store i32 %4, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !87
  %5 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96) monotonic, align 8
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %6

6:                                                ; preds = %14, %0
  %7 = phi i32 [ 0, %0 ], [ %17, %14 ]
  %8 = icmp samesign ult i32 %7, 40
  br i1 %8, label %14, label %9

9:                                                ; preds = %6
  %10 = icmp samesign ult i32 %7, 4096
  br i1 %10, label %11, label %19

11:                                               ; preds = %9
  %12 = load atomic i32, ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE monotonic, align 4
  %13 = icmp sgt i32 %12, 0
  br i1 %13, label %14, label %19

14:                                               ; preds = %11, %6
  tail call void @halide_thread_yield() #5
  %15 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96) monotonic, align 8
  %16 = icmp eq i64 %15, %5
  %17 = add nuw nsw i32 %7, 1
  br i1 %16, label %6, label %18, !llvm.loop !83

18:                                               ; preds = %14
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %23

19:                                               ; preds = %11, %9
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %20 = load atomic i64, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96) monotonic, align 8
  %21 = icmp eq i64 %20, %5
  br i1 %21, label %22, label %23

22:                                               ; preds = %19
  tail call void @halide_cond_wait(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 88), ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %23

23:                                               ; preds = %18, %19, %22
  %24 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !87
  %25 = add nsw i32 %24, -1
  store i32 %25, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !87
  %26 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !84
  %27 = add nsw i32 %26, -1
  store i32 %27, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8, !tbaa !84
  ret void
}

; Function Attrs: mustprogress nounwind
define weak void @_ZN6Halide7Runtime8Internal28worker_thread_already_lockedEPNS1_4workE(ptr noundef %0) local_unnamed_addr #0 {
  %2 = icmp eq ptr %0, null
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 40
  %4 = getelementptr inbounds nuw i8, ptr %0, i64 112
  %5 = getelementptr inbounds nuw i8, ptr %0, i64 116
  %6 = getelementptr inbounds nuw i8, ptr %0, i64 72
  br label %7

7:                                                ; preds = %50, %1
  %8 = phi i32 [ -1, %1 ], [ %51, %50 ]
  br i1 %2, label %15, label %9

9:                                                ; preds = %7
  %10 = load i32, ptr %3, align 8, !tbaa !88
  %11 = icmp ne i32 %10, 0
  %12 = load i32, ptr %4, align 8
  %13 = icmp ne i32 %12, 0
  %14 = select i1 %11, i1 true, i1 %13
  br i1 %14, label %18, label %382

15:                                               ; preds = %7
  %16 = load i8, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2168), align 8, !tbaa !89, !range !23, !noundef !24
  %17 = trunc nuw i8 %16 to i1
  br i1 %17, label %382, label %54

18:                                               ; preds = %9
  %19 = load ptr, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8, !tbaa !90
  %20 = load i32, ptr %5, align 4, !tbaa !91
  %21 = icmp eq i32 %20, 0
  br i1 %21, label %39, label %22

22:                                               ; preds = %18
  %23 = icmp eq i32 %12, 0
  br i1 %23, label %24, label %57

24:                                               ; preds = %22
  %25 = icmp eq ptr %19, %0
  br i1 %25, label %33, label %26

26:                                               ; preds = %24, %26
  %27 = phi ptr [ %29, %26 ], [ %19, %24 ]
  %28 = getelementptr inbounds nuw i8, ptr %27, i64 64
  %29 = load ptr, ptr %28, align 8, !tbaa !92
  %30 = icmp eq ptr %29, %0
  br i1 %30, label %31, label %26, !llvm.loop !93

31:                                               ; preds = %26
  %32 = getelementptr inbounds nuw i8, ptr %27, i64 64
  br label %33

33:                                               ; preds = %31, %24
  %34 = phi ptr [ getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), %24 ], [ %32, %31 ]
  %35 = phi ptr [ %19, %24 ], [ %29, %31 ]
  %36 = getelementptr inbounds nuw i8, ptr %35, i64 64
  %37 = load ptr, ptr %36, align 8, !tbaa !92
  store ptr %37, ptr %34, align 8, !tbaa !94
  %38 = getelementptr inbounds nuw i8, ptr %35, i64 40
  store i32 0, ptr %38, align 8, !tbaa !88
  br label %50

39:                                               ; preds = %18, %44
  %40 = phi ptr [ %42, %44 ], [ %0, %18 ]
  %41 = getelementptr inbounds nuw i8, ptr %40, i64 88
  %42 = load ptr, ptr %41, align 8, !tbaa !95
  %43 = icmp eq ptr %42, null
  br i1 %43, label %52, label %44

44:                                               ; preds = %39
  %45 = getelementptr inbounds nuw i8, ptr %42, i64 116
  %46 = load i32, ptr %45, align 4, !tbaa !91
  %47 = icmp eq i32 %46, 0
  br i1 %47, label %39, label %48, !llvm.loop !96

48:                                               ; preds = %44
  store i32 %46, ptr %5, align 4, !tbaa !91
  %49 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72)) #7
  br label %50

50:                                               ; preds = %48, %370, %373, %380, %163, %167, %166, %33
  %51 = phi i32 [ %8, %33 ], [ %8, %48 ], [ %123, %166 ], [ %168, %167 ], [ %164, %163 ], [ %123, %380 ], [ %123, %373 ], [ %123, %370 ]
  br label %7, !llvm.loop !97

52:                                               ; preds = %39
  %53 = icmp eq ptr %19, null
  br i1 %53, label %163, label %59

54:                                               ; preds = %15
  %55 = load ptr, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8, !tbaa !90
  %56 = icmp eq ptr %55, null
  br i1 %56, label %167, label %59

57:                                               ; preds = %22
  %58 = icmp eq ptr %19, null
  br i1 %58, label %163, label %59

59:                                               ; preds = %54, %57, %52
  %60 = phi ptr [ %19, %52 ], [ %19, %57 ], [ %55, %54 ]
  br label %61

61:                                               ; preds = %59, %157
  %62 = phi i32 [ %123, %157 ], [ %8, %59 ]
  %63 = phi ptr [ %160, %157 ], [ %60, %59 ]
  %64 = phi ptr [ %159, %157 ], [ getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), %59 ]
  %65 = phi i1 [ %158, %157 ], [ false, %59 ]
  %66 = getelementptr inbounds nuw i8, ptr %63, i64 88
  %67 = load ptr, ptr %66, align 8, !tbaa !95
  %68 = icmp eq ptr %67, null
  br i1 %68, label %69, label %74

69:                                               ; preds = %61
  %70 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !98
  %71 = add nsw i32 %70, 1
  %72 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !99
  %73 = sub i32 %71, %72
  br label %89

74:                                               ; preds = %61
  %75 = getelementptr inbounds nuw i8, ptr %67, i64 112
  %76 = load i32, ptr %75, align 8, !tbaa !100
  %77 = icmp eq i32 %76, 0
  %78 = getelementptr inbounds nuw i8, ptr %67, i64 44
  %79 = load i32, ptr %78, align 4, !tbaa !101
  br i1 %77, label %80, label %84

80:                                               ; preds = %74
  %81 = getelementptr inbounds nuw i8, ptr %67, i64 96
  %82 = load i32, ptr %81, align 8, !tbaa !102
  %83 = sub nsw i32 %79, %82
  br label %89

84:                                               ; preds = %74
  %85 = mul nsw i32 %79, %76
  %86 = getelementptr inbounds nuw i8, ptr %67, i64 96
  %87 = load i32, ptr %86, align 8, !tbaa !102
  %88 = sub nsw i32 %85, %87
  br label %89

89:                                               ; preds = %80, %84, %69
  %90 = phi i32 [ %73, %69 ], [ %83, %80 ], [ %88, %84 ]
  %91 = getelementptr inbounds nuw i8, ptr %63, i64 44
  %92 = load i32, ptr %91, align 4, !tbaa !101
  %93 = icmp sge i32 %90, %92
  %94 = xor i1 %93, true
  %95 = select i1 %94, i1 true, i1 %65
  br i1 %2, label %121, label %96

96:                                               ; preds = %89
  %97 = getelementptr inbounds nuw i8, ptr %63, i64 72
  %98 = load ptr, ptr %97, align 8, !tbaa !103
  %99 = load ptr, ptr %6, align 8, !tbaa !103
  %100 = icmp eq ptr %98, %99
  br i1 %100, label %121, label %101

101:                                              ; preds = %96
  %102 = icmp eq i32 %92, 0
  br i1 %102, label %103, label %121

103:                                              ; preds = %101
  %104 = icmp slt i32 %62, 0
  br i1 %104, label %109, label %105

105:                                              ; preds = %103
  %106 = zext nneg i32 %62 to i64
  %107 = getelementptr inbounds nuw [256 x i8], ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2180), i64 0, i64 %106
  %108 = load i8, ptr %107, align 1, !tbaa !104
  br label %117

109:                                              ; preds = %103
  %110 = tail call i32 @halide_current_thread_id() #5
  %111 = mul i32 %110, -1640531535
  %112 = lshr i32 %111, 24
  %113 = zext nneg i32 %112 to i64
  %114 = getelementptr inbounds nuw [256 x i8], ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2180), i64 0, i64 %113
  %115 = load i8, ptr %114, align 1, !tbaa !104
  %116 = add i8 %115, 1
  store i8 %116, ptr %114, align 1, !tbaa !104
  br label %117

117:                                              ; preds = %105, %109
  %118 = phi i8 [ %116, %109 ], [ %108, %105 ]
  %119 = phi i32 [ %112, %109 ], [ %62, %105 ]
  %120 = icmp ult i8 %118, 2
  br label %121

121:                                              ; preds = %89, %117, %101, %96
  %122 = phi i1 [ true, %96 ], [ %120, %117 ], [ false, %101 ], [ true, %89 ]
  %123 = phi i32 [ %62, %96 ], [ %119, %117 ], [ %62, %101 ], [ %62, %89 ]
  %124 = getelementptr inbounds nuw i8, ptr %63, i64 48
  %125 = load i8, ptr %124, align 8, !tbaa !105, !range !23, !noundef !24
  %126 = trunc nuw i8 %125 to i1
  br i1 %126, label %127, label %131

127:                                              ; preds = %121
  %128 = getelementptr inbounds nuw i8, ptr %63, i64 112
  %129 = load i32, ptr %128, align 8, !tbaa !100
  %130 = icmp eq i32 %129, 0
  br label %131

131:                                              ; preds = %127, %121
  %132 = phi i1 [ true, %121 ], [ %130, %127 ]
  %133 = select i1 %93, i1 %122, i1 false
  %134 = select i1 %133, i1 %132, i1 false
  br i1 %134, label %135, label %157

135:                                              ; preds = %131
  %136 = getelementptr inbounds nuw i8, ptr %63, i64 120
  %137 = getelementptr inbounds nuw i8, ptr %63, i64 32
  %138 = load i32, ptr %136, align 8, !tbaa !106
  %139 = load i32, ptr %137, align 8, !tbaa !107
  %140 = icmp slt i32 %138, %139
  br i1 %140, label %141, label %169

141:                                              ; preds = %135
  %142 = getelementptr inbounds nuw i8, ptr %63, i64 24
  br label %143

143:                                              ; preds = %141, %152
  %144 = phi i32 [ %138, %141 ], [ %154, %152 ]
  %145 = load ptr, ptr %142, align 8, !tbaa !108
  %146 = sext i32 %144 to i64
  %147 = getelementptr inbounds %struct.halide_semaphore_acquire_t, ptr %145, i64 %146
  %148 = load ptr, ptr %147, align 8, !tbaa !109
  %149 = getelementptr inbounds nuw i8, ptr %147, i64 8
  %150 = load i32, ptr %149, align 8, !tbaa !112
  %151 = tail call zeroext i1 @halide_default_semaphore_try_acquire(ptr noundef %148, i32 noundef %150) #7
  br i1 %151, label %152, label %157

152:                                              ; preds = %143
  %153 = load i32, ptr %136, align 8, !tbaa !106
  %154 = add nsw i32 %153, 1
  store i32 %154, ptr %136, align 8, !tbaa !106
  %155 = load i32, ptr %137, align 8, !tbaa !107
  %156 = icmp slt i32 %154, %155
  br i1 %156, label %143, label %169, !llvm.loop !113

157:                                              ; preds = %143, %131
  %158 = phi i1 [ %95, %131 ], [ true, %143 ]
  %159 = getelementptr inbounds nuw i8, ptr %63, i64 64
  %160 = load ptr, ptr %159, align 8, !tbaa !92
  %161 = icmp eq ptr %160, null
  br i1 %161, label %162, label %61

162:                                              ; preds = %157
  br i1 %2, label %165, label %163

163:                                              ; preds = %52, %57, %162
  %164 = phi i32 [ %123, %162 ], [ %8, %57 ], [ %8, %52 ]
  tail call void @_ZN6Halide7Runtime8Internal19worker_thread_stallEPNS1_4workE(ptr noundef nonnull %0) #7
  br label %50

165:                                              ; preds = %162
  br i1 %158, label %166, label %167

166:                                              ; preds = %165
  tail call void @_ZN6Halide7Runtime8Internal34worker_thread_blocked_on_semaphoreEv() #7
  br label %50

167:                                              ; preds = %54, %165
  %168 = phi i32 [ %123, %165 ], [ %8, %54 ]
  tail call void @_ZN6Halide7Runtime8Internal18worker_thread_idleEv() #7
  br label %50

169:                                              ; preds = %135, %152
  %170 = getelementptr inbounds nuw i8, ptr %63, i64 88
  %171 = getelementptr inbounds nuw i8, ptr %63, i64 44
  %172 = getelementptr inbounds nuw i8, ptr %63, i64 48
  store i32 0, ptr %136, align 8, !tbaa !106
  %173 = getelementptr inbounds nuw i8, ptr %63, i64 112
  %174 = load i32, ptr %173, align 8, !tbaa !100
  %175 = add nsw i32 %174, 1
  store i32 %175, ptr %173, align 8, !tbaa !100
  %176 = load ptr, ptr %170, align 8, !tbaa !95
  %177 = icmp eq ptr %176, null
  %178 = load i32, ptr %171, align 4, !tbaa !101
  br i1 %177, label %179, label %182

179:                                              ; preds = %169
  %180 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !99
  %181 = add nsw i32 %180, %178
  store i32 %181, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !99
  br label %186

182:                                              ; preds = %169
  %183 = getelementptr inbounds nuw i8, ptr %176, i64 96
  %184 = load i32, ptr %183, align 8, !tbaa !102
  %185 = add nsw i32 %184, %178
  store i32 %185, ptr %183, align 8, !tbaa !102
  br label %186

186:                                              ; preds = %182, %179
  %187 = load i8, ptr %172, align 8, !tbaa !105, !range !23, !noundef !24
  %188 = trunc nuw i8 %187 to i1
  br i1 %188, label %189, label %260

189:                                              ; preds = %186
  %190 = getelementptr inbounds nuw i8, ptr %63, i64 64
  %191 = load ptr, ptr %190, align 8, !tbaa !92
  store ptr %191, ptr %64, align 8, !tbaa !94
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %192 = getelementptr inbounds nuw i8, ptr %63, i64 40
  %193 = getelementptr inbounds nuw i8, ptr %63, i64 24
  %194 = getelementptr inbounds nuw i8, ptr %63, i64 104
  %195 = getelementptr inbounds nuw i8, ptr %63, i64 36
  %196 = getelementptr inbounds nuw i8, ptr %63, i64 8
  br label %197

197:                                              ; preds = %189, %237
  %198 = phi i32 [ 1, %189 ], [ 0, %237 ]
  %199 = phi i32 [ 0, %189 ], [ %245, %237 ]
  %200 = load i32, ptr %192, align 8, !tbaa !88
  %201 = sub nsw i32 %200, %199
  %202 = icmp sgt i32 %201, %198
  br i1 %202, label %203, label %234

203:                                              ; preds = %197
  %204 = load i32, ptr %136, align 8, !tbaa !106
  %205 = load i32, ptr %137, align 8, !tbaa !107
  br label %206

206:                                              ; preds = %203, %228
  %207 = phi i32 [ %229, %228 ], [ %200, %203 ]
  %208 = phi i32 [ %230, %228 ], [ %205, %203 ]
  %209 = phi i32 [ 0, %228 ], [ %204, %203 ]
  %210 = phi i32 [ %231, %228 ], [ %198, %203 ]
  %211 = icmp slt i32 %209, %208
  br i1 %211, label %212, label %228

212:                                              ; preds = %206, %221
  %213 = phi i32 [ %223, %221 ], [ %209, %206 ]
  %214 = load ptr, ptr %193, align 8, !tbaa !108
  %215 = sext i32 %213 to i64
  %216 = getelementptr inbounds %struct.halide_semaphore_acquire_t, ptr %214, i64 %215
  %217 = load ptr, ptr %216, align 8, !tbaa !109
  %218 = getelementptr inbounds nuw i8, ptr %216, i64 8
  %219 = load i32, ptr %218, align 8, !tbaa !112
  %220 = tail call zeroext i1 @halide_default_semaphore_try_acquire(ptr noundef %217, i32 noundef %219) #7
  br i1 %220, label %221, label %234

221:                                              ; preds = %212
  %222 = load i32, ptr %136, align 8, !tbaa !106
  %223 = add nsw i32 %222, 1
  store i32 %223, ptr %136, align 8, !tbaa !106
  %224 = load i32, ptr %137, align 8, !tbaa !107
  %225 = icmp slt i32 %223, %224
  br i1 %225, label %212, label %226, !llvm.loop !113

226:                                              ; preds = %221
  %227 = load i32, ptr %192, align 8, !tbaa !88
  br label %228

228:                                              ; preds = %226, %206
  %229 = phi i32 [ %227, %226 ], [ %207, %206 ]
  %230 = phi i32 [ %224, %226 ], [ %208, %206 ]
  store i32 0, ptr %136, align 8, !tbaa !106
  %231 = add nuw nsw i32 %210, 1
  %232 = sub nsw i32 %229, %199
  %233 = icmp sgt i32 %232, %231
  br i1 %233, label %206, label %237, !llvm.loop !114

234:                                              ; preds = %212, %197
  %235 = phi i32 [ %198, %197 ], [ %210, %212 ]
  %236 = icmp eq i32 %235, 0
  br i1 %236, label %247, label %237

237:                                              ; preds = %228, %234
  %238 = phi i32 [ %235, %234 ], [ %231, %228 ]
  %239 = load ptr, ptr %194, align 8, !tbaa !115
  %240 = load ptr, ptr %63, align 8, !tbaa !116
  %241 = load i32, ptr %195, align 4, !tbaa !117
  %242 = add nsw i32 %241, %199
  %243 = load ptr, ptr %196, align 8, !tbaa !118
  %244 = tail call i32 @halide_do_loop_task(ptr noundef %239, ptr noundef %240, i32 noundef %242, i32 noundef %238, ptr noundef %243, ptr noundef nonnull %63) #7
  %245 = add nuw nsw i32 %238, %199
  %246 = icmp eq i32 %244, 0
  br i1 %246, label %197, label %247, !llvm.loop !119

247:                                              ; preds = %234, %237
  %248 = phi i1 [ true, %234 ], [ false, %237 ]
  %249 = phi i32 [ 0, %234 ], [ %244, %237 ]
  %250 = phi i32 [ %199, %234 ], [ %245, %237 ]
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %251 = load i32, ptr %195, align 4, !tbaa !117
  %252 = add nsw i32 %251, %250
  store i32 %252, ptr %195, align 4, !tbaa !117
  %253 = load i32, ptr %192, align 8, !tbaa !88
  %254 = sub nsw i32 %253, %250
  store i32 %254, ptr %192, align 8, !tbaa !88
  br i1 %248, label %256, label %255

255:                                              ; preds = %247
  store i32 0, ptr %192, align 8, !tbaa !88
  br label %287

256:                                              ; preds = %247
  %257 = icmp sgt i32 %254, 0
  br i1 %257, label %258, label %326

258:                                              ; preds = %256
  %259 = load ptr, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8, !tbaa !90
  store ptr %259, ptr %190, align 8, !tbaa !92
  store ptr %63, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8, !tbaa !90
  br label %326

260:                                              ; preds = %186
  %261 = load ptr, ptr %63, align 8, !tbaa !12
  %262 = getelementptr inbounds nuw i8, ptr %63, i64 8
  %263 = load ptr, ptr %262, align 8, !tbaa !120
  %264 = getelementptr inbounds nuw i8, ptr %63, i64 36
  %265 = load i32, ptr %264, align 4, !tbaa !121
  %266 = getelementptr inbounds nuw i8, ptr %63, i64 40
  %267 = getelementptr inbounds nuw i8, ptr %63, i64 56
  %268 = load ptr, ptr %267, align 8, !tbaa !12
  %269 = getelementptr inbounds nuw i8, ptr %63, i64 104
  %270 = load ptr, ptr %269, align 8, !tbaa !12
  %271 = add nsw i32 %265, 1
  store i32 %271, ptr %264, align 4, !tbaa !117
  %272 = load i32, ptr %266, align 8, !tbaa !88
  %273 = add nsw i32 %272, -1
  store i32 %273, ptr %266, align 8, !tbaa !88
  %274 = icmp eq i32 %273, 0
  br i1 %274, label %275, label %278

275:                                              ; preds = %260
  %276 = getelementptr inbounds nuw i8, ptr %63, i64 64
  %277 = load ptr, ptr %276, align 8, !tbaa !92
  store ptr %277, ptr %64, align 8, !tbaa !94
  br label %278

278:                                              ; preds = %275, %260
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %279 = icmp eq ptr %268, null
  br i1 %279, label %282, label %280

280:                                              ; preds = %278
  %281 = tail call i32 @halide_do_task(ptr noundef %270, ptr noundef nonnull %268, i32 noundef %265, ptr noundef %263) #7
  br label %284

282:                                              ; preds = %278
  %283 = tail call i32 @halide_do_loop_task(ptr noundef %270, ptr noundef %261, i32 noundef %265, i32 noundef 1, ptr noundef %263, ptr noundef nonnull %63) #7
  br label %284

284:                                              ; preds = %280, %282
  %285 = phi i32 [ %281, %280 ], [ %283, %282 ]
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %286 = icmp eq i32 %285, 0
  br i1 %286, label %326, label %287

287:                                              ; preds = %255, %284
  %288 = phi i32 [ %249, %255 ], [ %285, %284 ]
  %289 = getelementptr inbounds nuw i8, ptr %63, i64 116
  store i32 %288, ptr %289, align 4, !tbaa !91
  %290 = getelementptr inbounds nuw i8, ptr %63, i64 80
  %291 = load i32, ptr %290, align 8, !tbaa !122
  %292 = icmp sgt i32 %291, 0
  br i1 %292, label %293, label %326

293:                                              ; preds = %287
  %294 = getelementptr inbounds nuw i8, ptr %63, i64 72
  %295 = load ptr, ptr %294, align 8, !tbaa !103
  %296 = zext nneg i32 %291 to i64
  %297 = and i64 %296, 1
  %298 = icmp eq i32 %291, 1
  br i1 %298, label %318, label %299

299:                                              ; preds = %293
  %300 = and i64 %296, 2147483646
  br label %301

301:                                              ; preds = %314, %299
  %302 = phi i64 [ 0, %299 ], [ %315, %314 ]
  %303 = phi i64 [ 0, %299 ], [ %316, %314 ]
  %304 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %295, i64 %302, i32 9
  %305 = load i32, ptr %304, align 4, !tbaa !91
  %306 = icmp eq i32 %305, 0
  br i1 %306, label %307, label %308

307:                                              ; preds = %301
  store i32 %288, ptr %304, align 4, !tbaa !91
  br label %308

308:                                              ; preds = %307, %301
  %309 = or disjoint i64 %302, 1
  %310 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %295, i64 %309, i32 9
  %311 = load i32, ptr %310, align 4, !tbaa !91
  %312 = icmp eq i32 %311, 0
  br i1 %312, label %313, label %314

313:                                              ; preds = %308
  store i32 %288, ptr %310, align 4, !tbaa !91
  br label %314

314:                                              ; preds = %313, %308
  %315 = add nuw nsw i64 %302, 2
  %316 = add i64 %303, 2
  %317 = icmp eq i64 %316, %300
  br i1 %317, label %318, label %301, !llvm.loop !123

318:                                              ; preds = %314, %293
  %319 = phi i64 [ 0, %293 ], [ %315, %314 ]
  %320 = icmp eq i64 %297, 0
  br i1 %320, label %326, label %321

321:                                              ; preds = %318
  %322 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %295, i64 %319, i32 9
  %323 = load i32, ptr %322, align 4, !tbaa !91
  %324 = icmp eq i32 %323, 0
  br i1 %324, label %325, label %326

325:                                              ; preds = %321
  store i32 %288, ptr %322, align 4, !tbaa !91
  br label %326

326:                                              ; preds = %318, %325, %321, %287, %258, %256, %284
  %327 = phi i8 [ 0, %284 ], [ 0, %256 ], [ 0, %258 ], [ 1, %287 ], [ 1, %321 ], [ 1, %325 ], [ 1, %318 ]
  %328 = load ptr, ptr %170, align 8, !tbaa !95
  %329 = icmp eq ptr %328, null
  %330 = load i32, ptr %171, align 4, !tbaa !101
  br i1 %329, label %331, label %334

331:                                              ; preds = %326
  %332 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !99
  %333 = sub nsw i32 %332, %330
  store i32 %333, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !99
  br label %338

334:                                              ; preds = %326
  %335 = getelementptr inbounds nuw i8, ptr %328, i64 96
  %336 = load i32, ptr %335, align 8, !tbaa !102
  %337 = sub nsw i32 %336, %330
  store i32 %337, ptr %335, align 8, !tbaa !102
  br label %338

338:                                              ; preds = %334, %331
  %339 = icmp eq i32 %330, 0
  br i1 %339, label %351, label %340

340:                                              ; preds = %338
  %341 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !87
  %342 = icmp eq i32 %341, 0
  br i1 %342, label %345, label %343

343:                                              ; preds = %340
  %344 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 88)) #7
  br label %345

345:                                              ; preds = %343, %340
  %346 = trunc nuw i8 %327 to i1
  %347 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4
  %348 = icmp ne i32 %347, 0
  %349 = select i1 %346, i1 true, i1 %348
  %350 = zext i1 %349 to i8
  br label %351

351:                                              ; preds = %345, %338
  %352 = phi i8 [ %350, %345 ], [ %327, %338 ]
  %353 = load i32, ptr %173, align 8, !tbaa !100
  %354 = add nsw i32 %353, -1
  store i32 %354, ptr %173, align 8, !tbaa !100
  %355 = trunc nuw i8 %352 to i1
  br i1 %355, label %380, label %356

356:                                              ; preds = %351
  %357 = icmp eq i32 %354, 0
  br i1 %357, label %358, label %370

358:                                              ; preds = %356
  %359 = getelementptr inbounds nuw i8, ptr %63, i64 40
  %360 = load i32, ptr %359, align 8, !tbaa !88
  %361 = icmp eq i32 %360, 0
  br i1 %361, label %366, label %362

362:                                              ; preds = %358
  %363 = getelementptr inbounds nuw i8, ptr %63, i64 116
  %364 = load i32, ptr %363, align 4, !tbaa !91
  %365 = icmp eq i32 %364, 0
  br i1 %365, label %370, label %366

366:                                              ; preds = %362, %358
  %367 = getelementptr inbounds nuw i8, ptr %63, i64 124
  %368 = load i8, ptr %367, align 4, !tbaa !78, !range !23, !noundef !24
  %369 = trunc nuw i8 %368 to i1
  br i1 %369, label %380, label %370

370:                                              ; preds = %366, %362, %356
  %371 = load i8, ptr %172, align 8, !tbaa !105, !range !23, !noundef !24
  %372 = trunc nuw i8 %371 to i1
  br i1 %372, label %373, label %50

373:                                              ; preds = %370
  %374 = getelementptr inbounds nuw i8, ptr %63, i64 40
  %375 = load i32, ptr %374, align 8, !tbaa !88
  %376 = icmp sgt i32 %375, 0
  %377 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4
  %378 = icmp ne i32 %377, 0
  %379 = select i1 %376, i1 %378, i1 false
  br i1 %379, label %380, label %50

380:                                              ; preds = %373, %366, %351
  %381 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72)) #7
  br label %50

382:                                              ; preds = %9, %15
  %383 = icmp sgt i32 %8, -1
  br i1 %383, label %384, label %389

384:                                              ; preds = %382
  %385 = zext nneg i32 %8 to i64
  %386 = getelementptr inbounds nuw [256 x i8], ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2180), i64 0, i64 %385
  %387 = load i8, ptr %386, align 1, !tbaa !104
  %388 = add i8 %387, -1
  store i8 %388, ptr %386, align 1, !tbaa !104
  br label %389

389:                                              ; preds = %384, %382
  ret void
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_do_loop_task(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4, ptr noundef %5) local_unnamed_addr #0 {
  %7 = load ptr, ptr @_ZN6Halide7Runtime8Internal19custom_do_loop_taskE, align 8, !tbaa !12
  %8 = tail call noundef i32 %7(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4, ptr noundef %5) #5
  ret i32 %8
}

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3

; Function Attrs: mustprogress nounwind
define weak i32 @halide_do_task(ptr noundef %0, ptr noundef %1, i32 noundef %2, ptr noundef %3) local_unnamed_addr #0 {
  %5 = load ptr, ptr @_ZN6Halide7Runtime8Internal14custom_do_taskE, align 8, !tbaa !12
  %6 = tail call noundef i32 %5(ptr noundef %0, ptr noundef %1, i32 noundef %2, ptr noundef %3) #5
  ret i32 %6
}

; Function Attrs: mustprogress nounwind
define weak void @_ZN6Halide7Runtime8Internal13worker_threadEPv(ptr noundef %0) #0 {
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  tail call void @_ZN6Halide7Runtime8Internal28worker_thread_already_lockedEPNS1_4workE(ptr noundef %0) #7
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  ret void
}

; Function Attrs: mustprogress nounwind
define weak noundef i32 @_ZN6Halide7Runtime8Internal27enqueue_work_already_lockedEiPNS1_4workES3_(i32 noundef %0, ptr noundef %1, ptr noundef %2) local_unnamed_addr #0 {
  %4 = load i8, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2169), align 1, !tbaa !124, !range !23, !noundef !24
  %5 = trunc nuw i8 %4 to i1
  br i1 %5, label %36, label %6

6:                                                ; preds = %3, %23
  %7 = phi i64 [ %24, %23 ], [ 12, %3 ]
  %8 = getelementptr inbounds nuw i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 %7
  %9 = load i8, ptr %8, align 4, !tbaa !104
  %10 = icmp eq i8 %9, 0
  br i1 %10, label %11, label %26

11:                                               ; preds = %6
  %12 = getelementptr inbounds i8, ptr getelementptr inbounds (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 1), i64 %7
  %13 = load i8, ptr %12, align 1, !tbaa !104
  %14 = icmp eq i8 %13, 0
  br i1 %14, label %15, label %26

15:                                               ; preds = %11
  %16 = getelementptr inbounds i8, ptr getelementptr inbounds (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2), i64 %7
  %17 = load i8, ptr %16, align 2, !tbaa !104
  %18 = icmp eq i8 %17, 0
  br i1 %18, label %19, label %26

19:                                               ; preds = %15
  %20 = getelementptr inbounds i8, ptr getelementptr inbounds (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 3), i64 %7
  %21 = load i8, ptr %20, align 1, !tbaa !104
  %22 = icmp eq i8 %21, 0
  br i1 %22, label %23, label %26

23:                                               ; preds = %19
  %24 = add nuw nsw i64 %7, 4
  %25 = icmp eq i64 %24, 2440
  br i1 %25, label %27, label %6, !llvm.loop !125

26:                                               ; preds = %19, %15, %11, %6
  tail call void @halide_print(ptr noundef null, ptr noundef nonnull @.str.6) #5
  tail call void @abort() #5
  br label %27

27:                                               ; preds = %23, %26
  %28 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !126
  %29 = icmp eq i32 %28, 0
  br i1 %29, label %30, label %32

30:                                               ; preds = %27
  %31 = tail call noundef i32 @_ZN6Halide7Runtime8Internal27default_desired_num_threadsEv() #7
  br label %32

32:                                               ; preds = %30, %27
  %33 = phi i32 [ %31, %30 ], [ %28, %27 ]
  %34 = tail call i32 @llvm.smax.i32(i32 %33, i32 1)
  %35 = tail call i32 @llvm.umin.i32(i32 %34, i32 256)
  store i32 %35, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !126
  store i8 1, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2169), align 1, !tbaa !124
  br label %36

36:                                               ; preds = %32, %3
  %37 = icmp sgt i32 %0, 0
  br i1 %37, label %38, label %46

38:                                               ; preds = %36
  %39 = zext nneg i32 %0 to i64
  br label %48

40:                                               ; preds = %75
  %41 = trunc nuw i8 %65 to i1
  %42 = trunc nuw i8 %61 to i1
  %43 = select i1 %41, i1 true, i1 %42
  %44 = freeze i1 %43
  %45 = icmp eq ptr %2, null
  br i1 %45, label %79, label %119

46:                                               ; preds = %36
  %47 = icmp eq ptr %2, null
  br i1 %47, label %82, label %154

48:                                               ; preds = %38, %75
  %49 = phi i64 [ 0, %38 ], [ %77, %75 ]
  %50 = phi i32 [ 0, %38 ], [ %59, %75 ]
  %51 = phi i8 [ 0, %38 ], [ %61, %75 ]
  %52 = phi i8 [ 0, %38 ], [ %65, %75 ]
  %53 = phi i1 [ false, %38 ], [ %60, %75 ]
  %54 = phi i32 [ -1, %38 ], [ %76, %75 ]
  %55 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %1, i64 %49
  %56 = getelementptr inbounds nuw i8, ptr %55, i64 44
  %57 = load i32, ptr %56, align 4, !tbaa !101
  %58 = icmp eq i32 %57, 0
  %59 = add nsw i32 %57, %50
  %60 = select i1 %58, i1 true, i1 %53
  %61 = select i1 %58, i8 %51, i8 1
  %62 = getelementptr inbounds nuw i8, ptr %55, i64 32
  %63 = load i32, ptr %62, align 8, !tbaa !107
  %64 = icmp eq i32 %63, 0
  %65 = select i1 %64, i8 %52, i8 1
  %66 = getelementptr inbounds nuw i8, ptr %55, i64 48
  %67 = load i8, ptr %66, align 8, !tbaa !105, !range !23, !noundef !24
  %68 = trunc nuw i8 %67 to i1
  br i1 %68, label %69, label %71

69:                                               ; preds = %48
  %70 = add nsw i32 %54, 1
  br label %75

71:                                               ; preds = %48
  %72 = getelementptr inbounds nuw i8, ptr %55, i64 40
  %73 = load i32, ptr %72, align 8, !tbaa !88
  %74 = add nsw i32 %73, %54
  br label %75

75:                                               ; preds = %69, %71
  %76 = phi i32 [ %70, %69 ], [ %74, %71 ]
  %77 = add nuw nsw i64 %49, 1
  %78 = icmp eq i64 %77, %39
  br i1 %78, label %40, label %48, !llvm.loop !127

79:                                               ; preds = %40
  %80 = add nsw i32 %59, 1
  %81 = select i1 %44, i32 %80, i32 %59
  br label %82

82:                                               ; preds = %79, %46
  %83 = phi i32 [ 1, %46 ], [ %80, %79 ]
  %84 = phi i32 [ -1, %46 ], [ %76, %79 ]
  %85 = phi i1 [ false, %46 ], [ %60, %79 ]
  %86 = phi i1 [ false, %46 ], [ %44, %79 ]
  %87 = phi i32 [ 0, %46 ], [ %59, %79 ]
  %88 = phi i32 [ 0, %46 ], [ %81, %79 ]
  %89 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !128
  %90 = add nsw i32 %89, %88
  store i32 %90, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !128
  %91 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !98
  %92 = icmp slt i32 %91, 256
  br i1 %92, label %93, label %115

93:                                               ; preds = %82, %106
  %94 = phi i32 [ %111, %106 ], [ %91, %82 ]
  %95 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !126
  %96 = add nsw i32 %95, -1
  %97 = icmp slt i32 %94, %96
  br i1 %97, label %106, label %98

98:                                               ; preds = %93
  %99 = add nsw i32 %94, 1
  %100 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !99
  %101 = sub nsw i32 %99, %100
  %102 = icmp slt i32 %101, %88
  %103 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8
  %104 = icmp slt i32 %99, %103
  %105 = select i1 %102, i1 true, i1 %104
  br i1 %105, label %106, label %115

106:                                              ; preds = %98, %93
  %107 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !85
  %108 = add nsw i32 %107, 1
  store i32 %108, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !85
  %109 = tail call ptr @halide_spawn_thread(ptr noundef nonnull @_ZN6Halide7Runtime8Internal13worker_threadEPv, ptr noundef null) #7
  %110 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !98
  %111 = add nsw i32 %110, 1
  store i32 %111, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !98
  %112 = sext i32 %110 to i64
  %113 = getelementptr inbounds [256 x ptr], ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 120), i64 0, i64 %112
  store ptr %109, ptr %113, align 8, !tbaa !129
  %114 = icmp slt i32 %110, 255
  br i1 %114, label %93, label %115, !llvm.loop !131

115:                                              ; preds = %106, %98, %82
  br i1 %86, label %116, label %124

116:                                              ; preds = %115
  %117 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !99
  %118 = add nsw i32 %117, 1
  store i32 %118, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !99
  br label %124

119:                                              ; preds = %40
  br i1 %44, label %120, label %124

120:                                              ; preds = %119
  %121 = getelementptr inbounds nuw i8, ptr %2, i64 96
  %122 = load i32, ptr %121, align 8, !tbaa !102
  %123 = add nsw i32 %122, 1
  store i32 %123, ptr %121, align 8, !tbaa !102
  br label %124

124:                                              ; preds = %120, %119, %116, %115
  %125 = phi i1 [ true, %116 ], [ true, %115 ], [ false, %120 ], [ false, %119 ]
  %126 = phi i1 [ true, %116 ], [ false, %115 ], [ true, %120 ], [ false, %119 ]
  %127 = phi i1 [ %85, %116 ], [ %85, %115 ], [ %60, %120 ], [ %60, %119 ]
  %128 = phi i32 [ %84, %116 ], [ %84, %115 ], [ %76, %120 ], [ %76, %119 ]
  %129 = phi i32 [ %83, %116 ], [ %87, %115 ], [ 0, %120 ], [ 0, %119 ]
  br i1 %37, label %130, label %154

130:                                              ; preds = %124
  %131 = load ptr, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8
  %132 = zext nneg i32 %0 to i64
  %133 = and i64 %132, 3
  %134 = icmp eq i64 %133, 0
  br i1 %134, label %147, label %135

135:                                              ; preds = %130, %135
  %136 = phi i64 [ %139, %135 ], [ %132, %130 ]
  %137 = phi ptr [ %140, %135 ], [ %131, %130 ]
  %138 = phi i64 [ %145, %135 ], [ 0, %130 ]
  %139 = add nsw i64 %136, -1
  %140 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %1, i64 %139
  %141 = getelementptr inbounds nuw i8, ptr %140, i64 64
  store ptr %137, ptr %141, align 8, !tbaa !92
  %142 = getelementptr inbounds nuw i8, ptr %140, i64 72
  store ptr %1, ptr %142, align 8, !tbaa !103
  %143 = getelementptr inbounds nuw i8, ptr %140, i64 80
  store i32 %0, ptr %143, align 8, !tbaa !122
  %144 = getelementptr inbounds nuw i8, ptr %140, i64 96
  store i32 0, ptr %144, align 8, !tbaa !102
  %145 = add i64 %138, 1
  %146 = icmp eq i64 %145, %133
  br i1 %146, label %147, label %135, !llvm.loop !132

147:                                              ; preds = %135, %130
  %148 = phi i64 [ %132, %130 ], [ %139, %135 ]
  %149 = phi ptr [ %131, %130 ], [ %140, %135 ]
  %150 = phi ptr [ poison, %130 ], [ %140, %135 ]
  %151 = icmp ult i32 %0, 4
  br i1 %151, label %152, label %173

152:                                              ; preds = %173, %147
  %153 = phi ptr [ %150, %147 ], [ %195, %173 ]
  store ptr %153, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 16), align 8, !tbaa !90
  br label %154

154:                                              ; preds = %46, %152, %124
  %155 = phi i32 [ %129, %152 ], [ %129, %124 ], [ 0, %46 ]
  %156 = phi i32 [ %128, %152 ], [ %128, %124 ], [ -1, %46 ]
  %157 = phi i1 [ %127, %152 ], [ %127, %124 ], [ false, %46 ]
  %158 = phi i1 [ %126, %152 ], [ %126, %124 ], [ false, %46 ]
  %159 = phi i1 [ %125, %152 ], [ %125, %124 ], [ false, %46 ]
  %160 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !71
  %161 = icmp ne i32 %160, 0
  %162 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 104), align 8
  %163 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8
  %164 = icmp slt i32 %162, %163
  %165 = select i1 %161, i1 true, i1 %164
  %166 = icmp sgt i32 %156, %162
  %167 = select i1 %165, i1 true, i1 %166
  %168 = select i1 %167, i32 %163, i32 %156
  store i32 %168, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 32), align 8, !tbaa !86
  %169 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 48), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 40)) #7
  %170 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 32), align 8, !tbaa !86
  %171 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 28), align 4, !tbaa !85
  %172 = icmp sgt i32 %170, %171
  br i1 %172, label %201, label %205

173:                                              ; preds = %147, %173
  %174 = phi i64 [ %194, %173 ], [ %148, %147 ]
  %175 = phi ptr [ %195, %173 ], [ %149, %147 ]
  %176 = getelementptr %"struct.Halide::Runtime::Internal::work", ptr %1, i64 %174
  %177 = getelementptr i8, ptr %176, i64 -128
  %178 = getelementptr i8, ptr %176, i64 -64
  store ptr %175, ptr %178, align 8, !tbaa !92
  %179 = getelementptr i8, ptr %176, i64 -56
  store ptr %1, ptr %179, align 8, !tbaa !103
  %180 = getelementptr i8, ptr %176, i64 -48
  store i32 %0, ptr %180, align 8, !tbaa !122
  %181 = getelementptr i8, ptr %176, i64 -32
  store i32 0, ptr %181, align 8, !tbaa !102
  %182 = getelementptr %"struct.Halide::Runtime::Internal::work", ptr %1, i64 %174
  %183 = getelementptr i8, ptr %182, i64 -256
  %184 = getelementptr i8, ptr %182, i64 -192
  store ptr %177, ptr %184, align 8, !tbaa !92
  %185 = getelementptr i8, ptr %182, i64 -184
  store ptr %1, ptr %185, align 8, !tbaa !103
  %186 = getelementptr i8, ptr %182, i64 -176
  store i32 %0, ptr %186, align 8, !tbaa !122
  %187 = getelementptr i8, ptr %182, i64 -160
  store i32 0, ptr %187, align 8, !tbaa !102
  %188 = add nsw i64 %174, -3
  %189 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %1, i64 %188
  %190 = getelementptr inbounds nuw i8, ptr %189, i64 64
  store ptr %183, ptr %190, align 8, !tbaa !92
  %191 = getelementptr inbounds nuw i8, ptr %189, i64 72
  store ptr %1, ptr %191, align 8, !tbaa !103
  %192 = getelementptr inbounds nuw i8, ptr %189, i64 80
  store i32 %0, ptr %192, align 8, !tbaa !122
  %193 = getelementptr inbounds nuw i8, ptr %189, i64 96
  store i32 0, ptr %193, align 8, !tbaa !102
  %194 = add nsw i64 %174, -4
  %195 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %1, i64 %194
  %196 = getelementptr inbounds nuw i8, ptr %195, i64 64
  store ptr %189, ptr %196, align 8, !tbaa !92
  %197 = getelementptr inbounds nuw i8, ptr %195, i64 72
  store ptr %1, ptr %197, align 8, !tbaa !103
  %198 = getelementptr inbounds nuw i8, ptr %195, i64 80
  store i32 %0, ptr %198, align 8, !tbaa !122
  %199 = getelementptr inbounds nuw i8, ptr %195, i64 96
  store i32 0, ptr %199, align 8, !tbaa !102
  %200 = icmp samesign ugt i64 %188, 1
  br i1 %200, label %173, label %152, !llvm.loop !134

201:                                              ; preds = %154
  %202 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 64), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 56)) #7
  br i1 %157, label %203, label %205

203:                                              ; preds = %201
  %204 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72)) #7
  br label %205

205:                                              ; preds = %201, %203, %154
  %206 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !87
  %207 = icmp eq i32 %206, 0
  br i1 %207, label %210, label %208

208:                                              ; preds = %205
  %209 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 88)) #7
  br label %210

210:                                              ; preds = %208, %205
  br i1 %158, label %211, label %219

211:                                              ; preds = %210
  br i1 %159, label %216, label %212

212:                                              ; preds = %211
  %213 = getelementptr inbounds nuw i8, ptr %2, i64 96
  %214 = load i32, ptr %213, align 8, !tbaa !102
  %215 = add nsw i32 %214, -1
  store i32 %215, ptr %213, align 8, !tbaa !102
  br label %219

216:                                              ; preds = %211
  %217 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !99
  %218 = add nsw i32 %217, -1
  store i32 %218, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2172), align 4, !tbaa !99
  br label %219

219:                                              ; preds = %212, %216, %210
  ret i32 %155
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_default_do_task(ptr noundef %0, ptr noundef %1, i32 noundef %2, ptr noundef %3) #0 {
  %5 = tail call noundef i32 %1(ptr noundef %0, i32 noundef %2, ptr noundef %3) #5
  ret i32 %5
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_default_do_loop_task(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4, ptr noundef %5) #0 {
  %7 = tail call noundef i32 %1(ptr noundef %0, i32 noundef %2, i32 noundef %3, ptr noundef %4, ptr noundef %5) #5
  ret i32 %7
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_default_do_par_for(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4) #0 {
  %6 = alloca %"struct.Halide::Runtime::Internal::work", align 8
  %7 = icmp slt i32 %3, 1
  br i1 %7, label %30, label %8

8:                                                ; preds = %5
  call void @llvm.lifetime.start.p0(i64 128, ptr nonnull %6) #6
  store ptr null, ptr %6, align 8, !tbaa !116
  %9 = getelementptr inbounds nuw i8, ptr %6, i64 36
  store i32 %2, ptr %9, align 4, !tbaa !117
  %10 = getelementptr inbounds nuw i8, ptr %6, i64 40
  store i32 %3, ptr %10, align 8, !tbaa !88
  %11 = getelementptr inbounds nuw i8, ptr %6, i64 48
  store i8 0, ptr %11, align 8, !tbaa !105
  %12 = getelementptr inbounds nuw i8, ptr %6, i64 24
  store ptr null, ptr %12, align 8, !tbaa !108
  %13 = getelementptr inbounds nuw i8, ptr %6, i64 32
  store i32 0, ptr %13, align 8, !tbaa !107
  %14 = getelementptr inbounds nuw i8, ptr %6, i64 8
  store ptr %4, ptr %14, align 8, !tbaa !118
  %15 = getelementptr inbounds nuw i8, ptr %6, i64 44
  store i32 0, ptr %15, align 4, !tbaa !101
  %16 = getelementptr inbounds nuw i8, ptr %6, i64 16
  store ptr null, ptr %16, align 8, !tbaa !135
  %17 = getelementptr inbounds nuw i8, ptr %6, i64 56
  store ptr %1, ptr %17, align 8, !tbaa !136
  %18 = getelementptr inbounds nuw i8, ptr %6, i64 104
  store ptr %0, ptr %18, align 8, !tbaa !115
  %19 = getelementptr inbounds nuw i8, ptr %6, i64 116
  store i32 0, ptr %19, align 4, !tbaa !91
  %20 = getelementptr inbounds nuw i8, ptr %6, i64 112
  store i32 0, ptr %20, align 8, !tbaa !100
  %21 = getelementptr inbounds nuw i8, ptr %6, i64 120
  store i32 0, ptr %21, align 8, !tbaa !106
  %22 = getelementptr inbounds nuw i8, ptr %6, i64 124
  store i8 0, ptr %22, align 4, !tbaa !78
  %23 = getelementptr inbounds nuw i8, ptr %6, i64 72
  store ptr %6, ptr %23, align 8, !tbaa !103
  %24 = getelementptr inbounds nuw i8, ptr %6, i64 80
  store i32 0, ptr %24, align 8, !tbaa !122
  %25 = getelementptr inbounds nuw i8, ptr %6, i64 88
  store ptr null, ptr %25, align 8, !tbaa !95
  call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %26 = call noundef i32 @_ZN6Halide7Runtime8Internal27enqueue_work_already_lockedEiPNS1_4workES3_(i32 noundef 1, ptr noundef nonnull %6, ptr noundef null) #7
  call void @_ZN6Halide7Runtime8Internal28worker_thread_already_lockedEPNS1_4workE(ptr noundef nonnull %6) #7
  %27 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !128
  %28 = sub nsw i32 %27, %26
  store i32 %28, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !128
  call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %29 = load i32, ptr %19, align 4, !tbaa !91
  call void @llvm.lifetime.end.p0(i64 128, ptr nonnull %6) #6
  br label %30

30:                                               ; preds = %5, %8
  %31 = phi i32 [ %29, %8 ], [ 0, %5 ]
  ret i32 %31
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_default_do_parallel_tasks(ptr noundef %0, i32 noundef %1, ptr noundef %2, ptr noundef %3) #0 {
  %5 = sext i32 %1 to i64
  %6 = shl nsw i64 %5, 7
  %7 = alloca i8, i64 %6, align 16
  %8 = icmp sgt i32 %1, 0
  br i1 %8, label %9, label %54

9:                                                ; preds = %4
  %10 = zext nneg i32 %1 to i64
  br label %13

11:                                               ; preds = %31
  %12 = icmp eq i32 %32, 0
  br i1 %12, label %54, label %35

13:                                               ; preds = %9, %31
  %14 = phi i64 [ 0, %9 ], [ %33, %31 ]
  %15 = phi i32 [ 0, %9 ], [ %32, %31 ]
  %16 = getelementptr inbounds nuw %struct.halide_parallel_task_t, ptr %2, i64 %14
  %17 = getelementptr inbounds nuw i8, ptr %16, i64 40
  %18 = load i32, ptr %17, align 8, !tbaa !137
  %19 = icmp slt i32 %18, 1
  br i1 %19, label %31, label %20

20:                                               ; preds = %13
  %21 = add nsw i32 %15, 1
  %22 = sext i32 %15 to i64
  %23 = getelementptr inbounds %"struct.Halide::Runtime::Internal::work", ptr %7, i64 %22
  call void @llvm.memcpy.p0.p0.i64(ptr noundef nonnull align 16 dereferenceable(56) %23, ptr noundef nonnull align 8 dereferenceable(56) %16, i64 56, i1 false), !tbaa.struct !138
  %24 = getelementptr inbounds nuw i8, ptr %23, i64 56
  store ptr null, ptr %24, align 8, !tbaa !136
  %25 = getelementptr inbounds nuw i8, ptr %23, i64 104
  store ptr %0, ptr %25, align 8, !tbaa !115
  %26 = getelementptr inbounds nuw i8, ptr %23, i64 116
  store i32 0, ptr %26, align 4, !tbaa !91
  %27 = getelementptr inbounds nuw i8, ptr %23, i64 112
  store i32 0, ptr %27, align 16, !tbaa !100
  %28 = getelementptr inbounds nuw i8, ptr %23, i64 120
  store i32 0, ptr %28, align 8, !tbaa !106
  %29 = getelementptr inbounds nuw i8, ptr %23, i64 124
  store i8 0, ptr %29, align 4, !tbaa !78
  %30 = getelementptr inbounds nuw i8, ptr %23, i64 88
  store ptr %3, ptr %30, align 8, !tbaa !95
  br label %31

31:                                               ; preds = %13, %20
  %32 = phi i32 [ %15, %13 ], [ %21, %20 ]
  %33 = add nuw nsw i64 %14, 1
  %34 = icmp eq i64 %33, %10
  br i1 %34, label %11, label %13, !llvm.loop !141

35:                                               ; preds = %11
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %36 = call noundef i32 @_ZN6Halide7Runtime8Internal27enqueue_work_already_lockedEiPNS1_4workES3_(i32 noundef %32, ptr noundef nonnull %7, ptr noundef %3) #7
  %37 = icmp sgt i32 %32, 0
  br i1 %37, label %38, label %40

38:                                               ; preds = %35
  %39 = zext nneg i32 %32 to i64
  br label %44

40:                                               ; preds = %44, %35
  %41 = phi i32 [ 0, %35 ], [ %51, %44 ]
  %42 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !128
  %43 = sub nsw i32 %42, %36
  store i32 %43, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2176), align 8, !tbaa !128
  call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %54

44:                                               ; preds = %38, %44
  %45 = phi i64 [ 0, %38 ], [ %52, %44 ]
  %46 = phi i32 [ 0, %38 ], [ %51, %44 ]
  %47 = getelementptr inbounds nuw %"struct.Halide::Runtime::Internal::work", ptr %7, i64 %45
  call void @_ZN6Halide7Runtime8Internal28worker_thread_already_lockedEPNS1_4workE(ptr noundef nonnull %47) #7
  %48 = getelementptr inbounds nuw i8, ptr %47, i64 116
  %49 = load i32, ptr %48, align 4, !tbaa !91
  %50 = icmp eq i32 %49, 0
  %51 = select i1 %50, i32 %46, i32 %49
  %52 = add nuw nsw i64 %45, 1
  %53 = icmp eq i64 %52, %39
  br i1 %53, label %40, label %44, !llvm.loop !142

54:                                               ; preds = %4, %11, %40
  %55 = phi i32 [ %41, %40 ], [ 0, %11 ], [ 0, %4 ]
  ret i32 %55
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_default_semaphore_init(ptr noundef %0, i32 noundef %1) #0 {
  store atomic i32 %1, ptr %0 release, align 4
  ret i32 %1
}

; Function Attrs: mustprogress nounwind
define weak zeroext i1 @halide_default_semaphore_try_acquire(ptr noundef %0, i32 noundef %1) #0 {
  %3 = icmp eq i32 %1, 0
  br i1 %3, label %17, label %4

4:                                                ; preds = %2
  %5 = load atomic i32, ptr %0 acquire, align 4
  %6 = sub nsw i32 %5, %1
  %7 = icmp sgt i32 %6, -1
  br i1 %7, label %8, label %17

8:                                                ; preds = %4, %8
  %9 = phi i32 [ %14, %8 ], [ %6, %4 ]
  %10 = phi i32 [ %13, %8 ], [ %5, %4 ]
  %11 = cmpxchg weak ptr %0, i32 %10, i32 %9 acq_rel monotonic, align 4
  %12 = extractvalue { i32, i1 } %11, 1
  %13 = extractvalue { i32, i1 } %11, 0
  %14 = sub nsw i32 %13, %1
  %15 = icmp slt i32 %14, 0
  %16 = select i1 %12, i1 true, i1 %15
  br i1 %16, label %17, label %8

17:                                               ; preds = %8, %4, %2
  %18 = phi i1 [ true, %2 ], [ false, %4 ], [ %12, %8 ]
  ret i1 %18
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_default_semaphore_release(ptr noundef %0, i32 noundef %1) #0 {
  %3 = atomicrmw add ptr %0, i32 %1 acq_rel, align 4
  %4 = icmp eq i32 %1, 0
  br i1 %4, label %16, label %5

5:                                                ; preds = %2
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %6 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 112), align 8, !tbaa !87
  %7 = icmp eq i32 %6, 0
  br i1 %7, label %10, label %8

8:                                                ; preds = %5
  %9 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 88)) #7
  br label %10

10:                                               ; preds = %8, %5
  %11 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 108), align 4, !tbaa !71
  %12 = icmp eq i32 %11, 0
  br i1 %12, label %15, label %13

13:                                               ; preds = %10
  %14 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72)) #7
  br label %15

15:                                               ; preds = %13, %10
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %16

16:                                               ; preds = %15, %2
  %17 = add nsw i32 %3, %1
  ret i32 %17
}

; Function Attrs: mustprogress nounwind
define weak void @halide_thread_pool_cleanup() #0 {
  tail call void @halide_shutdown_thread_pool() #7
  ret void
}

; Function Attrs: mustprogress nounwind
define weak void @halide_shutdown_thread_pool() local_unnamed_addr #0 {
  %1 = load i8, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2169), align 1, !tbaa !124, !range !23, !noundef !24
  %2 = trunc nuw i8 %1 to i1
  br i1 %2, label %3, label %20

3:                                                ; preds = %0
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  store i8 1, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 2168), align 8, !tbaa !89
  %4 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 80), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 72)) #7
  %5 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 48), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 40)) #7
  %6 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 64), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 56)) #7
  %7 = atomicrmw add ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 96), i64 1 acq_rel, align 8
  tail call void @halide_cond_broadcast(ptr noundef nonnull align 8 dereferenceable(16) getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 88)) #7
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %8 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !98
  %9 = icmp sgt i32 %8, 0
  br i1 %9, label %12, label %10

10:                                               ; preds = %12, %3
  %11 = tail call ptr @memset(ptr noundef nonnull getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 12), i32 noundef 0, i64 noundef 2428) #5
  br label %20

12:                                               ; preds = %3, %12
  %13 = phi i64 [ %16, %12 ], [ 0, %3 ]
  %14 = getelementptr inbounds nuw [256 x ptr], ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 120), i64 0, i64 %13
  %15 = load ptr, ptr %14, align 8, !tbaa !129
  tail call void @halide_join_thread(ptr noundef %15) #7
  %16 = add nuw nsw i64 %13, 1
  %17 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 24), align 8, !tbaa !98
  %18 = sext i32 %17 to i64
  %19 = icmp slt i64 %16, %18
  br i1 %19, label %12, label %10, !llvm.loop !143

20:                                               ; preds = %10, %0
  ret void
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_set_num_threads(i32 noundef %0) local_unnamed_addr #0 {
  %2 = icmp slt i32 %0, 0
  br i1 %2, label %3, label %4

3:                                                ; preds = %1
  tail call void @halide_error(ptr noundef null, ptr noundef nonnull @.str.3) #5
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  br label %8

4:                                                ; preds = %1
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %5 = icmp eq i32 %0, 0
  br i1 %5, label %6, label %8

6:                                                ; preds = %4
  %7 = tail call noundef i32 @_ZN6Halide7Runtime8Internal27default_desired_num_threadsEv() #7
  br label %8

8:                                                ; preds = %3, %6, %4
  %9 = phi i32 [ %7, %6 ], [ %0, %4 ], [ %0, %3 ]
  %10 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !126
  %11 = tail call i32 @llvm.smax.i32(i32 %9, i32 1)
  %12 = tail call i32 @llvm.umin.i32(i32 %11, i32 256)
  store i32 %12, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !126
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  ret i32 %10
}

declare extern_weak void @halide_error(ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nounwind
define weak i32 @halide_get_num_threads() local_unnamed_addr #0 {
  tail call void @halide_mutex_lock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  %1 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Halide7Runtime8Internal10work_queueE, i64 8), align 8, !tbaa !126
  tail call void @halide_mutex_unlock(ptr noundef nonnull @_ZN6Halide7Runtime8Internal10work_queueE) #7
  ret i32 %1
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_thread_pool_keep_awake(i1 noundef zeroext %0) local_unnamed_addr #0 {
  br i1 %0, label %2, label %5

2:                                                ; preds = %1
  %3 = atomicrmw add ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE, i32 1 seq_cst, align 4
  %4 = add i32 %3, 1
  br label %17

5:                                                ; preds = %1
  %6 = load atomic i32, ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE monotonic, align 4
  %7 = icmp slt i32 %6, 1
  br i1 %7, label %8, label %9

8:                                                ; preds = %14, %5
  tail call void @halide_error(ptr noundef null, ptr noundef nonnull @.str.4) #5
  br label %17

9:                                                ; preds = %5, %14
  %10 = phi i32 [ %15, %14 ], [ %6, %5 ]
  %11 = add nsw i32 %10, -1
  %12 = cmpxchg weak ptr @_ZN6Halide7Runtime8Internal16keep_awake_countE, i32 %10, i32 %11 acq_rel monotonic, align 4
  %13 = extractvalue { i32, i1 } %12, 1
  br i1 %13, label %17, label %14

14:                                               ; preds = %9
  %15 = extractvalue { i32, i1 } %12, 0
  %16 = icmp slt i32 %15, 1
  br i1 %16, label %8, label %9

17:                                               ; preds = %9, %8, %2
  %18 = phi i32 [ %4, %2 ], [ -1, %8 ], [ %11, %9 ]
  ret i32 %18
}

; Function Attrs: mustprogress nounwind
define weak ptr @halide_set_custom_do_task(ptr noundef %0) local_unnamed_addr #0 {
  %2 = load ptr, ptr @_ZN6Halide7Runtime8Internal14custom_do_taskE, align 8, !tbaa !12
  store ptr %0, ptr @_ZN6Halide7Runtime8Internal14custom_do_taskE, align 8, !tbaa !12
  ret ptr %2
}

; Function Attrs: mustprogress nounwind
define weak ptr @halide_set_custom_do_loop_task(ptr noundef %0) local_unnamed_addr #0 {
  %2 = load ptr, ptr @_ZN6Halide7Runtime8Internal19custom_do_loop_taskE, align 8, !tbaa !12
  store ptr %0, ptr @_ZN6Halide7Runtime8Internal19custom_do_loop_taskE, align 8, !tbaa !12
  ret ptr %2
}

; Function Attrs: mustprogress nounwind
define weak ptr @halide_set_custom_do_par_for(ptr noundef %0) local_unnamed_addr #0 {
  %2 = load ptr, ptr @_ZN6Halide7Runtime8Internal17custom_do_par_forE, align 8, !tbaa !12
  store ptr %0, ptr @_ZN6Halide7Runtime8Internal17custom_do_par_forE, align 8, !tbaa !12
  ret ptr %2
}

; Function Attrs: mustprogress nounwind
define weak void @halide_set_custom_parallel_runtime(ptr noundef %0, ptr noundef %1, ptr noundef %2, ptr noundef %3, ptr noundef %4, ptr noundef %5, ptr noundef %6) local_unnamed_addr #0 {
  store ptr %0, ptr @_ZN6Halide7Runtime8Internal17custom_do_par_forE, align 8, !tbaa !12
  store ptr %1, ptr @_ZN6Halide7Runtime8Internal14custom_do_taskE, align 8, !tbaa !12
  store ptr %2, ptr @_ZN6Halide7Runtime8Internal19custom_do_loop_taskE, align 8, !tbaa !12
  store ptr %3, ptr @_ZN6Halide7Runtime8Internal24custom_do_parallel_tasksE, align 8, !tbaa !12
  store ptr %4, ptr @_ZN6Halide7Runtime8Internal21custom_semaphore_initE, align 8, !tbaa !12
  store ptr %5, ptr @_ZN6Halide7Runtime8Internal28custom_semaphore_try_acquireE, align 8, !tbaa !12
  store ptr %6, ptr @_ZN6Halide7Runtime8Internal24custom_semaphore_releaseE, align 8, !tbaa !12
  ret void
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_do_par_for(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4) local_unnamed_addr #0 {
  %6 = load ptr, ptr @_ZN6Halide7Runtime8Internal17custom_do_par_forE, align 8, !tbaa !12
  %7 = tail call noundef i32 %6(ptr noundef %0, ptr noundef %1, i32 noundef %2, i32 noundef %3, ptr noundef %4) #5
  ret i32 %7
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_do_parallel_tasks(ptr noundef %0, i32 noundef %1, ptr noundef %2, ptr noundef %3) local_unnamed_addr #0 {
  %5 = load ptr, ptr @_ZN6Halide7Runtime8Internal24custom_do_parallel_tasksE, align 8, !tbaa !12
  %6 = tail call noundef i32 %5(ptr noundef %0, i32 noundef %1, ptr noundef %2, ptr noundef %3) #5
  ret i32 %6
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_semaphore_init(ptr noundef %0, i32 noundef %1) local_unnamed_addr #0 {
  %3 = load ptr, ptr @_ZN6Halide7Runtime8Internal21custom_semaphore_initE, align 8, !tbaa !12
  %4 = tail call noundef i32 %3(ptr noundef %0, i32 noundef %1) #5
  ret i32 %4
}

; Function Attrs: mustprogress nounwind
define weak i32 @halide_semaphore_release(ptr noundef %0, i32 noundef %1) local_unnamed_addr #0 {
  %3 = load ptr, ptr @_ZN6Halide7Runtime8Internal24custom_semaphore_releaseE, align 8, !tbaa !12
  %4 = tail call noundef i32 %3(ptr noundef %0, i32 noundef %1) #5
  ret i32 %4
}

; Function Attrs: mustprogress nounwind
define weak zeroext i1 @halide_semaphore_try_acquire(ptr noundef %0, i32 noundef %1) local_unnamed_addr #0 {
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

; Function Attrs: mustprogress nounwind
define linkonce_odr noundef zeroext i1 @_ZN6Halide7Runtime8Internal15Synchronization21mutex_parking_control8validateERNS2_15validate_actionE(ptr noundef nonnull align 8 dereferenceable(16) %0, ptr noundef nonnull align 8 dereferenceable(16) %1) unnamed_addr #0 comdat align 2 {
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %4 = load ptr, ptr %3, align 8, !tbaa !54
  %5 = load atomic i64, ptr %4 monotonic, align 8
  %6 = icmp eq i64 %5, 3
  ret i1 %6
}

; Function Attrs: mustprogress nounwind
define linkonce_odr void @_ZN6Halide7Runtime8Internal15Synchronization15parking_control12before_sleepEv(ptr noundef nonnull align 8 dereferenceable(8) %0) unnamed_addr #0 comdat align 2 {
  ret void
}

; Function Attrs: mustprogress nounwind
define linkonce_odr noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization21mutex_parking_control6unparkEib(ptr noundef nonnull align 8 dereferenceable(16) %0, i32 noundef %1, i1 noundef zeroext %2) unnamed_addr #0 comdat align 2 {
  %4 = select i1 %2, i64 2, i64 0
  %5 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %6 = load ptr, ptr %5, align 8, !tbaa !54
  store atomic i64 %4, ptr %6 release, align 8
  ret i64 0
}

; Function Attrs: mustprogress nounwind
define linkonce_odr void @_ZN6Halide7Runtime8Internal15Synchronization15parking_control16requeue_callbackERKNS2_15validate_actionEbb(ptr noundef nonnull align 8 dereferenceable(8) %0, ptr noundef nonnull align 8 dereferenceable(16) %1, i1 noundef zeroext %2, i1 noundef zeroext %3) unnamed_addr #0 comdat align 2 {
  ret void
}

; Function Attrs: mustprogress nounwind
define linkonce_odr noundef zeroext i1 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control8validateERNS2_15validate_actionE(ptr noundef nonnull align 8 dereferenceable(8) %0, ptr noundef nonnull align 8 dereferenceable(16) %1) unnamed_addr #0 comdat align 2 {
  ret i1 true
}

; Function Attrs: mustprogress nounwind
define linkonce_odr noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control6unparkEib(ptr noundef nonnull align 8 dereferenceable(8) %0, i32 noundef %1, i1 noundef zeroext %2) unnamed_addr #0 comdat align 2 {
  ret i64 0
}

; Function Attrs: mustprogress nounwind
define linkonce_odr noundef zeroext i1 @_ZN6Halide7Runtime8Internal15Synchronization25broadcast_parking_control8validateERNS2_15validate_actionE(ptr noundef nonnull align 8 dereferenceable(24) %0, ptr noundef nonnull align 8 dereferenceable(16) %1) unnamed_addr #0 comdat align 2 {
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %4 = load ptr, ptr %3, align 8, !tbaa !58
  %5 = load atomic i64, ptr %4 monotonic, align 8
  %6 = getelementptr inbounds nuw i8, ptr %0, i64 16
  %7 = load ptr, ptr %6, align 8, !tbaa !61
  %8 = ptrtoint ptr %7 to i64
  %9 = icmp eq i64 %5, %8
  br i1 %9, label %10, label %26

10:                                               ; preds = %2
  store atomic i64 0, ptr %4 monotonic, align 8
  %11 = load ptr, ptr %6, align 8, !tbaa !61
  %12 = load atomic i64, ptr %11 monotonic, align 8
  %13 = and i64 %12, 1
  %14 = icmp eq i64 %13, 0
  br i1 %14, label %24, label %15

15:                                               ; preds = %10, %20
  %16 = phi i64 [ %21, %20 ], [ %12, %10 ]
  %17 = or i64 %16, 2
  %18 = cmpxchg weak ptr %11, i64 %16, i64 %17 monotonic monotonic, align 8
  %19 = extractvalue { i64, i1 } %18, 1
  br i1 %19, label %24, label %20

20:                                               ; preds = %15
  %21 = extractvalue { i64, i1 } %18, 0
  %22 = and i64 %21, 1
  %23 = icmp eq i64 %22, 0
  br i1 %23, label %24, label %15

24:                                               ; preds = %20, %15, %10
  %25 = phi i8 [ 1, %10 ], [ 0, %15 ], [ 1, %20 ]
  store i8 %25, ptr %1, align 8, !tbaa !41
  br label %26

26:                                               ; preds = %2, %24
  ret i1 %9
}

; Function Attrs: mustprogress nounwind
define linkonce_odr void @_ZN6Halide7Runtime8Internal15Synchronization25broadcast_parking_control16requeue_callbackERKNS2_15validate_actionEbb(ptr noundef nonnull align 8 dereferenceable(24) %0, ptr noundef nonnull align 8 dereferenceable(16) %1, i1 noundef zeroext %2, i1 noundef zeroext %3) unnamed_addr #0 comdat align 2 {
  %5 = load i8, ptr %1, align 8, !tbaa !41, !range !23, !noundef !24
  %6 = trunc nuw i8 %5 to i1
  %7 = and i1 %3, %6
  br i1 %7, label %8, label %12

8:                                                ; preds = %4
  %9 = getelementptr inbounds nuw i8, ptr %0, i64 16
  %10 = load ptr, ptr %9, align 8, !tbaa !61
  %11 = atomicrmw or ptr %10, i64 2 monotonic, align 8
  br label %12

12:                                               ; preds = %8, %4
  ret void
}

; Function Attrs: mustprogress nounwind
define linkonce_odr noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization22signal_parking_control6unparkEib(ptr noundef nonnull align 8 dereferenceable(24) %0, i32 noundef %1, i1 noundef zeroext %2) unnamed_addr #0 comdat align 2 {
  br i1 %2, label %7, label %4

4:                                                ; preds = %3
  %5 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %6 = load ptr, ptr %5, align 8, !tbaa !62
  store atomic i64 0, ptr %6 monotonic, align 8
  br label %7

7:                                                ; preds = %4, %3
  ret i64 0
}

; Function Attrs: mustprogress nounwind
define linkonce_odr noundef zeroext i1 @_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control8validateERNS2_15validate_actionE(ptr noundef nonnull align 8 dereferenceable(24) %0, ptr noundef nonnull align 8 dereferenceable(16) %1) unnamed_addr #0 comdat align 2 {
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %4 = load ptr, ptr %3, align 8, !tbaa !65
  %5 = load atomic i64, ptr %4 monotonic, align 8
  %6 = icmp eq i64 %5, 0
  %7 = getelementptr inbounds nuw i8, ptr %0, i64 16
  %8 = load ptr, ptr %7, align 8, !tbaa !67
  %9 = ptrtoint ptr %8 to i64
  br i1 %6, label %10, label %11

10:                                               ; preds = %2
  store atomic i64 %9, ptr %4 monotonic, align 8
  br label %15

11:                                               ; preds = %2
  %12 = icmp eq i64 %5, %9
  br i1 %12, label %15, label %13

13:                                               ; preds = %11
  %14 = getelementptr inbounds nuw i8, ptr %1, i64 8
  store i64 %9, ptr %14, align 8, !tbaa !43
  br label %15

15:                                               ; preds = %10, %11, %13
  %16 = phi i1 [ false, %13 ], [ true, %11 ], [ true, %10 ]
  ret i1 %16
}

; Function Attrs: mustprogress nounwind
define linkonce_odr void @_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control12before_sleepEv(ptr noundef nonnull align 8 dereferenceable(24) %0) unnamed_addr #0 comdat align 2 {
  %2 = alloca %"struct.Halide::Runtime::Internal::Synchronization::mutex_parking_control", align 8
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 16
  %4 = load ptr, ptr %3, align 8, !tbaa !67
  %5 = cmpxchg weak ptr %4, i64 1, i64 0 release monotonic, align 8
  %6 = extractvalue { i64, i1 } %5, 1
  br i1 %6, label %14, label %7

7:                                                ; preds = %1
  %8 = cmpxchg ptr %4, i64 1, i64 0 release monotonic, align 8
  %9 = extractvalue { i64, i1 } %8, 1
  br i1 %9, label %14, label %10

10:                                               ; preds = %7
  call void @llvm.lifetime.start.p0(i64 16, ptr nonnull %2) #6
  store ptr getelementptr inbounds nuw inrange(-16, 32) (i8, ptr @_ZTVN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE, i64 16), ptr %2, align 8, !tbaa !44
  %11 = getelementptr inbounds nuw i8, ptr %2, i64 8
  store ptr %4, ptr %11, align 8, !tbaa !54
  %12 = ptrtoint ptr %4 to i64
  %13 = call noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization15parking_control10unpark_oneEm(ptr noundef nonnull align 8 dereferenceable(8) %2, i64 noundef %12) #7
  call void @llvm.lifetime.end.p0(i64 16, ptr nonnull %2) #6
  br label %14

14:                                               ; preds = %10, %7, %1
  ret void
}

; Function Attrs: mustprogress nounwind
define linkonce_odr noundef i64 @_ZN6Halide7Runtime8Internal15Synchronization20wait_parking_control6unparkEib(ptr noundef nonnull align 8 dereferenceable(24) %0, i32 noundef %1, i1 noundef zeroext %2) unnamed_addr #0 comdat align 2 {
  br i1 %2, label %7, label %4

4:                                                ; preds = %3
  %5 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %6 = load ptr, ptr %5, align 8, !tbaa !65
  store atomic i64 0, ptr %6 monotonic, align 8
  br label %7

7:                                                ; preds = %4, %3
  ret i64 0
}

declare extern_weak i32 @halide_current_thread_id() local_unnamed_addr #2

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.smax.i32(i32, i32) #4

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umin.i32(i32, i32) #4

attributes #0 = { mustprogress nounwind "frame-pointer"="all" "min-legal-vector-width"="0" "no-builtins" "no-jump-tables"="true" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { "frame-pointer"="all" "no-builtins" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite) }
attributes #4 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #5 = { nobuiltin nounwind "no-builtins" }
attributes #6 = { nounwind }
attributes #7 = { nobuiltin "no-builtins" }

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
!54 = !{!55, !57, i64 8}
!55 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization21mutex_parking_controlE", !56, i64 0, !57, i64 8}
!56 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization15parking_controlE"}
!57 = !{!"p1 long", !6, i64 0}
!58 = !{!59, !57, i64 8}
!59 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization25broadcast_parking_controlE", !56, i64 0, !57, i64 8, !60, i64 16}
!60 = !{!"p1 _ZTSN6Halide7Runtime8Internal15Synchronization10fast_mutexE", !6, i64 0}
!61 = !{!59, !60, i64 16}
!62 = !{!63, !57, i64 8}
!63 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization22signal_parking_controlE", !56, i64 0, !57, i64 8, !60, i64 16}
!64 = !{!63, !60, i64 16}
!65 = !{!66, !57, i64 8}
!66 = !{!"_ZTSN6Halide7Runtime8Internal15Synchronization20wait_parking_controlE", !56, i64 0, !57, i64 8, !60, i64 16}
!67 = !{!66, !60, i64 16}
!68 = !{!69, !70, i64 0}
!69 = !{!"_ZTS18halide_mutex_array", !70, i64 0}
!70 = !{!"p1 _ZTS12halide_mutex", !6, i64 0}
!71 = !{!72, !74, i64 108}
!72 = !{!"_ZTSN6Halide7Runtime8Internal12work_queue_tE", !73, i64 0, !74, i64 8, !74, i64 12, !75, i64 16, !74, i64 24, !74, i64 28, !74, i64 32, !76, i64 40, !76, i64 56, !76, i64 72, !76, i64 88, !74, i64 104, !74, i64 108, !74, i64 112, !7, i64 120, !17, i64 2168, !17, i64 2169, !74, i64 2172, !74, i64 2176, !7, i64 2180}
!73 = !{!"_ZTS12halide_mutex", !7, i64 0}
!74 = !{!"int", !7, i64 0}
!75 = !{!"p1 _ZTSN6Halide7Runtime8Internal4workE", !6, i64 0}
!76 = !{!"_ZTSN6Halide7Runtime8Internal25halide_cond_with_spinningE", !77, i64 0, !9, i64 8}
!77 = !{!"_ZTS11halide_cond", !7, i64 0}
!78 = !{!79, !17, i64 124}
!79 = !{!"_ZTSN6Halide7Runtime8Internal4workE", !80, i64 0, !6, i64 56, !75, i64 64, !75, i64 72, !74, i64 80, !75, i64 88, !74, i64 96, !6, i64 104, !74, i64 112, !74, i64 116, !74, i64 120, !17, i64 124}
!80 = !{!"_ZTS22halide_parallel_task_t", !6, i64 0, !81, i64 8, !81, i64 16, !82, i64 24, !74, i64 32, !74, i64 36, !74, i64 40, !74, i64 44, !17, i64 48}
!81 = !{!"p1 omnipotent char", !6, i64 0}
!82 = !{!"p1 _ZTS26halide_semaphore_acquire_t", !6, i64 0}
!83 = distinct !{!83, !26}
!84 = !{!72, !74, i64 104}
!85 = !{!72, !74, i64 28}
!86 = !{!72, !74, i64 32}
!87 = !{!72, !74, i64 112}
!88 = !{!79, !74, i64 40}
!89 = !{!72, !17, i64 2168}
!90 = !{!72, !75, i64 16}
!91 = !{!79, !74, i64 116}
!92 = !{!79, !75, i64 64}
!93 = distinct !{!93, !26}
!94 = !{!75, !75, i64 0}
!95 = !{!79, !75, i64 88}
!96 = distinct !{!96, !26}
!97 = distinct !{!97, !26}
!98 = !{!72, !74, i64 24}
!99 = !{!72, !74, i64 2172}
!100 = !{!79, !74, i64 112}
!101 = !{!79, !74, i64 44}
!102 = !{!79, !74, i64 96}
!103 = !{!79, !75, i64 72}
!104 = !{!7, !7, i64 0}
!105 = !{!79, !17, i64 48}
!106 = !{!79, !74, i64 120}
!107 = !{!79, !74, i64 32}
!108 = !{!79, !82, i64 24}
!109 = !{!110, !111, i64 0}
!110 = !{!"_ZTS26halide_semaphore_acquire_t", !111, i64 0, !74, i64 8}
!111 = !{!"p1 _ZTS18halide_semaphore_t", !6, i64 0}
!112 = !{!110, !74, i64 8}
!113 = distinct !{!113, !26}
!114 = distinct !{!114, !26}
!115 = !{!79, !6, i64 104}
!116 = !{!79, !6, i64 0}
!117 = !{!79, !74, i64 36}
!118 = !{!79, !81, i64 8}
!119 = distinct !{!119, !26}
!120 = !{!81, !81, i64 0}
!121 = !{!74, !74, i64 0}
!122 = !{!79, !74, i64 80}
!123 = distinct !{!123, !26}
!124 = !{!72, !17, i64 2169}
!125 = distinct !{!125, !26}
!126 = !{!72, !74, i64 8}
!127 = distinct !{!127, !26}
!128 = !{!72, !74, i64 2176}
!129 = !{!130, !130, i64 0}
!130 = !{!"p1 _ZTS13halide_thread", !6, i64 0}
!131 = distinct !{!131, !26}
!132 = distinct !{!132, !133}
!133 = !{!"llvm.loop.unroll.disable"}
!134 = distinct !{!134, !26}
!135 = !{!79, !81, i64 16}
!136 = !{!79, !6, i64 56}
!137 = !{!80, !74, i64 40}
!138 = !{i64 0, i64 8, !12, i64 8, i64 8, !120, i64 16, i64 8, !120, i64 24, i64 8, !139, i64 32, i64 4, !121, i64 36, i64 4, !121, i64 40, i64 4, !121, i64 44, i64 4, !121, i64 48, i64 1, !140}
!139 = !{!82, !82, i64 0}
!140 = !{!17, !17, i64 0}
!141 = distinct !{!141, !26}
!142 = distinct !{!142, !26}
!143 = distinct !{!143, !26}
