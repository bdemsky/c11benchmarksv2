; ModuleID = 'fai1.c'
source_filename = "fai1.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@z = dso_local local_unnamed_addr global i32 0, align 4, !dbg !0
@out = dso_local local_unnamed_addr global i32 0, align 4, !dbg !19
@.str = private unnamed_addr constant [7 x i8] c"fai1.c\00", align 1, !dbg !5
@x = dso_local global i32 0, align 4, !dbg !11
@y = dso_local local_unnamed_addr global i32 0, align 4, !dbg !17
@0 = private unnamed_addr constant [12 x i8] c"fai1.c:17:2\00", align 1
@1 = private unnamed_addr constant [12 x i8] c"fai1.c:19:2\00", align 1
@2 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@3 = private unnamed_addr constant [9 x i8] c"fai1.c:8\00", align 1
@4 = private unnamed_addr constant [11 x i8] c"fai1.c:8:3\00", align 1
@5 = private unnamed_addr constant [12 x i8] c"fai1.c:9:11\00", align 1
@6 = private unnamed_addr constant [12 x i8] c"fai1.c:10:3\00", align 1
@7 = private unnamed_addr constant [12 x i8] c"fai1.c:12:7\00", align 1
@8 = private unnamed_addr constant [12 x i8] c"fai1.c:14:2\00", align 1
@9 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !29 {
  call void @cds_func_entry(ptr @2)
  %1 = alloca i64, align 8, !DIAssignID !37
    #dbg_assign(i1 poison, !33, !DIExpression(), !37, ptr %1, !DIExpression(), !38)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5, !dbg !39
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #5, !dbg !40
  call void @cds_atomic_store32(ptr @z, i32 1, i32 5, ptr @0), !dbg !41
  call void @cds_load64(ptr %1), !dbg !42
  %3 = load i64, ptr %1, align 8, !dbg !42, !tbaa !43
  %4 = call i32 @pthread_join(i64 noundef %3, ptr noundef null) #5, !dbg !47
  %5 = call i32 @cds_atomic_load32(ptr @out, i32 5, ptr @1), !dbg !48
  %6 = icmp eq i32 %5, 0, !dbg !48
  call void @model_assert(i1 noundef zeroext %6, ptr noundef nonnull @.str, i32 noundef 19) #5, !dbg !48
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5, !dbg !49
  call void @cds_func_exit(ptr @2), !dbg !50
  ret i32 0, !dbg !50
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !51 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !74 {
  call void @cds_func_entry(ptr @9), !dbg !81
    #dbg_value(ptr poison, !76, !DIExpression(), !82)
  br label %2, !dbg !81

2:                                                ; preds = %12, %1
  %3 = call i64 @cds_spin_begin(i32 1), !dbg !83
  call void @cds_zne_fai_since(ptr @x, ptr @3, i64 %3), !dbg !83
  %4 = call i32 @cds_atomic_fetch_add32(ptr @x, i32 1, i32 5, ptr @4), !dbg !83
  %5 = call i32 @cds_atomic_load32(ptr @y, i32 5, ptr @5), !dbg !84
    #dbg_value(i32 %5, !77, !DIExpression(), !85)
  %6 = call i32 @cds_atomic_fetch_sub32(ptr @x, i32 1, i32 5, ptr @6), !dbg !86
  %7 = icmp eq i32 %5, 1, !dbg !87
  br i1 %7, label %11, label %8, !dbg !87

8:                                                ; preds = %2
  %9 = call i32 @cds_atomic_load32(ptr @z, i32 5, ptr @7), !dbg !89
  %10 = icmp eq i32 %9, 0, !dbg !89
  br i1 %10, label %11, label %13

11:                                               ; preds = %8, %2
  br label %12, !dbg !83

12:                                               ; preds = %11
  call void @cds_spin_end(ptr @3, i64 %3), !dbg !83
  br label %2, !dbg !83, !llvm.loop !91

13:                                               ; preds = %8
  call void @cds_atomic_store32(ptr @out, i32 1, i32 5, ptr @8), !dbg !95
  call void @cds_func_exit(ptr @9), !dbg !96
  ret ptr null, !dbg !96
}

declare !dbg !97 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

declare !dbg !101 void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #4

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
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_sub32(ptr, i32, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_load64(ptr) #5

declare i64 @cds_spin_begin(i32)

declare void @cds_spin_end(ptr, i64)

declare void @cds_zne_fai_since(ptr, ptr, i64)

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!21, !22, !23, !24, !25, !26, !27}
!llvm.ident = !{!28}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "z", scope: !2, file: !3, line: 5, type: !13, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "fai1.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "b62890aa81c33baaea10e4cc1bd28294")
!4 = !{!5, !11, !17, !0, !19}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(scope: null, file: !3, line: 19, type: !7, isLocal: true, isDefinition: true)
!7 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 56, elements: !9)
!8 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!9 = !{!10}
!10 = !DISubrange(count: 7)
!11 = !DIGlobalVariableExpression(var: !12, expr: !DIExpression())
!12 = distinct !DIGlobalVariable(name: "x", scope: !2, file: !3, line: 5, type: !13, isLocal: false, isDefinition: true)
!13 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !14, line: 104, baseType: !15)
!14 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!15 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !16)
!16 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!17 = !DIGlobalVariableExpression(var: !18, expr: !DIExpression())
!18 = distinct !DIGlobalVariable(name: "y", scope: !2, file: !3, line: 5, type: !13, isLocal: false, isDefinition: true)
!19 = !DIGlobalVariableExpression(var: !20, expr: !DIExpression())
!20 = distinct !DIGlobalVariable(name: "out", scope: !2, file: !3, line: 5, type: !13, isLocal: false, isDefinition: true)
!21 = !{i32 7, !"Dwarf Version", i32 5}
!22 = !{i32 2, !"Debug Info Version", i32 3}
!23 = !{i32 1, !"wchar_size", i32 4}
!24 = !{i32 8, !"PIC Level", i32 2}
!25 = !{i32 7, !"PIE Level", i32 2}
!26 = !{i32 7, !"uwtable", i32 2}
!27 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!28 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!29 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 16, type: !30, scopeLine: 16, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !32)
!30 = !DISubroutineType(types: !31)
!31 = !{!16}
!32 = !{!33}
!33 = !DILocalVariable(name: "p", scope: !29, file: !3, line: 16, type: !34)
!34 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !35, line: 27, baseType: !36)
!35 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!36 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!37 = distinct !DIAssignID()
!38 = !DILocation(line: 0, scope: !29)
!39 = !DILocation(line: 16, column: 18, scope: !29)
!40 = !DILocation(line: 16, column: 31, scope: !29)
!41 = !DILocation(line: 17, column: 2, scope: !29)
!42 = !DILocation(line: 18, column: 15, scope: !29)
!43 = !{!44, !44, i64 0}
!44 = !{!"long", !45, i64 0}
!45 = !{!"omnipotent char", !46, i64 0}
!46 = !{!"Simple C/C++ TBAA"}
!47 = !DILocation(line: 18, column: 2, scope: !29)
!48 = !DILocation(line: 19, column: 2, scope: !29)
!49 = !DILocation(line: 20, column: 12, scope: !29)
!50 = !DILocation(line: 20, column: 2, scope: !29)
!51 = !DISubprogram(name: "pthread_create", scope: !52, file: !52, line: 202, type: !53, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!52 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!53 = !DISubroutineType(types: !54)
!54 = !{!16, !55, !57, !69, !73}
!55 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !56)
!56 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !34, size: 64)
!57 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !58)
!58 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !59, size: 64)
!59 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !60)
!60 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !35, line: 62, baseType: !61)
!61 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !35, line: 56, size: 448, elements: !62)
!62 = !{!63, !67}
!63 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !61, file: !35, line: 58, baseType: !64, size: 448)
!64 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 448, elements: !65)
!65 = !{!66}
!66 = !DISubrange(count: 56)
!67 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !61, file: !35, line: 59, baseType: !68, size: 64)
!68 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!69 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !70, size: 64)
!70 = !DISubroutineType(types: !71)
!71 = !{!72, !72}
!72 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!73 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !72)
!74 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 6, type: !70, scopeLine: 6, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !75)
!75 = !{!76, !77}
!76 = !DILocalVariable(name: "arg", arg: 1, scope: !74, file: !3, line: 6, type: !72)
!77 = !DILocalVariable(name: "v", scope: !78, file: !3, line: 9, type: !16)
!78 = distinct !DILexicalBlock(scope: !79, file: !3, line: 7, column: 11)
!79 = distinct !DILexicalBlock(scope: !80, file: !3, line: 7, column: 2)
!80 = distinct !DILexicalBlock(scope: !74, file: !3, line: 7, column: 2)
!81 = !DILocation(line: 7, column: 2, scope: !74)
!82 = !DILocation(line: 0, scope: !74)
!83 = !DILocation(line: 8, column: 3, scope: !78)
!84 = !DILocation(line: 9, column: 11, scope: !78)
!85 = !DILocation(line: 0, scope: !78)
!86 = !DILocation(line: 10, column: 3, scope: !78)
!87 = !DILocation(line: 11, column: 9, scope: !88)
!88 = distinct !DILexicalBlock(scope: !78, file: !3, line: 11, column: 7)
!89 = !DILocation(line: 12, column: 7, scope: !90)
!90 = distinct !DILexicalBlock(scope: !78, file: !3, line: 12, column: 7)
!91 = distinct !{!91, !92, !93, !94}
!92 = !DILocation(line: 7, column: 2, scope: !80)
!93 = !DILocation(line: 13, column: 2, scope: !80)
!94 = !{!"llvm.loop.unroll.disable"}
!95 = !DILocation(line: 14, column: 2, scope: !74)
!96 = !DILocation(line: 15, column: 2, scope: !74)
!97 = !DISubprogram(name: "pthread_join", scope: !52, file: !52, line: 219, type: !98, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!98 = !DISubroutineType(types: !99)
!99 = !{!16, !34, !100}
!100 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !72, size: 64)
!101 = !DISubprogram(name: "model_assert", scope: !102, file: !102, line: 9, type: !103, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!102 = !DIFile(filename: "/home/bdemsky/mc/benchmarks/wt-review2/test/trust/shim/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "5f971f71337ea65ed4eae6e2a2d73c56")
!103 = !DISubroutineType(types: !104)
!104 = !{null, !105, !106, !16}
!105 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
!106 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !107, size: 64)
!107 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !8)
