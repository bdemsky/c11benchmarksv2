; ModuleID = 'nest2b.c'
source_filename = "nest2b.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@x = internal global i32 0, align 4, !dbg !0
@0 = private unnamed_addr constant [11 x i8] c"nest2b.c:9\00", align 1
@1 = private unnamed_addr constant [14 x i8] c"nest2b.c:6:10\00", align 1
@2 = private unnamed_addr constant [13 x i8] c"nest2b.c:9:7\00", align 1
@3 = private unnamed_addr constant [2 x i8] c"t\00", align 1
@4 = private unnamed_addr constant [15 x i8] c"nest2b.c:13:29\00", align 1
@5 = private unnamed_addr constant [2 x i8] c"u\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !19 {
  %1 = alloca i64, align 8, !DIAssignID !28
    #dbg_assign(i1 poison, !23, !DIExpression(), !28, ptr %1, !DIExpression(), !29)
  %2 = alloca i64, align 8, !DIAssignID !30
    #dbg_assign(i1 poison, !27, !DIExpression(), !30, ptr %2, !DIExpression(), !29)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #6, !dbg !31
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #6, !dbg !31
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #6, !dbg !32
  %4 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @u, ptr noundef null) #6, !dbg !33
  call void @cds_load64(ptr %1), !dbg !34
  %5 = load i64, ptr %1, align 8, !dbg !34, !tbaa !35
  %6 = call i32 @pthread_join(i64 noundef %5, ptr noundef null) #6, !dbg !39
  call void @cds_load64(ptr %2), !dbg !40
  %7 = load i64, ptr %2, align 8, !dbg !40, !tbaa !35
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #6, !dbg !41
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #6, !dbg !42
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #6, !dbg !42
  ret i32 0, !dbg !43
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !44 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !68 {
  call void @cds_func_entry(ptr @3), !dbg !72
    #dbg_value(ptr poison, !70, !DIExpression(), !73)
  %2 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @1), !dbg !72
    #dbg_value(i32 %2, !71, !DIExpression(), !73)
  br label %3, !dbg !74

3:                                                ; preds = %12, %1
  %4 = phi i32 [ %2, %1 ], [ %11, %12 ], !dbg !75
    #dbg_value(i32 %4, !71, !DIExpression(), !73)
  %5 = call i64 @cds_spin_begin(i32 0), !dbg !76
  %6 = call i32 @cds_atomic_compare_exchange32_v1(ptr @x, i32 %4, i32 42, i32 5, i32 5, ptr @2), !dbg !76
  %7 = icmp eq i32 %6, %4, !dbg !76
  %8 = insertvalue { i32, i1 } undef, i32 %6, 0, !dbg !76
  %9 = insertvalue { i32, i1 } %8, i1 %7, 1, !dbg !76
  %10 = extractvalue { i32, i1 } %9, 1, !dbg !76
  %11 = extractvalue { i32, i1 } %9, 0
    #dbg_value(i32 %11, !71, !DIExpression(), !73)
  br i1 %10, label %13, label %12, !dbg !76, !llvm.loop !81

12:                                               ; preds = %3
  call void @cds_spin_end(ptr @0, i64 %5), !dbg !76
  br label %3, !dbg !76, !llvm.loop !81

13:                                               ; preds = %3
  call void @cds_func_exit(ptr @3), !dbg !85
  ret ptr null, !dbg !85
}

; Function Attrs: mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @u(ptr readnone captures(none) %0) #4 !dbg !86 {
  call void @cds_func_entry(ptr @5), !dbg !89
    #dbg_value(ptr poison, !88, !DIExpression(), !90)
  call void @cds_atomic_store32(ptr @x, i32 7, i32 5, ptr @4), !dbg !89
  call void @cds_func_exit(ptr @5), !dbg !91
  ret ptr null, !dbg !91
}

declare !dbg !92 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #5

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

declare i64 @cds_spin_begin(i32)

declare void @cds_spin_end(ptr, i64)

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
!1 = distinct !DIGlobalVariable(name: "x", scope: !2, file: !3, line: 4, type: !7, isLocal: true, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "nest2b.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "d2279d219d71e182bc39012250c2b198")
!4 = !{!5, !0}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(name: "y", scope: !2, file: !3, line: 4, type: !7, isLocal: true, isDefinition: true)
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
!34 = !DILocation(line: 16, column: 15, scope: !19)
!35 = !{!36, !36, i64 0}
!36 = !{!"long", !37, i64 0}
!37 = !{!"omnipotent char", !38, i64 0}
!38 = !{!"Simple C/C++ TBAA"}
!39 = !DILocation(line: 16, column: 2, scope: !19)
!40 = !DILocation(line: 16, column: 35, scope: !19)
!41 = !DILocation(line: 16, column: 22, scope: !19)
!42 = !DILocation(line: 16, column: 52, scope: !19)
!43 = !DILocation(line: 16, column: 42, scope: !19)
!44 = !DISubprogram(name: "pthread_create", scope: !45, file: !45, line: 202, type: !46, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!45 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!46 = !DISubroutineType(types: !47)
!47 = !{!10, !48, !50, !63, !67}
!48 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !49)
!49 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !24, size: 64)
!50 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !51)
!51 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !52, size: 64)
!52 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !53)
!53 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !25, line: 62, baseType: !54)
!54 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !25, line: 56, size: 448, elements: !55)
!55 = !{!56, !61}
!56 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !54, file: !25, line: 58, baseType: !57, size: 448)
!57 = !DICompositeType(tag: DW_TAG_array_type, baseType: !58, size: 448, elements: !59)
!58 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!59 = !{!60}
!60 = !DISubrange(count: 56)
!61 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !54, file: !25, line: 59, baseType: !62, size: 64)
!62 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!63 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !64, size: 64)
!64 = !DISubroutineType(types: !65)
!65 = !{!66, !66}
!66 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!67 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !66)
!68 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 5, type: !64, scopeLine: 5, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !69)
!69 = !{!70, !71}
!70 = !DILocalVariable(name: "arg", arg: 1, scope: !68, file: !3, line: 5, type: !66)
!71 = !DILocalVariable(name: "r", scope: !68, file: !3, line: 6, type: !10)
!72 = !DILocation(line: 6, column: 10, scope: !68)
!73 = !DILocation(line: 0, scope: !68)
!74 = !DILocation(line: 7, column: 2, scope: !68)
!75 = !DILocation(line: 6, column: 6, scope: !68)
!76 = !DILocation(line: 9, column: 7, scope: !77)
!77 = distinct !DILexicalBlock(scope: !78, file: !3, line: 9, column: 7)
!78 = distinct !DILexicalBlock(scope: !79, file: !3, line: 7, column: 11)
!79 = distinct !DILexicalBlock(scope: !80, file: !3, line: 7, column: 2)
!80 = distinct !DILexicalBlock(scope: !68, file: !3, line: 7, column: 2)
!81 = distinct !{!81, !82, !83, !84}
!82 = !DILocation(line: 7, column: 2, scope: !80)
!83 = !DILocation(line: 10, column: 2, scope: !80)
!84 = !{!"llvm.loop.unroll.disable"}
!85 = !DILocation(line: 11, column: 2, scope: !68)
!86 = distinct !DISubprogram(name: "u", scope: !3, file: !3, line: 13, type: !64, scopeLine: 13, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !87)
!87 = !{!88}
!88 = !DILocalVariable(name: "arg", arg: 1, scope: !86, file: !3, line: 13, type: !66)
!89 = !DILocation(line: 13, column: 29, scope: !86)
!90 = !DILocation(line: 0, scope: !86)
!91 = !DILocation(line: 13, column: 50, scope: !86)
!92 = !DISubprogram(name: "pthread_join", scope: !45, file: !45, line: 219, type: !93, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!93 = !DISubroutineType(types: !94)
!94 = !{!10, !24, !95}
!95 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !66, size: 64)
