; ModuleID = 'frmw2.c'
source_filename = "frmw2.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@done = internal unnamed_addr global i32 0, align 4, !dbg !0
@f = internal global float 0.000000e+00, align 4, !dbg !5
@0 = private unnamed_addr constant [13 x i8] c"frmw2.c:11:2\00", align 1
@1 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@2 = private unnamed_addr constant [10 x i8] c"frmw2.c:8\00", align 1
@3 = private unnamed_addr constant [12 x i8] c"frmw2.c:8:9\00", align 1
@4 = private unnamed_addr constant [13 x i8] c"frmw2.c:8:28\00", align 1
@5 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !21 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca i64, align 8, !DIAssignID !29
    #dbg_assign(i1 poison, !25, !DIExpression(), !29, ptr %1, !DIExpression(), !30)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5, !dbg !31
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #5, !dbg !32
  call void @cds_atomic_store32(ptr @done, i32 1, i32 5, ptr @0), !dbg !33
  call void @cds_load64(ptr %1), !dbg !34
  %3 = load i64, ptr %1, align 8, !dbg !34, !tbaa !35
  %4 = call i32 @pthread_join(i64 noundef %3, ptr noundef null) #5, !dbg !39
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5, !dbg !40
  call void @cds_func_exit(ptr @1), !dbg !41
  ret i32 0, !dbg !41
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !42 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !66 {
  call void @cds_func_entry(ptr @5), !dbg !69
    #dbg_value(ptr poison, !68, !DIExpression(), !70)
  br label %2, !dbg !69

2:                                                ; preds = %23, %1
  %3 = call i64 @cds_spin_begin(i32 1), !dbg !71
  %4 = call i32 @cds_atomic_load32(ptr @f, i32 5, ptr @3), !dbg !71
  %5 = bitcast i32 %4 to float, !dbg !71
  br label %6, !dbg !71

6:                                                ; preds = %19, %2
  %7 = phi float [ %5, %2 ], [ %18, %19 ], !dbg !71
  %8 = call i64 @cds_spin_begin(i32 0), !dbg !71
  %9 = fadd float %7, 1.000000e+00, !dbg !71
  %10 = bitcast float %7 to i32, !dbg !71
  %11 = bitcast float %9 to i32, !dbg !71
  %12 = call i32 @cds_atomic_compare_exchange32_v1(ptr @f, i32 %10, i32 %11, i32 5, i32 5, ptr @3), !dbg !71
  %13 = icmp eq i32 %12, %10, !dbg !71
  %14 = insertvalue { i32, i1 } undef, i32 %12, 0, !dbg !71
  %15 = insertvalue { i32, i1 } %14, i1 %13, 1, !dbg !71
  %16 = extractvalue { i32, i1 } %15, 0, !dbg !71
  %17 = extractvalue { i32, i1 } %15, 1, !dbg !71
  %18 = bitcast i32 %16 to float, !dbg !71
  br i1 %17, label %20, label %19, !dbg !71

19:                                               ; preds = %6
  call void @cds_spin_end(ptr @2, i64 %8), !dbg !71
  br label %6, !dbg !71

20:                                               ; preds = %6
  %21 = call i32 @cds_atomic_load32(ptr @done, i32 5, ptr @4), !dbg !73
  %22 = icmp eq i32 %21, 0, !dbg !74
  br i1 %22, label %23, label %24, !dbg !75, !llvm.loop !76

23:                                               ; preds = %20
  call void @cds_spin_end(ptr @2, i64 %3), !dbg !75
  br label %2, !dbg !75, !llvm.loop !76

24:                                               ; preds = %20
  call void @cds_func_exit(ptr @5), !dbg !80
  ret ptr null, !dbg !80
}

declare !dbg !81 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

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
declare i32 @cds_atomic_compare_exchange32_v1(ptr, i32, i32, i32, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_load64(ptr) #5

declare i64 @cds_spin_begin(i32)

declare void @cds_spin_end(ptr, i64)

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!13, !14, !15, !16, !17, !18, !19}
!llvm.ident = !{!20}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "done", scope: !2, file: !3, line: 6, type: !9, isLocal: true, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "frmw2.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "783ee705d427e441a837c1bb2d9517b5")
!4 = !{!0, !5}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(name: "f", scope: !2, file: !3, line: 5, type: !7, isLocal: true, isDefinition: true)
!7 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !8)
!8 = !DIBasicType(name: "float", size: 32, encoding: DW_ATE_float)
!9 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_int", file: !10, line: 104, baseType: !11)
!10 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!11 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !12)
!12 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!13 = !{i32 7, !"Dwarf Version", i32 5}
!14 = !{i32 2, !"Debug Info Version", i32 3}
!15 = !{i32 1, !"wchar_size", i32 4}
!16 = !{i32 8, !"PIC Level", i32 2}
!17 = !{i32 7, !"PIE Level", i32 2}
!18 = !{i32 7, !"uwtable", i32 2}
!19 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!20 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!21 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 10, type: !22, scopeLine: 10, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !24)
!22 = !DISubroutineType(types: !23)
!23 = !{!12}
!24 = !{!25}
!25 = !DILocalVariable(name: "p", scope: !21, file: !3, line: 10, type: !26)
!26 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !27, line: 27, baseType: !28)
!27 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!28 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!29 = distinct !DIAssignID()
!30 = !DILocation(line: 0, scope: !21)
!31 = !DILocation(line: 10, column: 18, scope: !21)
!32 = !DILocation(line: 10, column: 31, scope: !21)
!33 = !DILocation(line: 11, column: 2, scope: !21)
!34 = !DILocation(line: 12, column: 15, scope: !21)
!35 = !{!36, !36, i64 0}
!36 = !{!"long", !37, i64 0}
!37 = !{!"omnipotent char", !38, i64 0}
!38 = !{!"Simple C/C++ TBAA"}
!39 = !DILocation(line: 12, column: 2, scope: !21)
!40 = !DILocation(line: 12, column: 32, scope: !21)
!41 = !DILocation(line: 12, column: 22, scope: !21)
!42 = !DISubprogram(name: "pthread_create", scope: !43, file: !43, line: 202, type: !44, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!43 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!44 = !DISubroutineType(types: !45)
!45 = !{!12, !46, !48, !61, !65}
!46 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !47)
!47 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !26, size: 64)
!48 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !49)
!49 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !50, size: 64)
!50 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !51)
!51 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !27, line: 62, baseType: !52)
!52 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !27, line: 56, size: 448, elements: !53)
!53 = !{!54, !59}
!54 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !52, file: !27, line: 58, baseType: !55, size: 448)
!55 = !DICompositeType(tag: DW_TAG_array_type, baseType: !56, size: 448, elements: !57)
!56 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!57 = !{!58}
!58 = !DISubrange(count: 56)
!59 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !52, file: !27, line: 59, baseType: !60, size: 64)
!60 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!61 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !62, size: 64)
!62 = !DISubroutineType(types: !63)
!63 = !{!64, !64}
!64 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!65 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !64)
!66 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 7, type: !62, scopeLine: 7, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !67)
!67 = !{!68}
!68 = !DILocalVariable(name: "arg", arg: 1, scope: !66, file: !3, line: 7, type: !64)
!69 = !DILocation(line: 8, column: 2, scope: !66)
!70 = !DILocation(line: 0, scope: !66)
!71 = !DILocation(line: 8, column: 9, scope: !72)
!72 = distinct !DILexicalBlock(scope: !66, file: !3, line: 8, column: 5)
!73 = !DILocation(line: 8, column: 28, scope: !66)
!74 = !DILocation(line: 8, column: 27, scope: !66)
!75 = !DILocation(line: 8, column: 18, scope: !72)
!76 = distinct !{!76, !69, !77, !78, !79}
!77 = !DILocation(line: 8, column: 46, scope: !66)
!78 = !{!"llvm.loop.mustprogress"}
!79 = !{!"llvm.loop.unroll.disable"}
!80 = !DILocation(line: 9, column: 2, scope: !66)
!81 = !DISubprogram(name: "pthread_join", scope: !43, file: !43, line: 219, type: !82, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!82 = !DISubroutineType(types: !83)
!83 = !{!12, !26, !84}
!84 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !64, size: 64)
