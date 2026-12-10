; ModuleID = 'sp1.c'
source_filename = "sp1.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@pa = dso_local local_unnamed_addr global ptr null, align 8, !dbg !0
@pb = dso_local local_unnamed_addr global ptr null, align 8, !dbg !17
@stop = dso_local local_unnamed_addr global i32 0, align 4, !dbg !11
@.str = private unnamed_addr constant [6 x i8] c"sp1.c\00", align 1, !dbg !5
@0 = private unnamed_addr constant [9 x i8] c"sp1.c:14\00", align 1
@1 = private unnamed_addr constant [11 x i8] c"sp1.c:14:3\00", align 1
@2 = private unnamed_addr constant [12 x i8] c"sp1.c:15:11\00", align 1
@3 = private unnamed_addr constant [11 x i8] c"sp1.c:16:3\00", align 1
@4 = private unnamed_addr constant [11 x i8] c"sp1.c:20:2\00", align 1
@5 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@6 = private unnamed_addr constant [11 x i8] c"sp1.c:7:31\00", align 1
@7 = private unnamed_addr constant [4 x i8] c"obs\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !28 {
  call void @cds_func_entry(ptr @5)
  %1 = alloca i32, align 4, !DIAssignID !42
    #dbg_assign(i1 poison, !32, !DIExpression(), !42, ptr %1, !DIExpression(), !43)
  %2 = alloca i32, align 4, !DIAssignID !44
    #dbg_assign(i1 poison, !33, !DIExpression(), !44, ptr %2, !DIExpression(), !43)
  %3 = alloca i64, align 8, !DIAssignID !45
    #dbg_assign(i1 poison, !34, !DIExpression(), !45, ptr %3, !DIExpression(), !43)
  call void @llvm.lifetime.start.p0(i64 4, ptr nonnull %1) #5, !dbg !46
  call void @llvm.lifetime.start.p0(i64 4, ptr nonnull %2) #5, !dbg !46
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %3) #5, !dbg !47
  call void @cds_store32(ptr %1), !dbg !48
  store i32 0, ptr %1, align 4, !dbg !48, !tbaa !49, !DIAssignID !52
    #dbg_assign(i32 0, !32, !DIExpression(), !52, ptr %1, !DIExpression(), !43)
  call void @cds_store32(ptr %2), !dbg !53
  store i32 0, ptr %2, align 4, !dbg !53, !tbaa !49, !DIAssignID !54
    #dbg_assign(i32 0, !33, !DIExpression(), !54, ptr %2, !DIExpression(), !43)
  call void @cds_store64(ptr @pa), !dbg !55
  store ptr %1, ptr @pa, align 8, !dbg !55, !tbaa !56
  call void @cds_store64(ptr @pb), !dbg !58
  store ptr %2, ptr @pb, align 8, !dbg !58, !tbaa !56
  %4 = call i32 @pthread_create(ptr noundef nonnull %3, ptr noundef null, ptr noundef nonnull @obs, ptr noundef null) #5, !dbg !59
  br label %5, !dbg !60

5:                                                ; preds = %11, %0
  %6 = call i64 @cds_spin_begin(i32 1), !dbg !61
  call void @cds_zne_fai_since(ptr %2, ptr @0, i64 %6), !dbg !61
  %7 = call i32 @cds_atomic_fetch_add32(ptr %1, i32 1, i32 5, ptr @1), !dbg !61
  %8 = call i32 @cds_atomic_load32(ptr @stop, i32 5, ptr @2), !dbg !62
    #dbg_value(i32 %8, !38, !DIExpression(), !63)
  %9 = call i32 @cds_atomic_fetch_sub32(ptr %2, i32 1, i32 5, ptr @3), !dbg !64
  %10 = icmp eq i32 %8, 0, !dbg !65
  br i1 %10, label %11, label %12

11:                                               ; preds = %5
  call void @cds_spin_end(ptr @0, i64 %6)
  br label %5

12:                                               ; preds = %5
  call void @cds_load64(ptr %3), !dbg !67
  %13 = load i64, ptr %3, align 8, !dbg !67, !tbaa !68
  %14 = call i32 @pthread_join(i64 noundef %13, ptr noundef null) #5, !dbg !70
  %15 = call i32 @cds_atomic_load32(ptr %1, i32 5, ptr @4), !dbg !71
  %16 = icmp slt i32 %15, 2, !dbg !71
  call void @model_assert(i1 noundef zeroext %16, ptr noundef nonnull @.str, i32 noundef 20) #5, !dbg !71
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %3) #5, !dbg !72
  call void @llvm.lifetime.end.p0(i64 4, ptr nonnull %2) #5, !dbg !72
  call void @llvm.lifetime.end.p0(i64 4, ptr nonnull %1) #5, !dbg !72
  call void @cds_func_exit(ptr @5), !dbg !72
  ret i32 0, !dbg !72
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !73 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @obs(ptr readnone captures(none) %0) #3 !dbg !96 {
  call void @cds_func_entry(ptr @7), !dbg !99
    #dbg_value(ptr poison, !98, !DIExpression(), !100)
  call void @cds_atomic_store32(ptr @stop, i32 1, i32 5, ptr @6), !dbg !99
  call void @cds_func_exit(ptr @7), !dbg !101
  ret ptr null, !dbg !101
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

declare !dbg !102 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

declare !dbg !106 void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #4

declare i64 @cds_spin_begin(i32)

declare void @cds_spin_end(ptr, i64)

declare void @cds_zne_fai_since(ptr, ptr, i64)

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #5

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #5

; Function Attrs: nounwind
declare void @cds_store32(ptr) #5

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
declare void @cds_store64(ptr) #5

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!20, !21, !22, !23, !24, !25, !26}
!llvm.ident = !{!27}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "pa", scope: !2, file: !3, line: 6, type: !19, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "sp1.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "53854228a64a3e63f22aa5ef3d1b57d6")
!4 = !{!5, !11, !0, !17}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(scope: null, file: !3, line: 20, type: !7, isLocal: true, isDefinition: true)
!7 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 48, elements: !9)
!8 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!9 = !{!10}
!10 = !DISubrange(count: 6)
!11 = !DIGlobalVariableExpression(var: !12, expr: !DIExpression())
!12 = distinct !DIGlobalVariable(name: "stop", scope: !2, file: !3, line: 6, type: !13, isLocal: false, isDefinition: true)
!13 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !14, line: 104, baseType: !15)
!14 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!15 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !16)
!16 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!17 = !DIGlobalVariableExpression(var: !18, expr: !DIExpression())
!18 = distinct !DIGlobalVariable(name: "pb", scope: !2, file: !3, line: 6, type: !19, isLocal: false, isDefinition: true)
!19 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !13, size: 64)
!20 = !{i32 7, !"Dwarf Version", i32 5}
!21 = !{i32 2, !"Debug Info Version", i32 3}
!22 = !{i32 1, !"wchar_size", i32 4}
!23 = !{i32 8, !"PIC Level", i32 2}
!24 = !{i32 7, !"PIE Level", i32 2}
!25 = !{i32 7, !"uwtable", i32 2}
!26 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!27 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!28 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 8, type: !29, scopeLine: 8, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !31)
!29 = !DISubroutineType(types: !30)
!30 = !{!16}
!31 = !{!32, !33, !34, !38}
!32 = !DILocalVariable(name: "a", scope: !28, file: !3, line: 9, type: !13)
!33 = !DILocalVariable(name: "b", scope: !28, file: !3, line: 9, type: !13)
!34 = !DILocalVariable(name: "p", scope: !28, file: !3, line: 9, type: !35)
!35 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !36, line: 27, baseType: !37)
!36 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!37 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!38 = !DILocalVariable(name: "v", scope: !39, file: !3, line: 15, type: !16)
!39 = distinct !DILexicalBlock(scope: !40, file: !3, line: 13, column: 11)
!40 = distinct !DILexicalBlock(scope: !41, file: !3, line: 13, column: 2)
!41 = distinct !DILexicalBlock(scope: !28, file: !3, line: 13, column: 2)
!42 = distinct !DIAssignID()
!43 = !DILocation(line: 0, scope: !28)
!44 = distinct !DIAssignID()
!45 = distinct !DIAssignID()
!46 = !DILocation(line: 9, column: 2, scope: !28)
!47 = !DILocation(line: 9, column: 19, scope: !28)
!48 = !DILocation(line: 10, column: 2, scope: !28)
!49 = !{!50, !50, i64 0}
!50 = !{!"omnipotent char", !51, i64 0}
!51 = !{!"Simple C/C++ TBAA"}
!52 = distinct !DIAssignID()
!53 = !DILocation(line: 10, column: 22, scope: !28)
!54 = distinct !DIAssignID()
!55 = !DILocation(line: 11, column: 5, scope: !28)
!56 = !{!57, !57, i64 0}
!57 = !{!"any pointer", !50, i64 0}
!58 = !DILocation(line: 11, column: 14, scope: !28)
!59 = !DILocation(line: 12, column: 2, scope: !28)
!60 = !DILocation(line: 13, column: 2, scope: !28)
!61 = !DILocation(line: 14, column: 3, scope: !39)
!62 = !DILocation(line: 15, column: 11, scope: !39)
!63 = !DILocation(line: 0, scope: !39)
!64 = !DILocation(line: 16, column: 3, scope: !39)
!65 = !DILocation(line: 17, column: 7, scope: !66)
!66 = distinct !DILexicalBlock(scope: !39, file: !3, line: 17, column: 7)
!67 = !DILocation(line: 19, column: 15, scope: !28)
!68 = !{!69, !69, i64 0}
!69 = !{!"long", !50, i64 0}
!70 = !DILocation(line: 19, column: 2, scope: !28)
!71 = !DILocation(line: 20, column: 2, scope: !28)
!72 = !DILocation(line: 21, column: 12, scope: !28)
!73 = !DISubprogram(name: "pthread_create", scope: !74, file: !74, line: 202, type: !75, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!74 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!75 = !DISubroutineType(types: !76)
!76 = !{!16, !77, !79, !91, !95}
!77 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !78)
!78 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !35, size: 64)
!79 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !80)
!80 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !81, size: 64)
!81 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !82)
!82 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !36, line: 62, baseType: !83)
!83 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !36, line: 56, size: 448, elements: !84)
!84 = !{!85, !89}
!85 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !83, file: !36, line: 58, baseType: !86, size: 448)
!86 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 448, elements: !87)
!87 = !{!88}
!88 = !DISubrange(count: 56)
!89 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !83, file: !36, line: 59, baseType: !90, size: 64)
!90 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!91 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !92, size: 64)
!92 = !DISubroutineType(types: !93)
!93 = !{!94, !94}
!94 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!95 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !94)
!96 = distinct !DISubprogram(name: "obs", scope: !3, file: !3, line: 7, type: !92, scopeLine: 7, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !97)
!97 = !{!98}
!98 = !DILocalVariable(name: "arg", arg: 1, scope: !96, file: !3, line: 7, type: !94)
!99 = !DILocation(line: 7, column: 31, scope: !96)
!100 = !DILocation(line: 0, scope: !96)
!101 = !DILocation(line: 7, column: 55, scope: !96)
!102 = !DISubprogram(name: "pthread_join", scope: !74, file: !74, line: 219, type: !103, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!103 = !DISubroutineType(types: !104)
!104 = !{!16, !35, !105}
!105 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !94, size: 64)
!106 = !DISubprogram(name: "model_assert", scope: !107, file: !107, line: 9, type: !108, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!107 = !DIFile(filename: "/home/bdemsky/mc/benchmarks/wt-review2/test/trust/shim/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "5f971f71337ea65ed4eae6e2a2d73c56")
!108 = !DISubroutineType(types: !109)
!109 = !{null, !110, !111, !16}
!110 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
!111 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !112, size: 64)
!112 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !8)
