; ModuleID = 'inv1.c'
source_filename = "inv1.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@x = internal global i32 0, align 4, !dbg !0
@.str = private unnamed_addr constant [32 x i8] c"cur=%d x=%d (expect cur=6 x=7)\0A\00", align 1, !dbg !5
@.str.1 = private unnamed_addr constant [7 x i8] c"inv1.c\00", align 1, !dbg !11
@0 = private unnamed_addr constant [9 x i8] c"inv1.c:8\00", align 1
@1 = private unnamed_addr constant [12 x i8] c"inv1.c:8:40\00", align 1
@2 = private unnamed_addr constant [2 x i8] c"f\00", align 1
@3 = private unnamed_addr constant [13 x i8] c"inv1.c:11:39\00", align 1
@4 = private unnamed_addr constant [5 x i8] c"main\00", align 1

; Function Attrs: nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local i32 @f() local_unnamed_addr #0 !dbg !28 {
  call void @cds_func_entry(ptr @2), !dbg !34
    #dbg_value(i32 0, !32, !DIExpression(), !35)
    #dbg_value(i32 1, !33, !DIExpression(), !35)
  br label %4, !dbg !34

1:                                                ; preds = %4
    #dbg_value(i32 %6, !32, !DIExpression(), !35)
    #dbg_value(i32 %6, !33, !DIExpression(), !35)
  %2 = icmp eq i32 %6, 5, !dbg !36
  br i1 %2, label %7, label %3, !dbg !34

3:                                                ; preds = %1
  call void @cds_spin_end(ptr @0, i64 %5), !dbg !34
  br label %4, !dbg !34

4:                                                ; preds = %3, %0
    #dbg_value(i32 poison, !32, !DIExpression(), !35)
  %5 = call i64 @cds_spin_begin(i32 1), !dbg !37
  %6 = call i32 @cds_atomic_fetch_add32(ptr @x, i32 1, i32 5, ptr @1), !dbg !37
    #dbg_value(i32 %6, !33, !DIExpression(), !35)
  br label %1, !dbg !34, !llvm.loop !39

7:                                                ; preds = %1
  call void @cds_func_exit(ptr @2), !dbg !43
  ret i32 %6, !dbg !43
}

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #1 !dbg !44 {
  call void @cds_func_entry(ptr @4), !dbg !48
  %1 = tail call i32 @f(), !dbg !48
    #dbg_value(i32 %1, !46, !DIExpression(), !49)
  %2 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @3), !dbg !50
    #dbg_value(i32 %2, !47, !DIExpression(), !49)
  %3 = tail call i32 (ptr, ...) @printf(ptr noundef nonnull dereferenceable(1) @.str, i32 noundef %1, i32 noundef %2), !dbg !51
  %4 = icmp eq i32 %2, 7, !dbg !52
  tail call void @model_assert(i1 noundef zeroext %4, ptr noundef nonnull @.str.1, i32 noundef 11) #4, !dbg !52
  call void @cds_func_exit(ptr @4), !dbg !53
  ret i32 0, !dbg !53
}

; Function Attrs: nofree nounwind
declare !dbg !54 noundef i32 @printf(ptr noundef readonly captures(none), ...) local_unnamed_addr #2

declare !dbg !61 void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #3

declare i64 @cds_spin_begin(i32)

declare void @cds_spin_end(ptr, i64)

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #4

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_fetch_add32(ptr, i32, i32, ptr) #4

attributes #0 = { nofree noinline norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { nofree nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!20, !21, !22, !23, !24, !25, !26}
!llvm.ident = !{!27}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "x", scope: !2, file: !3, line: 5, type: !16, isLocal: true, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "inv1.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix-pass/r2", checksumkind: CSK_MD5, checksum: "da6a7fee413bfe295059443f04da3882")
!4 = !{!5, !11, !0}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(scope: null, file: !3, line: 11, type: !7, isLocal: true, isDefinition: true)
!7 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 256, elements: !9)
!8 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!9 = !{!10}
!10 = !DISubrange(count: 32)
!11 = !DIGlobalVariableExpression(var: !12, expr: !DIExpression())
!12 = distinct !DIGlobalVariable(scope: null, file: !3, line: 11, type: !13, isLocal: true, isDefinition: true)
!13 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 56, elements: !14)
!14 = !{!15}
!15 = !DISubrange(count: 7)
!16 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !17, line: 104, baseType: !18)
!17 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!18 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !19)
!19 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!20 = !{i32 7, !"Dwarf Version", i32 5}
!21 = !{i32 2, !"Debug Info Version", i32 3}
!22 = !{i32 1, !"wchar_size", i32 4}
!23 = !{i32 8, !"PIC Level", i32 2}
!24 = !{i32 7, !"PIE Level", i32 2}
!25 = !{i32 7, !"uwtable", i32 2}
!26 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!27 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!28 = distinct !DISubprogram(name: "f", scope: !3, file: !3, line: 6, type: !29, scopeLine: 6, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !31)
!29 = !DISubroutineType(types: !30)
!30 = !{!19}
!31 = !{!32, !33}
!32 = !DILocalVariable(name: "prev", scope: !28, file: !3, line: 7, type: !19)
!33 = !DILocalVariable(name: "cur", scope: !28, file: !3, line: 7, type: !19)
!34 = !DILocation(line: 8, column: 2, scope: !28)
!35 = !DILocation(line: 0, scope: !28)
!36 = !DILocation(line: 8, column: 14, scope: !28)
!37 = !DILocation(line: 8, column: 40, scope: !38)
!38 = distinct !DILexicalBlock(scope: !28, file: !3, line: 8, column: 20)
!39 = distinct !{!39, !34, !40, !41, !42}
!40 = !DILocation(line: 8, column: 65, scope: !28)
!41 = !{!"llvm.loop.mustprogress"}
!42 = !{!"llvm.loop.unroll.disable"}
!43 = !DILocation(line: 9, column: 2, scope: !28)
!44 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 11, type: !29, scopeLine: 11, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !45)
!45 = !{!46, !47}
!46 = !DILocalVariable(name: "c", scope: !44, file: !3, line: 11, type: !19)
!47 = !DILocalVariable(name: "v", scope: !44, file: !3, line: 11, type: !19)
!48 = !DILocation(line: 11, column: 26, scope: !44)
!49 = !DILocation(line: 0, scope: !44)
!50 = !DILocation(line: 11, column: 39, scope: !44)
!51 = !DILocation(line: 11, column: 56, scope: !44)
!52 = !DILocation(line: 11, column: 106, scope: !44)
!53 = !DILocation(line: 11, column: 122, scope: !44)
!54 = !DISubprogram(name: "printf", scope: !55, file: !55, line: 370, type: !56, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!55 = !DIFile(filename: "/usr/include/stdio.h", directory: "", checksumkind: CSK_MD5, checksum: "1737dfad03570987edca7e059644f741")
!56 = !DISubroutineType(types: !57)
!57 = !{!19, !58, null}
!58 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !59)
!59 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !60, size: 64)
!60 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !8)
!61 = !DISubprogram(name: "model_assert", scope: !62, file: !62, line: 9, type: !63, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!62 = !DIFile(filename: "/home/bdemsky/mc/benchmarks/wt-next/test/trust/shim/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "5f971f71337ea65ed4eae6e2a2d73c56")
!63 = !DISubroutineType(types: !64)
!64 = !{null, !65, !59, !19}
!65 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
