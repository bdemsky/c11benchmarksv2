; ModuleID = 'pre2b.c'
source_filename = "pre2b.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@out = dso_local local_unnamed_addr global i32 0, align 4, !dbg !0
@.str = private unnamed_addr constant [8 x i8] c"pre2b.c\00", align 1, !dbg !5
@x = dso_local local_unnamed_addr global i32 0, align 4, !dbg !11
@go = dso_local local_unnamed_addr global i32 0, align 4, !dbg !17
@0 = private unnamed_addr constant [13 x i8] c"pre2b.c:20:2\00", align 1
@1 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@2 = private unnamed_addr constant [11 x i8] c"pre2b.c:11\00", align 1
@3 = private unnamed_addr constant [13 x i8] c"pre2b.c:8:10\00", align 1
@4 = private unnamed_addr constant [12 x i8] c"pre2b.c:9:2\00", align 1
@5 = private unnamed_addr constant [14 x i8] c"pre2b.c:11:10\00", align 1
@6 = private unnamed_addr constant [13 x i8] c"pre2b.c:12:2\00", align 1
@7 = private unnamed_addr constant [2 x i8] c"t\00", align 1
@8 = private unnamed_addr constant [11 x i8] c"pre2b.c:15\00", align 1
@9 = private unnamed_addr constant [14 x i8] c"pre2b.c:15:10\00", align 1
@10 = private unnamed_addr constant [13 x i8] c"pre2b.c:16:2\00", align 1
@11 = private unnamed_addr constant [2 x i8] c"w\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !27 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca i64, align 8, !DIAssignID !36
    #dbg_assign(i1 poison, !31, !DIExpression(), !36, ptr %1, !DIExpression(), !37)
  %2 = alloca i64, align 8, !DIAssignID !38
    #dbg_assign(i1 poison, !35, !DIExpression(), !38, ptr %2, !DIExpression(), !37)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5, !dbg !39
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #5, !dbg !39
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #5, !dbg !40
  %4 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @w, ptr noundef null) #5, !dbg !41
  call void @cds_load64(ptr %1), !dbg !42
  %5 = load i64, ptr %1, align 8, !dbg !42, !tbaa !43
  %6 = call i32 @pthread_join(i64 noundef %5, ptr noundef null) #5, !dbg !47
  call void @cds_load64(ptr %2), !dbg !48
  %7 = load i64, ptr %2, align 8, !dbg !48, !tbaa !43
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #5, !dbg !49
  %9 = call i32 @cds_atomic_load32(ptr @out, i32 5, ptr @0), !dbg !50
  %10 = icmp eq i32 %9, 0, !dbg !50
  call void @model_assert(i1 noundef zeroext %10, ptr noundef nonnull @.str, i32 noundef 20) #5, !dbg !50
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #5, !dbg !51
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5, !dbg !51
  call void @cds_func_exit(ptr @1), !dbg !52
  ret i32 0, !dbg !52
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !53 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !76 {
  call void @cds_func_entry(ptr @7), !dbg !80
    #dbg_value(ptr poison, !78, !DIExpression(), !81)
  %2 = alloca [2 x i64], align 8, !dbg !80
  %3 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @3), !dbg !80
    #dbg_value(i32 %3, !79, !DIExpression(), !81)
  call void @cds_atomic_store32(ptr @go, i32 1, i32 5, ptr @4), !dbg !82
  %4 = icmp eq i32 %3, 5, !dbg !83
  br i1 %4, label %9, label %5, !dbg !83

5:                                                ; preds = %8, %1
  call void @cds_spin_enter(i32 1, ptr %2), !dbg !85
  call void @cds_spin_annot(i32 32, i64 5, i32 32), !dbg !85
  %6 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @5), !dbg !85
    #dbg_value(i32 %6, !79, !DIExpression(), !81)
  %7 = icmp eq i32 %6, 5, !dbg !86
  br i1 %7, label %9, label %8, !dbg !87, !llvm.loop !88

8:                                                ; preds = %5
  call void @cds_spin_exit(ptr @2, ptr %2), !dbg !87
  br label %5, !dbg !87, !llvm.loop !88

9:                                                ; preds = %5, %1
  call void @cds_atomic_store32(ptr @out, i32 1, i32 5, ptr @6), !dbg !93
  call void @cds_func_exit(ptr @7), !dbg !94
  ret ptr null, !dbg !94
}

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @w(ptr readnone captures(none) %0) #3 !dbg !95 {
  call void @cds_func_entry(ptr @11), !dbg !98
    #dbg_value(ptr poison, !97, !DIExpression(), !99)
  %2 = alloca [2 x i64], align 8, !dbg !98
  br label %3, !dbg !98

3:                                                ; preds = %6, %1
  call void @cds_spin_enter(i32 1, ptr %2), !dbg !100
  call void @cds_spin_annot(i32 33, i64 0, i32 32), !dbg !100
  %4 = call i32 @cds_atomic_load32(ptr @go, i32 5, ptr @9), !dbg !100
  %5 = icmp eq i32 %4, 0, !dbg !101
  br i1 %5, label %6, label %7, !dbg !98, !llvm.loop !102

6:                                                ; preds = %3
  call void @cds_spin_exit(ptr @8, ptr %2), !dbg !98
  br label %3, !dbg !98, !llvm.loop !102

7:                                                ; preds = %3
  call void @cds_atomic_store32(ptr @x, i32 5, i32 5, ptr @10), !dbg !104
  call void @cds_func_exit(ptr @11), !dbg !105
  ret ptr null, !dbg !105
}

declare !dbg !106 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

declare !dbg !110 void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #4

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #5

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_load64(ptr) #5

; Function Attrs: nounwind
declare void @cds_spin_enter(i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_spin_exit(ptr, ptr) #5

; Function Attrs: nounwind
declare void @cds_spin_annot(i32, i64, i32) #5

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!19, !20, !21, !22, !23, !24, !25}
!llvm.ident = !{!26}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "out", scope: !2, file: !3, line: 6, type: !13, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "pre2b.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix-pass/r2", checksumkind: CSK_MD5, checksum: "de2b8bbaf28489720c874b574fd2cb77")
!4 = !{!5, !11, !17, !0}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(scope: null, file: !3, line: 20, type: !7, isLocal: true, isDefinition: true)
!7 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 64, elements: !9)
!8 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!9 = !{!10}
!10 = !DISubrange(count: 8)
!11 = !DIGlobalVariableExpression(var: !12, expr: !DIExpression())
!12 = distinct !DIGlobalVariable(name: "x", scope: !2, file: !3, line: 6, type: !13, isLocal: false, isDefinition: true)
!13 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !14, line: 104, baseType: !15)
!14 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!15 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !16)
!16 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!17 = !DIGlobalVariableExpression(var: !18, expr: !DIExpression())
!18 = distinct !DIGlobalVariable(name: "go", scope: !2, file: !3, line: 6, type: !13, isLocal: false, isDefinition: true)
!19 = !{i32 7, !"Dwarf Version", i32 5}
!20 = !{i32 2, !"Debug Info Version", i32 3}
!21 = !{i32 1, !"wchar_size", i32 4}
!22 = !{i32 8, !"PIC Level", i32 2}
!23 = !{i32 7, !"PIE Level", i32 2}
!24 = !{i32 7, !"uwtable", i32 2}
!25 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!26 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!27 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 18, type: !28, scopeLine: 18, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !30)
!28 = !DISubroutineType(types: !29)
!29 = !{!16}
!30 = !{!31, !35}
!31 = !DILocalVariable(name: "p", scope: !27, file: !3, line: 18, type: !32)
!32 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !33, line: 27, baseType: !34)
!33 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!34 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!35 = !DILocalVariable(name: "q", scope: !27, file: !3, line: 18, type: !32)
!36 = distinct !DIAssignID()
!37 = !DILocation(line: 0, scope: !27)
!38 = distinct !DIAssignID()
!39 = !DILocation(line: 18, column: 18, scope: !27)
!40 = !DILocation(line: 18, column: 34, scope: !27)
!41 = !DILocation(line: 18, column: 63, scope: !27)
!42 = !DILocation(line: 19, column: 15, scope: !27)
!43 = !{!44, !44, i64 0}
!44 = !{!"long", !45, i64 0}
!45 = !{!"omnipotent char", !46, i64 0}
!46 = !{!"Simple C/C++ TBAA"}
!47 = !DILocation(line: 19, column: 2, scope: !27)
!48 = !DILocation(line: 19, column: 35, scope: !27)
!49 = !DILocation(line: 19, column: 22, scope: !27)
!50 = !DILocation(line: 20, column: 2, scope: !27)
!51 = !DILocation(line: 21, column: 12, scope: !27)
!52 = !DILocation(line: 21, column: 2, scope: !27)
!53 = !DISubprogram(name: "pthread_create", scope: !54, file: !54, line: 202, type: !55, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!54 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!55 = !DISubroutineType(types: !56)
!56 = !{!16, !57, !59, !71, !75}
!57 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !58)
!58 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !32, size: 64)
!59 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !60)
!60 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !61, size: 64)
!61 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !62)
!62 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !33, line: 62, baseType: !63)
!63 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !33, line: 56, size: 448, elements: !64)
!64 = !{!65, !69}
!65 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !63, file: !33, line: 58, baseType: !66, size: 448)
!66 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 448, elements: !67)
!67 = !{!68}
!68 = !DISubrange(count: 56)
!69 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !63, file: !33, line: 59, baseType: !70, size: 64)
!70 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!71 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !72, size: 64)
!72 = !DISubroutineType(types: !73)
!73 = !{!74, !74}
!74 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!75 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !74)
!76 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 7, type: !72, scopeLine: 7, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !77)
!77 = !{!78, !79}
!78 = !DILocalVariable(name: "arg", arg: 1, scope: !76, file: !3, line: 7, type: !74)
!79 = !DILocalVariable(name: "r", scope: !76, file: !3, line: 8, type: !16)
!80 = !DILocation(line: 8, column: 10, scope: !76)
!81 = !DILocation(line: 0, scope: !76)
!82 = !DILocation(line: 9, column: 2, scope: !76)
!83 = !DILocation(line: 10, column: 8, scope: !84)
!84 = distinct !DILexicalBlock(scope: !76, file: !3, line: 10, column: 6)
!85 = !DILocation(line: 11, column: 10, scope: !84)
!86 = !DILocation(line: 11, column: 36, scope: !84)
!87 = !DILocation(line: 11, column: 6, scope: !84)
!88 = distinct !{!88, !89, !90, !91, !92}
!89 = !DILocation(line: 11, column: 3, scope: !84)
!90 = !DILocation(line: 11, column: 40, scope: !84)
!91 = !{!"llvm.loop.mustprogress"}
!92 = !{!"llvm.loop.unroll.disable"}
!93 = !DILocation(line: 12, column: 2, scope: !76)
!94 = !DILocation(line: 13, column: 2, scope: !76)
!95 = distinct !DISubprogram(name: "w", scope: !3, file: !3, line: 14, type: !72, scopeLine: 14, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !96)
!96 = !{!97}
!97 = !DILocalVariable(name: "arg", arg: 1, scope: !95, file: !3, line: 14, type: !74)
!98 = !DILocation(line: 15, column: 2, scope: !95)
!99 = !DILocation(line: 0, scope: !95)
!100 = !DILocation(line: 15, column: 10, scope: !95)
!101 = !DILocation(line: 15, column: 9, scope: !95)
!102 = distinct !{!102, !98, !103, !91, !92}
!103 = !DILocation(line: 15, column: 28, scope: !95)
!104 = !DILocation(line: 16, column: 2, scope: !95)
!105 = !DILocation(line: 17, column: 2, scope: !95)
!106 = !DISubprogram(name: "pthread_join", scope: !54, file: !54, line: 219, type: !107, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!107 = !DISubroutineType(types: !108)
!108 = !{!16, !32, !109}
!109 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !74, size: 64)
!110 = !DISubprogram(name: "model_assert", scope: !111, file: !111, line: 9, type: !112, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!111 = !DIFile(filename: "/home/bdemsky/mc/benchmarks/wt-next/test/trust/shim/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "5f971f71337ea65ed4eae6e2a2d73c56")
!112 = !DISubroutineType(types: !113)
!113 = !{null, !114, !115, !16}
!114 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
!115 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !116, size: 64)
!116 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !8)
