; ModuleID = 'lz1.c'
source_filename = "lz1.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

%union.pthread_mutex_t = type { %struct.__pthread_mutex_s }
%struct.__pthread_mutex_s = type { i32, i32, i32, i32, i32, i16, i16, %struct.__pthread_internal_list }
%struct.__pthread_internal_list = type { ptr, ptr }

@m = dso_local global %union.pthread_mutex_t zeroinitializer, align 8, !dbg !0
@out = dso_local local_unnamed_addr global i32 0, align 4, !dbg !16
@.str = private unnamed_addr constant [6 x i8] c"lz1.c\00", align 1, !dbg !7
@data = dso_local local_unnamed_addr global i32 0, align 4, !dbg !13
@0 = private unnamed_addr constant [11 x i8] c"lz1.c:16:2\00", align 1
@1 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@2 = private unnamed_addr constant [8 x i8] c"lz1.c:7\00", align 1
@3 = private unnamed_addr constant [11 x i8] c"lz1.c:11:2\00", align 1
@4 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !60 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca i64, align 8, !DIAssignID !68
    #dbg_assign(i1 poison, !64, !DIExpression(), !68, ptr %1, !DIExpression(), !69)
  %2 = alloca i64, align 8, !DIAssignID !70
    #dbg_assign(i1 poison, !67, !DIExpression(), !70, ptr %2, !DIExpression(), !69)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #4, !dbg !71
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #4, !dbg !71
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #4, !dbg !72
  %4 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @w, ptr noundef null) #4, !dbg !73
  call void @cds_load64(ptr %1), !dbg !74
  %5 = load i64, ptr %1, align 8, !dbg !74, !tbaa !75
  %6 = call i32 @pthread_join(i64 noundef %5, ptr noundef null) #4, !dbg !79
  call void @cds_load64(ptr %2), !dbg !80
  %7 = load i64, ptr %2, align 8, !dbg !80, !tbaa !75
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #4, !dbg !81
  %9 = call i32 @cds_atomic_load32(ptr @out, i32 5, ptr @0), !dbg !82
  %10 = icmp eq i32 %9, 0, !dbg !82
  call void @model_assert(i1 noundef zeroext %10, ptr noundef nonnull @.str, i32 noundef 16) #4, !dbg !82
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #4, !dbg !83
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #4, !dbg !83
  call void @cds_func_exit(ptr @1), !dbg !84
  ret i32 0, !dbg !84
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !85 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nounwind sanitize_thread uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #0 !dbg !106 {
  call void @cds_func_entry(ptr @4), !dbg !109
    #dbg_value(ptr poison, !108, !DIExpression(), !110)
  br label %2, !dbg !109

2:                                                ; preds = %7, %1
  %3 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull @m) #4, !dbg !111
  call void @cds_load32(ptr @data), !dbg !115
  %4 = load i32, ptr @data, align 4, !dbg !115, !tbaa !117
  %5 = icmp eq i32 %4, 0, !dbg !115
  %6 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull @m) #4, !dbg !119
  br i1 %5, label %7, label %8, !dbg !115, !llvm.loop !120

7:                                                ; preds = %2
  call void @cds_zne_lock(ptr @2), !dbg !115
  br label %2, !dbg !115, !llvm.loop !120

8:                                                ; preds = %2
  call void @cds_atomic_store32(ptr @out, i32 1, i32 5, ptr @3), !dbg !124
  call void @cds_func_exit(ptr @4), !dbg !125
  ret ptr null, !dbg !125
}

; Function Attrs: nounwind sanitize_thread uwtable
define internal noalias noundef ptr @w(ptr readnone captures(none) %0) #0 !dbg !126 {
    #dbg_value(ptr poison, !128, !DIExpression(), !129)
  %2 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull @m) #4, !dbg !130
  call void @cds_store32(ptr @data), !dbg !131
  store i32 1, ptr @data, align 4, !dbg !131, !tbaa !117
  %3 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull @m) #4, !dbg !132
  ret ptr null, !dbg !133
}

declare !dbg !134 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #3

declare !dbg !138 void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #3

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !145 i32 @pthread_mutex_lock(ptr noundef) local_unnamed_addr #2

; Function Attrs: nounwind
declare !dbg !149 i32 @pthread_mutex_unlock(ptr noundef) local_unnamed_addr #2

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #4

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #4

; Function Attrs: nounwind
declare void @cds_load32(ptr) #4

; Function Attrs: nounwind
declare void @cds_store32(ptr) #4

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_store32(ptr, i32, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_load64(ptr) #4

declare void @cds_zne_lock(ptr)

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!52, !53, !54, !55, !56, !57, !58}
!llvm.ident = !{!59}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "m", scope: !2, file: !3, line: 4, type: !21, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, retainedTypes: !4, globals: !6, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "lz1.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "97a9070f52f2daed7d813adfb15141e4")
!4 = !{!5}
!5 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!6 = !{!0, !7, !13, !16}
!7 = !DIGlobalVariableExpression(var: !8, expr: !DIExpression())
!8 = distinct !DIGlobalVariable(scope: null, file: !3, line: 16, type: !9, isLocal: true, isDefinition: true)
!9 = !DICompositeType(tag: DW_TAG_array_type, baseType: !10, size: 48, elements: !11)
!10 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!11 = !{!12}
!12 = !DISubrange(count: 6)
!13 = !DIGlobalVariableExpression(var: !14, expr: !DIExpression())
!14 = distinct !DIGlobalVariable(name: "data", scope: !2, file: !3, line: 4, type: !15, isLocal: false, isDefinition: true)
!15 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!16 = !DIGlobalVariableExpression(var: !17, expr: !DIExpression())
!17 = distinct !DIGlobalVariable(name: "out", scope: !2, file: !3, line: 4, type: !18, isLocal: false, isDefinition: true)
!18 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !19, line: 104, baseType: !20)
!19 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!20 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !15)
!21 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_mutex_t", file: !22, line: 72, baseType: !23)
!22 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!23 = distinct !DICompositeType(tag: DW_TAG_union_type, file: !22, line: 67, size: 320, elements: !24)
!24 = !{!25, !46, !50}
!25 = !DIDerivedType(tag: DW_TAG_member, name: "__data", scope: !23, file: !22, line: 69, baseType: !26, size: 320)
!26 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "__pthread_mutex_s", file: !27, line: 22, size: 320, elements: !28)
!27 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/struct_mutex.h", directory: "", checksumkind: CSK_MD5, checksum: "c204e8f2bbee82104b0bc5a7e66bac71")
!28 = !{!29, !30, !32, !33, !34, !35, !37, !38}
!29 = !DIDerivedType(tag: DW_TAG_member, name: "__lock", scope: !26, file: !27, line: 24, baseType: !15, size: 32)
!30 = !DIDerivedType(tag: DW_TAG_member, name: "__count", scope: !26, file: !27, line: 25, baseType: !31, size: 32, offset: 32)
!31 = !DIBasicType(name: "unsigned int", size: 32, encoding: DW_ATE_unsigned)
!32 = !DIDerivedType(tag: DW_TAG_member, name: "__owner", scope: !26, file: !27, line: 26, baseType: !15, size: 32, offset: 64)
!33 = !DIDerivedType(tag: DW_TAG_member, name: "__nusers", scope: !26, file: !27, line: 28, baseType: !31, size: 32, offset: 96)
!34 = !DIDerivedType(tag: DW_TAG_member, name: "__kind", scope: !26, file: !27, line: 32, baseType: !15, size: 32, offset: 128)
!35 = !DIDerivedType(tag: DW_TAG_member, name: "__spins", scope: !26, file: !27, line: 34, baseType: !36, size: 16, offset: 160)
!36 = !DIBasicType(name: "short", size: 16, encoding: DW_ATE_signed)
!37 = !DIDerivedType(tag: DW_TAG_member, name: "__unused", scope: !26, file: !27, line: 35, baseType: !36, size: 16, offset: 176)
!38 = !DIDerivedType(tag: DW_TAG_member, name: "__list", scope: !26, file: !27, line: 36, baseType: !39, size: 128, offset: 192)
!39 = !DIDerivedType(tag: DW_TAG_typedef, name: "__pthread_list_t", file: !40, line: 55, baseType: !41)
!40 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/thread-shared-types.h", directory: "", checksumkind: CSK_MD5, checksum: "52a54ef04a6aeb244335b0bf6e6e1933")
!41 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "__pthread_internal_list", file: !40, line: 51, size: 128, elements: !42)
!42 = !{!43, !45}
!43 = !DIDerivedType(tag: DW_TAG_member, name: "__prev", scope: !41, file: !40, line: 53, baseType: !44, size: 64)
!44 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !41, size: 64)
!45 = !DIDerivedType(tag: DW_TAG_member, name: "__next", scope: !41, file: !40, line: 54, baseType: !44, size: 64, offset: 64)
!46 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !23, file: !22, line: 70, baseType: !47, size: 320)
!47 = !DICompositeType(tag: DW_TAG_array_type, baseType: !10, size: 320, elements: !48)
!48 = !{!49}
!49 = !DISubrange(count: 40)
!50 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !23, file: !22, line: 71, baseType: !51, size: 64)
!51 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!52 = !{i32 7, !"Dwarf Version", i32 5}
!53 = !{i32 2, !"Debug Info Version", i32 3}
!54 = !{i32 1, !"wchar_size", i32 4}
!55 = !{i32 8, !"PIC Level", i32 2}
!56 = !{i32 7, !"PIE Level", i32 2}
!57 = !{i32 7, !"uwtable", i32 2}
!58 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!59 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!60 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 14, type: !61, scopeLine: 14, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !63)
!61 = !DISubroutineType(types: !62)
!62 = !{!15}
!63 = !{!64, !67}
!64 = !DILocalVariable(name: "p", scope: !60, file: !3, line: 14, type: !65)
!65 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !22, line: 27, baseType: !66)
!66 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!67 = !DILocalVariable(name: "q", scope: !60, file: !3, line: 14, type: !65)
!68 = distinct !DIAssignID()
!69 = !DILocation(line: 0, scope: !60)
!70 = distinct !DIAssignID()
!71 = !DILocation(line: 14, column: 18, scope: !60)
!72 = !DILocation(line: 14, column: 34, scope: !60)
!73 = !DILocation(line: 14, column: 63, scope: !60)
!74 = !DILocation(line: 15, column: 15, scope: !60)
!75 = !{!76, !76, i64 0}
!76 = !{!"long", !77, i64 0}
!77 = !{!"omnipotent char", !78, i64 0}
!78 = !{!"Simple C/C++ TBAA"}
!79 = !DILocation(line: 15, column: 2, scope: !60)
!80 = !DILocation(line: 15, column: 35, scope: !60)
!81 = !DILocation(line: 15, column: 22, scope: !60)
!82 = !DILocation(line: 16, column: 2, scope: !60)
!83 = !DILocation(line: 17, column: 12, scope: !60)
!84 = !DILocation(line: 17, column: 2, scope: !60)
!85 = !DISubprogram(name: "pthread_create", scope: !86, file: !86, line: 202, type: !87, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!86 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!87 = !DISubroutineType(types: !88)
!88 = !{!15, !89, !91, !102, !105}
!89 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !90)
!90 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !65, size: 64)
!91 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !92)
!92 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !93, size: 64)
!93 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !94)
!94 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !22, line: 62, baseType: !95)
!95 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !22, line: 56, size: 448, elements: !96)
!96 = !{!97, !101}
!97 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !95, file: !22, line: 58, baseType: !98, size: 448)
!98 = !DICompositeType(tag: DW_TAG_array_type, baseType: !10, size: 448, elements: !99)
!99 = !{!100}
!100 = !DISubrange(count: 56)
!101 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !95, file: !22, line: 59, baseType: !51, size: 64)
!102 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !103, size: 64)
!103 = !DISubroutineType(types: !104)
!104 = !{!5, !5}
!105 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !5)
!106 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 5, type: !103, scopeLine: 5, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !107)
!107 = !{!108}
!108 = !DILocalVariable(name: "arg", arg: 1, scope: !106, file: !3, line: 5, type: !5)
!109 = !DILocation(line: 6, column: 2, scope: !106)
!110 = !DILocation(line: 0, scope: !106)
!111 = !DILocation(line: 7, column: 3, scope: !112)
!112 = distinct !DILexicalBlock(scope: !113, file: !3, line: 6, column: 11)
!113 = distinct !DILexicalBlock(scope: !114, file: !3, line: 6, column: 2)
!114 = distinct !DILexicalBlock(scope: !106, file: !3, line: 6, column: 2)
!115 = !DILocation(line: 8, column: 7, scope: !116)
!116 = distinct !DILexicalBlock(scope: !112, file: !3, line: 8, column: 7)
!117 = !{!118, !118, i64 0}
!118 = !{!"int", !77, i64 0}
!119 = !DILocation(line: 0, scope: !112)
!120 = distinct !{!120, !121, !122, !123}
!121 = !DILocation(line: 6, column: 2, scope: !114)
!122 = !DILocation(line: 10, column: 2, scope: !114)
!123 = !{!"llvm.loop.unroll.disable"}
!124 = !DILocation(line: 11, column: 2, scope: !106)
!125 = !DILocation(line: 12, column: 2, scope: !106)
!126 = distinct !DISubprogram(name: "w", scope: !3, file: !3, line: 13, type: !103, scopeLine: 13, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !127)
!127 = !{!128}
!128 = !DILocalVariable(name: "arg", arg: 1, scope: !126, file: !3, line: 13, type: !5)
!129 = !DILocation(line: 0, scope: !126)
!130 = !DILocation(line: 13, column: 29, scope: !126)
!131 = !DILocation(line: 13, column: 58, scope: !126)
!132 = !DILocation(line: 13, column: 63, scope: !126)
!133 = !DILocation(line: 13, column: 89, scope: !126)
!134 = !DISubprogram(name: "pthread_join", scope: !86, file: !86, line: 219, type: !135, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!135 = !DISubroutineType(types: !136)
!136 = !{!15, !65, !137}
!137 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !5, size: 64)
!138 = !DISubprogram(name: "model_assert", scope: !139, file: !139, line: 9, type: !140, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!139 = !DIFile(filename: "/home/bdemsky/mc/benchmarks/wt-review2/test/trust/shim/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "5f971f71337ea65ed4eae6e2a2d73c56")
!140 = !DISubroutineType(types: !141)
!141 = !{null, !142, !143, !15}
!142 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
!143 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !144, size: 64)
!144 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !10)
!145 = !DISubprogram(name: "pthread_mutex_lock", scope: !86, file: !86, line: 794, type: !146, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!146 = !DISubroutineType(types: !147)
!147 = !{!15, !148}
!148 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !21, size: 64)
!149 = !DISubprogram(name: "pthread_mutex_unlock", scope: !86, file: !86, line: 835, type: !146, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
