; ModuleID = 'faiok.c'
source_filename = "faiok.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@y = dso_local local_unnamed_addr global i32 0, align 4, !dbg !0
@x = dso_local global i32 0, align 4, !dbg !11
@.str = private unnamed_addr constant [8 x i8] c"faiok.c\00", align 1, !dbg !5
@0 = private unnamed_addr constant [14 x i8] c"faiok.c:12:60\00", align 1
@1 = private unnamed_addr constant [14 x i8] c"faiok.c:13:22\00", align 1
@2 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@3 = private unnamed_addr constant [10 x i8] c"faiok.c:9\00", align 1
@4 = private unnamed_addr constant [10 x i8] c"faiok.c:7\00", align 1
@5 = private unnamed_addr constant [12 x i8] c"faiok.c:7:3\00", align 1
@6 = private unnamed_addr constant [12 x i8] c"faiok.c:8:7\00", align 1
@7 = private unnamed_addr constant [12 x i8] c"faiok.c:9:3\00", align 1
@8 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !25 {
  call void @cds_func_entry(ptr @2)
  %1 = alloca i64, align 8, !DIAssignID !33
    #dbg_assign(i1 poison, !29, !DIExpression(), !33, ptr %1, !DIExpression(), !34)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5, !dbg !35
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #5, !dbg !36
  call void @cds_atomic_store32(ptr @y, i32 1, i32 5, ptr @0), !dbg !37
  call void @cds_load64(ptr %1), !dbg !38
  %3 = load i64, ptr %1, align 8, !dbg !38, !tbaa !39
  %4 = call i32 @pthread_join(i64 noundef %3, ptr noundef null) #5, !dbg !43
  %5 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @1), !dbg !44
  %6 = icmp eq i32 %5, 1, !dbg !44
  call void @model_assert(i1 noundef zeroext %6, ptr noundef nonnull @.str, i32 noundef 13) #5, !dbg !44
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5, !dbg !45
  call void @cds_func_exit(ptr @2), !dbg !46
  ret i32 0, !dbg !46
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !47 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !70 {
  call void @cds_func_entry(ptr @8), !dbg !73
    #dbg_value(ptr poison, !72, !DIExpression(), !74)
  %2 = alloca [2 x i64], align 8, !dbg !73
  br label %3, !dbg !73

3:                                                ; preds = %9, %1
  call void @cds_spin_enter(i32 1, ptr %2), !dbg !75
  %4 = call i32 @cds_atomic_fetch_add32(ptr @x, i32 1, i32 5, ptr @5), !dbg !75
  %5 = call i32 @cds_atomic_load32(ptr @y, i32 5, ptr @6), !dbg !79
  %6 = icmp eq i32 %5, 0, !dbg !79
  br i1 %6, label %7, label %10, !dbg !79

7:                                                ; preds = %3
  call void @cds_zne_fai_rec(ptr @x, ptr @3, ptr %2), !dbg !81
  %8 = call i32 @cds_atomic_fetch_sub32(ptr @x, i32 1, i32 5, ptr @7), !dbg !81
  br label %9, !dbg !82

9:                                                ; preds = %7
  call void @cds_spin_exit(ptr @4, ptr %2), !dbg !82
  br label %3, !dbg !82, !llvm.loop !83

10:                                               ; preds = %3
  call void @cds_func_exit(ptr @8), !dbg !87
  ret ptr null, !dbg !87
}

declare !dbg !88 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

declare !dbg !92 void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #4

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

; Function Attrs: nounwind
declare void @cds_spin_enter(i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_spin_exit(ptr, ptr) #5

; Function Attrs: nounwind
declare void @cds_zne_fai_rec(ptr, ptr, ptr) #5

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!17, !18, !19, !20, !21, !22, !23}
!llvm.ident = !{!24}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "y", scope: !2, file: !3, line: 4, type: !13, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "faiok.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix-pass/r2", checksumkind: CSK_MD5, checksum: "26cd7ecc49ac65ed44b2fbe7848eeb30")
!4 = !{!5, !11, !0}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(scope: null, file: !3, line: 13, type: !7, isLocal: true, isDefinition: true)
!7 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 64, elements: !9)
!8 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!9 = !{!10}
!10 = !DISubrange(count: 8)
!11 = !DIGlobalVariableExpression(var: !12, expr: !DIExpression())
!12 = distinct !DIGlobalVariable(name: "x", scope: !2, file: !3, line: 4, type: !13, isLocal: false, isDefinition: true)
!13 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !14, line: 104, baseType: !15)
!14 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!15 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !16)
!16 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!17 = !{i32 7, !"Dwarf Version", i32 5}
!18 = !{i32 2, !"Debug Info Version", i32 3}
!19 = !{i32 1, !"wchar_size", i32 4}
!20 = !{i32 8, !"PIC Level", i32 2}
!21 = !{i32 7, !"PIE Level", i32 2}
!22 = !{i32 7, !"uwtable", i32 2}
!23 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!24 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!25 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 12, type: !26, scopeLine: 12, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !28)
!26 = !DISubroutineType(types: !27)
!27 = !{!16}
!28 = !{!29}
!29 = !DILocalVariable(name: "p", scope: !25, file: !3, line: 12, type: !30)
!30 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !31, line: 27, baseType: !32)
!31 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!32 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!33 = distinct !DIAssignID()
!34 = !DILocation(line: 0, scope: !25)
!35 = !DILocation(line: 12, column: 18, scope: !25)
!36 = !DILocation(line: 12, column: 31, scope: !25)
!37 = !DILocation(line: 12, column: 60, scope: !25)
!38 = !DILocation(line: 13, column: 15, scope: !25)
!39 = !{!40, !40, i64 0}
!40 = !{!"long", !41, i64 0}
!41 = !{!"omnipotent char", !42, i64 0}
!42 = !{!"Simple C/C++ TBAA"}
!43 = !DILocation(line: 13, column: 2, scope: !25)
!44 = !DILocation(line: 13, column: 22, scope: !25)
!45 = !DILocation(line: 13, column: 62, scope: !25)
!46 = !DILocation(line: 13, column: 52, scope: !25)
!47 = !DISubprogram(name: "pthread_create", scope: !48, file: !48, line: 202, type: !49, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!48 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!49 = !DISubroutineType(types: !50)
!50 = !{!16, !51, !53, !65, !69}
!51 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !52)
!52 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !30, size: 64)
!53 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !54)
!54 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !55, size: 64)
!55 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !56)
!56 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !31, line: 62, baseType: !57)
!57 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !31, line: 56, size: 448, elements: !58)
!58 = !{!59, !63}
!59 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !57, file: !31, line: 58, baseType: !60, size: 448)
!60 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 448, elements: !61)
!61 = !{!62}
!62 = !DISubrange(count: 56)
!63 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !57, file: !31, line: 59, baseType: !64, size: 64)
!64 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!65 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !66, size: 64)
!66 = !DISubroutineType(types: !67)
!67 = !{!68, !68}
!68 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!69 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !68)
!70 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 5, type: !66, scopeLine: 5, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !71)
!71 = !{!72}
!72 = !DILocalVariable(name: "arg", arg: 1, scope: !70, file: !3, line: 5, type: !68)
!73 = !DILocation(line: 6, column: 2, scope: !70)
!74 = !DILocation(line: 0, scope: !70)
!75 = !DILocation(line: 7, column: 3, scope: !76)
!76 = distinct !DILexicalBlock(scope: !77, file: !3, line: 6, column: 11)
!77 = distinct !DILexicalBlock(scope: !78, file: !3, line: 6, column: 2)
!78 = distinct !DILexicalBlock(scope: !70, file: !3, line: 6, column: 2)
!79 = !DILocation(line: 8, column: 7, scope: !80)
!80 = distinct !DILexicalBlock(scope: !76, file: !3, line: 8, column: 7)
!81 = !DILocation(line: 9, column: 3, scope: !76)
!82 = !DILocation(line: 6, column: 2, scope: !77)
!83 = distinct !{!83, !84, !85, !86}
!84 = !DILocation(line: 6, column: 2, scope: !78)
!85 = !DILocation(line: 10, column: 2, scope: !78)
!86 = !{!"llvm.loop.unroll.disable"}
!87 = !DILocation(line: 11, column: 2, scope: !70)
!88 = !DISubprogram(name: "pthread_join", scope: !48, file: !48, line: 219, type: !89, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!89 = !DISubroutineType(types: !90)
!90 = !{!16, !30, !91}
!91 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !68, size: 64)
!92 = !DISubprogram(name: "model_assert", scope: !93, file: !93, line: 9, type: !94, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!93 = !DIFile(filename: "/home/bdemsky/mc/benchmarks/wt-next/test/trust/shim/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "5f971f71337ea65ed4eae6e2a2d73c56")
!94 = !DISubroutineType(types: !95)
!95 = !{null, !96, !97, !16}
!96 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
!97 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !98, size: 64)
!98 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !8)
