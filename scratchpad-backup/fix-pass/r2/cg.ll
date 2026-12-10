; ModuleID = 'cg.c'
source_filename = "cg.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@t.tbl = internal unnamed_addr constant [2 x ptr] [ptr blockaddress(@t, %2), ptr blockaddress(@t, %8)], align 16, !dbg !0
@x = dso_local local_unnamed_addr global i32 0, align 4, !dbg !9
@0 = private unnamed_addr constant [10 x i8] c"cg.c:7:12\00", align 1
@1 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local noalias noundef ptr @t(ptr noundef readnone captures(none) %0) local_unnamed_addr #0 !dbg !2 {
  call void @cds_func_entry(ptr @1), !dbg !30
    #dbg_value(ptr %0, !16, !DIExpression(), !31)
  br label %2, !dbg !30

2:                                                ; preds = %1, %2
    #dbg_label(!17, !32)
  %3 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @0), !dbg !33
  %4 = and i32 %3, 1, !dbg !34
  %5 = zext nneg i32 %4 to i64, !dbg !35
  %6 = getelementptr inbounds nuw [2 x ptr], ptr @t.tbl, i64 0, i64 %5, !dbg !35
  %7 = load ptr, ptr %6, align 8, !dbg !35, !tbaa !36
  indirectbr ptr %7, [label %2, label %8]

8:                                                ; preds = %2
    #dbg_label(!18, !40)
  call void @cds_func_exit(ptr @1), !dbg !41
  ret ptr null, !dbg !41
}

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #1

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #1

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #1

attributes #0 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind }

!llvm.dbg.cu = !{!7}
!llvm.module.flags = !{!22, !23, !24, !25, !26, !27, !28}
!llvm.ident = !{!29}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "tbl", scope: !2, file: !3, line: 5, type: !19, isLocal: true, isDefinition: true)
!2 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 4, type: !4, scopeLine: 4, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !7, retainedNodes: !15)
!3 = !DIFile(filename: "cg.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix-pass/r2", checksumkind: CSK_MD5, checksum: "d170eee59ebd0f7defeb3fbac1f273dd")
!4 = !DISubroutineType(types: !5)
!5 = !{!6, !6}
!6 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!7 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !8, splitDebugInlining: false, nameTableKind: None)
!8 = !{!0, !9}
!9 = !DIGlobalVariableExpression(var: !10, expr: !DIExpression())
!10 = distinct !DIGlobalVariable(name: "x", scope: !7, file: !3, line: 3, type: !11, isLocal: false, isDefinition: true)
!11 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !12, line: 104, baseType: !13)
!12 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!13 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !14)
!14 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!15 = !{!16, !17, !18}
!16 = !DILocalVariable(name: "arg", arg: 1, scope: !2, file: !3, line: 4, type: !6)
!17 = !DILabel(scope: !2, name: "again", file: !3, line: 6, column: 1)
!18 = !DILabel(scope: !2, name: "done", file: !3, line: 8, column: 1)
!19 = !DICompositeType(tag: DW_TAG_array_type, baseType: !6, size: 128, elements: !20)
!20 = !{!21}
!21 = !DISubrange(count: 2)
!22 = !{i32 7, !"Dwarf Version", i32 5}
!23 = !{i32 2, !"Debug Info Version", i32 3}
!24 = !{i32 1, !"wchar_size", i32 4}
!25 = !{i32 8, !"PIC Level", i32 2}
!26 = !{i32 7, !"PIE Level", i32 2}
!27 = !{i32 7, !"uwtable", i32 2}
!28 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!29 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!30 = !DILocation(line: 5, column: 2, scope: !2)
!31 = !DILocation(line: 0, scope: !2)
!32 = !DILocation(line: 6, column: 1, scope: !2)
!33 = !DILocation(line: 7, column: 12, scope: !2)
!34 = !DILocation(line: 7, column: 28, scope: !2)
!35 = !DILocation(line: 7, column: 8, scope: !2)
!36 = !{!37, !37, i64 0}
!37 = !{!"any pointer", !38, i64 0}
!38 = !{!"omnipotent char", !39, i64 0}
!39 = !{!"Simple C/C++ TBAA"}
!40 = !DILocation(line: 8, column: 1, scope: !2)
!41 = !DILocation(line: 9, column: 2, scope: !2)
