; ModuleID = 'nest2.c'
source_filename = "nest2.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@y = internal unnamed_addr global i32 0, align 4, !dbg !0
@x = internal global i32 0, align 4, !dbg !5
@0 = private unnamed_addr constant [13 x i8] c"nest2.c:15:2\00", align 1
@1 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@2 = private unnamed_addr constant [10 x i8] c"nest2.c:8\00", align 1
@3 = private unnamed_addr constant [13 x i8] c"nest2.c:6:10\00", align 1
@4 = private unnamed_addr constant [13 x i8] c"nest2.c:8:11\00", align 1
@5 = private unnamed_addr constant [12 x i8] c"nest2.c:9:7\00", align 1
@6 = private unnamed_addr constant [2 x i8] c"t\00", align 1
@7 = private unnamed_addr constant [14 x i8] c"nest2.c:13:29\00", align 1
@8 = private unnamed_addr constant [2 x i8] c"u\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !19 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca i64, align 8, !DIAssignID !28
    #dbg_assign(i1 poison, !23, !DIExpression(), !28, ptr %1, !DIExpression(), !29)
  %2 = alloca i64, align 8, !DIAssignID !30
    #dbg_assign(i1 poison, !27, !DIExpression(), !30, ptr %2, !DIExpression(), !29)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #6, !dbg !31
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #6, !dbg !31
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #6, !dbg !32
  %4 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @u, ptr noundef null) #6, !dbg !33
  call void @cds_atomic_store32(ptr @y, i32 1, i32 5, ptr @0), !dbg !34
  call void @cds_load64(ptr %1), !dbg !35
  %5 = load i64, ptr %1, align 8, !dbg !35, !tbaa !36
  %6 = call i32 @pthread_join(i64 noundef %5, ptr noundef null) #6, !dbg !40
  call void @cds_load64(ptr %2), !dbg !41
  %7 = load i64, ptr %2, align 8, !dbg !41, !tbaa !36
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #6, !dbg !42
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #6, !dbg !43
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #6, !dbg !43
  call void @cds_func_exit(ptr @1), !dbg !44
  ret i32 0, !dbg !44
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !45 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !69 {
  call void @cds_func_entry(ptr @6), !dbg !73
    #dbg_value(ptr poison, !71, !DIExpression(), !74)
  %2 = alloca [2 x i64], align 8, !dbg !73
  %3 = alloca [2 x i64], align 8, !dbg !73
  %4 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @3), !dbg !73
    #dbg_value(i32 %4, !72, !DIExpression(), !74)
  br label %5, !dbg !75

5:                                                ; preds = %18, %1
  %6 = phi i32 [ %4, %1 ], [ %17, %18 ], !dbg !76
    #dbg_value(i32 %6, !72, !DIExpression(), !74)
  call void @cds_spin_enter(i32 0, ptr %3), !dbg !77
  br label %7, !dbg !77

7:                                                ; preds = %10, %5
  call void @cds_spin_enter(i32 1, ptr %2), !dbg !81
  call void @cds_spin_annot(i32 33, i64 0, i32 32), !dbg !81
  %8 = call i32 @cds_atomic_load32(ptr @y, i32 5, ptr @4), !dbg !81
  %9 = icmp eq i32 %8, 0, !dbg !82
  br i1 %9, label %10, label %11, !dbg !77, !llvm.loop !83

10:                                               ; preds = %7
  call void @cds_spin_exit(ptr @2, ptr %2), !dbg !77
  br label %7, !dbg !77, !llvm.loop !83

11:                                               ; preds = %7
  %12 = call i32 @cds_atomic_compare_exchange32_v1(ptr @x, i32 %6, i32 42, i32 5, i32 5, ptr @5), !dbg !87
  %13 = icmp eq i32 %12, %6, !dbg !87
  %14 = insertvalue { i32, i1 } undef, i32 %12, 0, !dbg !87
  %15 = insertvalue { i32, i1 } %14, i1 %13, 1, !dbg !87
  %16 = extractvalue { i32, i1 } %15, 1, !dbg !87
  %17 = extractvalue { i32, i1 } %15, 0
    #dbg_value(i32 %17, !72, !DIExpression(), !74)
  br i1 %16, label %19, label %18, !dbg !87, !llvm.loop !89

18:                                               ; preds = %11
  call void @cds_spin_exit(ptr @2, ptr %3), !dbg !87
  br label %5, !dbg !87, !llvm.loop !89

19:                                               ; preds = %11
  call void @cds_func_exit(ptr @6), !dbg !92
  ret ptr null, !dbg !92
}

; Function Attrs: mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @u(ptr readnone captures(none) %0) #4 !dbg !93 {
  call void @cds_func_entry(ptr @8), !dbg !96
    #dbg_value(ptr poison, !95, !DIExpression(), !97)
  call void @cds_atomic_store32(ptr @x, i32 7, i32 5, ptr @7), !dbg !96
  call void @cds_func_exit(ptr @8), !dbg !98
  ret ptr null, !dbg !98
}

declare !dbg !99 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #5

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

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

; Function Attrs: nounwind
declare void @cds_load64(ptr) #6

declare void @cds_spin_enter(i32, ptr)

declare void @cds_spin_exit(ptr, ptr)

declare void @cds_spin_annot(i32, i64, i32)

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #6 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!11, !12, !13, !14, !15, !16, !17}
!llvm.ident = !{!18}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "y", scope: !2, file: !3, line: 4, type: !7, isLocal: true, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "nest2.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix-pass/r2", checksumkind: CSK_MD5, checksum: "24b767c4255cbf4525a22afdbc257290")
!4 = !{!0, !5}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(name: "x", scope: !2, file: !3, line: 4, type: !7, isLocal: true, isDefinition: true)
!7 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !8, line: 104, baseType: !9)
!8 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!9 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !10)
!10 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!11 = !{i32 7, !"Dwarf Version", i32 5}
!12 = !{i32 2, !"Debug Info Version", i32 3}
!13 = !{i32 1, !"wchar_size", i32 4}
!14 = !{i32 8, !"PIC Level", i32 2}
!15 = !{i32 7, !"PIE Level", i32 2}
!16 = !{i32 7, !"uwtable", i32 2}
!17 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!18 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!19 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 14, type: !20, scopeLine: 14, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !22)
!20 = !DISubroutineType(types: !21)
!21 = !{!10}
!22 = !{!23, !27}
!23 = !DILocalVariable(name: "p", scope: !19, file: !3, line: 14, type: !24)
!24 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !25, line: 27, baseType: !26)
!25 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!26 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!27 = !DILocalVariable(name: "q", scope: !19, file: !3, line: 14, type: !24)
!28 = distinct !DIAssignID()
!29 = !DILocation(line: 0, scope: !19)
!30 = distinct !DIAssignID()
!31 = !DILocation(line: 14, column: 18, scope: !19)
!32 = !DILocation(line: 14, column: 34, scope: !19)
!33 = !DILocation(line: 14, column: 63, scope: !19)
!34 = !DILocation(line: 15, column: 2, scope: !19)
!35 = !DILocation(line: 16, column: 15, scope: !19)
!36 = !{!37, !37, i64 0}
!37 = !{!"long", !38, i64 0}
!38 = !{!"omnipotent char", !39, i64 0}
!39 = !{!"Simple C/C++ TBAA"}
!40 = !DILocation(line: 16, column: 2, scope: !19)
!41 = !DILocation(line: 16, column: 35, scope: !19)
!42 = !DILocation(line: 16, column: 22, scope: !19)
!43 = !DILocation(line: 16, column: 52, scope: !19)
!44 = !DILocation(line: 16, column: 42, scope: !19)
!45 = !DISubprogram(name: "pthread_create", scope: !46, file: !46, line: 202, type: !47, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!46 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!47 = !DISubroutineType(types: !48)
!48 = !{!10, !49, !51, !64, !68}
!49 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !50)
!50 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !24, size: 64)
!51 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !52)
!52 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !53, size: 64)
!53 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !54)
!54 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !25, line: 62, baseType: !55)
!55 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !25, line: 56, size: 448, elements: !56)
!56 = !{!57, !62}
!57 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !55, file: !25, line: 58, baseType: !58, size: 448)
!58 = !DICompositeType(tag: DW_TAG_array_type, baseType: !59, size: 448, elements: !60)
!59 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!60 = !{!61}
!61 = !DISubrange(count: 56)
!62 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !55, file: !25, line: 59, baseType: !63, size: 64)
!63 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!64 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !65, size: 64)
!65 = !DISubroutineType(types: !66)
!66 = !{!67, !67}
!67 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!68 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !67)
!69 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 5, type: !65, scopeLine: 5, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !70)
!70 = !{!71, !72}
!71 = !DILocalVariable(name: "arg", arg: 1, scope: !69, file: !3, line: 5, type: !67)
!72 = !DILocalVariable(name: "r", scope: !69, file: !3, line: 6, type: !10)
!73 = !DILocation(line: 6, column: 10, scope: !69)
!74 = !DILocation(line: 0, scope: !69)
!75 = !DILocation(line: 7, column: 2, scope: !69)
!76 = !DILocation(line: 6, column: 6, scope: !69)
!77 = !DILocation(line: 8, column: 3, scope: !78)
!78 = distinct !DILexicalBlock(scope: !79, file: !3, line: 7, column: 11)
!79 = distinct !DILexicalBlock(scope: !80, file: !3, line: 7, column: 2)
!80 = distinct !DILexicalBlock(scope: !69, file: !3, line: 7, column: 2)
!81 = !DILocation(line: 8, column: 11, scope: !78)
!82 = !DILocation(line: 8, column: 10, scope: !78)
!83 = distinct !{!83, !77, !84, !85, !86}
!84 = !DILocation(line: 8, column: 28, scope: !78)
!85 = !{!"llvm.loop.mustprogress"}
!86 = !{!"llvm.loop.unroll.disable"}
!87 = !DILocation(line: 9, column: 7, scope: !88)
!88 = distinct !DILexicalBlock(scope: !78, file: !3, line: 9, column: 7)
!89 = distinct !{!89, !90, !91, !86}
!90 = !DILocation(line: 7, column: 2, scope: !80)
!91 = !DILocation(line: 10, column: 2, scope: !80)
!92 = !DILocation(line: 11, column: 2, scope: !69)
!93 = distinct !DISubprogram(name: "u", scope: !3, file: !3, line: 13, type: !65, scopeLine: 13, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !94)
!94 = !{!95}
!95 = !DILocalVariable(name: "arg", arg: 1, scope: !93, file: !3, line: 13, type: !67)
!96 = !DILocation(line: 13, column: 29, scope: !93)
!97 = !DILocation(line: 0, scope: !93)
!98 = !DILocation(line: 13, column: 50, scope: !93)
!99 = !DISubprogram(name: "pthread_join", scope: !46, file: !46, line: 219, type: !100, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!100 = !DISubroutineType(types: !101)
!101 = !{!10, !24, !102}
!102 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !67, size: 64)
