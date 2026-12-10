; ModuleID = 'frmw.c'
source_filename = "frmw.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@f = internal global float 0.000000e+00, align 4, !dbg !0
@.str = private unnamed_addr constant [7 x i8] c"frmw.c\00", align 1, !dbg !5
@0 = private unnamed_addr constant [12 x i8] c"frmw.c:9:12\00", align 1
@1 = private unnamed_addr constant [5 x i8] c"main\00", align 1
@2 = private unnamed_addr constant [9 x i8] c"frmw.c:6\00", align 1
@3 = private unnamed_addr constant [12 x i8] c"frmw.c:6:31\00", align 1
@4 = private unnamed_addr constant [2 x i8] c"t\00", align 1

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local noundef i32 @main() local_unnamed_addr #0 !dbg !21 {
  call void @cds_func_entry(ptr @1)
  %1 = alloca i64, align 8, !DIAssignID !31
    #dbg_assign(i1 poison, !26, !DIExpression(), !31, ptr %1, !DIExpression(), !32)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #5, !dbg !33
  call void @cds_store32(ptr @f), !dbg !34
  store float 0.000000e+00, ptr @f, align 4, !dbg !34, !tbaa !35
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #5, !dbg !38
  call void @cds_load64(ptr %1), !dbg !39
  %3 = load i64, ptr %1, align 8, !dbg !39, !tbaa !40
  %4 = call i32 @pthread_join(i64 noundef %3, ptr noundef null) #5, !dbg !42
  %5 = call i32 @cds_atomic_load32(ptr @f, i32 5, ptr @0), !dbg !43
  %6 = bitcast i32 %5 to float, !dbg !43
    #dbg_value(float %6, !30, !DIExpression(), !32)
  %7 = fcmp oeq float %6, 1.000000e+00, !dbg !44
  call void @model_assert(i1 noundef zeroext %7, ptr noundef nonnull @.str, i32 noundef 10) #5, !dbg !44
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #5, !dbg !45
  call void @cds_func_exit(ptr @1), !dbg !46
  ret i32 0, !dbg !46
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !47 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: nofree norecurse nounwind sanitize_thread memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !70 {
  call void @cds_func_entry(ptr @4), !dbg !73
    #dbg_value(ptr poison, !72, !DIExpression(), !74)
  %2 = call i32 @cds_atomic_load32(ptr @f, i32 5, ptr @3), !dbg !73
  %3 = bitcast i32 %2 to float, !dbg !73
  br label %4, !dbg !73

4:                                                ; preds = %17, %1
  %5 = phi float [ %3, %1 ], [ %16, %17 ], !dbg !73
  %6 = call i64 @cds_spin_begin(i32 0), !dbg !73
  %7 = fadd float %5, 1.000000e+00, !dbg !73
  %8 = bitcast float %5 to i32, !dbg !73
  %9 = bitcast float %7 to i32, !dbg !73
  %10 = call i32 @cds_atomic_compare_exchange32_v1(ptr @f, i32 %8, i32 %9, i32 5, i32 5, ptr @3), !dbg !73
  %11 = icmp eq i32 %10, %8, !dbg !73
  %12 = insertvalue { i32, i1 } undef, i32 %10, 0, !dbg !73
  %13 = insertvalue { i32, i1 } %12, i1 %11, 1, !dbg !73
  %14 = extractvalue { i32, i1 } %13, 0, !dbg !73
  %15 = extractvalue { i32, i1 } %13, 1, !dbg !73
  %16 = bitcast i32 %14 to float, !dbg !73
  br i1 %15, label %18, label %17, !dbg !73

17:                                               ; preds = %4
  call void @cds_spin_end(ptr @2, i64 %6), !dbg !73
  br label %4, !dbg !73

18:                                               ; preds = %4
  call void @cds_func_exit(ptr @4), !dbg !75
  ret ptr null, !dbg !75
}

declare !dbg !76 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #4

declare !dbg !80 void @model_assert(i1 noundef zeroext, ptr noundef, i32 noundef) local_unnamed_addr #4

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #5

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #5

; Function Attrs: nounwind
declare void @cds_store32(ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #5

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
!1 = distinct !DIGlobalVariable(name: "f", scope: !2, file: !3, line: 4, type: !11, isLocal: true, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "frmw.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "47fff1429b76a8c89d76a5863d0aa172")
!4 = !{!5, !0}
!5 = !DIGlobalVariableExpression(var: !6, expr: !DIExpression())
!6 = distinct !DIGlobalVariable(scope: null, file: !3, line: 10, type: !7, isLocal: true, isDefinition: true)
!7 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 56, elements: !9)
!8 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!9 = !{!10}
!10 = !DISubrange(count: 7)
!11 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !12)
!12 = !DIBasicType(name: "float", size: 32, encoding: DW_ATE_float)
!13 = !{i32 7, !"Dwarf Version", i32 5}
!14 = !{i32 2, !"Debug Info Version", i32 3}
!15 = !{i32 1, !"wchar_size", i32 4}
!16 = !{i32 8, !"PIC Level", i32 2}
!17 = !{i32 7, !"PIE Level", i32 2}
!18 = !{i32 7, !"uwtable", i32 2}
!19 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!20 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!21 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 7, type: !22, scopeLine: 7, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !25)
!22 = !DISubroutineType(types: !23)
!23 = !{!24}
!24 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!25 = !{!26, !30}
!26 = !DILocalVariable(name: "p", scope: !21, file: !3, line: 7, type: !27)
!27 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !28, line: 27, baseType: !29)
!28 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!29 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!30 = !DILocalVariable(name: "v", scope: !21, file: !3, line: 9, type: !12)
!31 = distinct !DIAssignID()
!32 = !DILocation(line: 0, scope: !21)
!33 = !DILocation(line: 7, column: 18, scope: !21)
!34 = !DILocation(line: 7, column: 31, scope: !21)
!35 = !{!36, !36, i64 0}
!36 = !{!"omnipotent char", !37, i64 0}
!37 = !{!"Simple C/C++ TBAA"}
!38 = !DILocation(line: 7, column: 54, scope: !21)
!39 = !DILocation(line: 8, column: 15, scope: !21)
!40 = !{!41, !41, i64 0}
!41 = !{!"long", !36, i64 0}
!42 = !DILocation(line: 8, column: 2, scope: !21)
!43 = !DILocation(line: 9, column: 12, scope: !21)
!44 = !DILocation(line: 10, column: 2, scope: !21)
!45 = !DILocation(line: 10, column: 31, scope: !21)
!46 = !DILocation(line: 10, column: 21, scope: !21)
!47 = !DISubprogram(name: "pthread_create", scope: !48, file: !48, line: 202, type: !49, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!48 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!49 = !DISubroutineType(types: !50)
!50 = !{!24, !51, !53, !65, !69}
!51 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !52)
!52 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !27, size: 64)
!53 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !54)
!54 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !55, size: 64)
!55 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !56)
!56 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !28, line: 62, baseType: !57)
!57 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !28, line: 56, size: 448, elements: !58)
!58 = !{!59, !63}
!59 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !57, file: !28, line: 58, baseType: !60, size: 448)
!60 = !DICompositeType(tag: DW_TAG_array_type, baseType: !8, size: 448, elements: !61)
!61 = !{!62}
!62 = !DISubrange(count: 56)
!63 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !57, file: !28, line: 59, baseType: !64, size: 64)
!64 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!65 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !66, size: 64)
!66 = !DISubroutineType(types: !67)
!67 = !{!68, !68}
!68 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!69 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !68)
!70 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 6, type: !66, scopeLine: 6, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !71)
!71 = !{!72}
!72 = !DILocalVariable(name: "arg", arg: 1, scope: !70, file: !3, line: 6, type: !68)
!73 = !DILocation(line: 6, column: 31, scope: !70)
!74 = !DILocation(line: 0, scope: !70)
!75 = !DILocation(line: 6, column: 40, scope: !70)
!76 = !DISubprogram(name: "pthread_join", scope: !48, file: !48, line: 219, type: !77, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!77 = !DISubroutineType(types: !78)
!78 = !{!24, !27, !79}
!79 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !68, size: 64)
!80 = !DISubprogram(name: "model_assert", scope: !81, file: !81, line: 9, type: !82, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!81 = !DIFile(filename: "/home/bdemsky/mc/benchmarks/wt-review2/test/trust/shim/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "5f971f71337ea65ed4eae6e2a2d73c56")
!82 = !DISubroutineType(types: !83)
!83 = !{null, !84, !85, !24}
!84 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
!85 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !86, size: 64)
!86 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !8)
