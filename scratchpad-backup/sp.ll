; ModuleID = '/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin+phi-header/variants/spin+phi-header0.c'
source_filename = "/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin+phi-header/variants/spin+phi-header0.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@x = dso_local local_unnamed_addr global i32 0, align 4, !dbg !0
@0 = private unnamed_addr constant [98 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin+phi-header/variants/../spin+phi-header.c:11:3\00", align 1
@1 = private unnamed_addr constant [9 x i8] c"thread_1\00", align 1
@2 = private unnamed_addr constant [99 x i8] c"/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin+phi-header/variants/../spin+phi-header.c:20:13\00", align 1
@3 = private unnamed_addr constant [9 x i8] c"thread_2\00", align 1

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @thread_1(ptr readnone captures(none) %0) #0 !dbg !30 {
  call void @cds_func_entry(ptr @1), !dbg !37
    #dbg_value(ptr poison, !34, !DIExpression(), !38)
    #dbg_value(i32 1, !35, !DIExpression(), !39)
  br label %2, !dbg !37

2:                                                ; preds = %6, %1
  %3 = phi i32 [ 1, %1 ], [ %7, %6 ], !dbg !40
    #dbg_value(i32 %3, !35, !DIExpression(), !39)
  %4 = icmp eq i32 %3, 43, !dbg !41
  br i1 %4, label %5, label %6, !dbg !43

5:                                                ; preds = %2
  call void @cds_func_exit(ptr @1), !dbg !44
  ret ptr null, !dbg !44

6:                                                ; preds = %2
  call void @cds_atomic_store32(ptr @x, i32 %3, i32 0, ptr @0), !dbg !45
  %7 = add nuw nsw i32 %3, 1, !dbg !46
    #dbg_value(i32 %7, !35, !DIExpression(), !39)
  br label %2, !dbg !47, !llvm.loop !48
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @thread_2(ptr readnone captures(none) %0) #0 !dbg !52 {
  call void @cds_func_entry(ptr @3), !dbg !56
    #dbg_value(ptr poison, !54, !DIExpression(), !57)
    #dbg_value(i32 0, !55, !DIExpression(), !57)
  br label %2, !dbg !56

2:                                                ; preds = %5, %1
  %3 = phi i32 [ 0, %1 ], [ %6, %5 ], !dbg !57
    #dbg_value(i32 %3, !55, !DIExpression(), !57)
  %4 = icmp eq i32 %3, 0, !dbg !58
  br i1 %4, label %5, label %7, !dbg !56

5:                                                ; preds = %2
  %6 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @2), !dbg !59
    #dbg_value(i32 %6, !55, !DIExpression(), !57)
  br label %2, !dbg !56, !llvm.loop !60

7:                                                ; preds = %2
  call void @cds_func_exit(ptr @3), !dbg !61
  ret ptr null, !dbg !61
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #2 !dbg !62 {
  %1 = alloca i64, align 8, !DIAssignID !72
    #dbg_assign(i1 poison, !67, !DIExpression(), !72, ptr %1, !DIExpression(), !73)
  %2 = alloca i64, align 8, !DIAssignID !74
    #dbg_assign(i1 poison, !71, !DIExpression(), !74, ptr %2, !DIExpression(), !73)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5, !dbg !75
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #5, !dbg !75
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @thread_1, ptr noundef null) #5, !dbg !76
  %4 = icmp eq i32 %3, 0, !dbg !76
  br i1 %4, label %6, label %5, !dbg !76

5:                                                ; preds = %0
  call void @abort() #6, !dbg !78
  unreachable, !dbg !78

6:                                                ; preds = %0
  %7 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @thread_2, ptr noundef null) #5, !dbg !79
  %8 = icmp eq i32 %7, 0, !dbg !79
  br i1 %8, label %10, label %9, !dbg !79

9:                                                ; preds = %6
  call void @abort() #6, !dbg !81
  unreachable, !dbg !81

10:                                               ; preds = %6
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #5, !dbg !82
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5, !dbg !82
  ret i32 0, !dbg !83
}

; Function Attrs: nounwind
declare !dbg !84 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #3

; Function Attrs: cold nofree noreturn nounwind
declare !dbg !105 void @abort() local_unnamed_addr #4

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #5

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #5

attributes #0 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { cold nofree noreturn nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }
attributes #6 = { cold noreturn nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!22, !23, !24, !25, !26, !27, !28}
!llvm.ident = !{!29}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "x", scope: !2, file: !18, line: 6, type: !19, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, enums: !4, retainedTypes: !15, globals: !17, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin+phi-header/variants/spin+phi-header0.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad", checksumkind: CSK_MD5, checksum: "09a97b726edf16a4149dcf56fc74b63f")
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
!15 = !{!16}
!16 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!17 = !{!0}
!18 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin+phi-header/variants/../spin+phi-header.c", directory: "", checksumkind: CSK_MD5, checksum: "bd84cadefdb535b993c57c285e66cbd4")
!19 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !6, line: 104, baseType: !20)
!20 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !21)
!21 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!22 = !{i32 7, !"Dwarf Version", i32 5}
!23 = !{i32 2, !"Debug Info Version", i32 3}
!24 = !{i32 1, !"wchar_size", i32 4}
!25 = !{i32 8, !"PIC Level", i32 2}
!26 = !{i32 7, !"PIE Level", i32 2}
!27 = !{i32 7, !"uwtable", i32 2}
!28 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!29 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!30 = distinct !DISubprogram(name: "thread_1", scope: !18, file: !18, line: 8, type: !31, scopeLine: 9, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !33)
!31 = !DISubroutineType(types: !32)
!32 = !{!16, !16}
!33 = !{!34, !35}
!34 = !DILocalVariable(name: "unused", arg: 1, scope: !30, file: !18, line: 8, type: !16)
!35 = !DILocalVariable(name: "i", scope: !36, file: !18, line: 10, type: !21)
!36 = distinct !DILexicalBlock(scope: !30, file: !18, line: 10, column: 2)
!37 = !DILocation(line: 10, column: 7, scope: !36)
!38 = !DILocation(line: 0, scope: !30)
!39 = !DILocation(line: 0, scope: !36)
!40 = !DILocation(line: 10, scope: !36)
!41 = !DILocation(line: 10, column: 21, scope: !42)
!42 = distinct !DILexicalBlock(scope: !36, file: !18, line: 10, column: 2)
!43 = !DILocation(line: 10, column: 2, scope: !36)
!44 = !DILocation(line: 12, column: 2, scope: !30)
!45 = !DILocation(line: 11, column: 3, scope: !42)
!46 = !DILocation(line: 10, column: 29, scope: !42)
!47 = !DILocation(line: 10, column: 2, scope: !42)
!48 = distinct !{!48, !43, !49, !50, !51}
!49 = !DILocation(line: 11, column: 52, scope: !36)
!50 = !{!"llvm.loop.mustprogress"}
!51 = !{!"llvm.loop.unroll.disable"}
!52 = distinct !DISubprogram(name: "thread_2", scope: !18, file: !18, line: 15, type: !31, scopeLine: 16, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !53)
!53 = !{!54, !55}
!54 = !DILocalVariable(name: "unused", arg: 1, scope: !52, file: !18, line: 15, type: !16)
!55 = !DILocalVariable(name: "success", scope: !52, file: !18, line: 17, type: !21)
!56 = !DILocation(line: 19, column: 2, scope: !52)
!57 = !DILocation(line: 0, scope: !52)
!58 = !DILocation(line: 19, column: 9, scope: !52)
!59 = !DILocation(line: 20, column: 13, scope: !52)
!60 = distinct !{!60, !56, !59, !50, !51}
!61 = !DILocation(line: 21, column: 2, scope: !52)
!62 = distinct !DISubprogram(name: "main", scope: !63, file: !63, line: 9, type: !64, scopeLine: 10, flags: DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !66)
!63 = !DIFile(filename: "/home/bdemsky/mc/ref/genmc/tests/correct/saver/spin+phi-header/variants/spin+phi-header0.c", directory: "", checksumkind: CSK_MD5, checksum: "09a97b726edf16a4149dcf56fc74b63f")
!64 = !DISubroutineType(types: !65)
!65 = !{!21}
!66 = !{!67, !71}
!67 = !DILocalVariable(name: "t1", scope: !62, file: !63, line: 11, type: !68)
!68 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !69, line: 27, baseType: !70)
!69 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!70 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!71 = !DILocalVariable(name: "t2", scope: !62, file: !63, line: 11, type: !68)
!72 = distinct !DIAssignID()
!73 = !DILocation(line: 0, scope: !62)
!74 = distinct !DIAssignID()
!75 = !DILocation(line: 11, column: 2, scope: !62)
!76 = !DILocation(line: 13, column: 6, scope: !77)
!77 = distinct !DILexicalBlock(scope: !62, file: !63, line: 13, column: 6)
!78 = !DILocation(line: 14, column: 3, scope: !77)
!79 = !DILocation(line: 15, column: 6, scope: !80)
!80 = distinct !DILexicalBlock(scope: !62, file: !63, line: 15, column: 6)
!81 = !DILocation(line: 16, column: 3, scope: !80)
!82 = !DILocation(line: 19, column: 1, scope: !62)
!83 = !DILocation(line: 18, column: 2, scope: !62)
!84 = !DISubprogram(name: "pthread_create", scope: !85, file: !85, line: 202, type: !86, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!85 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!86 = !DISubroutineType(types: !87)
!87 = !{!21, !88, !90, !103, !104}
!88 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !89)
!89 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !68, size: 64)
!90 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !91)
!91 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !92, size: 64)
!92 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !93)
!93 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !69, line: 62, baseType: !94)
!94 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !69, line: 56, size: 448, elements: !95)
!95 = !{!96, !101}
!96 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !94, file: !69, line: 58, baseType: !97, size: 448)
!97 = !DICompositeType(tag: DW_TAG_array_type, baseType: !98, size: 448, elements: !99)
!98 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!99 = !{!100}
!100 = !DISubrange(count: 56)
!101 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !94, file: !69, line: 59, baseType: !102, size: 64)
!102 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!103 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !31, size: 64)
!104 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !16)
!105 = !DISubprogram(name: "abort", scope: !106, file: !106, line: 752, type: !107, flags: DIFlagPrototyped | DIFlagNoReturn, spFlags: DISPFlagOptimized)
!106 = !DIFile(filename: "/usr/include/stdlib.h", directory: "", checksumkind: CSK_MD5, checksum: "70a7e0604cc4c4a352d0e5389fa91c9d")
!107 = !DISubroutineType(types: !108)
!108 = !{null}
