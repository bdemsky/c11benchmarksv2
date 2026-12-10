; ModuleID = '/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin-cas2/variants/spin-cas20.c'
source_filename = "/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin-cas2/variants/spin-cas20.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@x = dso_local global i32 0, align 4, !dbg !0
@0 = private unnamed_addr constant [84 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin-cas2/variants/../spin-cas2.c:11\00", align 1
@1 = private unnamed_addr constant [87 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin-cas2/variants/../spin-cas2.c:10:10\00", align 1
@2 = private unnamed_addr constant [87 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin-cas2/variants/../spin-cas2.c:11:10\00", align 1
@3 = private unnamed_addr constant [9 x i8] c"thread_1\00", align 1
@4 = private unnamed_addr constant [86 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin-cas2/variants/../spin-cas2.c:18:4\00", align 1
@5 = private unnamed_addr constant [9 x i8] c"thread_2\00", align 1

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @thread_1(ptr readnone captures(none) %0) #0 !dbg !20 {
  call void @cds_func_entry(ptr @3), !dbg !26
    #dbg_value(ptr poison, !24, !DIExpression(), !27)
  %2 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @1), !dbg !26
    #dbg_value(i32 %2, !25, !DIExpression(), !27)
  br label %3, !dbg !28

3:                                                ; preds = %11, %1
  %4 = phi i32 [ %2, %1 ], [ %10, %11 ], !dbg !29
    #dbg_value(i32 %4, !25, !DIExpression(), !27)
  call void @cds_spin_start(), !dbg !30
  %5 = call i32 @cds_atomic_compare_exchange32_v1(ptr @x, i32 %4, i32 42, i32 5, i32 5, ptr @2), !dbg !30
  %6 = icmp eq i32 %5, %4, !dbg !30
  %7 = insertvalue { i32, i1 } undef, i32 %5, 0, !dbg !30
  %8 = insertvalue { i32, i1 } %7, i1 %6, 1, !dbg !30
  %9 = extractvalue { i32, i1 } %8, 1, !dbg !30
  %10 = extractvalue { i32, i1 } %8, 0
    #dbg_value(i32 %10, !25, !DIExpression(), !27)
  br i1 %9, label %12, label %11, !dbg !28, !llvm.loop !31

11:                                               ; preds = %3
  call void @cds_spin_block(ptr @0), !dbg !28
  br label %3, !dbg !28, !llvm.loop !31

12:                                               ; preds = %3
  call void @cds_func_exit(ptr @3), !dbg !35
  ret ptr null, !dbg !35
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @thread_2(ptr readnone captures(none) %0) #2 !dbg !36 {
  call void @cds_func_entry(ptr @5), !dbg !39
    #dbg_value(ptr poison, !38, !DIExpression(), !40)
  call void @cds_atomic_store32(ptr @x, i32 1, i32 5, ptr @4), !dbg !39
  call void @cds_func_exit(ptr @5), !dbg !41
  ret ptr null, !dbg !41
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #3 !dbg !42 {
  %1 = alloca i64, align 8, !DIAssignID !54
    #dbg_assign(i1 poison, !47, !DIExpression(), !54, ptr %1, !DIExpression(), !55)
  %2 = alloca i64, align 8, !DIAssignID !56
    #dbg_assign(i1 poison, !51, !DIExpression(), !56, ptr %2, !DIExpression(), !55)
  %3 = alloca i64, align 8, !DIAssignID !57
    #dbg_assign(i1 poison, !52, !DIExpression(), !57, ptr %3, !DIExpression(), !55)
  %4 = alloca i64, align 8, !DIAssignID !58
    #dbg_assign(i1 poison, !53, !DIExpression(), !58, ptr %4, !DIExpression(), !55)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #6, !dbg !59
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #6, !dbg !59
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %3) #6, !dbg !59
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %4) #6, !dbg !59
  %5 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @thread_1, ptr noundef null) #6, !dbg !60
  %6 = icmp eq i32 %5, 0, !dbg !60
  br i1 %6, label %8, label %7, !dbg !60

7:                                                ; preds = %0
  call void @abort() #7, !dbg !62
  unreachable, !dbg !62

8:                                                ; preds = %0
  %9 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @thread_1, ptr noundef null) #6, !dbg !63
  %10 = icmp eq i32 %9, 0, !dbg !63
  br i1 %10, label %12, label %11, !dbg !63

11:                                               ; preds = %8
  call void @abort() #7, !dbg !65
  unreachable, !dbg !65

12:                                               ; preds = %8
  %13 = call i32 @pthread_create(ptr noundef nonnull %3, ptr noundef null, ptr noundef nonnull @thread_1, ptr noundef null) #6, !dbg !66
  %14 = icmp eq i32 %13, 0, !dbg !66
  br i1 %14, label %16, label %15, !dbg !66

15:                                               ; preds = %12
  call void @abort() #7, !dbg !68
  unreachable, !dbg !68

16:                                               ; preds = %12
  %17 = call i32 @pthread_create(ptr noundef nonnull %4, ptr noundef null, ptr noundef nonnull @thread_2, ptr noundef null) #6, !dbg !69
  %18 = icmp eq i32 %17, 0, !dbg !69
  br i1 %18, label %20, label %19, !dbg !69

19:                                               ; preds = %16
  call void @abort() #7, !dbg !71
  unreachable, !dbg !71

20:                                               ; preds = %16
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %4) #6, !dbg !72
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %3) #6, !dbg !72
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #6, !dbg !72
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #6, !dbg !72
  ret i32 0, !dbg !73
}

; Function Attrs: nounwind
declare !dbg !74 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #4

; Function Attrs: cold nofree noreturn nounwind
declare !dbg !95 void @abort() local_unnamed_addr #5

declare void @cds_spin_block(ptr)

declare void @cds_spin_start()

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #6

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #6

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #6

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #6

; Function Attrs: nounwind
declare i32 @cds_atomic_compare_exchange32_v1(ptr, i32, i32, i32, i32, ptr) #6

attributes #0 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { cold nofree noreturn nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #6 = { nounwind }
attributes #7 = { cold noreturn nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!12, !13, !14, !15, !16, !17, !18}
!llvm.ident = !{!19}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "x", scope: !2, file: !7, line: 6, type: !8, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, retainedTypes: !4, globals: !6, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin-cas2/variants/spin-cas20.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad", checksumkind: CSK_MD5, checksum: "9a97296369b3b6fe55e8b2448aee9494")
!4 = !{!5}
!5 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!6 = !{!0}
!7 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin-cas2/variants/../spin-cas2.c", directory: "", checksumkind: CSK_MD5, checksum: "ed697b00df22398f0f1a375c0cb26108")
!8 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !9, line: 104, baseType: !10)
!9 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!10 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !11)
!11 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!12 = !{i32 7, !"Dwarf Version", i32 5}
!13 = !{i32 2, !"Debug Info Version", i32 3}
!14 = !{i32 1, !"wchar_size", i32 4}
!15 = !{i32 8, !"PIC Level", i32 2}
!16 = !{i32 7, !"PIE Level", i32 2}
!17 = !{i32 7, !"uwtable", i32 2}
!18 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!19 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!20 = distinct !DISubprogram(name: "thread_1", scope: !7, file: !7, line: 8, type: !21, scopeLine: 9, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !23)
!21 = !DISubroutineType(types: !22)
!22 = !{!5, !5}
!23 = !{!24, !25}
!24 = !DILocalVariable(name: "unused", arg: 1, scope: !20, file: !7, line: 8, type: !5)
!25 = !DILocalVariable(name: "r", scope: !20, file: !7, line: 10, type: !11)
!26 = !DILocation(line: 10, column: 10, scope: !20)
!27 = !DILocation(line: 0, scope: !20)
!28 = !DILocation(line: 11, column: 2, scope: !20)
!29 = !DILocation(line: 10, column: 6, scope: !20)
!30 = !DILocation(line: 11, column: 10, scope: !20)
!31 = distinct !{!31, !28, !32, !33, !34}
!32 = !DILocation(line: 12, column: 3, scope: !20)
!33 = !{!"llvm.loop.mustprogress"}
!34 = !{!"llvm.loop.unroll.disable"}
!35 = !DILocation(line: 13, column: 2, scope: !20)
!36 = distinct !DISubprogram(name: "thread_2", scope: !7, file: !7, line: 16, type: !21, scopeLine: 17, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !37)
!37 = !{!38}
!38 = !DILocalVariable(name: "unused", arg: 1, scope: !36, file: !7, line: 16, type: !5)
!39 = !DILocation(line: 18, column: 4, scope: !36)
!40 = !DILocation(line: 0, scope: !36)
!41 = !DILocation(line: 19, column: 2, scope: !36)
!42 = distinct !DISubprogram(name: "main", scope: !43, file: !43, line: 7, type: !44, scopeLine: 8, flags: DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !46)
!43 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin-cas2/variants/spin-cas20.c", directory: "", checksumkind: CSK_MD5, checksum: "9a97296369b3b6fe55e8b2448aee9494")
!44 = !DISubroutineType(types: !45)
!45 = !{!11}
!46 = !{!47, !51, !52, !53}
!47 = !DILocalVariable(name: "t1", scope: !42, file: !43, line: 9, type: !48)
!48 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !49, line: 27, baseType: !50)
!49 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!50 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!51 = !DILocalVariable(name: "t2", scope: !42, file: !43, line: 9, type: !48)
!52 = !DILocalVariable(name: "t3", scope: !42, file: !43, line: 9, type: !48)
!53 = !DILocalVariable(name: "t4", scope: !42, file: !43, line: 9, type: !48)
!54 = distinct !DIAssignID()
!55 = !DILocation(line: 0, scope: !42)
!56 = distinct !DIAssignID()
!57 = distinct !DIAssignID()
!58 = distinct !DIAssignID()
!59 = !DILocation(line: 9, column: 2, scope: !42)
!60 = !DILocation(line: 11, column: 6, scope: !61)
!61 = distinct !DILexicalBlock(scope: !42, file: !43, line: 11, column: 6)
!62 = !DILocation(line: 12, column: 3, scope: !61)
!63 = !DILocation(line: 13, column: 6, scope: !64)
!64 = distinct !DILexicalBlock(scope: !42, file: !43, line: 13, column: 6)
!65 = !DILocation(line: 14, column: 3, scope: !64)
!66 = !DILocation(line: 15, column: 6, scope: !67)
!67 = distinct !DILexicalBlock(scope: !42, file: !43, line: 15, column: 6)
!68 = !DILocation(line: 16, column: 3, scope: !67)
!69 = !DILocation(line: 17, column: 6, scope: !70)
!70 = distinct !DILexicalBlock(scope: !42, file: !43, line: 17, column: 6)
!71 = !DILocation(line: 18, column: 3, scope: !70)
!72 = !DILocation(line: 21, column: 1, scope: !42)
!73 = !DILocation(line: 20, column: 2, scope: !42)
!74 = !DISubprogram(name: "pthread_create", scope: !75, file: !75, line: 202, type: !76, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!75 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!76 = !DISubroutineType(types: !77)
!77 = !{!11, !78, !80, !93, !94}
!78 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !79)
!79 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !48, size: 64)
!80 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !81)
!81 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !82, size: 64)
!82 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !83)
!83 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !49, line: 62, baseType: !84)
!84 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !49, line: 56, size: 448, elements: !85)
!85 = !{!86, !91}
!86 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !84, file: !49, line: 58, baseType: !87, size: 448)
!87 = !DICompositeType(tag: DW_TAG_array_type, baseType: !88, size: 448, elements: !89)
!88 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!89 = !{!90}
!90 = !DISubrange(count: 56)
!91 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !84, file: !49, line: 59, baseType: !92, size: 64)
!92 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!93 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !21, size: 64)
!94 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !5)
!95 = !DISubprogram(name: "abort", scope: !96, file: !96, line: 752, type: !97, flags: DIFlagPrototyped | DIFlagNoReturn, spFlags: DISPFlagOptimized)
!96 = !DIFile(filename: "/usr/include/stdlib.h", directory: "", checksumkind: CSK_MD5, checksum: "70a7e0604cc4c4a352d0e5389fa91c9d")
!97 = !DISubroutineType(types: !98)
!98 = !{null}
