; ModuleID = 'w128.c'
source_filename = "w128.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

%struct.tp = type { ptr, i64 }

@done = internal unnamed_addr global i32 0, align 4, !dbg !0
@head = internal global %struct.tp zeroinitializer, align 16, !dbg !11
@.str = private unnamed_addr constant [7 x i8] c"w128.c\00", align 1, !dbg !5
@0 = private unnamed_addr constant [12 x i8] c"w128.c:16:2\00", align 1
@1 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@2 = private unnamed_addr constant [13 x i8] c"w128.c:13:12\00", align 1
@3 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !33 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca i64, align 8, !DIAssignID !41
    #dbg_assign(i1 poison, !37, !DIExpression(), !41, ptr %1, !DIExpression(), !42)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5, !dbg !43
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #5, !dbg !44
  call void @cds_atomic_store32(ptr @done, i32 1, i32 5, ptr @0), !dbg !45
  call void @cds_load64(ptr %1), !dbg !46
  %3 = load i64, ptr %1, align 8, !dbg !46, !tbaa !47
  %4 = call i32 @pthread_join(i64 noundef %3, ptr noundef null) #5, !dbg !51
  %5 = load atomic i128, ptr @head seq_cst, align 16, !dbg !52
    #dbg_value(i128 %5, !40, !DIExpression(DW_OP_LLVM_convert, 128, DW_ATE_unsigned, DW_OP_LLVM_convert, 64, DW_ATE_unsigned, DW_OP_stack_value, DW_OP_LLVM_fragment, 0, 64), !42)
    #dbg_value(i128 poison, !40, !DIExpression(DW_OP_LLVM_convert, 128, DW_ATE_unsigned, DW_OP_LLVM_convert, 64, DW_ATE_unsigned, DW_OP_stack_value, DW_OP_LLVM_fragment, 64, 64), !42)
  %6 = and i128 %5, -18446744073709551616, !dbg !53
  %7 = icmp eq i128 %6, 18446744073709551616, !dbg !53
  call void @model_assert(i1 noundef zeroext %7, ptr noundef nonnull @.str, i32 noundef 19) #5, !dbg !53
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5, !dbg !54
  call void @cds_func_exit(ptr @1), !dbg !55
  ret i32 0, !dbg !55
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !56 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !78 {
  call void @cds_func_entry(ptr @3), !dbg !84
    #dbg_value(ptr poison, !80, !DIExpression(), !85)
  br label %2, !dbg !84

2:                                                ; preds = %29, %1
  %3 = load atomic i128, ptr @head seq_cst, align 16, !dbg !86
  %4 = trunc i128 %3 to i64, !dbg !86
  %5 = lshr i128 %3, 64, !dbg !86
  %6 = trunc nuw i128 %5 to i64, !dbg !86
  %7 = inttoptr i64 %4 to ptr, !dbg !86
    #dbg_value(ptr %7, !81, !DIExpression(DW_OP_LLVM_fragment, 0, 64), !87)
    #dbg_value(i64 %6, !81, !DIExpression(DW_OP_LLVM_fragment, 64, 64), !87)
  br label %8, !dbg !88

8:                                                ; preds = %8, %2
  %9 = phi ptr [ %7, %2 ], [ %27, %8 ], !dbg !86
  %10 = phi i64 [ %6, %2 ], [ %28, %8 ], !dbg !86
    #dbg_value(i64 %10, !81, !DIExpression(DW_OP_LLVM_fragment, 64, 64), !87)
    #dbg_value(ptr %9, !81, !DIExpression(DW_OP_LLVM_fragment, 0, 64), !87)
    #dbg_value(ptr %9, !83, !DIExpression(DW_OP_LLVM_fragment, 0, 64), !87)
  %11 = add i64 %10, 1, !dbg !89
    #dbg_value(i64 %11, !83, !DIExpression(DW_OP_LLVM_fragment, 64, 64), !87)
  %12 = ptrtoint ptr %9 to i64, !dbg !91
  %13 = zext i64 %10 to i128, !dbg !91
  %14 = shl nuw i128 %13, 64, !dbg !91
  %15 = zext i64 %12 to i128, !dbg !91
  %16 = or disjoint i128 %14, %15, !dbg !91
  %17 = zext i64 %11 to i128, !dbg !91
  %18 = shl nuw i128 %17, 64, !dbg !91
  %19 = or disjoint i128 %18, %15, !dbg !91
  %20 = cmpxchg weak ptr @head, i128 %16, i128 %19 seq_cst seq_cst, align 16, !dbg !91
  %21 = extractvalue { i128, i1 } %20, 1, !dbg !91
  %22 = extractvalue { i128, i1 } %20, 0, !dbg !91
  %23 = trunc i128 %22 to i64, !dbg !91
  %24 = inttoptr i64 %23 to ptr, !dbg !91
  %25 = lshr i128 %22, 64, !dbg !91
  %26 = trunc nuw i128 %25 to i64, !dbg !91
  %27 = select i1 %21, ptr %9, ptr %24, !dbg !91
  %28 = select i1 %21, i64 %10, i64 %26, !dbg !91
    #dbg_value(i64 %28, !81, !DIExpression(DW_OP_LLVM_fragment, 64, 64), !87)
    #dbg_value(ptr %27, !81, !DIExpression(DW_OP_LLVM_fragment, 0, 64), !87)
  br i1 %21, label %29, label %8, !dbg !92, !llvm.loop !93

29:                                               ; preds = %8
  %30 = call i32 @cds_atomic_load32(ptr @done, i32 5, ptr @2), !dbg !97
  %31 = icmp eq i32 %30, 0, !dbg !98
  br i1 %31, label %2, label %32, !dbg !99, !llvm.loop !100

32:                                               ; preds = %29
  call void @cds_func_exit(ptr @3), !dbg !102
  ret ptr null, !dbg !102
}

declare !dbg !103 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

declare !dbg !107 void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #4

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

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx16,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx16,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx16,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx16,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!25, !26, !27, !28, !29, !30, !31}
!llvm.ident = !{!32}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "done", scope: !2, file: !3, line: 7, type: !21, isLocal: true, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "w128.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "647af5c73939eca15979c85f8728c926")
!4 = !{!5, !11, !0}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(scope: null, file: !3, line: 19, type: !7, isLocal: true, isDefinition: true)
!7 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 56, elements: !9)
!8 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!9 = !{!10}
!10 = !DISubrange(count: 7)
!11 = !DIGlobalVariableExpression(var: !12, expr: !DIExpression())
!12 = distinct !DIGlobalVariable(name: "head", scope: !2, file: !3, line: 6, type: !13, isLocal: true, isDefinition: true)
!13 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !14)
!14 = !DIDerivedType(tag: DW_TAG_typedef, name: "tp", file: !3, line: 5, baseType: !15)
!15 = distinct !DICompositeType(tag: DW_TAG_structure_type, file: !3, line: 5, size: 128, elements: !16)
!16 = !{!17, !19}
!17 = !DIDerivedType(tag: DW_TAG_member, name: "p", scope: !15, file: !3, line: 5, baseType: !18, size: 64)
!18 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!19 = !DIDerivedType(tag: DW_TAG_member, name: "tag", scope: !15, file: !3, line: 5, baseType: !20, size: 64, offset: 64)
!20 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!21 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !22, line: 104, baseType: !23)
!22 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!23 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !24)
!24 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!25 = !{i32 7, !"Dwarf Version", i32 5}
!26 = !{i32 2, !"Debug Info Version", i32 3}
!27 = !{i32 1, !"wchar_size", i32 4}
!28 = !{i32 8, !"PIC Level", i32 2}
!29 = !{i32 7, !"PIE Level", i32 2}
!30 = !{i32 7, !"uwtable", i32 2}
!31 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!32 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!33 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 15, type: !34, scopeLine: 15, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !36)
!34 = !DISubroutineType(types: !35)
!35 = !{!24}
!36 = !{!37, !40}
!37 = !DILocalVariable(name: "p", scope: !33, file: !3, line: 15, type: !38)
!38 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !39, line: 27, baseType: !20)
!39 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!40 = !DILocalVariable(name: "h", scope: !33, file: !3, line: 18, type: !14)
!41 = distinct !DIAssignID()
!42 = !DILocation(line: 0, scope: !33)
!43 = !DILocation(line: 15, column: 18, scope: !33)
!44 = !DILocation(line: 15, column: 31, scope: !33)
!45 = !DILocation(line: 16, column: 2, scope: !33)
!46 = !DILocation(line: 17, column: 15, scope: !33)
!47 = !{!48, !48, i64 0}
!48 = !{!"long", !49, i64 0}
!49 = !{!"omnipotent char", !50, i64 0}
!50 = !{!"Simple C/C++ TBAA"}
!51 = !DILocation(line: 17, column: 2, scope: !33)
!52 = !DILocation(line: 18, column: 9, scope: !33)
!53 = !DILocation(line: 19, column: 2, scope: !33)
!54 = !DILocation(line: 20, column: 12, scope: !33)
!55 = !DILocation(line: 20, column: 2, scope: !33)
!56 = !DISubprogram(name: "pthread_create", scope: !57, file: !57, line: 202, type: !58, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!57 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!58 = !DISubroutineType(types: !59)
!59 = !{!24, !60, !62, !74, !77}
!60 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !61)
!61 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !38, size: 64)
!62 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !63)
!63 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !64, size: 64)
!64 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !65)
!65 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !39, line: 62, baseType: !66)
!66 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !39, line: 56, size: 448, elements: !67)
!67 = !{!68, !72}
!68 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !66, file: !39, line: 58, baseType: !69, size: 448)
!69 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 448, elements: !70)
!70 = !{!71}
!71 = !DISubrange(count: 56)
!72 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !66, file: !39, line: 59, baseType: !73, size: 64)
!73 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!74 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !75, size: 64)
!75 = !DISubroutineType(types: !76)
!76 = !{!18, !18}
!77 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !18)
!78 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 8, type: !75, scopeLine: 8, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !79)
!79 = !{!80, !81, !83}
!80 = !DILocalVariable(name: "arg", arg: 1, scope: !78, file: !3, line: 8, type: !18)
!81 = !DILocalVariable(name: "o", scope: !82, file: !3, line: 11, type: !14)
!82 = distinct !DILexicalBlock(scope: !78, file: !3, line: 10, column: 5)
!83 = !DILocalVariable(name: "n", scope: !82, file: !3, line: 11, type: !14)
!84 = !DILocation(line: 10, column: 2, scope: !78)
!85 = !DILocation(line: 0, scope: !78)
!86 = !DILocation(line: 11, column: 10, scope: !82)
!87 = !DILocation(line: 0, scope: !82)
!88 = !DILocation(line: 12, column: 3, scope: !82)
!89 = !DILocation(line: 12, column: 33, scope: !90)
!90 = distinct !DILexicalBlock(scope: !82, file: !3, line: 12, column: 6)
!91 = !DILocation(line: 12, column: 48, scope: !82)
!92 = !DILocation(line: 12, column: 38, scope: !90)
!93 = distinct !{!93, !88, !94, !95, !96}
!94 = !DILocation(line: 12, column: 90, scope: !82)
!95 = !{!"llvm.loop.mustprogress"}
!96 = !{!"llvm.loop.unroll.disable"}
!97 = !DILocation(line: 13, column: 12, scope: !78)
!98 = !DILocation(line: 13, column: 11, scope: !78)
!99 = !DILocation(line: 13, column: 2, scope: !82)
!100 = distinct !{!100, !84, !101, !95, !96}
!101 = !DILocation(line: 13, column: 30, scope: !78)
!102 = !DILocation(line: 14, column: 2, scope: !78)
!103 = !DISubprogram(name: "pthread_join", scope: !57, file: !57, line: 219, type: !104, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!104 = !DISubroutineType(types: !105)
!105 = !{!24, !38, !106}
!106 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !18, size: 64)
!107 = !DISubprogram(name: "model_assert", scope: !108, file: !108, line: 9, type: !109, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!108 = !DIFile(filename: "/home/bdemsky/mc/benchmarks/wt-review2/test/trust/shim/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "5f971f71337ea65ed4eae6e2a2d73c56")
!109 = !DISubroutineType(types: !110)
!110 = !{null, !111, !112, !24}
!111 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
!112 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !113, size: 64)
!113 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !8)
