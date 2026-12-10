; ModuleID = 'mi.ll'
source_filename = "mi.ll"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.inline.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #0

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.inline.p0.p0.i32(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i32, i1 immarg) #0

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.inline.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #1

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.inline.p0.i128(ptr writeonly captures(none), i8, i128, i1 immarg) #1

declare i32 @__gxx_personality_v0(...)

declare void @g()

; Function Attrs: sanitize_thread
define i32 @a(ptr %d, ptr %s, i32 %n, i64 %m, i1 %c) #2 {
e:
  br i1 %c, label %x, label %y

x:                                                ; preds = %e
  %0 = zext i32 %n to i64
  %1 = lshr i64 %0, 3
  %2 = and i64 %0, 7
  %3 = icmp ne i64 %1, 0
  br i1 %3, label %4, label %9

4:                                                ; preds = %x
  br label %.split

.split:                                           ; preds = %.split, %4
  %iv = phi i64 [ 0, %4 ], [ %iv.next, %.split ]
  %5 = shl i64 %iv, 3
  %6 = add i64 0, %5
  %7 = getelementptr inbounds i8, ptr %s, i64 %6
  call void @cds_load64(ptr %7)
  %8 = getelementptr inbounds i8, ptr %d, i64 %6
  call void @cds_store64(ptr %8)
  %iv.next = add nuw nsw i64 %iv, 1
  %iv.check = icmp eq i64 %iv.next, %1
  br i1 %iv.check, label %.split.split, label %.split

.split.split:                                     ; preds = %.split
  br label %9

9:                                                ; preds = %x, %.split.split
  %10 = shl i64 %1, 3
  %11 = icmp ne i64 %2, 0
  br i1 %11, label %12, label %16

12:                                               ; preds = %9
  br label %.split1

.split1:                                          ; preds = %.split1, %12
  %iv2 = phi i64 [ 0, %12 ], [ %iv2.next, %.split1 ]
  %13 = add i64 %10, %iv2
  %14 = getelementptr inbounds i8, ptr %s, i64 %13
  call void @cds_load8(ptr %14)
  %15 = getelementptr inbounds i8, ptr %d, i64 %13
  call void @cds_store8(ptr %15)
  %iv2.next = add nuw nsw i64 %iv2, 1
  %iv2.check = icmp eq i64 %iv2.next, %2
  br i1 %iv2.check, label %.split1.split, label %.split1

.split1.split:                                    ; preds = %.split1
  br label %16

16:                                               ; preds = %9, %.split1.split
  call void @llvm.memcpy.inline.p0.p0.i32(ptr %d, ptr %s, i32 %n, i1 false)
  %17 = lshr i64 %m, 3
  %18 = and i64 %m, 7
  %19 = icmp ne i64 %17, 0
  br i1 %19, label %20, label %24

20:                                               ; preds = %16
  br label %.split3

.split3:                                          ; preds = %.split3, %20
  %iv4 = phi i64 [ 0, %20 ], [ %iv4.next, %.split3 ]
  %21 = shl i64 %iv4, 3
  %22 = add i64 0, %21
  %23 = getelementptr inbounds i8, ptr %d, i64 %22
  call void @cds_store64(ptr %23)
  %iv4.next = add nuw nsw i64 %iv4, 1
  %iv4.check = icmp eq i64 %iv4.next, %17
  br i1 %iv4.check, label %.split3.split, label %.split3

.split3.split:                                    ; preds = %.split3
  br label %24

24:                                               ; preds = %16, %.split3.split
  %25 = shl i64 %17, 3
  %26 = icmp ne i64 %18, 0
  br i1 %26, label %27, label %30

27:                                               ; preds = %24
  br label %.split5

.split5:                                          ; preds = %.split5, %27
  %iv6 = phi i64 [ 0, %27 ], [ %iv6.next, %.split5 ]
  %28 = add i64 %25, %iv6
  %29 = getelementptr inbounds i8, ptr %d, i64 %28
  call void @cds_store8(ptr %29)
  %iv6.next = add nuw nsw i64 %iv6, 1
  %iv6.check = icmp eq i64 %iv6.next, %18
  br i1 %iv6.check, label %.split5.split, label %.split5

.split5.split:                                    ; preds = %.split5
  br label %30

30:                                               ; preds = %24, %.split5.split
  call void @llvm.memset.inline.p0.i64(ptr %d, i8 0, i64 %m, i1 false)
  br label %y

y:                                                ; preds = %30, %e
  %p = phi i32 [ 0, %e ], [ 1, %30 ]
  ret i32 %p
}

; Function Attrs: sanitize_thread
define void @b(ptr %d, ptr %s, i64 %m) #2 personality ptr @__gxx_personality_v0 {
e:
  invoke void @g()
          to label %ok unwind label %lp

ok:                                               ; preds = %e
  ret void

lp:                                               ; preds = %e
  %l = landingpad { ptr, i32 }
          cleanup
  %0 = lshr i64 %m, 3
  %1 = and i64 %m, 7
  %2 = icmp ne i64 %0, 0
  br i1 %2, label %3, label %8

3:                                                ; preds = %lp
  br label %.split

.split:                                           ; preds = %.split, %3
  %iv = phi i64 [ 0, %3 ], [ %iv.next, %.split ]
  %4 = shl i64 %iv, 3
  %5 = add i64 0, %4
  %6 = getelementptr inbounds i8, ptr %s, i64 %5
  call void @cds_load64(ptr %6)
  %7 = getelementptr inbounds i8, ptr %d, i64 %5
  call void @cds_store64(ptr %7)
  %iv.next = add nuw nsw i64 %iv, 1
  %iv.check = icmp eq i64 %iv.next, %0
  br i1 %iv.check, label %.split.split, label %.split

.split.split:                                     ; preds = %.split
  br label %8

8:                                                ; preds = %lp, %.split.split
  %9 = shl i64 %0, 3
  %10 = icmp ne i64 %1, 0
  br i1 %10, label %11, label %15

11:                                               ; preds = %8
  br label %.split1

.split1:                                          ; preds = %.split1, %11
  %iv2 = phi i64 [ 0, %11 ], [ %iv2.next, %.split1 ]
  %12 = add i64 %9, %iv2
  %13 = getelementptr inbounds i8, ptr %s, i64 %12
  call void @cds_load8(ptr %13)
  %14 = getelementptr inbounds i8, ptr %d, i64 %12
  call void @cds_store8(ptr %14)
  %iv2.next = add nuw nsw i64 %iv2, 1
  %iv2.check = icmp eq i64 %iv2.next, %1
  br i1 %iv2.check, label %.split1.split, label %.split1

.split1.split:                                    ; preds = %.split1
  br label %15

15:                                               ; preds = %8, %.split1.split
  call void @llvm.memcpy.inline.p0.p0.i64(ptr %d, ptr %s, i64 %m, i1 false)
  resume { ptr, i32 } %l
}

; Function Attrs: sanitize_thread
define void @c(ptr %d, i128 %m, i64 %k) #2 {
e:
  br label %h

h:                                                ; preds = %14, %e
  %i = phi i64 [ 0, %e ], [ %i1, %14 ]
  %0 = trunc i128 %m to i64
  %1 = lshr i64 %0, 3
  %2 = and i64 %0, 7
  %3 = icmp ne i64 %1, 0
  br i1 %3, label %4, label %8

4:                                                ; preds = %h
  br label %.split

.split:                                           ; preds = %.split, %4
  %iv = phi i64 [ 0, %4 ], [ %iv.next, %.split ]
  %5 = shl i64 %iv, 3
  %6 = add i64 0, %5
  %7 = getelementptr inbounds i8, ptr %d, i64 %6
  call void @cds_store64(ptr %7)
  %iv.next = add nuw nsw i64 %iv, 1
  %iv.check = icmp eq i64 %iv.next, %1
  br i1 %iv.check, label %.split.split, label %.split

.split.split:                                     ; preds = %.split
  br label %8

8:                                                ; preds = %h, %.split.split
  %9 = shl i64 %1, 3
  %10 = icmp ne i64 %2, 0
  br i1 %10, label %11, label %14

11:                                               ; preds = %8
  br label %.split1

.split1:                                          ; preds = %.split1, %11
  %iv2 = phi i64 [ 0, %11 ], [ %iv2.next, %.split1 ]
  %12 = add i64 %9, %iv2
  %13 = getelementptr inbounds i8, ptr %d, i64 %12
  call void @cds_store8(ptr %13)
  %iv2.next = add nuw nsw i64 %iv2, 1
  %iv2.check = icmp eq i64 %iv2.next, %2
  br i1 %iv2.check, label %.split1.split, label %.split1

.split1.split:                                    ; preds = %.split1
  br label %14

14:                                               ; preds = %8, %.split1.split
  call void @llvm.memset.inline.p0.i128(ptr %d, i8 1, i128 %m, i1 true)
  %i1 = add i64 %i, 1
  %q = icmp ult i64 %i1, %k
  br i1 %q, label %h, label %x

x:                                                ; preds = %14
  ret void
}

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #3

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #3

; Function Attrs: nounwind
declare void @cds_load8(ptr) #3

; Function Attrs: nounwind
declare void @cds_store8(ptr) #3

; Function Attrs: nounwind
declare i8 @cds_volatile_load8(ptr, ptr) #3

; Function Attrs: nounwind
declare void @cds_volatile_store8(ptr, i8, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_init8(ptr, i8, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_load8(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_store8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_exchange8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_add8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_sub8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_and8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_nand8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_or8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_xor8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_max8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_min8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_umax8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_fetch_umin8(ptr, i8, i32, ptr) #3

; Function Attrs: nounwind
declare i8 @cds_atomic_compare_exchange8_v1(ptr, i8, i8, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange8_v2(ptr, ptr, i8, i32, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_load16(ptr) #3

; Function Attrs: nounwind
declare void @cds_store16(ptr) #3

; Function Attrs: nounwind
declare i16 @cds_volatile_load16(ptr, ptr) #3

; Function Attrs: nounwind
declare void @cds_volatile_store16(ptr, i16, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_init16(ptr, i16, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_load16(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_store16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_exchange16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_add16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_sub16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_and16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_nand16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_or16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_xor16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_max16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_min16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_umax16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_fetch_umin16(ptr, i16, i32, ptr) #3

; Function Attrs: nounwind
declare i16 @cds_atomic_compare_exchange16_v1(ptr, i16, i16, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange16_v2(ptr, ptr, i16, i32, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_load32(ptr) #3

; Function Attrs: nounwind
declare void @cds_store32(ptr) #3

; Function Attrs: nounwind
declare i32 @cds_volatile_load32(ptr, ptr) #3

; Function Attrs: nounwind
declare void @cds_volatile_store32(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_init32(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_exchange32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_sub32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_and32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_nand32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_or32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_xor32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_max32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_min32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_umax32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_umin32(ptr, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i32 @cds_atomic_compare_exchange32_v1(ptr, i32, i32, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange32_v2(ptr, ptr, i32, i32, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_load64(ptr) #3

; Function Attrs: nounwind
declare void @cds_store64(ptr) #3

; Function Attrs: nounwind
declare i64 @cds_volatile_load64(ptr, ptr) #3

; Function Attrs: nounwind
declare void @cds_volatile_store64(ptr, i64, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_init64(ptr, i64, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_load64(ptr, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_store64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_exchange64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_add64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_sub64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_and64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_nand64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_or64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_xor64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_max64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_min64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_umax64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_fetch_umin64(ptr, i64, i32, ptr) #3

; Function Attrs: nounwind
declare i64 @cds_atomic_compare_exchange64_v1(ptr, i64, i64, i32, i32, ptr) #3

; Function Attrs: nounwind
declare i1 @cds_atomic_compare_exchange64_v2(ptr, ptr, i64, i32, i32, ptr) #3

; Function Attrs: nounwind
declare void @cds_atomic_thread_fence(i32, ptr) #3

; Function Attrs: nounwind
declare ptr @memmove(ptr, ptr, i64) #3

; Function Attrs: nounwind
declare ptr @memcpy(ptr, ptr, i64) #3

; Function Attrs: nounwind
declare ptr @memset(ptr, i32, i64) #3

attributes #0 = { nocallback nofree nounwind willreturn memory(argmem: readwrite) }
attributes #1 = { nocallback nofree nounwind willreturn memory(argmem: write) }
attributes #2 = { sanitize_thread }
attributes #3 = { nounwind }
