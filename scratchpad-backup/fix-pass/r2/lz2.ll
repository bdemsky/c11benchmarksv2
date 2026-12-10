; ModuleID = 'lz2.c'
source_filename = "lz2.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

%union.pthread_mutex_t = type { %struct.__pthread_mutex_s }
%struct.__pthread_mutex_s = type { i32, i32, i32, i32, i32, i16, i16, %struct.__pthread_internal_list }
%struct.__pthread_internal_list = type { ptr, ptr }

@m = dso_local global %union.pthread_mutex_t zeroinitializer, align 8, !dbg !0
@out = dso_local local_unnamed_addr global i32 0, align 4, !dbg !16
@.str = private unnamed_addr constant [6 x i8] c"lz2.c\00", align 1, !dbg !7
@data = dso_local local_unnamed_addr global i32 0, align 4, !dbg !13
@stop = dso_local local_unnamed_addr global i32 0, align 4, !dbg !21
@0 = private unnamed_addr constant [11 x i8] c"lz2.c:16:2\00", align 1
@1 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@2 = private unnamed_addr constant [11 x i8] c"lz2.c:6:10\00", align 1
@3 = private unnamed_addr constant [12 x i8] c"lz2.c:10:15\00", align 1
@4 = private unnamed_addr constant [2 x i8] c"t\00", align 1
@5 = private unnamed_addr constant [12 x i8] c"lz2.c:13:89\00", align 1
@6 = private unnamed_addr constant [2 x i8] c"w\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !62 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca i64, align 8, !DIAssignID !70
    #dbg_assign(i1 poison, !66, !DIExpression(), !70, ptr %1, !DIExpression(), !71)
  %2 = alloca i64, align 8, !DIAssignID !72
    #dbg_assign(i1 poison, !69, !DIExpression(), !72, ptr %2, !DIExpression(), !71)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #4, !dbg !73
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %2) #4, !dbg !73
  %3 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #4, !dbg !74
  %4 = call i32 @pthread_create(ptr noundef nonnull %2, ptr noundef null, ptr noundef nonnull @w, ptr noundef null) #4, !dbg !75
  call void @cds_load64(ptr %1), !dbg !76
  %5 = load i64, ptr %1, align 8, !dbg !76, !tbaa !77
  %6 = call i32 @pthread_join(i64 noundef %5, ptr noundef null) #4, !dbg !81
  call void @cds_load64(ptr %2), !dbg !82
  %7 = load i64, ptr %2, align 8, !dbg !82, !tbaa !77
  %8 = call i32 @pthread_join(i64 noundef %7, ptr noundef null) #4, !dbg !83
  %9 = call i32 @cds_atomic_load32(ptr @out, i32 5, ptr @0), !dbg !84
  %10 = icmp eq i32 %9, 0, !dbg !84
  call void @model_assert(i1 noundef zeroext %10, ptr noundef nonnull @.str, i32 noundef 16) #4, !dbg !84
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %2) #4, !dbg !85
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #4, !dbg !85
  call void @cds_func_exit(ptr @1), !dbg !86
  ret i32 0, !dbg !86
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !87 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nounwind sanitize_thread uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #0 !dbg !108 {
  call void @cds_func_entry(ptr @4), !dbg !113
    #dbg_value(ptr poison, !110, !DIExpression(), !114)
  br label %2, !dbg !113

2:                                                ; preds = %11, %1
  %3 = call i32 @cds_atomic_load32(ptr @stop, i32 5, ptr @2), !dbg !115
  %4 = icmp eq i32 %3, 0, !dbg !116
  br i1 %4, label %5, label %12, !dbg !113

5:                                                ; preds = %2
  %6 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull @m) #4, !dbg !117
  call void @cds_load32(ptr @data), !dbg !118
  %7 = load i32, ptr @data, align 4, !dbg !118, !tbaa !119
    #dbg_value(i32 %7, !111, !DIExpression(), !121)
  %8 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull @m) #4, !dbg !122
  %9 = icmp eq i32 %7, 7, !dbg !123
  br i1 %9, label %10, label %11, !dbg !123

10:                                               ; preds = %5
  call void @cds_atomic_store32(ptr @out, i32 1, i32 5, ptr @3), !dbg !125
  br label %11, !dbg !125

11:                                               ; preds = %10, %5
  br label %2, !dbg !115, !llvm.loop !126

12:                                               ; preds = %2
  call void @cds_func_exit(ptr @4), !dbg !130
  ret ptr null, !dbg !130
}

; Function Attrs: nounwind sanitize_thread uwtable
define internal noalias noundef ptr @w(ptr readnone captures(none) %0) #0 !dbg !131 {
  call void @cds_func_entry(ptr @6), !dbg !134
    #dbg_value(ptr poison, !133, !DIExpression(), !135)
  %2 = tail call i32 @pthread_mutex_lock(ptr noundef nonnull @m) #4, !dbg !134
  call void @cds_store32(ptr @data), !dbg !136
  store i32 7, ptr @data, align 4, !dbg !136, !tbaa !119
  %3 = tail call i32 @pthread_mutex_unlock(ptr noundef nonnull @m) #4, !dbg !137
  call void @cds_atomic_store32(ptr @stop, i32 1, i32 5, ptr @5), !dbg !138
  call void @cds_func_exit(ptr @6), !dbg !139
  ret ptr null, !dbg !139
}

declare !dbg !140 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #3

declare !dbg !144 void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #3

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !151 i32 @pthread_mutex_lock(ptr noundef) local_unnamed_addr #2

; Function Attrs: nounwind
declare !dbg !155 i32 @pthread_mutex_unlock(ptr noundef) local_unnamed_addr #2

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

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!54, !55, !56, !57, !58, !59, !60}
!llvm.ident = !{!61}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "m", scope: !2, file: !3, line: 4, type: !23, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, retainedTypes: !4, globals: !6, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "lz2.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "fbdef8d4996d309c4e6e69e1a6804120")
!4 = !{!5}
!5 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!6 = !{!0, !7, !13, !16, !21}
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
!21 = !DIGlobalVariableExpression(var: !22, expr: !DIExpression())
!22 = distinct !DIGlobalVariable(name: "stop", scope: !2, file: !3, line: 4, type: !18, isLocal: false, isDefinition: true)
!23 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_mutex_t", file: !24, line: 72, baseType: !25)
!24 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!25 = distinct !DICompositeType(tag: DW_TAG_union_type, file: !24, line: 67, size: 320, elements: !26)
!26 = !{!27, !48, !52}
!27 = !DIDerivedType(tag: DW_TAG_member, name: "__data", scope: !25, file: !24, line: 69, baseType: !28, size: 320)
!28 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "__pthread_mutex_s", file: !29, line: 22, size: 320, elements: !30)
!29 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/struct_mutex.h", directory: "", checksumkind: CSK_MD5, checksum: "c204e8f2bbee82104b0bc5a7e66bac71")
!30 = !{!31, !32, !34, !35, !36, !37, !39, !40}
!31 = !DIDerivedType(tag: DW_TAG_member, name: "__lock", scope: !28, file: !29, line: 24, baseType: !15, size: 32)
!32 = !DIDerivedType(tag: DW_TAG_member, name: "__count", scope: !28, file: !29, line: 25, baseType: !33, size: 32, offset: 32)
!33 = !DIBasicType(name: "unsigned int", size: 32, encoding: DW_ATE_unsigned)
!34 = !DIDerivedType(tag: DW_TAG_member, name: "__owner", scope: !28, file: !29, line: 26, baseType: !15, size: 32, offset: 64)
!35 = !DIDerivedType(tag: DW_TAG_member, name: "__nusers", scope: !28, file: !29, line: 28, baseType: !33, size: 32, offset: 96)
!36 = !DIDerivedType(tag: DW_TAG_member, name: "__kind", scope: !28, file: !29, line: 32, baseType: !15, size: 32, offset: 128)
!37 = !DIDerivedType(tag: DW_TAG_member, name: "__spins", scope: !28, file: !29, line: 34, baseType: !38, size: 16, offset: 160)
!38 = !DIBasicType(name: "short", size: 16, encoding: DW_ATE_signed)
!39 = !DIDerivedType(tag: DW_TAG_member, name: "__unused", scope: !28, file: !29, line: 35, baseType: !38, size: 16, offset: 176)
!40 = !DIDerivedType(tag: DW_TAG_member, name: "__list", scope: !28, file: !29, line: 36, baseType: !41, size: 128, offset: 192)
!41 = !DIDerivedType(tag: DW_TAG_typedef, name: "__pthread_list_t", file: !42, line: 55, baseType: !43)
!42 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/thread-shared-types.h", directory: "", checksumkind: CSK_MD5, checksum: "52a54ef04a6aeb244335b0bf6e6e1933")
!43 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "__pthread_internal_list", file: !42, line: 51, size: 128, elements: !44)
!44 = !{!45, !47}
!45 = !DIDerivedType(tag: DW_TAG_member, name: "__prev", scope: !43, file: !42, line: 53, baseType: !46, size: 64)
!46 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !43, size: 64)
!47 = !DIDerivedType(tag: DW_TAG_member, name: "__next", scope: !43, file: !42, line: 54, baseType: !46, size: 64, offset: 64)
!48 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !25, file: !24, line: 70, baseType: !49, size: 320)
!49 = !DICompositeType(tag: DW_TAG_array_type, baseType: !10, size: 320, elements: !50)
!50 = !{!51}
!51 = !DISubrange(count: 40)
!52 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !25, file: !24, line: 71, baseType: !53, size: 64)
!53 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!54 = !{i32 7, !"Dwarf Version", i32 5}
!55 = !{i32 2, !"Debug Info Version", i32 3}
!56 = !{i32 1, !"wchar_size", i32 4}
!57 = !{i32 8, !"PIC Level", i32 2}
!58 = !{i32 7, !"PIE Level", i32 2}
!59 = !{i32 7, !"uwtable", i32 2}
!60 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!61 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!62 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 14, type: !63, scopeLine: 14, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !65)
!63 = !DISubroutineType(types: !64)
!64 = !{!15}
!65 = !{!66, !69}
!66 = !DILocalVariable(name: "p", scope: !62, file: !3, line: 14, type: !67)
!67 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !24, line: 27, baseType: !68)
!68 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!69 = !DILocalVariable(name: "q", scope: !62, file: !3, line: 14, type: !67)
!70 = distinct !DIAssignID()
!71 = !DILocation(line: 0, scope: !62)
!72 = distinct !DIAssignID()
!73 = !DILocation(line: 14, column: 18, scope: !62)
!74 = !DILocation(line: 14, column: 34, scope: !62)
!75 = !DILocation(line: 14, column: 63, scope: !62)
!76 = !DILocation(line: 15, column: 15, scope: !62)
!77 = !{!78, !78, i64 0}
!78 = !{!"long", !79, i64 0}
!79 = !{!"omnipotent char", !80, i64 0}
!80 = !{!"Simple C/C++ TBAA"}
!81 = !DILocation(line: 15, column: 2, scope: !62)
!82 = !DILocation(line: 15, column: 35, scope: !62)
!83 = !DILocation(line: 15, column: 22, scope: !62)
!84 = !DILocation(line: 16, column: 2, scope: !62)
!85 = !DILocation(line: 17, column: 12, scope: !62)
!86 = !DILocation(line: 17, column: 2, scope: !62)
!87 = !DISubprogram(name: "pthread_create", scope: !88, file: !88, line: 202, type: !89, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!88 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!89 = !DISubroutineType(types: !90)
!90 = !{!15, !91, !93, !104, !107}
!91 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !92)
!92 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !67, size: 64)
!93 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !94)
!94 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !95, size: 64)
!95 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !96)
!96 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !24, line: 62, baseType: !97)
!97 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !24, line: 56, size: 448, elements: !98)
!98 = !{!99, !103}
!99 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !97, file: !24, line: 58, baseType: !100, size: 448)
!100 = !DICompositeType(tag: DW_TAG_array_type, baseType: !10, size: 448, elements: !101)
!101 = !{!102}
!102 = !DISubrange(count: 56)
!103 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !97, file: !24, line: 59, baseType: !53, size: 64)
!104 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !105, size: 64)
!105 = !DISubroutineType(types: !106)
!106 = !{!5, !5}
!107 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !5)
!108 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 5, type: !105, scopeLine: 5, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !109)
!109 = !{!110, !111}
!110 = !DILocalVariable(name: "arg", arg: 1, scope: !108, file: !3, line: 5, type: !5)
!111 = !DILocalVariable(name: "v", scope: !112, file: !3, line: 8, type: !15)
!112 = distinct !DILexicalBlock(scope: !108, file: !3, line: 6, column: 30)
!113 = !DILocation(line: 6, column: 2, scope: !108)
!114 = !DILocation(line: 0, scope: !108)
!115 = !DILocation(line: 6, column: 10, scope: !108)
!116 = !DILocation(line: 6, column: 9, scope: !108)
!117 = !DILocation(line: 7, column: 3, scope: !112)
!118 = !DILocation(line: 8, column: 11, scope: !112)
!119 = !{!120, !120, i64 0}
!120 = !{!"int", !79, i64 0}
!121 = !DILocation(line: 0, scope: !112)
!122 = !DILocation(line: 9, column: 3, scope: !112)
!123 = !DILocation(line: 10, column: 9, scope: !124)
!124 = distinct !DILexicalBlock(scope: !112, file: !3, line: 10, column: 7)
!125 = !DILocation(line: 10, column: 15, scope: !124)
!126 = distinct !{!126, !113, !127, !128, !129}
!127 = !DILocation(line: 11, column: 2, scope: !108)
!128 = !{!"llvm.loop.mustprogress"}
!129 = !{!"llvm.loop.unroll.disable"}
!130 = !DILocation(line: 12, column: 2, scope: !108)
!131 = distinct !DISubprogram(name: "w", scope: !3, file: !3, line: 13, type: !105, scopeLine: 13, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !132)
!132 = !{!133}
!133 = !DILocalVariable(name: "arg", arg: 1, scope: !131, file: !3, line: 13, type: !5)
!134 = !DILocation(line: 13, column: 29, scope: !131)
!135 = !DILocation(line: 0, scope: !131)
!136 = !DILocation(line: 13, column: 58, scope: !131)
!137 = !DILocation(line: 13, column: 63, scope: !131)
!138 = !DILocation(line: 13, column: 89, scope: !131)
!139 = !DILocation(line: 13, column: 113, scope: !131)
!140 = !DISubprogram(name: "pthread_join", scope: !88, file: !88, line: 219, type: !141, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!141 = !DISubroutineType(types: !142)
!142 = !{!15, !67, !143}
!143 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !5, size: 64)
!144 = !DISubprogram(name: "model_assert", scope: !145, file: !145, line: 9, type: !146, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!145 = !DIFile(filename: "/home/bdemsky/mc/benchmarks/wt-review2/test/trust/shim/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "5f971f71337ea65ed4eae6e2a2d73c56")
!146 = !DISubroutineType(types: !147)
!147 = !{null, !148, !149, !15}
!148 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
!149 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !150, size: 64)
!150 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !10)
!151 = !DISubprogram(name: "pthread_mutex_lock", scope: !88, file: !88, line: 794, type: !152, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!152 = !DISubroutineType(types: !153)
!153 = !{!15, !154}
!154 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !23, size: 64)
!155 = !DISubprogram(name: "pthread_mutex_unlock", scope: !88, file: !88, line: 835, type: !152, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
