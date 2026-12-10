; ModuleID = 'fai4.c'
source_filename = "fai4.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@data = dso_local local_unnamed_addr global i32 0, align 4, !dbg !0
@out = dso_local local_unnamed_addr global i32 0, align 4, !dbg !17
@.str = private unnamed_addr constant [7 x i8] c"fai4.c\00", align 1, !dbg !5
@active = dso_local global i32 0, align 4, !dbg !11
@0 = private unnamed_addr constant [13 x i8] c"fai4.c:20:31\00", align 1
@1 = private unnamed_addr constant [12 x i8] c"fai4.c:22:2\00", align 1
@2 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@3 = private unnamed_addr constant [9 x i8] c"fai4.c:9\00", align 1
@4 = private unnamed_addr constant [29 x i8] c"fai4.c:9:3 @[ fai4.c:16:10 ]\00", align 1
@5 = private unnamed_addr constant [30 x i8] c"fai4.c:10:7 @[ fai4.c:16:10 ]\00", align 1
@6 = private unnamed_addr constant [30 x i8] c"fai4.c:11:3 @[ fai4.c:16:10 ]\00", align 1
@7 = private unnamed_addr constant [29 x i8] c"fai4.c:9:3 @[ fai4.c:17:10 ]\00", align 1
@8 = private unnamed_addr constant [30 x i8] c"fai4.c:10:7 @[ fai4.c:17:10 ]\00", align 1
@9 = private unnamed_addr constant [30 x i8] c"fai4.c:11:3 @[ fai4.c:17:10 ]\00", align 1
@10 = private unnamed_addr constant [12 x i8] c"fai4.c:18:2\00", align 1
@11 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !27 {
  call void @cds_func_entry(ptr @2)
  %1 = alloca i64, align 8, !DIAssignID !35
    #dbg_assign(i1 poison, !31, !DIExpression(), !35, ptr %1, !DIExpression(), !36)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5, !dbg !37
  call void @cds_atomic_store32(ptr @data, i32 1, i32 5, ptr @0), !dbg !38
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #5, !dbg !39
  call void @cds_load64(ptr %1), !dbg !40
  %3 = load i64, ptr %1, align 8, !dbg !40, !tbaa !41
  %4 = call i32 @pthread_join(i64 noundef %3, ptr noundef null) #5, !dbg !45
  %5 = call i32 @cds_atomic_load32(ptr @out, i32 5, ptr @1), !dbg !46
  %6 = icmp eq i32 %5, 0, !dbg !46
  call void @model_assert(i1 noundef zeroext %6, ptr noundef nonnull @.str, i32 noundef 22) #5, !dbg !46
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5, !dbg !47
  call void @cds_func_exit(ptr @2), !dbg !48
  ret i32 0, !dbg !48
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !49 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !72 {
  call void @cds_func_entry(ptr @11), !dbg !77
    #dbg_value(ptr poison, !74, !DIExpression(), !82)
  br label %2, !dbg !77

2:                                                ; preds = %8, %1
  %3 = call i64 @cds_spin_begin(i32 1), !dbg !83
  call void @cds_zne_fai_since(ptr @active, ptr @3, i64 %3), !dbg !83
  %4 = call i32 @cds_atomic_fetch_add32(ptr @active, i32 1, i32 5, ptr @4), !dbg !83
  %5 = call i32 @cds_atomic_load32(ptr @data, i32 5, ptr @5), !dbg !85
    #dbg_value(i32 %5, !80, !DIExpression(), !86)
  %6 = call i32 @cds_atomic_fetch_sub32(ptr @active, i32 1, i32 5, ptr @6), !dbg !87
  %7 = icmp eq i32 %5, 0, !dbg !88
  br i1 %7, label %8, label %9, !dbg !89, !llvm.loop !90

8:                                                ; preds = %2
  call void @cds_spin_end(ptr @3, i64 %3), !dbg !89
  br label %2, !dbg !89, !llvm.loop !90

9:                                                ; preds = %15, %2
  %10 = call i64 @cds_spin_begin(i32 1), !dbg !94
  call void @cds_zne_fai_since(ptr @active, ptr @3, i64 %10), !dbg !94
  %11 = call i32 @cds_atomic_fetch_add32(ptr @active, i32 1, i32 5, ptr @7), !dbg !94
  %12 = call i32 @cds_atomic_load32(ptr @data, i32 5, ptr @8), !dbg !96
    #dbg_value(i32 %12, !80, !DIExpression(), !97)
  %13 = call i32 @cds_atomic_fetch_sub32(ptr @active, i32 1, i32 5, ptr @9), !dbg !98
  %14 = icmp eq i32 %12, 0, !dbg !99
  br i1 %14, label %15, label %16, !dbg !100, !llvm.loop !101

15:                                               ; preds = %9
  call void @cds_spin_end(ptr @3, i64 %10), !dbg !100
  br label %9, !dbg !100, !llvm.loop !101

16:                                               ; preds = %9
    #dbg_value(i32 %12, !76, !DIExpression(), !82)
  %17 = add nsw i32 %12, %5, !dbg !104
  call void @cds_atomic_store32(ptr @out, i32 %17, i32 5, ptr @10), !dbg !104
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
!llvm.module.flags = !{!19, !20, !21, !22, !23, !24, !25}
!llvm.ident = !{!26}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "data", scope: !2, file: !3, line: 5, type: !13, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "fai4.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "ddfb34f58d5d0f01b33dc39c3e2dc7a5")
!4 = !{!5, !11, !0, !17}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(scope: null, file: !3, line: 22, type: !7, isLocal: true, isDefinition: true)
!7 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 56, elements: !9)
!8 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!9 = !{!10}
!10 = !DISubrange(count: 7)
!11 = !DIGlobalVariableExpression(var: !12, expr: !DIExpression())
!12 = distinct !DIGlobalVariable(name: "active", scope: !2, file: !3, line: 5, type: !13, isLocal: false, isDefinition: true)
!13 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !14, line: 104, baseType: !15)
!14 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!15 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !16)
!16 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!17 = !DIGlobalVariableExpression(var: !18, expr: !DIExpression())
!18 = distinct !DIGlobalVariable(name: "out", scope: !2, file: !3, line: 5, type: !13, isLocal: false, isDefinition: true)
!19 = !{i32 7, !"Dwarf Version", i32 5}
!20 = !{i32 2, !"Debug Info Version", i32 3}
!21 = !{i32 1, !"wchar_size", i32 4}
!22 = !{i32 8, !"PIC Level", i32 2}
!23 = !{i32 7, !"PIE Level", i32 2}
!24 = !{i32 7, !"uwtable", i32 2}
!25 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!26 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!27 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 20, type: !28, scopeLine: 20, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !30)
!28 = !DISubroutineType(types: !29)
!29 = !{!16}
!30 = !{!31}
!31 = !DILocalVariable(name: "p", scope: !27, file: !3, line: 20, type: !32)
!32 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !33, line: 27, baseType: !34)
!33 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!34 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!35 = distinct !DIAssignID()
!36 = !DILocation(line: 0, scope: !27)
!37 = !DILocation(line: 20, column: 18, scope: !27)
!38 = !DILocation(line: 20, column: 31, scope: !27)
!39 = !DILocation(line: 20, column: 55, scope: !27)
!40 = !DILocation(line: 21, column: 15, scope: !27)
!41 = !{!42, !42, i64 0}
!42 = !{!"long", !43, i64 0}
!43 = !{!"omnipotent char", !44, i64 0}
!44 = !{!"Simple C/C++ TBAA"}
!45 = !DILocation(line: 21, column: 2, scope: !27)
!46 = !DILocation(line: 22, column: 2, scope: !27)
!47 = !DILocation(line: 23, column: 12, scope: !27)
!48 = !DILocation(line: 23, column: 2, scope: !27)
!49 = !DISubprogram(name: "pthread_create", scope: !50, file: !50, line: 202, type: !51, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!50 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!51 = !DISubroutineType(types: !52)
!52 = !{!16, !53, !55, !67, !71}
!53 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !54)
!54 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !32, size: 64)
!55 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !56)
!56 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !57, size: 64)
!57 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !58)
!58 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !33, line: 62, baseType: !59)
!59 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !33, line: 56, size: 448, elements: !60)
!60 = !{!61, !65}
!61 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !59, file: !33, line: 58, baseType: !62, size: 448)
!62 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 448, elements: !63)
!63 = !{!64}
!64 = !DISubrange(count: 56)
!65 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !59, file: !33, line: 59, baseType: !66, size: 64)
!66 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!67 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !68, size: 64)
!68 = !DISubroutineType(types: !69)
!69 = !{!70, !70}
!70 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!71 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !70)
!72 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 15, type: !68, scopeLine: 15, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !73)
!73 = !{!74, !75, !76}
!74 = !DILocalVariable(name: "arg", arg: 1, scope: !72, file: !3, line: 15, type: !70)
!75 = !DILocalVariable(name: "a", scope: !72, file: !3, line: 16, type: !16)
!76 = !DILocalVariable(name: "b", scope: !72, file: !3, line: 17, type: !16)
!77 = !DILocation(line: 8, column: 2, scope: !78, inlinedAt: !81)
!78 = distinct !DISubprogram(name: "read_guarded", scope: !3, file: !3, line: 6, type: !28, scopeLine: 6, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !79)
!79 = !{!80}
!80 = !DILocalVariable(name: "v", scope: !78, file: !3, line: 7, type: !16)
!81 = distinct !DILocation(line: 16, column: 10, scope: !72)
!82 = !DILocation(line: 0, scope: !72)
!83 = !DILocation(line: 9, column: 3, scope: !84, inlinedAt: !81)
!84 = distinct !DILexicalBlock(scope: !78, file: !3, line: 8, column: 5)
!85 = !DILocation(line: 10, column: 7, scope: !84, inlinedAt: !81)
!86 = !DILocation(line: 0, scope: !78, inlinedAt: !81)
!87 = !DILocation(line: 11, column: 3, scope: !84, inlinedAt: !81)
!88 = !DILocation(line: 12, column: 13, scope: !78, inlinedAt: !81)
!89 = !DILocation(line: 12, column: 2, scope: !84, inlinedAt: !81)
!90 = distinct !{!90, !77, !91, !92, !93}
!91 = !DILocation(line: 12, column: 17, scope: !78, inlinedAt: !81)
!92 = !{!"llvm.loop.mustprogress"}
!93 = !{!"llvm.loop.unroll.disable"}
!94 = !DILocation(line: 9, column: 3, scope: !84, inlinedAt: !95)
!95 = distinct !DILocation(line: 17, column: 10, scope: !72)
!96 = !DILocation(line: 10, column: 7, scope: !84, inlinedAt: !95)
!97 = !DILocation(line: 0, scope: !78, inlinedAt: !95)
!98 = !DILocation(line: 11, column: 3, scope: !84, inlinedAt: !95)
!99 = !DILocation(line: 12, column: 13, scope: !78, inlinedAt: !95)
!100 = !DILocation(line: 12, column: 2, scope: !84, inlinedAt: !95)
!101 = distinct !{!101, !102, !103, !92, !93}
!102 = !DILocation(line: 8, column: 2, scope: !78, inlinedAt: !95)
!103 = !DILocation(line: 12, column: 17, scope: !78, inlinedAt: !95)
!104 = !DILocation(line: 18, column: 2, scope: !72)
!105 = !DILocation(line: 19, column: 2, scope: !72)
!106 = !DISubprogram(name: "pthread_join", scope: !50, file: !50, line: 219, type: !107, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!107 = !DISubroutineType(types: !108)
!108 = !{!16, !32, !109}
!109 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !70, size: 64)
!110 = !DISubprogram(name: "model_assert", scope: !111, file: !111, line: 9, type: !112, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!111 = !DIFile(filename: "/home/bdemsky/mc/benchmarks/wt-review2/test/trust/shim/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "5f971f71337ea65ed4eae6e2a2d73c56")
!112 = !DISubroutineType(types: !113)
!113 = !{null, !114, !115, !16}
!114 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
!115 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !116, size: 64)
!116 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !8)
