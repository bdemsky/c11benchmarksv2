; ModuleID = 'pre1.c'
source_filename = "pre1.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@x = dso_local local_unnamed_addr global i32 0, align 4, !dbg !0
@seen = dso_local local_unnamed_addr global i32 0, align 4, !dbg !5
@0 = private unnamed_addr constant [12 x i8] c"pre1.c:12:2\00", align 1
@1 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@2 = private unnamed_addr constant [9 x i8] c"pre1.c:8\00", align 1
@3 = private unnamed_addr constant [12 x i8] c"pre1.c:6:10\00", align 1
@4 = private unnamed_addr constant [11 x i8] c"pre1.c:7:2\00", align 1
@5 = private unnamed_addr constant [11 x i8] c"pre1.c:9:7\00", align 1
@6 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !19 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca i64, align 8, !DIAssignID !27
    #dbg_assign(i1 poison, !23, !DIExpression(), !27, ptr %1, !DIExpression(), !28)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5, !dbg !29
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #5, !dbg !30
  call void @cds_atomic_store32(ptr @x, i32 5, i32 5, ptr @0), !dbg !31
  call void @cds_load64(ptr %1), !dbg !32
  %3 = load i64, ptr %1, align 8, !dbg !32, !tbaa !33
  %4 = call i32 @pthread_join(i64 noundef %3, ptr noundef null) #5, !dbg !37
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5, !dbg !38
  call void @cds_func_exit(ptr @1), !dbg !39
  ret i32 0, !dbg !39
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !40 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !64 {
  call void @cds_func_entry(ptr @6), !dbg !68
    #dbg_value(ptr poison, !66, !DIExpression(), !69)
  %2 = alloca [2 x i64], align 8, !dbg !68
  %3 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @3), !dbg !68
    #dbg_value(i32 %3, !67, !DIExpression(), !69)
  call void @cds_atomic_store32(ptr @seen, i32 1, i32 5, ptr @4), !dbg !70
  br label %4, !dbg !71

4:                                                ; preds = %13, %1
  %5 = phi i32 [ %3, %1 ], [ %8, %13 ], !dbg !69
    #dbg_value(i32 %5, !67, !DIExpression(), !69)
  call void @cds_spin_enter(i32 1, ptr %2), !dbg !72
  %6 = icmp eq i32 %5, 5, !dbg !72
  br i1 %6, label %14, label %7, !dbg !71

7:                                                ; preds = %4
  %8 = call i32 @cds_atomic_load32(ptr @x, i32 5, ptr @5), !dbg !73
    #dbg_value(i32 %8, !67, !DIExpression(), !69)
  br label %9, !dbg !71

9:                                                ; preds = %7
  %10 = icmp eq i32 %8, 5, !dbg !72
  %11 = xor i1 %10, true, !dbg !71
  br i1 %11, label %12, label %13, !dbg !71

12:                                               ; preds = %9
  call void @cds_spin_exit(ptr @2, ptr %2), !dbg !71
  br label %13, !dbg !71

13:                                               ; preds = %9, %12
  br label %4, !dbg !71, !llvm.loop !74

14:                                               ; preds = %4
  call void @cds_func_exit(ptr @6), !dbg !77
  ret ptr null, !dbg !77
}

declare !dbg !78 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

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

; Function Attrs: nounwind
declare void @cds_spin_enter(i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_spin_exit(ptr, ptr) #5

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!11, !12, !13, !14, !15, !16, !17}
!llvm.ident = !{!18}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "x", scope: !2, file: !3, line: 4, type: !7, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "pre1.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix-pass/r2", checksumkind: CSK_MD5, checksum: "1db5ee488b96c0d900bfb29dcc9653fc")
!4 = !{!0, !5}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(name: "seen", scope: !2, file: !3, line: 4, type: !7, isLocal: false, isDefinition: true)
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
!19 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 11, type: !20, scopeLine: 11, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !22)
!20 = !DISubroutineType(types: !21)
!21 = !{!10}
!22 = !{!23}
!23 = !DILocalVariable(name: "p", scope: !19, file: !3, line: 11, type: !24)
!24 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !25, line: 27, baseType: !26)
!25 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!26 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!27 = distinct !DIAssignID()
!28 = !DILocation(line: 0, scope: !19)
!29 = !DILocation(line: 11, column: 18, scope: !19)
!30 = !DILocation(line: 11, column: 31, scope: !19)
!31 = !DILocation(line: 12, column: 2, scope: !19)
!32 = !DILocation(line: 13, column: 15, scope: !19)
!33 = !{!34, !34, i64 0}
!34 = !{!"long", !35, i64 0}
!35 = !{!"omnipotent char", !36, i64 0}
!36 = !{!"Simple C/C++ TBAA"}
!37 = !DILocation(line: 13, column: 2, scope: !19)
!38 = !DILocation(line: 14, column: 12, scope: !19)
!39 = !DILocation(line: 14, column: 2, scope: !19)
!40 = !DISubprogram(name: "pthread_create", scope: !41, file: !41, line: 202, type: !42, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!41 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!42 = !DISubroutineType(types: !43)
!43 = !{!10, !44, !46, !59, !63}
!44 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !45)
!45 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !24, size: 64)
!46 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !47)
!47 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !48, size: 64)
!48 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !49)
!49 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !25, line: 62, baseType: !50)
!50 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !25, line: 56, size: 448, elements: !51)
!51 = !{!52, !57}
!52 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !50, file: !25, line: 58, baseType: !53, size: 448)
!53 = !DICompositeType(tag: DW_TAG_array_type, baseType: !54, size: 448, elements: !55)
!54 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!55 = !{!56}
!56 = !DISubrange(count: 56)
!57 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !50, file: !25, line: 59, baseType: !58, size: 64)
!58 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!59 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !60, size: 64)
!60 = !DISubroutineType(types: !61)
!61 = !{!62, !62}
!62 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!63 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !62)
!64 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 5, type: !60, scopeLine: 5, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !65)
!65 = !{!66, !67}
!66 = !DILocalVariable(name: "arg", arg: 1, scope: !64, file: !3, line: 5, type: !62)
!67 = !DILocalVariable(name: "r", scope: !64, file: !3, line: 6, type: !10)
!68 = !DILocation(line: 6, column: 10, scope: !64)
!69 = !DILocation(line: 0, scope: !64)
!70 = !DILocation(line: 7, column: 2, scope: !64)
!71 = !DILocation(line: 8, column: 2, scope: !64)
!72 = !DILocation(line: 8, column: 11, scope: !64)
!73 = !DILocation(line: 9, column: 7, scope: !64)
!74 = distinct !{!74, !71, !73, !75, !76}
!75 = !{!"llvm.loop.mustprogress"}
!76 = !{!"llvm.loop.unroll.disable"}
!77 = !DILocation(line: 10, column: 2, scope: !64)
!78 = !DISubprogram(name: "pthread_join", scope: !41, file: !41, line: 219, type: !79, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!79 = !DISubroutineType(types: !80)
!80 = !{!10, !24, !81}
!81 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !62, size: 64)
