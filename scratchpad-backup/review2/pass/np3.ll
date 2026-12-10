; ModuleID = 'np3.cc'
source_filename = "np3.cc"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@.str = private unnamed_addr constant [21 x i8] c"v.a == 5 && v.b == 6\00", align 1, !dbg !0
@.str.1 = private unnamed_addr constant [7 x i8] c"np3.cc\00", align 1
@__PRETTY_FUNCTION__.main = private unnamed_addr constant [23 x i8] c"int main(int, char **)\00", align 1, !dbg !8
@0 = private unnamed_addr constant [90 x i8] c"/usr/lib/gcc/x86_64-linux-gnu/15/../../../../include/c++/15/atomic:294:2 @[ np3.cc:11:7 ]\00", align 1
@1 = private unnamed_addr constant [91 x i8] c"/usr/lib/gcc/x86_64-linux-gnu/15/../../../../include/c++/15/atomic:312:2 @[ np3.cc:14:13 ]\00", align 1
@2 = private unnamed_addr constant [5 x i8] c"main\00", align 1

; Function Attrs: mustprogress nofree noinline norecurse nosync nounwind sanitize_thread willreturn memory(argmem: write) uwtable
define dso_local noundef ptr @_Z3mkqPvii(ptr noundef returned writeonly captures(ret: address, provenance) initializes((0, 8)) %0, i32 noundef %1, i32 noundef %2) local_unnamed_addr #0 !dbg !436 {
    #dbg_value(ptr %0, !441, !DIExpression(), !444)
    #dbg_value(i32 %1, !442, !DIExpression(), !444)
    #dbg_value(i32 %2, !443, !DIExpression(), !444)
    #dbg_value(ptr %0, !445, !DIExpression(), !450)
    #dbg_value(i32 %1, !448, !DIExpression(), !450)
    #dbg_value(i32 %2, !449, !DIExpression(), !450)
  %4 = zext i32 %2 to i64, !dbg !452
  %5 = shl nuw i64 %4, 32, !dbg !452
  %6 = zext i32 %1 to i64, !dbg !452
  %7 = or disjoint i64 %5, %6, !dbg !452
    #dbg_value(i64 %7, !453, !DIExpression(), !458)
    #dbg_value(ptr %0, !456, !DIExpression(), !458)
  call void @cds_store64(ptr %0), !dbg !460
  store i64 %7, ptr %0, align 8, !dbg !460
  ret ptr %0, !dbg !461
}

; Function Attrs: mustprogress norecurse nounwind sanitize_thread uwtable
define dso_local noundef i32 @main(i32 noundef %0, ptr noundef readnone captures(none) %1) local_unnamed_addr #1 !dbg !462 {
  call void @cds_func_entry(ptr @2), !dbg !471
    #dbg_value(i32 %0, !466, !DIExpression(), !472)
    #dbg_value(ptr %1, !467, !DIExpression(), !472)
  %3 = tail call noalias dereferenceable_or_null(8) ptr @malloc(i64 noundef 8) #5, !dbg !471
    #dbg_value(ptr %3, !468, !DIExpression(), !472)
  %4 = tail call noundef ptr @_Z3mkqPvii(ptr noundef %3, i32 noundef 1, i32 noundef 2), !dbg !473
    #dbg_value(ptr %3, !469, !DIExpression(), !472)
    #dbg_value(i64 17179869187, !474, !DIExpression(), !479)
    #dbg_value(ptr %3, !477, !DIExpression(), !479)
    #dbg_value(i32 5, !478, !DIExpression(), !479)
  call void @cds_atomic_store64(ptr %3, i64 17179869187, i32 5, ptr @0), !dbg !481
  %5 = add nsw i32 %0, 4, !dbg !482
  %6 = tail call noundef ptr @_Z3mkqPvii(ptr noundef nonnull %3, i32 noundef %5, i32 noundef 6), !dbg !483
    #dbg_value(ptr %3, !469, !DIExpression(), !472)
    #dbg_value(ptr %3, !484, !DIExpression(), !494)
    #dbg_value(i32 5, !487, !DIExpression(), !494)
    #dbg_value(ptr undef, !492, !DIExpression(), !494)
  %7 = call i64 @cds_atomic_load64(ptr %3, i32 5, ptr @1), !dbg !496
    #dbg_value(i64 %7, !488, !DIExpression(), !494)
    #dbg_value(i64 %7, !488, !DIExpression(), !494)
    #dbg_value(i64 %7, !470, !DIExpression(DW_OP_LLVM_convert, 64, DW_ATE_unsigned, DW_OP_LLVM_convert, 32, DW_ATE_unsigned, DW_OP_stack_value, DW_OP_LLVM_fragment, 0, 32), !472)
    #dbg_value(i64 %7, !470, !DIExpression(DW_OP_constu, 32, DW_OP_shr, DW_OP_LLVM_convert, 64, DW_ATE_unsigned, DW_OP_LLVM_convert, 32, DW_ATE_unsigned, DW_OP_stack_value, DW_OP_LLVM_fragment, 32, 32), !472)
    #dbg_value(i64 %7, !470, !DIExpression(DW_OP_constu, 32, DW_OP_shr, DW_OP_LLVM_convert, 64, DW_ATE_unsigned, DW_OP_LLVM_convert, 32, DW_ATE_unsigned, DW_OP_stack_value, DW_OP_LLVM_fragment, 32, 32), !472)
    #dbg_value(i64 %7, !470, !DIExpression(DW_OP_constu, 32, DW_OP_shr, DW_OP_LLVM_convert, 64, DW_ATE_unsigned, DW_OP_LLVM_convert, 32, DW_ATE_unsigned, DW_OP_stack_value, DW_OP_LLVM_fragment, 32, 32), !472)
  %8 = icmp eq i64 %7, 25769803781, !dbg !497
  br i1 %8, label %10, label %9, !dbg !497

9:                                                ; preds = %2
  tail call void @__assert_fail(ptr noundef nonnull @.str, ptr noundef nonnull @.str.1, i32 noundef 15, ptr noundef nonnull @__PRETTY_FUNCTION__.main) #6, !dbg !497
  unreachable, !dbg !497

10:                                               ; preds = %2
  call void @cds_func_exit(ptr @2), !dbg !498
  ret i32 0, !dbg !498
}

; Function Attrs: mustprogress nofree nounwind willreturn allockind("alloc,uninitialized") allocsize(0) memory(inaccessiblemem: readwrite)
declare !dbg !311 noalias noundef ptr @malloc(i64 noundef) local_unnamed_addr #2

; Function Attrs: cold noreturn nounwind
declare !dbg !499 void @__assert_fail(ptr noundef, ptr noundef, i32 noundef, ptr noundef) local_unnamed_addr #3

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #4

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #4

; Function Attrs: nounwind
declare void @cds_store64(ptr) #4

; Function Attrs: nounwind
declare i64 @cds_atomic_load64(ptr, i32, ptr) #4

; Function Attrs: nounwind
declare void @cds_atomic_store64(ptr, i64, i32, ptr) #4

attributes #0 = { mustprogress nofree noinline norecurse nosync nounwind sanitize_thread willreturn memory(argmem: write) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress norecurse nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { mustprogress nofree nounwind willreturn allockind("alloc,uninitialized") allocsize(0) memory(inaccessiblemem: readwrite) "alloc-family"="malloc" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { cold noreturn nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind }
attributes #5 = { nounwind allocsize(0) }
attributes #6 = { cold noreturn nounwind }

!llvm.dbg.cu = !{!13}
!llvm.module.flags = !{!428, !429, !430, !431, !432, !433, !434}
!llvm.ident = !{!435}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(scope: null, file: !2, line: 15, type: !3, isLocal: true, isDefinition: true)
!2 = !DIFile(filename: "np3.cc", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "864ca666500d544a88977daa544f353f")
!3 = !DICompositeType(tag: DW_TAG_array_type, baseType: !4, size: 168, elements: !6)
!4 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !5)
!5 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!6 = !{!7}
!7 = !DISubrange(count: 21)
!8 = !DIGlobalVariableExpression(var: !9, expr: !DIExpression())
!9 = distinct !DIGlobalVariable(scope: null, file: !2, line: 15, type: !10, isLocal: true, isDefinition: true)
!10 = !DICompositeType(tag: DW_TAG_array_type, baseType: !4, size: 184, elements: !11)
!11 = !{!12}
!12 = !DISubrange(count: 23)
!13 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus_14, file: !2, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, enums: !14, retainedTypes: !26, globals: !134, imports: !135, splitDebugInlining: false, nameTableKind: None)
!14 = !{!15}
!15 = !DICompositeType(tag: DW_TAG_enumeration_type, name: "memory_order", scope: !17, file: !16, line: 65, baseType: !18, size: 32, flags: DIFlagEnumClass, elements: !19, identifier: "_ZTSSt12memory_order")
!16 = !DIFile(filename: "/usr/lib/gcc/x86_64-linux-gnu/15/../../../../include/c++/15/bits/atomic_base.h", directory: "", checksumkind: CSK_MD5, checksum: "77b77324133ff41213284fbe1fa43f73")
!17 = !DINamespace(name: "std", scope: null)
!18 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!19 = !{!20, !21, !22, !23, !24, !25}
!20 = !DIEnumerator(name: "relaxed", value: 0)
!21 = !DIEnumerator(name: "consume", value: 1)
!22 = !DIEnumerator(name: "acquire", value: 2)
!23 = !DIEnumerator(name: "release", value: 3)
!24 = !DIEnumerator(name: "acq_rel", value: 4)
!25 = !DIEnumerator(name: "seq_cst", value: 5)
!26 = !{!27, !31, !18, !32, !33, !127}
!27 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "P", file: !2, line: 5, size: 64, flags: DIFlagTypePassByValue, elements: !28, identifier: "_ZTS1P")
!28 = !{!29, !30}
!29 = !DIDerivedType(tag: DW_TAG_member, name: "a", scope: !27, file: !2, line: 5, baseType: !18, size: 32)
!30 = !DIDerivedType(tag: DW_TAG_member, name: "b", scope: !27, file: !2, line: 5, baseType: !18, size: 32, offset: 32)
!31 = !DIBasicType(name: "bool", size: 8, encoding: DW_ATE_boolean)
!32 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !27, size: 64)
!33 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "atomic<P>", scope: !17, file: !34, line: 199, size: 64, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !35, templateParams: !125, identifier: "_ZTSSt6atomicI1PE")
!34 = !DIFile(filename: "/usr/lib/gcc/x86_64-linux-gnu/15/../../../../include/c++/15/atomic", directory: "", checksumkind: CSK_MD5, checksum: "ced0f87b396ff4a012df9de2ab66f94f")
!35 = !{!36, !38, !39, !40, !42, !46, !47, !52, !56, !61, !64, !68, !73, !76, !79, !82, !85, !88, !91, !94, !97, !100, !103, !107, !110, !113, !116, !117, !118, !119, !120, !123, !124}
!36 = !DIDerivedType(tag: DW_TAG_variable, name: "_S_min_alignment", scope: !33, file: !34, line: 205, baseType: !37, flags: DIFlagPrivate | DIFlagStaticMember, extraData: i32 8)
!37 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !18)
!38 = !DIDerivedType(tag: DW_TAG_variable, name: "_S_alignment", scope: !33, file: !34, line: 209, baseType: !37, flags: DIFlagPrivate | DIFlagStaticMember, extraData: i32 8)
!39 = !DIDerivedType(tag: DW_TAG_member, name: "_M_i", scope: !33, file: !34, line: 212, baseType: !27, size: 64, align: 64, flags: DIFlagPrivate)
!40 = !DIDerivedType(tag: DW_TAG_variable, name: "is_always_lock_free", scope: !33, file: !34, line: 287, baseType: !41, flags: DIFlagStaticMember)
!41 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !31)
!42 = !DISubprogram(name: "atomic", scope: !33, file: !34, line: 231, type: !43, scopeLine: 231, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!43 = !DISubroutineType(types: !44)
!44 = !{null, !45}
!45 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !33, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!46 = !DISubprogram(name: "~atomic", scope: !33, file: !34, line: 239, type: !43, scopeLine: 239, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!47 = !DISubprogram(name: "atomic", scope: !33, file: !34, line: 240, type: !48, scopeLine: 240, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!48 = !DISubroutineType(types: !49)
!49 = !{null, !45, !50}
!50 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !51, size: 64)
!51 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !33)
!52 = !DISubprogram(name: "operator=", linkageName: "_ZNSt6atomicI1PEaSERKS1_", scope: !33, file: !34, line: 241, type: !53, scopeLine: 241, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!53 = !DISubroutineType(types: !54)
!54 = !{!55, !45, !50}
!55 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !33, size: 64)
!56 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt6atomicI1PEaSERKS1_", scope: !33, file: !34, line: 242, type: !57, scopeLine: 242, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!57 = !DISubroutineType(types: !58)
!58 = !{!55, !59, !50}
!59 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !60, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!60 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !33)
!61 = !DISubprogram(name: "atomic", scope: !33, file: !34, line: 246, type: !62, scopeLine: 246, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!62 = !DISubroutineType(types: !63)
!63 = !{null, !45, !27}
!64 = !DISubprogram(name: "operator P", linkageName: "_ZNKSt6atomicI1PEcvS0_Ev", scope: !33, file: !34, line: 256, type: !65, scopeLine: 256, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!65 = !DISubroutineType(types: !66)
!66 = !{!27, !67}
!67 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !51, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!68 = !DISubprogram(name: "operator P", linkageName: "_ZNVKSt6atomicI1PEcvS0_Ev", scope: !33, file: !34, line: 259, type: !69, scopeLine: 259, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!69 = !DISubroutineType(types: !70)
!70 = !{!27, !71}
!71 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !72, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!72 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !60)
!73 = !DISubprogram(name: "operator=", linkageName: "_ZNSt6atomicI1PEaSES0_", scope: !33, file: !34, line: 263, type: !74, scopeLine: 263, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!74 = !DISubroutineType(types: !75)
!75 = !{!27, !45, !27}
!76 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt6atomicI1PEaSES0_", scope: !33, file: !34, line: 267, type: !77, scopeLine: 267, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!77 = !DISubroutineType(types: !78)
!78 = !{!27, !59, !27}
!79 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNKSt6atomicI1PE12is_lock_freeEv", scope: !33, file: !34, line: 271, type: !80, scopeLine: 271, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!80 = !DISubroutineType(types: !81)
!81 = !{!31, !67}
!82 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNVKSt6atomicI1PE12is_lock_freeEv", scope: !33, file: !34, line: 279, type: !83, scopeLine: 279, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!83 = !DISubroutineType(types: !84)
!84 = !{!31, !71}
!85 = !DISubprogram(name: "store", linkageName: "_ZNSt6atomicI1PE5storeES0_St12memory_order", scope: !33, file: !34, line: 292, type: !86, scopeLine: 292, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!86 = !DISubroutineType(types: !87)
!87 = !{null, !45, !27, !15}
!88 = !DISubprogram(name: "store", linkageName: "_ZNVSt6atomicI1PE5storeES0_St12memory_order", scope: !33, file: !34, line: 300, type: !89, scopeLine: 300, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!89 = !DISubroutineType(types: !90)
!90 = !{null, !59, !27, !15}
!91 = !DISubprogram(name: "load", linkageName: "_ZNKSt6atomicI1PE4loadESt12memory_order", scope: !33, file: !34, line: 308, type: !92, scopeLine: 308, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!92 = !DISubroutineType(types: !93)
!93 = !{!27, !67, !15}
!94 = !DISubprogram(name: "load", linkageName: "_ZNVKSt6atomicI1PE4loadESt12memory_order", scope: !33, file: !34, line: 317, type: !95, scopeLine: 317, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!95 = !DISubroutineType(types: !96)
!96 = !{!27, !71, !15}
!97 = !DISubprogram(name: "exchange", linkageName: "_ZNSt6atomicI1PE8exchangeES0_St12memory_order", scope: !33, file: !34, line: 326, type: !98, scopeLine: 326, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!98 = !DISubroutineType(types: !99)
!99 = !{!27, !45, !27, !15}
!100 = !DISubprogram(name: "exchange", linkageName: "_ZNVSt6atomicI1PE8exchangeES0_St12memory_order", scope: !33, file: !34, line: 337, type: !101, scopeLine: 337, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!101 = !DISubroutineType(types: !102)
!102 = !{!27, !59, !27, !15}
!103 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt6atomicI1PE21compare_exchange_weakERS0_S0_St12memory_orderS3_", scope: !33, file: !34, line: 349, type: !104, scopeLine: 349, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!104 = !DISubroutineType(types: !105)
!105 = !{!31, !45, !106, !27, !15, !15}
!106 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !27, size: 64)
!107 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt6atomicI1PE21compare_exchange_weakERS0_S0_St12memory_orderS3_", scope: !33, file: !34, line: 357, type: !108, scopeLine: 357, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!108 = !DISubroutineType(types: !109)
!109 = !{!31, !59, !106, !27, !15, !15}
!110 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt6atomicI1PE21compare_exchange_weakERS0_S0_St12memory_order", scope: !33, file: !34, line: 365, type: !111, scopeLine: 365, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!111 = !DISubroutineType(types: !112)
!112 = !{!31, !45, !106, !27, !15}
!113 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt6atomicI1PE21compare_exchange_weakERS0_S0_St12memory_order", scope: !33, file: !34, line: 371, type: !114, scopeLine: 371, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!114 = !DISubroutineType(types: !115)
!115 = !{!31, !59, !106, !27, !15}
!116 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt6atomicI1PE23compare_exchange_strongERS0_S0_St12memory_orderS3_", scope: !33, file: !34, line: 377, type: !104, scopeLine: 377, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!117 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt6atomicI1PE23compare_exchange_strongERS0_S0_St12memory_orderS3_", scope: !33, file: !34, line: 385, type: !108, scopeLine: 385, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!118 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt6atomicI1PE23compare_exchange_strongERS0_S0_St12memory_order", scope: !33, file: !34, line: 393, type: !111, scopeLine: 393, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!119 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt6atomicI1PE23compare_exchange_strongERS0_S0_St12memory_order", scope: !33, file: !34, line: 399, type: !114, scopeLine: 399, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!120 = !DISubprogram(name: "wait", linkageName: "_ZNKSt6atomicI1PE4waitES0_St12memory_order", scope: !33, file: !34, line: 406, type: !121, scopeLine: 406, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!121 = !DISubroutineType(types: !122)
!122 = !{null, !67, !27, !15}
!123 = !DISubprogram(name: "notify_one", linkageName: "_ZNSt6atomicI1PE10notify_oneEv", scope: !33, file: !34, line: 415, type: !43, scopeLine: 415, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!124 = !DISubprogram(name: "notify_all", linkageName: "_ZNSt6atomicI1PE10notify_allEv", scope: !33, file: !34, line: 419, type: !43, scopeLine: 419, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!125 = !{!126}
!126 = !DITemplateTypeParameter(name: "_Tp", type: !27)
!127 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "Q", file: !2, line: 6, size: 64, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !128, identifier: "_ZTS1Q")
!128 = !{!129, !130}
!129 = !DIDerivedType(tag: DW_TAG_member, name: "p", scope: !127, file: !2, line: 6, baseType: !33, size: 64)
!130 = !DISubprogram(name: "Q", scope: !127, file: !2, line: 6, type: !131, scopeLine: 6, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!131 = !DISubroutineType(types: !132)
!132 = !{null, !133, !18, !18}
!133 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !127, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!134 = !{!0, !8}
!135 = !{!136, !143, !147, !150, !154, !157, !159, !161, !163, !167, !170, !173, !176, !179, !181, !186, !190, !194, !198, !200, !202, !204, !206, !209, !212, !215, !218, !221, !223, !229, !233, !239, !243, !250, !255, !257, !264, !268, !272, !283, !285, !289, !293, !297, !302, !306, !310, !314, !318, !326, !330, !334, !336, !340, !344, !348, !354, !358, !362, !364, !372, !376, !384, !386, !390, !394, !398, !402, !407, !412, !417, !418, !419, !420, !422, !423, !424, !425, !426, !427}
!136 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !137, file: !142, line: 53)
!137 = !DIDerivedType(tag: DW_TAG_typedef, name: "int8_t", file: !138, line: 24, baseType: !139)
!138 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/stdint-intn.h", directory: "", checksumkind: CSK_MD5, checksum: "10d5fe006d042c979d10252beb26dc83")
!139 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int8_t", file: !140, line: 37, baseType: !141)
!140 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/types.h", directory: "", checksumkind: CSK_MD5, checksum: "bcb6d4a34cad6d89d16a897638e8f5b7")
!141 = !DIBasicType(name: "signed char", size: 8, encoding: DW_ATE_signed_char)
!142 = !DIFile(filename: "/usr/lib/gcc/x86_64-linux-gnu/15/../../../../include/c++/15/cstdint", directory: "", checksumkind: CSK_MD5, checksum: "7536ee1dcc999c08a41c991ca26edbcf")
!143 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !144, file: !142, line: 54)
!144 = !DIDerivedType(tag: DW_TAG_typedef, name: "int16_t", file: !138, line: 25, baseType: !145)
!145 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int16_t", file: !140, line: 39, baseType: !146)
!146 = !DIBasicType(name: "short", size: 16, encoding: DW_ATE_signed)
!147 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !148, file: !142, line: 55)
!148 = !DIDerivedType(tag: DW_TAG_typedef, name: "int32_t", file: !138, line: 26, baseType: !149)
!149 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int32_t", file: !140, line: 41, baseType: !18)
!150 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !151, file: !142, line: 56)
!151 = !DIDerivedType(tag: DW_TAG_typedef, name: "int64_t", file: !138, line: 27, baseType: !152)
!152 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int64_t", file: !140, line: 44, baseType: !153)
!153 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!154 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !155, file: !142, line: 58)
!155 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_fast8_t", file: !156, line: 51, baseType: !141)
!156 = !DIFile(filename: "/usr/include/stdint.h", directory: "", checksumkind: CSK_MD5, checksum: "271af118c99df098fe315fa3d1c635c4")
!157 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !158, file: !142, line: 59)
!158 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_fast16_t", file: !156, line: 53, baseType: !153)
!159 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !160, file: !142, line: 60)
!160 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_fast32_t", file: !156, line: 54, baseType: !153)
!161 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !162, file: !142, line: 61)
!162 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_fast64_t", file: !156, line: 55, baseType: !153)
!163 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !164, file: !142, line: 63)
!164 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_least8_t", file: !165, line: 25, baseType: !166)
!165 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/stdint-least.h", directory: "", checksumkind: CSK_MD5, checksum: "9ef0a15f8285e72202931255f60d6d40")
!166 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int_least8_t", file: !140, line: 52, baseType: !139)
!167 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !168, file: !142, line: 64)
!168 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_least16_t", file: !165, line: 26, baseType: !169)
!169 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int_least16_t", file: !140, line: 54, baseType: !145)
!170 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !171, file: !142, line: 65)
!171 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_least32_t", file: !165, line: 27, baseType: !172)
!172 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int_least32_t", file: !140, line: 56, baseType: !149)
!173 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !174, file: !142, line: 66)
!174 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_least64_t", file: !165, line: 28, baseType: !175)
!175 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int_least64_t", file: !140, line: 58, baseType: !152)
!176 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !177, file: !142, line: 68)
!177 = !DIDerivedType(tag: DW_TAG_typedef, name: "intmax_t", file: !156, line: 94, baseType: !178)
!178 = !DIDerivedType(tag: DW_TAG_typedef, name: "__intmax_t", file: !140, line: 72, baseType: !153)
!179 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !180, file: !142, line: 69)
!180 = !DIDerivedType(tag: DW_TAG_typedef, name: "intptr_t", file: !156, line: 80, baseType: !153)
!181 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !182, file: !142, line: 71)
!182 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint8_t", file: !183, line: 24, baseType: !184)
!183 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/stdint-uintn.h", directory: "", checksumkind: CSK_MD5, checksum: "ec277c3090dac8ed1009245094b87678")
!184 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint8_t", file: !140, line: 38, baseType: !185)
!185 = !DIBasicType(name: "unsigned char", size: 8, encoding: DW_ATE_unsigned_char)
!186 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !187, file: !142, line: 72)
!187 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint16_t", file: !183, line: 25, baseType: !188)
!188 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint16_t", file: !140, line: 40, baseType: !189)
!189 = !DIBasicType(name: "unsigned short", size: 16, encoding: DW_ATE_unsigned)
!190 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !191, file: !142, line: 73)
!191 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint32_t", file: !183, line: 26, baseType: !192)
!192 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint32_t", file: !140, line: 42, baseType: !193)
!193 = !DIBasicType(name: "unsigned int", size: 32, encoding: DW_ATE_unsigned)
!194 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !195, file: !142, line: 74)
!195 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint64_t", file: !183, line: 27, baseType: !196)
!196 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint64_t", file: !140, line: 45, baseType: !197)
!197 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!198 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !199, file: !142, line: 76)
!199 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_fast8_t", file: !156, line: 64, baseType: !185)
!200 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !201, file: !142, line: 77)
!201 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_fast16_t", file: !156, line: 66, baseType: !197)
!202 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !203, file: !142, line: 78)
!203 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_fast32_t", file: !156, line: 67, baseType: !197)
!204 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !205, file: !142, line: 79)
!205 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_fast64_t", file: !156, line: 68, baseType: !197)
!206 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !207, file: !142, line: 81)
!207 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_least8_t", file: !165, line: 31, baseType: !208)
!208 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint_least8_t", file: !140, line: 53, baseType: !184)
!209 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !210, file: !142, line: 82)
!210 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_least16_t", file: !165, line: 32, baseType: !211)
!211 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint_least16_t", file: !140, line: 55, baseType: !188)
!212 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !213, file: !142, line: 83)
!213 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_least32_t", file: !165, line: 33, baseType: !214)
!214 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint_least32_t", file: !140, line: 57, baseType: !192)
!215 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !216, file: !142, line: 84)
!216 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_least64_t", file: !165, line: 34, baseType: !217)
!217 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint_least64_t", file: !140, line: 59, baseType: !196)
!218 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !219, file: !142, line: 86)
!219 = !DIDerivedType(tag: DW_TAG_typedef, name: "uintmax_t", file: !156, line: 95, baseType: !220)
!220 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uintmax_t", file: !140, line: 73, baseType: !197)
!221 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !222, file: !142, line: 87)
!222 = !DIDerivedType(tag: DW_TAG_typedef, name: "uintptr_t", file: !156, line: 83, baseType: !197)
!223 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !224, file: !228, line: 58)
!224 = !DISubprogram(name: "abs", scope: !225, file: !225, line: 1008, type: !226, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!225 = !DIFile(filename: "/usr/include/stdlib.h", directory: "", checksumkind: CSK_MD5, checksum: "70a7e0604cc4c4a352d0e5389fa91c9d")
!226 = !DISubroutineType(types: !227)
!227 = !{!18, !18}
!228 = !DIFile(filename: "/usr/lib/gcc/x86_64-linux-gnu/15/../../../../include/c++/15/bits/std_abs.h", directory: "", checksumkind: CSK_MD5, checksum: "b04fe3ed420747a2e528c0e678ab45db")
!229 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !230, file: !232, line: 137)
!230 = !DIDerivedType(tag: DW_TAG_typedef, name: "div_t", file: !225, line: 67, baseType: !231)
!231 = !DICompositeType(tag: DW_TAG_structure_type, file: !225, line: 63, size: 64, flags: DIFlagFwdDecl, identifier: "_ZTS5div_t")
!232 = !DIFile(filename: "/usr/lib/gcc/x86_64-linux-gnu/15/../../../../include/c++/15/cstdlib", directory: "", checksumkind: CSK_MD5, checksum: "745c77d592b579358a91081122d152be")
!233 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !234, file: !232, line: 138)
!234 = !DIDerivedType(tag: DW_TAG_typedef, name: "ldiv_t", file: !225, line: 75, baseType: !235)
!235 = distinct !DICompositeType(tag: DW_TAG_structure_type, file: !225, line: 71, size: 128, flags: DIFlagTypePassByValue, elements: !236, identifier: "_ZTS6ldiv_t")
!236 = !{!237, !238}
!237 = !DIDerivedType(tag: DW_TAG_member, name: "quot", scope: !235, file: !225, line: 73, baseType: !153, size: 64)
!238 = !DIDerivedType(tag: DW_TAG_member, name: "rem", scope: !235, file: !225, line: 74, baseType: !153, size: 64, offset: 64)
!239 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !240, file: !232, line: 140)
!240 = !DISubprogram(name: "abort", scope: !225, file: !225, line: 752, type: !241, flags: DIFlagPrototyped | DIFlagNoReturn, spFlags: DISPFlagOptimized)
!241 = !DISubroutineType(types: !242)
!242 = !{null}
!243 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !244, file: !232, line: 142)
!244 = !DISubprogram(name: "aligned_alloc", scope: !225, file: !225, line: 746, type: !245, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!245 = !DISubroutineType(types: !246)
!246 = !{!247, !248, !248}
!247 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!248 = !DIDerivedType(tag: DW_TAG_typedef, name: "size_t", file: !249, line: 18, baseType: !197)
!249 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/__stddef_size_t.h", directory: "", checksumkind: CSK_MD5, checksum: "2c44e821a2b1951cde2eb0fb2e656867")
!250 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !251, file: !232, line: 144)
!251 = !DISubprogram(name: "atexit", scope: !225, file: !225, line: 756, type: !252, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!252 = !DISubroutineType(types: !253)
!253 = !{!18, !254}
!254 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !241, size: 64)
!255 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !256, file: !232, line: 147)
!256 = !DISubprogram(name: "at_quick_exit", scope: !225, file: !225, line: 761, type: !252, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!257 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !258, file: !232, line: 150)
!258 = !DISubprogram(name: "atof", scope: !259, file: !259, line: 25, type: !260, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!259 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/stdlib-float.h", directory: "", checksumkind: CSK_MD5, checksum: "8efb8dc246a800b695ff1f1121d80fe8")
!260 = !DISubroutineType(types: !261)
!261 = !{!262, !263}
!262 = !DIBasicType(name: "double", size: 64, encoding: DW_ATE_float)
!263 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !4, size: 64)
!264 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !265, file: !232, line: 151)
!265 = !DISubprogram(name: "atoi", scope: !225, file: !225, line: 485, type: !266, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!266 = !DISubroutineType(types: !267)
!267 = !{!18, !263}
!268 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !269, file: !232, line: 152)
!269 = !DISubprogram(name: "atol", scope: !225, file: !225, line: 490, type: !270, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!270 = !DISubroutineType(types: !271)
!271 = !{!153, !263}
!272 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !273, file: !232, line: 153)
!273 = !DISubprogram(name: "bsearch", scope: !274, file: !274, line: 20, type: !275, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!274 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/stdlib-bsearch.h", directory: "", checksumkind: CSK_MD5, checksum: "186c98fd4f45b008d602ffe85c93a35e")
!275 = !DISubroutineType(types: !276)
!276 = !{!247, !277, !277, !248, !248, !279}
!277 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !278, size: 64)
!278 = !DIDerivedType(tag: DW_TAG_const_type, baseType: null)
!279 = !DIDerivedType(tag: DW_TAG_typedef, name: "__compar_fn_t", file: !225, line: 970, baseType: !280)
!280 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !281, size: 64)
!281 = !DISubroutineType(types: !282)
!282 = !{!18, !277, !277}
!283 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !284, file: !232, line: 154)
!284 = !DISubprogram(name: "calloc", scope: !225, file: !225, line: 679, type: !245, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!285 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !286, file: !232, line: 155)
!286 = !DISubprogram(name: "div", scope: !225, file: !225, line: 1026, type: !287, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!287 = !DISubroutineType(types: !288)
!288 = !{!230, !18, !18}
!289 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !290, file: !232, line: 156)
!290 = !DISubprogram(name: "exit", scope: !225, file: !225, line: 778, type: !291, flags: DIFlagPrototyped | DIFlagNoReturn, spFlags: DISPFlagOptimized)
!291 = !DISubroutineType(types: !292)
!292 = !{null, !18}
!293 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !294, file: !232, line: 157)
!294 = !DISubprogram(name: "free", scope: !225, file: !225, line: 691, type: !295, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!295 = !DISubroutineType(types: !296)
!296 = !{null, !247}
!297 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !298, file: !232, line: 158)
!298 = !DISubprogram(name: "getenv", scope: !225, file: !225, line: 795, type: !299, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!299 = !DISubroutineType(types: !300)
!300 = !{!301, !263}
!301 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !5, size: 64)
!302 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !303, file: !232, line: 159)
!303 = !DISubprogram(name: "labs", scope: !225, file: !225, line: 1009, type: !304, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!304 = !DISubroutineType(types: !305)
!305 = !{!153, !153}
!306 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !307, file: !232, line: 160)
!307 = !DISubprogram(name: "ldiv", scope: !225, file: !225, line: 1028, type: !308, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!308 = !DISubroutineType(types: !309)
!309 = !{!234, !153, !153}
!310 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !311, file: !232, line: 161)
!311 = !DISubprogram(name: "malloc", scope: !225, file: !225, line: 676, type: !312, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!312 = !DISubroutineType(types: !313)
!313 = !{!247, !248}
!314 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !315, file: !232, line: 163)
!315 = !DISubprogram(name: "mblen", scope: !225, file: !225, line: 1096, type: !316, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!316 = !DISubroutineType(types: !317)
!317 = !{!18, !263, !248}
!318 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !319, file: !232, line: 164)
!319 = !DISubprogram(name: "mbstowcs", scope: !225, file: !225, line: 1107, type: !320, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!320 = !DISubroutineType(types: !321)
!321 = !{!248, !322, !325, !248}
!322 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !323)
!323 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !324, size: 64)
!324 = !DIBasicType(name: "wchar_t", size: 32, encoding: DW_ATE_signed)
!325 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !263)
!326 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !327, file: !232, line: 165)
!327 = !DISubprogram(name: "mbtowc", scope: !225, file: !225, line: 1099, type: !328, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!328 = !DISubroutineType(types: !329)
!329 = !{!18, !322, !325, !248}
!330 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !331, file: !232, line: 167)
!331 = !DISubprogram(name: "qsort", scope: !225, file: !225, line: 998, type: !332, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!332 = !DISubroutineType(types: !333)
!333 = !{null, !247, !248, !248, !279}
!334 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !335, file: !232, line: 170)
!335 = !DISubprogram(name: "quick_exit", scope: !225, file: !225, line: 784, type: !291, flags: DIFlagPrototyped | DIFlagNoReturn, spFlags: DISPFlagOptimized)
!336 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !337, file: !232, line: 173)
!337 = !DISubprogram(name: "rand", scope: !225, file: !225, line: 577, type: !338, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!338 = !DISubroutineType(types: !339)
!339 = !{!18}
!340 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !341, file: !232, line: 174)
!341 = !DISubprogram(name: "realloc", scope: !225, file: !225, line: 687, type: !342, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!342 = !DISubroutineType(types: !343)
!343 = !{!247, !247, !248}
!344 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !345, file: !232, line: 175)
!345 = !DISubprogram(name: "srand", scope: !225, file: !225, line: 579, type: !346, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!346 = !DISubroutineType(types: !347)
!347 = !{null, !193}
!348 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !349, file: !232, line: 176)
!349 = !DISubprogram(name: "strtod", scope: !225, file: !225, line: 122, type: !350, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!350 = !DISubroutineType(types: !351)
!351 = !{!262, !325, !352}
!352 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !353)
!353 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !301, size: 64)
!354 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !355, file: !232, line: 177)
!355 = !DISubprogram(name: "strtol", linkageName: "__isoc23_strtol", scope: !225, file: !225, line: 219, type: !356, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!356 = !DISubroutineType(types: !357)
!357 = !{!153, !325, !352, !18}
!358 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !359, file: !232, line: 178)
!359 = !DISubprogram(name: "strtoul", linkageName: "__isoc23_strtoul", scope: !225, file: !225, line: 223, type: !360, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!360 = !DISubroutineType(types: !361)
!361 = !{!197, !325, !352, !18}
!362 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !363, file: !232, line: 179)
!363 = !DISubprogram(name: "system", scope: !225, file: !225, line: 945, type: !266, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!364 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !365, file: !232, line: 181)
!365 = !DISubprogram(name: "wcstombs", scope: !225, file: !225, line: 1111, type: !366, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!366 = !DISubroutineType(types: !367)
!367 = !{!248, !368, !369, !248}
!368 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !301)
!369 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !370)
!370 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !371, size: 64)
!371 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !324)
!372 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !373, file: !232, line: 182)
!373 = !DISubprogram(name: "wctomb", scope: !225, file: !225, line: 1103, type: !374, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!374 = !DISubroutineType(types: !375)
!375 = !{!18, !301, !324}
!376 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !377, entity: !378, file: !232, line: 210)
!377 = !DINamespace(name: "__gnu_cxx", scope: null)
!378 = !DIDerivedType(tag: DW_TAG_typedef, name: "lldiv_t", file: !225, line: 85, baseType: !379)
!379 = distinct !DICompositeType(tag: DW_TAG_structure_type, file: !225, line: 81, size: 128, flags: DIFlagTypePassByValue, elements: !380, identifier: "_ZTS7lldiv_t")
!380 = !{!381, !383}
!381 = !DIDerivedType(tag: DW_TAG_member, name: "quot", scope: !379, file: !225, line: 83, baseType: !382, size: 64)
!382 = !DIBasicType(name: "long long", size: 64, encoding: DW_ATE_signed)
!383 = !DIDerivedType(tag: DW_TAG_member, name: "rem", scope: !379, file: !225, line: 84, baseType: !382, size: 64, offset: 64)
!384 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !377, entity: !385, file: !232, line: 216)
!385 = !DISubprogram(name: "_Exit", scope: !225, file: !225, line: 790, type: !291, flags: DIFlagPrototyped | DIFlagNoReturn, spFlags: DISPFlagOptimized)
!386 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !377, entity: !387, file: !232, line: 222)
!387 = !DISubprogram(name: "llabs", scope: !225, file: !225, line: 1012, type: !388, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!388 = !DISubroutineType(types: !389)
!389 = !{!382, !382}
!390 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !377, entity: !391, file: !232, line: 228)
!391 = !DISubprogram(name: "lldiv", scope: !225, file: !225, line: 1032, type: !392, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!392 = !DISubroutineType(types: !393)
!393 = !{!378, !382, !382}
!394 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !377, entity: !395, file: !232, line: 240)
!395 = !DISubprogram(name: "atoll", scope: !225, file: !225, line: 497, type: !396, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!396 = !DISubroutineType(types: !397)
!397 = !{!382, !263}
!398 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !377, entity: !399, file: !232, line: 241)
!399 = !DISubprogram(name: "strtoll", linkageName: "__isoc23_strtoll", scope: !225, file: !225, line: 242, type: !400, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!400 = !DISubroutineType(types: !401)
!401 = !{!382, !325, !352, !18}
!402 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !377, entity: !403, file: !232, line: 242)
!403 = !DISubprogram(name: "strtoull", linkageName: "__isoc23_strtoull", scope: !225, file: !225, line: 247, type: !404, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!404 = !DISubroutineType(types: !405)
!405 = !{!406, !325, !352, !18}
!406 = !DIBasicType(name: "unsigned long long", size: 64, encoding: DW_ATE_unsigned)
!407 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !377, entity: !408, file: !232, line: 244)
!408 = !DISubprogram(name: "strtof", scope: !225, file: !225, line: 128, type: !409, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!409 = !DISubroutineType(types: !410)
!410 = !{!411, !325, !352}
!411 = !DIBasicType(name: "float", size: 32, encoding: DW_ATE_float)
!412 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !377, entity: !413, file: !232, line: 245)
!413 = !DISubprogram(name: "strtold", scope: !225, file: !225, line: 131, type: !414, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!414 = !DISubroutineType(types: !415)
!415 = !{!416, !325, !352}
!416 = !DIBasicType(name: "long double", size: 128, encoding: DW_ATE_float)
!417 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !378, file: !232, line: 253)
!418 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !385, file: !232, line: 255)
!419 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !387, file: !232, line: 257)
!420 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !421, file: !232, line: 258)
!421 = !DISubprogram(name: "div", linkageName: "_ZN9__gnu_cxx3divExx", scope: !377, file: !232, line: 225, type: !392, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!422 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !391, file: !232, line: 259)
!423 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !395, file: !232, line: 261)
!424 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !408, file: !232, line: 262)
!425 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !399, file: !232, line: 263)
!426 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !403, file: !232, line: 264)
!427 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !17, entity: !413, file: !232, line: 265)
!428 = !{i32 7, !"Dwarf Version", i32 5}
!429 = !{i32 2, !"Debug Info Version", i32 3}
!430 = !{i32 1, !"wchar_size", i32 4}
!431 = !{i32 8, !"PIC Level", i32 2}
!432 = !{i32 7, !"PIE Level", i32 2}
!433 = !{i32 7, !"uwtable", i32 2}
!434 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!435 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!436 = distinct !DISubprogram(name: "mkq", linkageName: "_Z3mkqPvii", scope: !2, file: !2, line: 7, type: !437, scopeLine: 7, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !13, retainedNodes: !440)
!437 = !DISubroutineType(types: !438)
!438 = !{!439, !247, !18, !18}
!439 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !127, size: 64)
!440 = !{!441, !442, !443}
!441 = !DILocalVariable(name: "mem", arg: 1, scope: !436, file: !2, line: 7, type: !247)
!442 = !DILocalVariable(name: "a", arg: 2, scope: !436, file: !2, line: 7, type: !18)
!443 = !DILocalVariable(name: "b", arg: 3, scope: !436, file: !2, line: 7, type: !18)
!444 = !DILocation(line: 0, scope: !436)
!445 = !DILocalVariable(name: "this", arg: 1, scope: !446, type: !439, flags: DIFlagArtificial | DIFlagObjectPointer)
!446 = distinct !DISubprogram(name: "Q", linkageName: "_ZN1QC2Eii", scope: !127, file: !2, line: 6, type: !131, scopeLine: 6, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !13, declaration: !130, retainedNodes: !447)
!447 = !{!445, !448, !449}
!448 = !DILocalVariable(name: "a", arg: 2, scope: !446, file: !2, line: 6, type: !18)
!449 = !DILocalVariable(name: "b", arg: 3, scope: !446, file: !2, line: 6, type: !18)
!450 = !DILocation(line: 0, scope: !446, inlinedAt: !451)
!451 = distinct !DILocation(line: 7, column: 78, scope: !436)
!452 = !DILocation(line: 6, column: 48, scope: !446, inlinedAt: !451)
!453 = !DILocalVariable(name: "__i", arg: 2, scope: !454, file: !34, line: 246, type: !27)
!454 = distinct !DISubprogram(name: "atomic", linkageName: "_ZNSt6atomicI1PEC2ES0_", scope: !33, file: !34, line: 246, type: !62, scopeLine: 247, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !13, declaration: !61, retainedNodes: !455)
!455 = !{!456, !453}
!456 = !DILocalVariable(name: "this", arg: 1, scope: !454, type: !457, flags: DIFlagArtificial | DIFlagObjectPointer)
!457 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !33, size: 64)
!458 = !DILocation(line: 0, scope: !454, inlinedAt: !459)
!459 = distinct !DILocation(line: 6, column: 48, scope: !446, inlinedAt: !451)
!460 = !DILocation(line: 246, column: 44, scope: !454, inlinedAt: !459)
!461 = !DILocation(line: 7, column: 61, scope: !436)
!462 = distinct !DISubprogram(name: "main", scope: !2, file: !2, line: 8, type: !463, scopeLine: 8, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !13, retainedNodes: !465)
!463 = !DISubroutineType(types: !464)
!464 = !{!18, !18, !353}
!465 = !{!466, !467, !468, !469, !470}
!466 = !DILocalVariable(name: "argc", arg: 1, scope: !462, file: !2, line: 8, type: !18)
!467 = !DILocalVariable(arg: 2, scope: !462, file: !2, line: 8, type: !353)
!468 = !DILocalVariable(name: "mem", scope: !462, file: !2, line: 9, type: !247)
!469 = !DILocalVariable(name: "q", scope: !462, file: !2, line: 10, type: !439)
!470 = !DILocalVariable(name: "v", scope: !462, file: !2, line: 14, type: !27)
!471 = !DILocation(line: 9, column: 14, scope: !462)
!472 = !DILocation(line: 0, scope: !462)
!473 = !DILocation(line: 10, column: 9, scope: !462)
!474 = !DILocalVariable(name: "__i", arg: 2, scope: !475, file: !34, line: 292, type: !27)
!475 = distinct !DISubprogram(name: "store", linkageName: "_ZNSt6atomicI1PE5storeES0_St12memory_order", scope: !33, file: !34, line: 292, type: !86, scopeLine: 293, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !13, declaration: !85, retainedNodes: !476)
!476 = !{!477, !474, !478}
!477 = !DILocalVariable(name: "this", arg: 1, scope: !475, type: !457, flags: DIFlagArtificial | DIFlagObjectPointer)
!478 = !DILocalVariable(name: "__m", arg: 3, scope: !475, file: !34, line: 292, type: !15)
!479 = !DILocation(line: 0, scope: !475, inlinedAt: !480)
!480 = distinct !DILocation(line: 11, column: 7, scope: !462)
!481 = !DILocation(line: 294, column: 2, scope: !475, inlinedAt: !480)
!482 = !DILocation(line: 13, column: 20, scope: !462)
!483 = !DILocation(line: 13, column: 6, scope: !462)
!484 = !DILocalVariable(name: "this", arg: 1, scope: !485, type: !493, flags: DIFlagArtificial | DIFlagObjectPointer)
!485 = distinct !DISubprogram(name: "load", linkageName: "_ZNKSt6atomicI1PE4loadESt12memory_order", scope: !33, file: !34, line: 308, type: !92, scopeLine: 309, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !13, declaration: !91, retainedNodes: !486)
!486 = !{!484, !487, !488, !492}
!487 = !DILocalVariable(name: "__m", arg: 2, scope: !485, file: !34, line: 308, type: !15)
!488 = !DILocalVariable(name: "__buf", scope: !485, file: !34, line: 310, type: !489, align: 32)
!489 = !DICompositeType(tag: DW_TAG_array_type, baseType: !185, size: 64, elements: !490)
!490 = !{!491}
!491 = !DISubrange(count: 8)
!492 = !DILocalVariable(name: "__ptr", scope: !485, file: !34, line: 311, type: !32)
!493 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !51, size: 64)
!494 = !DILocation(line: 0, scope: !485, inlinedAt: !495)
!495 = distinct !DILocation(line: 14, column: 13, scope: !462)
!496 = !DILocation(line: 312, column: 2, scope: !485, inlinedAt: !495)
!497 = !DILocation(line: 15, column: 2, scope: !462)
!498 = !DILocation(line: 16, column: 2, scope: !462)
!499 = !DISubprogram(name: "__assert_fail", scope: !500, file: !500, line: 97, type: !501, flags: DIFlagPrototyped | DIFlagNoReturn, spFlags: DISPFlagOptimized)
!500 = !DIFile(filename: "/usr/include/assert.h", directory: "", checksumkind: CSK_MD5, checksum: "bbe4efabfb721e131b449362af198ed0")
!501 = !DISubroutineType(types: !502)
!502 = !{null, !263, !263, !193, !263}
