; ModuleID = 'nest1.c'
source_filename = "nest1.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@y = internal unnamed_addr global i32 0, align 4, !dbg !0
@x = internal unnamed_addr global i32 0, align 4, !dbg !16
@0 = private unnamed_addr constant [13 x i8] c"nest1.c:14:2\00", align 1
@1 = private unnamed_addr constant [14 x i8] c"nest1.c:14:23\00", align 1
@2 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@3 = private unnamed_addr constant [10 x i8] c"nest1.c:7\00", align 1
@4 = private unnamed_addr constant [10 x i8] c"nest1.c:8\00", align 1
@5 = private unnamed_addr constant [13 x i8] c"nest1.c:7:11\00", align 1
@6 = private unnamed_addr constant [13 x i8] c"nest1.c:8:11\00", align 1
@7 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !29 {
  call void @cds_func_entry(ptr @2)
  %1 = alloca i64, align 8, !DIAssignID !37
    #dbg_assign(i1 poison, !33, !DIExpression(), !37, ptr %1, !DIExpression(), !38)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5, !dbg !39
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #5, !dbg !40
  call void @cds_atomic_store32(ptr @y, i32 1, i32 5, ptr @0), !dbg !41
  call void @cds_atomic_store32(ptr @x, i32 1, i32 5, ptr @1), !dbg !42
  call void @cds_load64(ptr %1), !dbg !43
  %3 = load i64, ptr %1, align 8, !dbg !43, !tbaa !44
  %4 = call i32 @pthread_join(i64 noundef %3, ptr noundef null) #5, !dbg !48
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5, !dbg !49
  call void @cds_func_exit(ptr @2), !dbg !50
  ret i32 0, !dbg !50
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !51 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !75 {
  call void @cds_func_entry(ptr @7), !dbg !82
    #dbg_value(ptr poison, !77, !DIExpression(), !83)
  %2 = alloca [2 x i64], align 8, !dbg !82
  %3 = alloca [2 x i64], align 8, !dbg !82
  br label %4, !dbg !82

4:                                                ; preds = %12, %1
  call void @cds_spin_enter(i32 1, ptr %3), !dbg !84
  call void @cds_spin_annot(i32 33, i64 0, i32 32), !dbg !84
  %5 = call i32 @cds_atomic_load32(ptr @x, i32 2, ptr @5), !dbg !84
    #dbg_value(i32 %5, !78, !DIExpression(), !85)
  br label %6, !dbg !86

6:                                                ; preds = %9, %4
  call void @cds_spin_enter(i32 1, ptr %2), !dbg !87
  call void @cds_spin_annot(i32 33, i64 0, i32 32), !dbg !87
  %7 = call i32 @cds_atomic_load32(ptr @y, i32 2, ptr @6), !dbg !87
  %8 = icmp eq i32 %7, 0, !dbg !88
  br i1 %8, label %9, label %10, !dbg !86, !llvm.loop !89

9:                                                ; preds = %6
  call void @cds_spin_exit(ptr @4, ptr %2), !dbg !86
  br label %6, !dbg !86, !llvm.loop !89

10:                                               ; preds = %6
  %11 = icmp eq i32 %5, 0, !dbg !93
  br i1 %11, label %12, label %13

12:                                               ; preds = %10
  call void @cds_spin_exit(ptr @3, ptr %3)
  br label %4

13:                                               ; preds = %10
  call void @cds_func_exit(ptr @7), !dbg !95
  ret ptr null, !dbg !95
}

declare !dbg !96 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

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

declare void @cds_spin_enter(i32, ptr)

declare void @cds_spin_exit(ptr, ptr)

declare void @cds_spin_annot(i32, i64, i32)

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!21, !22, !23, !24, !25, !26, !27}
!llvm.ident = !{!28}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "y", scope: !2, file: !3, line: 4, type: !18, isLocal: true, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, enums: !4, globals: !15, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "nest1.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix-pass/r2", checksumkind: CSK_MD5, checksum: "cf5f32841a9487dd484245ceffe86d9d")
!4 = !{!5}
!5 = !DICompositeType(tag: DW_TAG_enumeration_type, name: "memory_order", file: !6, line: 68, baseType: !7, size: 32, elements: !8)
!6 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!7 = !DIBasicType(name: "unsigned int", size: 32, encoding: DW_ATE_unsigned)
!8 = !{!9, !10, !11, !12, !13, !14}
!9 = !DIEnumerator(name: "memory_order_relaxed", value: 0)
!10 = !DIEnumerator(name: "memory_order_consume", value: 1)
!11 = !DIEnumerator(name: "memory_order_acquire", value: 2)
!12 = !DIEnumerator(name: "memory_order_release", value: 3)
!13 = !DIEnumerator(name: "memory_order_acq_rel", value: 4)
!14 = !DIEnumerator(name: "memory_order_seq_cst", value: 5)
!15 = !{!16, !0}
!16 = !DIGlobalVariableExpression(var: !17, expr: !DIExpression())
!17 = distinct !DIGlobalVariable(name: "x", scope: !2, file: !3, line: 4, type: !18, isLocal: true, isDefinition: true)
!18 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !6, line: 104, baseType: !19)
!19 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !20)
!20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!21 = !{i32 7, !"Dwarf Version", i32 5}
!22 = !{i32 2, !"Debug Info Version", i32 3}
!23 = !{i32 1, !"wchar_size", i32 4}
!24 = !{i32 8, !"PIC Level", i32 2}
!25 = !{i32 7, !"PIE Level", i32 2}
!26 = !{i32 7, !"uwtable", i32 2}
!27 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!28 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!29 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 13, type: !30, scopeLine: 13, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !32)
!30 = !DISubroutineType(types: !31)
!31 = !{!20}
!32 = !{!33}
!33 = !DILocalVariable(name: "p", scope: !29, file: !3, line: 13, type: !34)
!34 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !35, line: 27, baseType: !36)
!35 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!36 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!37 = distinct !DIAssignID()
!38 = !DILocation(line: 0, scope: !29)
!39 = !DILocation(line: 13, column: 18, scope: !29)
!40 = !DILocation(line: 13, column: 31, scope: !29)
!41 = !DILocation(line: 14, column: 2, scope: !29)
!42 = !DILocation(line: 14, column: 23, scope: !29)
!43 = !DILocation(line: 15, column: 15, scope: !29)
!44 = !{!45, !45, i64 0}
!45 = !{!"long", !46, i64 0}
!46 = !{!"omnipotent char", !47, i64 0}
!47 = !{!"Simple C/C++ TBAA"}
!48 = !DILocation(line: 15, column: 2, scope: !29)
!49 = !DILocation(line: 15, column: 32, scope: !29)
!50 = !DILocation(line: 15, column: 22, scope: !29)
!51 = !DISubprogram(name: "pthread_create", scope: !52, file: !52, line: 202, type: !53, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!52 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!53 = !DISubroutineType(types: !54)
!54 = !{!20, !55, !57, !70, !74}
!55 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !56)
!56 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !34, size: 64)
!57 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !58)
!58 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !59, size: 64)
!59 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !60)
!60 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !35, line: 62, baseType: !61)
!61 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !35, line: 56, size: 448, elements: !62)
!62 = !{!63, !68}
!63 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !61, file: !35, line: 58, baseType: !64, size: 448)
!64 = !DICompositeType(tag: DW_TAG_array_type, baseType: !65, size: 448, elements: !66)
!65 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!66 = !{!67}
!67 = !DISubrange(count: 56)
!68 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !61, file: !35, line: 59, baseType: !69, size: 64)
!69 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!70 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !71, size: 64)
!71 = !DISubroutineType(types: !72)
!72 = !{!73, !73}
!73 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!74 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !73)
!75 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 5, type: !71, scopeLine: 5, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !76)
!76 = !{!77, !78}
!77 = !DILocalVariable(name: "arg", arg: 1, scope: !75, file: !3, line: 5, type: !73)
!78 = !DILocalVariable(name: "a", scope: !79, file: !3, line: 7, type: !20)
!79 = distinct !DILexicalBlock(scope: !80, file: !3, line: 6, column: 11)
!80 = distinct !DILexicalBlock(scope: !81, file: !3, line: 6, column: 2)
!81 = distinct !DILexicalBlock(scope: !75, file: !3, line: 6, column: 2)
!82 = !DILocation(line: 6, column: 2, scope: !75)
!83 = !DILocation(line: 0, scope: !75)
!84 = !DILocation(line: 7, column: 11, scope: !79)
!85 = !DILocation(line: 0, scope: !79)
!86 = !DILocation(line: 8, column: 3, scope: !79)
!87 = !DILocation(line: 8, column: 11, scope: !79)
!88 = !DILocation(line: 8, column: 10, scope: !79)
!89 = distinct !{!89, !86, !90, !91, !92}
!90 = !DILocation(line: 8, column: 59, scope: !79)
!91 = !{!"llvm.loop.mustprogress"}
!92 = !{!"llvm.loop.unroll.disable"}
!93 = !DILocation(line: 9, column: 7, scope: !94)
!94 = distinct !DILexicalBlock(scope: !79, file: !3, line: 9, column: 7)
!95 = !DILocation(line: 11, column: 2, scope: !75)
!96 = !DISubprogram(name: "pthread_join", scope: !52, file: !52, line: 219, type: !97, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!97 = !DISubroutineType(types: !98)
!98 = !{!20, !34, !99}
!99 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !73, size: 64)
