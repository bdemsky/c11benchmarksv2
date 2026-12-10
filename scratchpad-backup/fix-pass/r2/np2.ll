; ModuleID = 'np2.cc'
source_filename = "np2.cc"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

; Function Attrs: mustprogress sanitize_thread uwtable
define dso_local noalias noundef nonnull ptr @_Z2mkP4Node(ptr noundef %0) local_unnamed_addr #0 personality ptr @__gxx_personality_v0 !dbg !1129 {
    #dbg_value(ptr %0, !1133, !DIExpression(), !1134)
  %2 = tail call noalias noundef nonnull dereferenceable(40) ptr @_Znwm(i64 noundef 40) #3, !dbg !1135, !heapallocsite !25
    #dbg_value(ptr %2, !1136, !DIExpression(), !1140)
    #dbg_value(ptr %0, !1139, !DIExpression(), !1140)
    #dbg_value(ptr %2, !1142, !DIExpression(), !1147)
    #dbg_value(ptr %0, !1145, !DIExpression(), !1147)
    #dbg_value(ptr %2, !1149, !DIExpression(), !1154)
    #dbg_value(ptr %0, !1152, !DIExpression(), !1154)
  call void @cds_store64(ptr %2), !dbg !1156
  store ptr %0, ptr %2, align 8, !dbg !1156, !tbaa !1157
  %3 = getelementptr inbounds nuw i8, ptr %2, i64 8, !dbg !1163
    #dbg_value(ptr %3, !1164, !DIExpression(), !1169)
    #dbg_value(i32 3, !1167, !DIExpression(), !1169)
    #dbg_value(ptr %3, !1171, !DIExpression(), !1176)
    #dbg_value(i32 3, !1174, !DIExpression(), !1176)
  call void @cds_store32(ptr %3), !dbg !1178
  store i32 3, ptr %3, align 4, !dbg !1178, !tbaa !1179
  %4 = getelementptr inbounds nuw i8, ptr %2, i64 12, !dbg !1182
    #dbg_value(ptr %4, !1183, !DIExpression(), !1188)
    #dbg_value(i1 true, !1186, !DIExpression(DW_OP_LLVM_convert, 1, DW_ATE_unsigned, DW_OP_LLVM_convert, 8, DW_ATE_unsigned, DW_OP_stack_value), !1188)
    #dbg_value(ptr %4, !1190, !DIExpression(), !1195)
    #dbg_value(i8 1, !1193, !DIExpression(), !1195)
  call void @cds_store8(ptr %4), !dbg !1197
  store i8 1, ptr %4, align 1, !dbg !1197, !tbaa !1198
  %5 = getelementptr inbounds nuw i8, ptr %2, i64 16, !dbg !1201
  store i32 1, ptr %5, align 8, !dbg !1201, !tbaa !1202
  %6 = getelementptr inbounds nuw i8, ptr %2, i64 24, !dbg !1210
  store double 2.000000e+00, ptr %6, align 8, !dbg !1210, !tbaa !1211
  %7 = getelementptr inbounds nuw i8, ptr %2, i64 32, !dbg !1212
    #dbg_value(ptr %7, !1213, !DIExpression(), !1218)
    #dbg_value(double 1.500000e+00, !1216, !DIExpression(), !1218)
    #dbg_value(ptr %7, !1220, !DIExpression(), !1225)
    #dbg_value(double 1.500000e+00, !1223, !DIExpression(), !1225)
  call void @cds_store64(ptr %7), !dbg !1227
  store double 1.500000e+00, ptr %7, align 8, !dbg !1227, !tbaa !1228
  ret ptr %2, !dbg !1229
}

; Function Attrs: nobuiltin allocsize(0)
declare noalias noundef nonnull ptr @_Znwm(i64 noundef) local_unnamed_addr #1

declare i32 @__gxx_personality_v0(...)

; Function Attrs: mustprogress sanitize_thread uwtable
define dso_local noalias noundef nonnull ptr @_Z3mkqv() local_unnamed_addr #0 personality ptr @__gxx_personality_v0 !dbg !1230 {
  %1 = tail call noalias noundef nonnull dereferenceable(32) ptr @_Znwm(i64 noundef 32) #3, !dbg !1234, !heapallocsite !1027
    #dbg_value(ptr %1, !1235, !DIExpression(), !1238)
    #dbg_value(i64 1, !1240, !DIExpression(DW_OP_LLVM_fragment, 0, 64), !1245)
    #dbg_value(i64 2, !1240, !DIExpression(DW_OP_LLVM_fragment, 64, 64), !1245)
    #dbg_value(ptr %1, !1243, !DIExpression(), !1245)
  store i64 1, ptr %1, align 16, !dbg !1247, !tbaa !1248
  %2 = getelementptr inbounds nuw i8, ptr %1, i64 8, !dbg !1247
  store i64 2, ptr %2, align 8, !dbg !1247, !tbaa !1248
  %3 = getelementptr inbounds nuw i8, ptr %1, i64 16, !dbg !1250
    #dbg_value(ptr %3, !1251, !DIExpression(), !1256)
    #dbg_value(i64 9, !1254, !DIExpression(), !1256)
    #dbg_value(ptr %3, !1258, !DIExpression(), !1263)
    #dbg_value(i64 9, !1261, !DIExpression(), !1263)
  call void @cds_store64(ptr %3), !dbg !1265
  store i64 9, ptr %3, align 8, !dbg !1265, !tbaa !1266
  ret ptr %1, !dbg !1268
}

; Function Attrs: nounwind
declare void @cds_store8(ptr) #2

; Function Attrs: nounwind
declare void @cds_store32(ptr) #2

; Function Attrs: nounwind
declare void @cds_store64(ptr) #2

attributes #0 = { mustprogress sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nobuiltin allocsize(0) "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { nounwind }
attributes #3 = { builtin allocsize(0) }

!llvm.dbg.cu = !{!0}
!llvm.module.flags = !{!1121, !1122, !1123, !1124, !1125, !1126, !1127}
!llvm.ident = !{!1128}

!0 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus_14, file: !1, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, enums: !2, retainedTypes: !14, imports: !1035, splitDebugInlining: false, nameTableKind: None)
!1 = !DIFile(filename: "np2.cc", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "110efb6061c62e018bbed03bbfbefb61")
!2 = !{!3}
!3 = !DICompositeType(tag: DW_TAG_enumeration_type, name: "memory_order", scope: !5, file: !4, line: 65, baseType: !6, size: 32, flags: DIFlagEnumClass, elements: !7, identifier: "_ZTSSt12memory_order")
!4 = !DIFile(filename: "/usr/lib/gcc/x86_64-linux-gnu/15/../../../../include/c++/15/bits/atomic_base.h", directory: "", checksumkind: CSK_MD5, checksum: "77b77324133ff41213284fbe1fa43f73")
!5 = !DINamespace(name: "std", scope: null)
!6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!7 = !{!8, !9, !10, !11, !12, !13}
!8 = !DIEnumerator(name: "relaxed", value: 0)
!9 = !DIEnumerator(name: "consume", value: 1)
!10 = !DIEnumerator(name: "acquire", value: 2)
!11 = !DIEnumerator(name: "release", value: 3)
!12 = !DIEnumerator(name: "acq_rel", value: 4)
!13 = !DIEnumerator(name: "seq_cst", value: 5)
!14 = !{!15, !20, !28, !160, !157, !317, !314, !532, !529, !25, !781, !872, !998, !1027}
!15 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "P", file: !1, line: 5, size: 128, flags: DIFlagTypePassByValue, elements: !16, identifier: "_ZTS1P")
!16 = !{!17, !19}
!17 = !DIDerivedType(tag: DW_TAG_member, name: "a", scope: !15, file: !1, line: 5, baseType: !18, size: 64)
!18 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!19 = !DIDerivedType(tag: DW_TAG_member, name: "b", scope: !15, file: !1, line: 5, baseType: !18, size: 64, offset: 64)
!20 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "__atomic_base<Node *>", scope: !5, file: !4, line: 682, size: 64, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !21, templateParams: !779, identifier: "_ZTSSt13__atomic_baseIP4NodeE")
!21 = !{!22, !667, !670, !674, !675, !680, !684, !689, !692, !696, !701, !704, !707, !710, !713, !714, !715, !718, !721, !722, !723, !726, !729, !730, !731, !734, !737, !740, !743, !746, !749, !752, !755, !759, !762, !763, !764, !767, !770, !771, !774, !777, !778}
!22 = !DIDerivedType(tag: DW_TAG_member, name: "_M_p", scope: !20, file: !4, line: 687, baseType: !23, size: 64, flags: DIFlagPrivate)
!23 = !DIDerivedType(tag: DW_TAG_typedef, name: "__pointer_type", scope: !20, file: !4, line: 685, baseType: !24, flags: DIFlagPrivate)
!24 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !25, size: 64)
!25 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "Node", file: !1, line: 2, size: 320, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !26, identifier: "_ZTS4Node")
!26 = !{!27, !156, !313, !525, !526, !528, !663}
!27 = !DIDerivedType(tag: DW_TAG_member, name: "next", scope: !25, file: !1, line: 2, baseType: !28, size: 64)
!28 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "atomic<Node *>", scope: !5, file: !29, line: 426, size: 64, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !30, templateParams: !154, identifier: "_ZTSSt6atomicIP4NodeE")
!29 = !DIFile(filename: "/usr/lib/gcc/x86_64-linux-gnu/15/../../../../include/c++/15/atomic", directory: "", checksumkind: CSK_MD5, checksum: "ced0f87b396ff4a012df9de2ab66f94f")
!30 = !{!31, !33, !36, !40, !41, !46, !50, !55, !59, !63, !68, !71, !74, !77, !80, !81, !82, !85, !88, !89, !90, !95, !98, !99, !100, !103, !106, !109, !112, !115, !118, !121, !124, !128, !131, !134, !137, !138, !139, !140, !141, !144, !145, !146, !149, !152, !153}
!31 = !DIDerivedType(tag: DW_TAG_member, name: "_M_b", scope: !28, file: !29, line: 433, baseType: !32, size: 64)
!32 = !DIDerivedType(tag: DW_TAG_typedef, name: "__base_type", scope: !28, file: !29, line: 432, baseType: !20)
!33 = !DIDerivedType(tag: DW_TAG_variable, name: "is_always_lock_free", scope: !28, file: !29, line: 574, baseType: !34, flags: DIFlagStaticMember)
!34 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !35)
!35 = !DIBasicType(name: "bool", size: 8, encoding: DW_ATE_boolean)
!36 = !DISubprogram(name: "atomic", scope: !28, file: !29, line: 435, type: !37, scopeLine: 435, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!37 = !DISubroutineType(types: !38)
!38 = !{null, !39}
!39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !28, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!40 = !DISubprogram(name: "~atomic", scope: !28, file: !29, line: 436, type: !37, scopeLine: 436, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!41 = !DISubprogram(name: "atomic", scope: !28, file: !29, line: 437, type: !42, scopeLine: 437, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!42 = !DISubroutineType(types: !43)
!43 = !{null, !39, !44}
!44 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !45, size: 64)
!45 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !28)
!46 = !DISubprogram(name: "operator=", linkageName: "_ZNSt6atomicIP4NodeEaSERKS2_", scope: !28, file: !29, line: 438, type: !47, scopeLine: 438, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!47 = !DISubroutineType(types: !48)
!48 = !{!49, !39, !44}
!49 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !28, size: 64)
!50 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt6atomicIP4NodeEaSERKS2_", scope: !28, file: !29, line: 439, type: !51, scopeLine: 439, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!51 = !DISubroutineType(types: !52)
!52 = !{!49, !53, !44}
!53 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !54, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!54 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !28)
!55 = !DISubprogram(name: "atomic", scope: !28, file: !29, line: 441, type: !56, scopeLine: 441, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!56 = !DISubroutineType(types: !57)
!57 = !{null, !39, !58}
!58 = !DIDerivedType(tag: DW_TAG_typedef, name: "__pointer_type", scope: !28, file: !29, line: 431, baseType: !24)
!59 = !DISubprogram(name: "operator Node *", linkageName: "_ZNKSt6atomicIP4NodeEcvS1_Ev", scope: !28, file: !29, line: 443, type: !60, scopeLine: 443, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!60 = !DISubroutineType(types: !61)
!61 = !{!58, !62}
!62 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !45, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!63 = !DISubprogram(name: "operator Node *", linkageName: "_ZNVKSt6atomicIP4NodeEcvS1_Ev", scope: !28, file: !29, line: 446, type: !64, scopeLine: 446, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!64 = !DISubroutineType(types: !65)
!65 = !{!58, !66}
!66 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !67, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!67 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !54)
!68 = !DISubprogram(name: "operator=", linkageName: "_ZNSt6atomicIP4NodeEaSES1_", scope: !28, file: !29, line: 450, type: !69, scopeLine: 450, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!69 = !DISubroutineType(types: !70)
!70 = !{!58, !39, !58}
!71 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt6atomicIP4NodeEaSES1_", scope: !28, file: !29, line: 454, type: !72, scopeLine: 454, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!72 = !DISubroutineType(types: !73)
!73 = !{!58, !53, !58}
!74 = !DISubprogram(name: "operator++", linkageName: "_ZNSt6atomicIP4NodeEppEi", scope: !28, file: !29, line: 458, type: !75, scopeLine: 458, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!75 = !DISubroutineType(types: !76)
!76 = !{!58, !39, !6}
!77 = !DISubprogram(name: "operator++", linkageName: "_ZNVSt6atomicIP4NodeEppEi", scope: !28, file: !29, line: 467, type: !78, scopeLine: 467, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!78 = !DISubroutineType(types: !79)
!79 = !{!58, !53, !6}
!80 = !DISubprogram(name: "operator--", linkageName: "_ZNSt6atomicIP4NodeEmmEi", scope: !28, file: !29, line: 476, type: !75, scopeLine: 476, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!81 = !DISubprogram(name: "operator--", linkageName: "_ZNVSt6atomicIP4NodeEmmEi", scope: !28, file: !29, line: 485, type: !78, scopeLine: 485, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!82 = !DISubprogram(name: "operator++", linkageName: "_ZNSt6atomicIP4NodeEppEv", scope: !28, file: !29, line: 494, type: !83, scopeLine: 494, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!83 = !DISubroutineType(types: !84)
!84 = !{!58, !39}
!85 = !DISubprogram(name: "operator++", linkageName: "_ZNVSt6atomicIP4NodeEppEv", scope: !28, file: !29, line: 503, type: !86, scopeLine: 503, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!86 = !DISubroutineType(types: !87)
!87 = !{!58, !53}
!88 = !DISubprogram(name: "operator--", linkageName: "_ZNSt6atomicIP4NodeEmmEv", scope: !28, file: !29, line: 512, type: !83, scopeLine: 512, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!89 = !DISubprogram(name: "operator--", linkageName: "_ZNVSt6atomicIP4NodeEmmEv", scope: !28, file: !29, line: 521, type: !86, scopeLine: 521, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!90 = !DISubprogram(name: "operator+=", linkageName: "_ZNSt6atomicIP4NodeEpLEl", scope: !28, file: !29, line: 530, type: !91, scopeLine: 530, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!91 = !DISubroutineType(types: !92)
!92 = !{!58, !39, !93}
!93 = !DIDerivedType(tag: DW_TAG_typedef, name: "ptrdiff_t", scope: !5, file: !94, line: 339, baseType: !18)
!94 = !DIFile(filename: "/usr/lib/gcc/x86_64-linux-gnu/15/../../../../include/x86_64-linux-gnu/c++/15/bits/c++config.h", directory: "", checksumkind: CSK_MD5, checksum: "f21d4953e72b6a33ce89339d2ab81727")
!95 = !DISubprogram(name: "operator+=", linkageName: "_ZNVSt6atomicIP4NodeEpLEl", scope: !28, file: !29, line: 539, type: !96, scopeLine: 539, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!96 = !DISubroutineType(types: !97)
!97 = !{!58, !53, !93}
!98 = !DISubprogram(name: "operator-=", linkageName: "_ZNSt6atomicIP4NodeEmIEl", scope: !28, file: !29, line: 548, type: !91, scopeLine: 548, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!99 = !DISubprogram(name: "operator-=", linkageName: "_ZNVSt6atomicIP4NodeEmIEl", scope: !28, file: !29, line: 557, type: !96, scopeLine: 557, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!100 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNKSt6atomicIP4NodeE12is_lock_freeEv", scope: !28, file: !29, line: 566, type: !101, scopeLine: 566, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!101 = !DISubroutineType(types: !102)
!102 = !{!35, !62}
!103 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNVKSt6atomicIP4NodeE12is_lock_freeEv", scope: !28, file: !29, line: 570, type: !104, scopeLine: 570, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!104 = !DISubroutineType(types: !105)
!105 = !{!35, !66}
!106 = !DISubprogram(name: "store", linkageName: "_ZNSt6atomicIP4NodeE5storeES1_St12memory_order", scope: !28, file: !29, line: 579, type: !107, scopeLine: 579, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!107 = !DISubroutineType(types: !108)
!108 = !{null, !39, !58, !3}
!109 = !DISubprogram(name: "store", linkageName: "_ZNVSt6atomicIP4NodeE5storeES1_St12memory_order", scope: !28, file: !29, line: 584, type: !110, scopeLine: 584, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!110 = !DISubroutineType(types: !111)
!111 = !{null, !53, !58, !3}
!112 = !DISubprogram(name: "load", linkageName: "_ZNKSt6atomicIP4NodeE4loadESt12memory_order", scope: !28, file: !29, line: 589, type: !113, scopeLine: 589, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!113 = !DISubroutineType(types: !114)
!114 = !{!58, !62, !3}
!115 = !DISubprogram(name: "load", linkageName: "_ZNVKSt6atomicIP4NodeE4loadESt12memory_order", scope: !28, file: !29, line: 593, type: !116, scopeLine: 593, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!116 = !DISubroutineType(types: !117)
!117 = !{!58, !66, !3}
!118 = !DISubprogram(name: "exchange", linkageName: "_ZNSt6atomicIP4NodeE8exchangeES1_St12memory_order", scope: !28, file: !29, line: 597, type: !119, scopeLine: 597, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!119 = !DISubroutineType(types: !120)
!120 = !{!58, !39, !58, !3}
!121 = !DISubprogram(name: "exchange", linkageName: "_ZNVSt6atomicIP4NodeE8exchangeES1_St12memory_order", scope: !28, file: !29, line: 602, type: !122, scopeLine: 602, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!122 = !DISubroutineType(types: !123)
!123 = !{!58, !53, !58, !3}
!124 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt6atomicIP4NodeE21compare_exchange_weakERS1_S1_St12memory_orderS4_", scope: !28, file: !29, line: 607, type: !125, scopeLine: 607, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!125 = !DISubroutineType(types: !126)
!126 = !{!35, !39, !127, !58, !3, !3}
!127 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !58, size: 64)
!128 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt6atomicIP4NodeE21compare_exchange_weakERS1_S1_St12memory_orderS4_", scope: !28, file: !29, line: 612, type: !129, scopeLine: 612, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!129 = !DISubroutineType(types: !130)
!130 = !{!35, !53, !127, !58, !3, !3}
!131 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt6atomicIP4NodeE21compare_exchange_weakERS1_S1_St12memory_order", scope: !28, file: !29, line: 618, type: !132, scopeLine: 618, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!132 = !DISubroutineType(types: !133)
!133 = !{!35, !39, !127, !58, !3}
!134 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt6atomicIP4NodeE21compare_exchange_weakERS1_S1_St12memory_order", scope: !28, file: !29, line: 626, type: !135, scopeLine: 626, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!135 = !DISubroutineType(types: !136)
!136 = !{!35, !53, !127, !58, !3}
!137 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt6atomicIP4NodeE23compare_exchange_strongERS1_S1_St12memory_orderS4_", scope: !28, file: !29, line: 634, type: !125, scopeLine: 634, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!138 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt6atomicIP4NodeE23compare_exchange_strongERS1_S1_St12memory_orderS4_", scope: !28, file: !29, line: 639, type: !129, scopeLine: 639, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!139 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt6atomicIP4NodeE23compare_exchange_strongERS1_S1_St12memory_order", scope: !28, file: !29, line: 645, type: !132, scopeLine: 645, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!140 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt6atomicIP4NodeE23compare_exchange_strongERS1_S1_St12memory_order", scope: !28, file: !29, line: 653, type: !135, scopeLine: 653, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!141 = !DISubprogram(name: "wait", linkageName: "_ZNKSt6atomicIP4NodeE4waitES1_St12memory_order", scope: !28, file: !29, line: 662, type: !142, scopeLine: 662, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!142 = !DISubroutineType(types: !143)
!143 = !{null, !62, !58, !3}
!144 = !DISubprogram(name: "notify_one", linkageName: "_ZNSt6atomicIP4NodeE10notify_oneEv", scope: !28, file: !29, line: 668, type: !37, scopeLine: 668, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!145 = !DISubprogram(name: "notify_all", linkageName: "_ZNSt6atomicIP4NodeE10notify_allEv", scope: !28, file: !29, line: 672, type: !37, scopeLine: 672, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!146 = !DISubprogram(name: "fetch_add", linkageName: "_ZNSt6atomicIP4NodeE9fetch_addElSt12memory_order", scope: !28, file: !29, line: 677, type: !147, scopeLine: 677, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!147 = !DISubroutineType(types: !148)
!148 = !{!58, !39, !93, !3}
!149 = !DISubprogram(name: "fetch_add", linkageName: "_ZNVSt6atomicIP4NodeE9fetch_addElSt12memory_order", scope: !28, file: !29, line: 687, type: !150, scopeLine: 687, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!150 = !DISubroutineType(types: !151)
!151 = !{!58, !53, !93, !3}
!152 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNSt6atomicIP4NodeE9fetch_subElSt12memory_order", scope: !28, file: !29, line: 697, type: !147, scopeLine: 697, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!153 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNVSt6atomicIP4NodeE9fetch_subElSt12memory_order", scope: !28, file: !29, line: 707, type: !150, scopeLine: 707, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!154 = !{!155}
!155 = !DITemplateTypeParameter(name: "_Tp", type: !24)
!156 = !DIDerivedType(tag: DW_TAG_member, name: "c", scope: !25, file: !1, line: 2, baseType: !157, size: 32, offset: 64)
!157 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "atomic<int>", scope: !5, file: !29, line: 835, size: 32, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !158, templateParams: !311, identifier: "_ZTSSt6atomicIiE")
!158 = !{!159, !287, !288, !292, !293, !298, !302, !307}
!159 = !DIDerivedType(tag: DW_TAG_inheritance, scope: !157, baseType: !160, extraData: i32 0)
!160 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "__atomic_base<int>", scope: !5, file: !4, line: 338, size: 32, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !161, templateParams: !285, identifier: "_ZTSSt13__atomic_baseIiE")
!161 = !{!162, !164, !166, !170, !171, !176, !180, !185, !188, !192, !197, !200, !203, !206, !209, !210, !211, !214, !217, !218, !219, !220, !221, !222, !223, !224, !225, !226, !227, !228, !229, !232, !235, !238, !241, !244, !247, !250, !253, !257, !260, !263, !266, !267, !268, !269, !270, !273, !274, !275, !276, !277, !278, !279, !280, !281, !282, !283, !284}
!162 = !DIDerivedType(tag: DW_TAG_variable, name: "_S_alignment", scope: !160, file: !4, line: 346, baseType: !163, flags: DIFlagPrivate | DIFlagStaticMember, extraData: i32 4)
!163 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !6)
!164 = !DIDerivedType(tag: DW_TAG_member, name: "_M_i", scope: !160, file: !4, line: 349, baseType: !165, size: 32, align: 32, flags: DIFlagPrivate)
!165 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int_type", scope: !160, file: !4, line: 344, baseType: !6, flags: DIFlagPrivate)
!166 = !DISubprogram(name: "__atomic_base", scope: !160, file: !4, line: 352, type: !167, scopeLine: 352, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!167 = !DISubroutineType(types: !168)
!168 = !{null, !169}
!169 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !160, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!170 = !DISubprogram(name: "~__atomic_base", scope: !160, file: !4, line: 353, type: !167, scopeLine: 353, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!171 = !DISubprogram(name: "__atomic_base", scope: !160, file: !4, line: 354, type: !172, scopeLine: 354, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!172 = !DISubroutineType(types: !173)
!173 = !{null, !169, !174}
!174 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !175, size: 64)
!175 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !160)
!176 = !DISubprogram(name: "operator=", linkageName: "_ZNSt13__atomic_baseIiEaSERKS0_", scope: !160, file: !4, line: 355, type: !177, scopeLine: 355, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!177 = !DISubroutineType(types: !178)
!178 = !{!179, !169, !174}
!179 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !160, size: 64)
!180 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt13__atomic_baseIiEaSERKS0_", scope: !160, file: !4, line: 356, type: !181, scopeLine: 356, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!181 = !DISubroutineType(types: !182)
!182 = !{!179, !183, !174}
!183 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !184, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!184 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !160)
!185 = !DISubprogram(name: "__atomic_base", scope: !160, file: !4, line: 358, type: !186, scopeLine: 358, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!186 = !DISubroutineType(types: !187)
!187 = !{null, !169, !165}
!188 = !DISubprogram(name: "operator int", linkageName: "_ZNKSt13__atomic_baseIiEcviEv", scope: !160, file: !4, line: 360, type: !189, scopeLine: 360, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!189 = !DISubroutineType(types: !190)
!190 = !{!165, !191}
!191 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !175, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!192 = !DISubprogram(name: "operator int", linkageName: "_ZNVKSt13__atomic_baseIiEcviEv", scope: !160, file: !4, line: 363, type: !193, scopeLine: 363, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!193 = !DISubroutineType(types: !194)
!194 = !{!165, !195}
!195 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !196, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!196 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !184)
!197 = !DISubprogram(name: "operator=", linkageName: "_ZNSt13__atomic_baseIiEaSEi", scope: !160, file: !4, line: 367, type: !198, scopeLine: 367, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!198 = !DISubroutineType(types: !199)
!199 = !{!165, !169, !165}
!200 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt13__atomic_baseIiEaSEi", scope: !160, file: !4, line: 374, type: !201, scopeLine: 374, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!201 = !DISubroutineType(types: !202)
!202 = !{!165, !183, !165}
!203 = !DISubprogram(name: "operator++", linkageName: "_ZNSt13__atomic_baseIiEppEi", scope: !160, file: !4, line: 381, type: !204, scopeLine: 381, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!204 = !DISubroutineType(types: !205)
!205 = !{!165, !169, !6}
!206 = !DISubprogram(name: "operator++", linkageName: "_ZNVSt13__atomic_baseIiEppEi", scope: !160, file: !4, line: 385, type: !207, scopeLine: 385, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!207 = !DISubroutineType(types: !208)
!208 = !{!165, !183, !6}
!209 = !DISubprogram(name: "operator--", linkageName: "_ZNSt13__atomic_baseIiEmmEi", scope: !160, file: !4, line: 389, type: !204, scopeLine: 389, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!210 = !DISubprogram(name: "operator--", linkageName: "_ZNVSt13__atomic_baseIiEmmEi", scope: !160, file: !4, line: 393, type: !207, scopeLine: 393, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!211 = !DISubprogram(name: "operator++", linkageName: "_ZNSt13__atomic_baseIiEppEv", scope: !160, file: !4, line: 397, type: !212, scopeLine: 397, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!212 = !DISubroutineType(types: !213)
!213 = !{!165, !169}
!214 = !DISubprogram(name: "operator++", linkageName: "_ZNVSt13__atomic_baseIiEppEv", scope: !160, file: !4, line: 401, type: !215, scopeLine: 401, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!215 = !DISubroutineType(types: !216)
!216 = !{!165, !183}
!217 = !DISubprogram(name: "operator--", linkageName: "_ZNSt13__atomic_baseIiEmmEv", scope: !160, file: !4, line: 405, type: !212, scopeLine: 405, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!218 = !DISubprogram(name: "operator--", linkageName: "_ZNVSt13__atomic_baseIiEmmEv", scope: !160, file: !4, line: 409, type: !215, scopeLine: 409, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!219 = !DISubprogram(name: "operator+=", linkageName: "_ZNSt13__atomic_baseIiEpLEi", scope: !160, file: !4, line: 413, type: !198, scopeLine: 413, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!220 = !DISubprogram(name: "operator+=", linkageName: "_ZNVSt13__atomic_baseIiEpLEi", scope: !160, file: !4, line: 417, type: !201, scopeLine: 417, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!221 = !DISubprogram(name: "operator-=", linkageName: "_ZNSt13__atomic_baseIiEmIEi", scope: !160, file: !4, line: 421, type: !198, scopeLine: 421, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!222 = !DISubprogram(name: "operator-=", linkageName: "_ZNVSt13__atomic_baseIiEmIEi", scope: !160, file: !4, line: 425, type: !201, scopeLine: 425, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!223 = !DISubprogram(name: "operator&=", linkageName: "_ZNSt13__atomic_baseIiEaNEi", scope: !160, file: !4, line: 429, type: !198, scopeLine: 429, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!224 = !DISubprogram(name: "operator&=", linkageName: "_ZNVSt13__atomic_baseIiEaNEi", scope: !160, file: !4, line: 433, type: !201, scopeLine: 433, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!225 = !DISubprogram(name: "operator|=", linkageName: "_ZNSt13__atomic_baseIiEoREi", scope: !160, file: !4, line: 437, type: !198, scopeLine: 437, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!226 = !DISubprogram(name: "operator|=", linkageName: "_ZNVSt13__atomic_baseIiEoREi", scope: !160, file: !4, line: 441, type: !201, scopeLine: 441, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!227 = !DISubprogram(name: "operator^=", linkageName: "_ZNSt13__atomic_baseIiEeOEi", scope: !160, file: !4, line: 445, type: !198, scopeLine: 445, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!228 = !DISubprogram(name: "operator^=", linkageName: "_ZNVSt13__atomic_baseIiEeOEi", scope: !160, file: !4, line: 449, type: !201, scopeLine: 449, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!229 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNKSt13__atomic_baseIiE12is_lock_freeEv", scope: !160, file: !4, line: 453, type: !230, scopeLine: 453, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!230 = !DISubroutineType(types: !231)
!231 = !{!35, !191}
!232 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNVKSt13__atomic_baseIiE12is_lock_freeEv", scope: !160, file: !4, line: 461, type: !233, scopeLine: 461, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!233 = !DISubroutineType(types: !234)
!234 = !{!35, !195}
!235 = !DISubprogram(name: "store", linkageName: "_ZNSt13__atomic_baseIiE5storeEiSt12memory_order", scope: !160, file: !4, line: 469, type: !236, scopeLine: 469, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!236 = !DISubroutineType(types: !237)
!237 = !{null, !169, !165, !3}
!238 = !DISubprogram(name: "store", linkageName: "_ZNVSt13__atomic_baseIiE5storeEiSt12memory_order", scope: !160, file: !4, line: 481, type: !239, scopeLine: 481, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!239 = !DISubroutineType(types: !240)
!240 = !{null, !183, !165, !3}
!241 = !DISubprogram(name: "load", linkageName: "_ZNKSt13__atomic_baseIiE4loadESt12memory_order", scope: !160, file: !4, line: 494, type: !242, scopeLine: 494, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!242 = !DISubroutineType(types: !243)
!243 = !{!165, !191, !3}
!244 = !DISubprogram(name: "load", linkageName: "_ZNVKSt13__atomic_baseIiE4loadESt12memory_order", scope: !160, file: !4, line: 505, type: !245, scopeLine: 505, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!245 = !DISubroutineType(types: !246)
!246 = !{!165, !195, !3}
!247 = !DISubprogram(name: "exchange", linkageName: "_ZNSt13__atomic_baseIiE8exchangeEiSt12memory_order", scope: !160, file: !4, line: 516, type: !248, scopeLine: 516, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!248 = !DISubroutineType(types: !249)
!249 = !{!165, !169, !165, !3}
!250 = !DISubprogram(name: "exchange", linkageName: "_ZNVSt13__atomic_baseIiE8exchangeEiSt12memory_order", scope: !160, file: !4, line: 524, type: !251, scopeLine: 524, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!251 = !DISubroutineType(types: !252)
!252 = !{!165, !183, !165, !3}
!253 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt13__atomic_baseIiE21compare_exchange_weakERiiSt12memory_orderS2_", scope: !160, file: !4, line: 531, type: !254, scopeLine: 531, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!254 = !DISubroutineType(types: !255)
!255 = !{!35, !169, !256, !165, !3, !3}
!256 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !165, size: 64)
!257 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt13__atomic_baseIiE21compare_exchange_weakERiiSt12memory_orderS2_", scope: !160, file: !4, line: 541, type: !258, scopeLine: 541, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!258 = !DISubroutineType(types: !259)
!259 = !{!35, !183, !256, !165, !3, !3}
!260 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt13__atomic_baseIiE21compare_exchange_weakERiiSt12memory_order", scope: !160, file: !4, line: 552, type: !261, scopeLine: 552, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!261 = !DISubroutineType(types: !262)
!262 = !{!35, !169, !256, !165, !3}
!263 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt13__atomic_baseIiE21compare_exchange_weakERiiSt12memory_order", scope: !160, file: !4, line: 560, type: !264, scopeLine: 560, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!264 = !DISubroutineType(types: !265)
!265 = !{!35, !183, !256, !165, !3}
!266 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt13__atomic_baseIiE23compare_exchange_strongERiiSt12memory_orderS2_", scope: !160, file: !4, line: 568, type: !254, scopeLine: 568, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!267 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt13__atomic_baseIiE23compare_exchange_strongERiiSt12memory_orderS2_", scope: !160, file: !4, line: 578, type: !258, scopeLine: 578, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!268 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt13__atomic_baseIiE23compare_exchange_strongERiiSt12memory_order", scope: !160, file: !4, line: 589, type: !261, scopeLine: 589, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!269 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt13__atomic_baseIiE23compare_exchange_strongERiiSt12memory_order", scope: !160, file: !4, line: 597, type: !264, scopeLine: 597, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!270 = !DISubprogram(name: "wait", linkageName: "_ZNKSt13__atomic_baseIiE4waitEiSt12memory_order", scope: !160, file: !4, line: 606, type: !271, scopeLine: 606, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!271 = !DISubroutineType(types: !272)
!272 = !{null, !191, !165, !3}
!273 = !DISubprogram(name: "notify_one", linkageName: "_ZNSt13__atomic_baseIiE10notify_oneEv", scope: !160, file: !4, line: 616, type: !167, scopeLine: 616, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!274 = !DISubprogram(name: "notify_all", linkageName: "_ZNSt13__atomic_baseIiE10notify_allEv", scope: !160, file: !4, line: 622, type: !167, scopeLine: 622, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!275 = !DISubprogram(name: "fetch_add", linkageName: "_ZNSt13__atomic_baseIiE9fetch_addEiSt12memory_order", scope: !160, file: !4, line: 629, type: !248, scopeLine: 629, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!276 = !DISubprogram(name: "fetch_add", linkageName: "_ZNVSt13__atomic_baseIiE9fetch_addEiSt12memory_order", scope: !160, file: !4, line: 634, type: !251, scopeLine: 634, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!277 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNSt13__atomic_baseIiE9fetch_subEiSt12memory_order", scope: !160, file: !4, line: 639, type: !248, scopeLine: 639, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!278 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNVSt13__atomic_baseIiE9fetch_subEiSt12memory_order", scope: !160, file: !4, line: 644, type: !251, scopeLine: 644, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!279 = !DISubprogram(name: "fetch_and", linkageName: "_ZNSt13__atomic_baseIiE9fetch_andEiSt12memory_order", scope: !160, file: !4, line: 649, type: !248, scopeLine: 649, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!280 = !DISubprogram(name: "fetch_and", linkageName: "_ZNVSt13__atomic_baseIiE9fetch_andEiSt12memory_order", scope: !160, file: !4, line: 654, type: !251, scopeLine: 654, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!281 = !DISubprogram(name: "fetch_or", linkageName: "_ZNSt13__atomic_baseIiE8fetch_orEiSt12memory_order", scope: !160, file: !4, line: 659, type: !248, scopeLine: 659, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!282 = !DISubprogram(name: "fetch_or", linkageName: "_ZNVSt13__atomic_baseIiE8fetch_orEiSt12memory_order", scope: !160, file: !4, line: 664, type: !251, scopeLine: 664, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!283 = !DISubprogram(name: "fetch_xor", linkageName: "_ZNSt13__atomic_baseIiE9fetch_xorEiSt12memory_order", scope: !160, file: !4, line: 669, type: !248, scopeLine: 669, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!284 = !DISubprogram(name: "fetch_xor", linkageName: "_ZNVSt13__atomic_baseIiE9fetch_xorEiSt12memory_order", scope: !160, file: !4, line: 674, type: !251, scopeLine: 674, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!285 = !{!286}
!286 = !DITemplateTypeParameter(name: "_ITp", type: !6)
!287 = !DIDerivedType(tag: DW_TAG_variable, name: "is_always_lock_free", scope: !157, file: !29, line: 852, baseType: !34, flags: DIFlagStaticMember, extraData: i1 true)
!288 = !DISubprogram(name: "atomic", scope: !157, file: !29, line: 840, type: !289, scopeLine: 840, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!289 = !DISubroutineType(types: !290)
!290 = !{null, !291}
!291 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !157, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!292 = !DISubprogram(name: "~atomic", scope: !157, file: !29, line: 841, type: !289, scopeLine: 841, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!293 = !DISubprogram(name: "atomic", scope: !157, file: !29, line: 842, type: !294, scopeLine: 842, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!294 = !DISubroutineType(types: !295)
!295 = !{null, !291, !296}
!296 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !297, size: 64)
!297 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !157)
!298 = !DISubprogram(name: "operator=", linkageName: "_ZNSt6atomicIiEaSERKS0_", scope: !157, file: !29, line: 843, type: !299, scopeLine: 843, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!299 = !DISubroutineType(types: !300)
!300 = !{!301, !291, !296}
!301 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !157, size: 64)
!302 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt6atomicIiEaSERKS0_", scope: !157, file: !29, line: 844, type: !303, scopeLine: 844, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!303 = !DISubroutineType(types: !304)
!304 = !{!301, !305, !296}
!305 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !306, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!306 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !157)
!307 = !DISubprogram(name: "atomic", scope: !157, file: !29, line: 846, type: !308, scopeLine: 846, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!308 = !DISubroutineType(types: !309)
!309 = !{null, !291, !310}
!310 = !DIDerivedType(tag: DW_TAG_typedef, name: "__integral_type", scope: !157, file: !29, line: 837, baseType: !6)
!311 = !{!312}
!312 = !DITemplateTypeParameter(name: "_Tp", type: !6)
!313 = !DIDerivedType(tag: DW_TAG_member, name: "b", scope: !25, file: !1, line: 2, baseType: !314, size: 8, offset: 96)
!314 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "atomic<bool>", scope: !5, file: !29, line: 71, size: 8, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !315, templateParams: !523, identifier: "_ZTSSt6atomicIbE")
!315 = !{!316, !443, !444, !448, !449, !454, !458, !463, !466, !469, !472, !476, !481, !482, !483, !486, !489, !492, !495, !498, !501, !505, !508, !511, !514, !515, !516, !517, !518, !521, !522}
!316 = !DIDerivedType(tag: DW_TAG_member, name: "_M_base", scope: !314, file: !29, line: 76, baseType: !317, size: 8, flags: DIFlagPrivate)
!317 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "__atomic_base<bool>", scope: !5, file: !4, line: 338, size: 8, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !318, templateParams: !441, identifier: "_ZTSSt13__atomic_baseIbE")
!318 = !{!319, !320, !322, !326, !327, !332, !336, !341, !344, !348, !353, !356, !359, !362, !365, !366, !367, !370, !373, !374, !375, !376, !377, !378, !379, !380, !381, !382, !383, !384, !385, !388, !391, !394, !397, !400, !403, !406, !409, !413, !416, !419, !422, !423, !424, !425, !426, !429, !430, !431, !432, !433, !434, !435, !436, !437, !438, !439, !440}
!319 = !DIDerivedType(tag: DW_TAG_variable, name: "_S_alignment", scope: !317, file: !4, line: 346, baseType: !163, flags: DIFlagPrivate | DIFlagStaticMember, extraData: i32 1)
!320 = !DIDerivedType(tag: DW_TAG_member, name: "_M_i", scope: !317, file: !4, line: 349, baseType: !321, size: 8, align: 8, flags: DIFlagPrivate)
!321 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int_type", scope: !317, file: !4, line: 344, baseType: !35, flags: DIFlagPrivate)
!322 = !DISubprogram(name: "__atomic_base", scope: !317, file: !4, line: 352, type: !323, scopeLine: 352, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!323 = !DISubroutineType(types: !324)
!324 = !{null, !325}
!325 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !317, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!326 = !DISubprogram(name: "~__atomic_base", scope: !317, file: !4, line: 353, type: !323, scopeLine: 353, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!327 = !DISubprogram(name: "__atomic_base", scope: !317, file: !4, line: 354, type: !328, scopeLine: 354, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!328 = !DISubroutineType(types: !329)
!329 = !{null, !325, !330}
!330 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !331, size: 64)
!331 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !317)
!332 = !DISubprogram(name: "operator=", linkageName: "_ZNSt13__atomic_baseIbEaSERKS0_", scope: !317, file: !4, line: 355, type: !333, scopeLine: 355, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!333 = !DISubroutineType(types: !334)
!334 = !{!335, !325, !330}
!335 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !317, size: 64)
!336 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt13__atomic_baseIbEaSERKS0_", scope: !317, file: !4, line: 356, type: !337, scopeLine: 356, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!337 = !DISubroutineType(types: !338)
!338 = !{!335, !339, !330}
!339 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !340, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!340 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !317)
!341 = !DISubprogram(name: "__atomic_base", scope: !317, file: !4, line: 358, type: !342, scopeLine: 358, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!342 = !DISubroutineType(types: !343)
!343 = !{null, !325, !321}
!344 = !DISubprogram(name: "operator bool", linkageName: "_ZNKSt13__atomic_baseIbEcvbEv", scope: !317, file: !4, line: 360, type: !345, scopeLine: 360, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!345 = !DISubroutineType(types: !346)
!346 = !{!321, !347}
!347 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !331, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!348 = !DISubprogram(name: "operator bool", linkageName: "_ZNVKSt13__atomic_baseIbEcvbEv", scope: !317, file: !4, line: 363, type: !349, scopeLine: 363, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!349 = !DISubroutineType(types: !350)
!350 = !{!321, !351}
!351 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !352, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!352 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !340)
!353 = !DISubprogram(name: "operator=", linkageName: "_ZNSt13__atomic_baseIbEaSEb", scope: !317, file: !4, line: 367, type: !354, scopeLine: 367, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!354 = !DISubroutineType(types: !355)
!355 = !{!321, !325, !321}
!356 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt13__atomic_baseIbEaSEb", scope: !317, file: !4, line: 374, type: !357, scopeLine: 374, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!357 = !DISubroutineType(types: !358)
!358 = !{!321, !339, !321}
!359 = !DISubprogram(name: "operator++", linkageName: "_ZNSt13__atomic_baseIbEppEi", scope: !317, file: !4, line: 381, type: !360, scopeLine: 381, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!360 = !DISubroutineType(types: !361)
!361 = !{!321, !325, !6}
!362 = !DISubprogram(name: "operator++", linkageName: "_ZNVSt13__atomic_baseIbEppEi", scope: !317, file: !4, line: 385, type: !363, scopeLine: 385, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!363 = !DISubroutineType(types: !364)
!364 = !{!321, !339, !6}
!365 = !DISubprogram(name: "operator--", linkageName: "_ZNSt13__atomic_baseIbEmmEi", scope: !317, file: !4, line: 389, type: !360, scopeLine: 389, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!366 = !DISubprogram(name: "operator--", linkageName: "_ZNVSt13__atomic_baseIbEmmEi", scope: !317, file: !4, line: 393, type: !363, scopeLine: 393, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!367 = !DISubprogram(name: "operator++", linkageName: "_ZNSt13__atomic_baseIbEppEv", scope: !317, file: !4, line: 397, type: !368, scopeLine: 397, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!368 = !DISubroutineType(types: !369)
!369 = !{!321, !325}
!370 = !DISubprogram(name: "operator++", linkageName: "_ZNVSt13__atomic_baseIbEppEv", scope: !317, file: !4, line: 401, type: !371, scopeLine: 401, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!371 = !DISubroutineType(types: !372)
!372 = !{!321, !339}
!373 = !DISubprogram(name: "operator--", linkageName: "_ZNSt13__atomic_baseIbEmmEv", scope: !317, file: !4, line: 405, type: !368, scopeLine: 405, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!374 = !DISubprogram(name: "operator--", linkageName: "_ZNVSt13__atomic_baseIbEmmEv", scope: !317, file: !4, line: 409, type: !371, scopeLine: 409, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!375 = !DISubprogram(name: "operator+=", linkageName: "_ZNSt13__atomic_baseIbEpLEb", scope: !317, file: !4, line: 413, type: !354, scopeLine: 413, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!376 = !DISubprogram(name: "operator+=", linkageName: "_ZNVSt13__atomic_baseIbEpLEb", scope: !317, file: !4, line: 417, type: !357, scopeLine: 417, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!377 = !DISubprogram(name: "operator-=", linkageName: "_ZNSt13__atomic_baseIbEmIEb", scope: !317, file: !4, line: 421, type: !354, scopeLine: 421, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!378 = !DISubprogram(name: "operator-=", linkageName: "_ZNVSt13__atomic_baseIbEmIEb", scope: !317, file: !4, line: 425, type: !357, scopeLine: 425, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!379 = !DISubprogram(name: "operator&=", linkageName: "_ZNSt13__atomic_baseIbEaNEb", scope: !317, file: !4, line: 429, type: !354, scopeLine: 429, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!380 = !DISubprogram(name: "operator&=", linkageName: "_ZNVSt13__atomic_baseIbEaNEb", scope: !317, file: !4, line: 433, type: !357, scopeLine: 433, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!381 = !DISubprogram(name: "operator|=", linkageName: "_ZNSt13__atomic_baseIbEoREb", scope: !317, file: !4, line: 437, type: !354, scopeLine: 437, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!382 = !DISubprogram(name: "operator|=", linkageName: "_ZNVSt13__atomic_baseIbEoREb", scope: !317, file: !4, line: 441, type: !357, scopeLine: 441, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!383 = !DISubprogram(name: "operator^=", linkageName: "_ZNSt13__atomic_baseIbEeOEb", scope: !317, file: !4, line: 445, type: !354, scopeLine: 445, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!384 = !DISubprogram(name: "operator^=", linkageName: "_ZNVSt13__atomic_baseIbEeOEb", scope: !317, file: !4, line: 449, type: !357, scopeLine: 449, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!385 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNKSt13__atomic_baseIbE12is_lock_freeEv", scope: !317, file: !4, line: 453, type: !386, scopeLine: 453, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!386 = !DISubroutineType(types: !387)
!387 = !{!35, !347}
!388 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNVKSt13__atomic_baseIbE12is_lock_freeEv", scope: !317, file: !4, line: 461, type: !389, scopeLine: 461, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!389 = !DISubroutineType(types: !390)
!390 = !{!35, !351}
!391 = !DISubprogram(name: "store", linkageName: "_ZNSt13__atomic_baseIbE5storeEbSt12memory_order", scope: !317, file: !4, line: 469, type: !392, scopeLine: 469, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!392 = !DISubroutineType(types: !393)
!393 = !{null, !325, !321, !3}
!394 = !DISubprogram(name: "store", linkageName: "_ZNVSt13__atomic_baseIbE5storeEbSt12memory_order", scope: !317, file: !4, line: 481, type: !395, scopeLine: 481, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!395 = !DISubroutineType(types: !396)
!396 = !{null, !339, !321, !3}
!397 = !DISubprogram(name: "load", linkageName: "_ZNKSt13__atomic_baseIbE4loadESt12memory_order", scope: !317, file: !4, line: 494, type: !398, scopeLine: 494, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!398 = !DISubroutineType(types: !399)
!399 = !{!321, !347, !3}
!400 = !DISubprogram(name: "load", linkageName: "_ZNVKSt13__atomic_baseIbE4loadESt12memory_order", scope: !317, file: !4, line: 505, type: !401, scopeLine: 505, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!401 = !DISubroutineType(types: !402)
!402 = !{!321, !351, !3}
!403 = !DISubprogram(name: "exchange", linkageName: "_ZNSt13__atomic_baseIbE8exchangeEbSt12memory_order", scope: !317, file: !4, line: 516, type: !404, scopeLine: 516, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!404 = !DISubroutineType(types: !405)
!405 = !{!321, !325, !321, !3}
!406 = !DISubprogram(name: "exchange", linkageName: "_ZNVSt13__atomic_baseIbE8exchangeEbSt12memory_order", scope: !317, file: !4, line: 524, type: !407, scopeLine: 524, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!407 = !DISubroutineType(types: !408)
!408 = !{!321, !339, !321, !3}
!409 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt13__atomic_baseIbE21compare_exchange_weakERbbSt12memory_orderS2_", scope: !317, file: !4, line: 531, type: !410, scopeLine: 531, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!410 = !DISubroutineType(types: !411)
!411 = !{!35, !325, !412, !321, !3, !3}
!412 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !321, size: 64)
!413 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt13__atomic_baseIbE21compare_exchange_weakERbbSt12memory_orderS2_", scope: !317, file: !4, line: 541, type: !414, scopeLine: 541, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!414 = !DISubroutineType(types: !415)
!415 = !{!35, !339, !412, !321, !3, !3}
!416 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt13__atomic_baseIbE21compare_exchange_weakERbbSt12memory_order", scope: !317, file: !4, line: 552, type: !417, scopeLine: 552, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!417 = !DISubroutineType(types: !418)
!418 = !{!35, !325, !412, !321, !3}
!419 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt13__atomic_baseIbE21compare_exchange_weakERbbSt12memory_order", scope: !317, file: !4, line: 560, type: !420, scopeLine: 560, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!420 = !DISubroutineType(types: !421)
!421 = !{!35, !339, !412, !321, !3}
!422 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt13__atomic_baseIbE23compare_exchange_strongERbbSt12memory_orderS2_", scope: !317, file: !4, line: 568, type: !410, scopeLine: 568, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!423 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt13__atomic_baseIbE23compare_exchange_strongERbbSt12memory_orderS2_", scope: !317, file: !4, line: 578, type: !414, scopeLine: 578, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!424 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt13__atomic_baseIbE23compare_exchange_strongERbbSt12memory_order", scope: !317, file: !4, line: 589, type: !417, scopeLine: 589, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!425 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt13__atomic_baseIbE23compare_exchange_strongERbbSt12memory_order", scope: !317, file: !4, line: 597, type: !420, scopeLine: 597, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!426 = !DISubprogram(name: "wait", linkageName: "_ZNKSt13__atomic_baseIbE4waitEbSt12memory_order", scope: !317, file: !4, line: 606, type: !427, scopeLine: 606, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!427 = !DISubroutineType(types: !428)
!428 = !{null, !347, !321, !3}
!429 = !DISubprogram(name: "notify_one", linkageName: "_ZNSt13__atomic_baseIbE10notify_oneEv", scope: !317, file: !4, line: 616, type: !323, scopeLine: 616, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!430 = !DISubprogram(name: "notify_all", linkageName: "_ZNSt13__atomic_baseIbE10notify_allEv", scope: !317, file: !4, line: 622, type: !323, scopeLine: 622, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!431 = !DISubprogram(name: "fetch_add", linkageName: "_ZNSt13__atomic_baseIbE9fetch_addEbSt12memory_order", scope: !317, file: !4, line: 629, type: !404, scopeLine: 629, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!432 = !DISubprogram(name: "fetch_add", linkageName: "_ZNVSt13__atomic_baseIbE9fetch_addEbSt12memory_order", scope: !317, file: !4, line: 634, type: !407, scopeLine: 634, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!433 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNSt13__atomic_baseIbE9fetch_subEbSt12memory_order", scope: !317, file: !4, line: 639, type: !404, scopeLine: 639, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!434 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNVSt13__atomic_baseIbE9fetch_subEbSt12memory_order", scope: !317, file: !4, line: 644, type: !407, scopeLine: 644, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!435 = !DISubprogram(name: "fetch_and", linkageName: "_ZNSt13__atomic_baseIbE9fetch_andEbSt12memory_order", scope: !317, file: !4, line: 649, type: !404, scopeLine: 649, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!436 = !DISubprogram(name: "fetch_and", linkageName: "_ZNVSt13__atomic_baseIbE9fetch_andEbSt12memory_order", scope: !317, file: !4, line: 654, type: !407, scopeLine: 654, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!437 = !DISubprogram(name: "fetch_or", linkageName: "_ZNSt13__atomic_baseIbE8fetch_orEbSt12memory_order", scope: !317, file: !4, line: 659, type: !404, scopeLine: 659, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!438 = !DISubprogram(name: "fetch_or", linkageName: "_ZNVSt13__atomic_baseIbE8fetch_orEbSt12memory_order", scope: !317, file: !4, line: 664, type: !407, scopeLine: 664, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!439 = !DISubprogram(name: "fetch_xor", linkageName: "_ZNSt13__atomic_baseIbE9fetch_xorEbSt12memory_order", scope: !317, file: !4, line: 669, type: !404, scopeLine: 669, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!440 = !DISubprogram(name: "fetch_xor", linkageName: "_ZNVSt13__atomic_baseIbE9fetch_xorEbSt12memory_order", scope: !317, file: !4, line: 674, type: !407, scopeLine: 674, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!441 = !{!442}
!442 = !DITemplateTypeParameter(name: "_ITp", type: !35)
!443 = !DIDerivedType(tag: DW_TAG_variable, name: "is_always_lock_free", scope: !314, file: !29, line: 108, baseType: !34, flags: DIFlagStaticMember, extraData: i1 true)
!444 = !DISubprogram(name: "atomic", scope: !314, file: !29, line: 79, type: !445, scopeLine: 79, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!445 = !DISubroutineType(types: !446)
!446 = !{null, !447}
!447 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !314, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!448 = !DISubprogram(name: "~atomic", scope: !314, file: !29, line: 80, type: !445, scopeLine: 80, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!449 = !DISubprogram(name: "atomic", scope: !314, file: !29, line: 81, type: !450, scopeLine: 81, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!450 = !DISubroutineType(types: !451)
!451 = !{null, !447, !452}
!452 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !453, size: 64)
!453 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !314)
!454 = !DISubprogram(name: "operator=", linkageName: "_ZNSt6atomicIbEaSERKS0_", scope: !314, file: !29, line: 82, type: !455, scopeLine: 82, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!455 = !DISubroutineType(types: !456)
!456 = !{!457, !447, !452}
!457 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !314, size: 64)
!458 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt6atomicIbEaSERKS0_", scope: !314, file: !29, line: 83, type: !459, scopeLine: 83, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!459 = !DISubroutineType(types: !460)
!460 = !{!457, !461, !452}
!461 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !462, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!462 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !314)
!463 = !DISubprogram(name: "atomic", scope: !314, file: !29, line: 85, type: !464, scopeLine: 85, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!464 = !DISubroutineType(types: !465)
!465 = !{null, !447, !35}
!466 = !DISubprogram(name: "operator=", linkageName: "_ZNSt6atomicIbEaSEb", scope: !314, file: !29, line: 88, type: !467, scopeLine: 88, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!467 = !DISubroutineType(types: !468)
!468 = !{!35, !447, !35}
!469 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt6atomicIbEaSEb", scope: !314, file: !29, line: 92, type: !470, scopeLine: 92, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!470 = !DISubroutineType(types: !471)
!471 = !{!35, !461, !35}
!472 = !DISubprogram(name: "operator bool", linkageName: "_ZNKSt6atomicIbEcvbEv", scope: !314, file: !29, line: 95, type: !473, scopeLine: 95, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!473 = !DISubroutineType(types: !474)
!474 = !{!35, !475}
!475 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !453, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!476 = !DISubprogram(name: "operator bool", linkageName: "_ZNVKSt6atomicIbEcvbEv", scope: !314, file: !29, line: 98, type: !477, scopeLine: 98, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!477 = !DISubroutineType(types: !478)
!478 = !{!35, !479}
!479 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !480, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!480 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !462)
!481 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNKSt6atomicIbE12is_lock_freeEv", scope: !314, file: !29, line: 102, type: !473, scopeLine: 102, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!482 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNVKSt6atomicIbE12is_lock_freeEv", scope: !314, file: !29, line: 105, type: !477, scopeLine: 105, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!483 = !DISubprogram(name: "store", linkageName: "_ZNSt6atomicIbE5storeEbSt12memory_order", scope: !314, file: !29, line: 112, type: !484, scopeLine: 112, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!484 = !DISubroutineType(types: !485)
!485 = !{null, !447, !35, !3}
!486 = !DISubprogram(name: "store", linkageName: "_ZNVSt6atomicIbE5storeEbSt12memory_order", scope: !314, file: !29, line: 116, type: !487, scopeLine: 116, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!487 = !DISubroutineType(types: !488)
!488 = !{null, !461, !35, !3}
!489 = !DISubprogram(name: "load", linkageName: "_ZNKSt6atomicIbE4loadESt12memory_order", scope: !314, file: !29, line: 120, type: !490, scopeLine: 120, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!490 = !DISubroutineType(types: !491)
!491 = !{!35, !475, !3}
!492 = !DISubprogram(name: "load", linkageName: "_ZNVKSt6atomicIbE4loadESt12memory_order", scope: !314, file: !29, line: 124, type: !493, scopeLine: 124, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!493 = !DISubroutineType(types: !494)
!494 = !{!35, !479, !3}
!495 = !DISubprogram(name: "exchange", linkageName: "_ZNSt6atomicIbE8exchangeEbSt12memory_order", scope: !314, file: !29, line: 128, type: !496, scopeLine: 128, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!496 = !DISubroutineType(types: !497)
!497 = !{!35, !447, !35, !3}
!498 = !DISubprogram(name: "exchange", linkageName: "_ZNVSt6atomicIbE8exchangeEbSt12memory_order", scope: !314, file: !29, line: 132, type: !499, scopeLine: 132, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!499 = !DISubroutineType(types: !500)
!500 = !{!35, !461, !35, !3}
!501 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt6atomicIbE21compare_exchange_weakERbbSt12memory_orderS2_", scope: !314, file: !29, line: 137, type: !502, scopeLine: 137, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!502 = !DISubroutineType(types: !503)
!503 = !{!35, !447, !504, !35, !3, !3}
!504 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !35, size: 64)
!505 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt6atomicIbE21compare_exchange_weakERbbSt12memory_orderS2_", scope: !314, file: !29, line: 142, type: !506, scopeLine: 142, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!506 = !DISubroutineType(types: !507)
!507 = !{!35, !461, !504, !35, !3, !3}
!508 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt6atomicIbE21compare_exchange_weakERbbSt12memory_order", scope: !314, file: !29, line: 147, type: !509, scopeLine: 147, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!509 = !DISubroutineType(types: !510)
!510 = !{!35, !447, !504, !35, !3}
!511 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt6atomicIbE21compare_exchange_weakERbbSt12memory_order", scope: !314, file: !29, line: 152, type: !512, scopeLine: 152, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!512 = !DISubroutineType(types: !513)
!513 = !{!35, !461, !504, !35, !3}
!514 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt6atomicIbE23compare_exchange_strongERbbSt12memory_orderS2_", scope: !314, file: !29, line: 157, type: !502, scopeLine: 157, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!515 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt6atomicIbE23compare_exchange_strongERbbSt12memory_orderS2_", scope: !314, file: !29, line: 162, type: !506, scopeLine: 162, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!516 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt6atomicIbE23compare_exchange_strongERbbSt12memory_order", scope: !314, file: !29, line: 167, type: !509, scopeLine: 167, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!517 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt6atomicIbE23compare_exchange_strongERbbSt12memory_order", scope: !314, file: !29, line: 172, type: !512, scopeLine: 172, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!518 = !DISubprogram(name: "wait", linkageName: "_ZNKSt6atomicIbE4waitEbSt12memory_order", scope: !314, file: !29, line: 178, type: !519, scopeLine: 178, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!519 = !DISubroutineType(types: !520)
!520 = !{null, !475, !35, !3}
!521 = !DISubprogram(name: "notify_one", linkageName: "_ZNSt6atomicIbE10notify_oneEv", scope: !314, file: !29, line: 184, type: !445, scopeLine: 184, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!522 = !DISubprogram(name: "notify_all", linkageName: "_ZNSt6atomicIbE10notify_allEv", scope: !314, file: !29, line: 188, type: !445, scopeLine: 188, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!523 = !{!524}
!524 = !DITemplateTypeParameter(name: "_Tp", type: !35)
!525 = !DIDerivedType(tag: DW_TAG_member, name: "plain", scope: !25, file: !1, line: 2, baseType: !6, size: 32, offset: 128)
!526 = !DIDerivedType(tag: DW_TAG_member, name: "d", scope: !25, file: !1, line: 2, baseType: !527, size: 64, offset: 192)
!527 = !DIBasicType(name: "double", size: 64, encoding: DW_ATE_float)
!528 = !DIDerivedType(tag: DW_TAG_member, name: "ad", scope: !25, file: !1, line: 2, baseType: !529, size: 64, offset: 256)
!529 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "atomic<double>", scope: !5, file: !29, line: 1647, size: 64, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !530, templateParams: !661, identifier: "_ZTSSt6atomicIdE")
!530 = !{!531, !643, !647, !650, !658}
!531 = !DIDerivedType(tag: DW_TAG_inheritance, scope: !529, baseType: !532, extraData: i32 0)
!532 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "__atomic_float<double>", scope: !5, file: !4, line: 1300, size: 64, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !533, templateParams: !641, identifier: "_ZTSSt14__atomic_floatIdE")
!533 = !{!534, !538, !539, !540, !544, !547, !552, !556, !561, !564, !567, !572, !576, !579, !582, !585, !588, !591, !594, !597, !600, !604, !607, !608, !609, !612, !615, !616, !617, !620, !623, !624, !628, !631, !632, !633, !636, !639, !640}
!534 = !DIDerivedType(tag: DW_TAG_variable, name: "_S_alignment", scope: !532, file: !4, line: 1304, baseType: !535, flags: DIFlagStaticMember, extraData: i64 8)
!535 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !536)
!536 = !DIDerivedType(tag: DW_TAG_typedef, name: "size_t", scope: !5, file: !94, line: 338, baseType: !537)
!537 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!538 = !DIDerivedType(tag: DW_TAG_variable, name: "is_always_lock_free", scope: !532, file: !4, line: 1310, baseType: !34, flags: DIFlagStaticMember)
!539 = !DIDerivedType(tag: DW_TAG_member, name: "_M_fp", scope: !532, file: !4, line: 1510, baseType: !527, size: 64, align: 64, flags: DIFlagPrivate)
!540 = !DISubprogram(name: "__atomic_float", scope: !532, file: !4, line: 1313, type: !541, scopeLine: 1313, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!541 = !DISubroutineType(types: !542)
!542 = !{null, !543}
!543 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !532, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!544 = !DISubprogram(name: "__atomic_float", scope: !532, file: !4, line: 1316, type: !545, scopeLine: 1316, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!545 = !DISubroutineType(types: !546)
!546 = !{null, !543, !527}
!547 = !DISubprogram(name: "__atomic_float", scope: !532, file: !4, line: 1322, type: !548, scopeLine: 1322, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!548 = !DISubroutineType(types: !549)
!549 = !{null, !543, !550}
!550 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !551, size: 64)
!551 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !532)
!552 = !DISubprogram(name: "operator=", linkageName: "_ZNSt14__atomic_floatIdEaSERKS0_", scope: !532, file: !4, line: 1323, type: !553, scopeLine: 1323, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!553 = !DISubroutineType(types: !554)
!554 = !{!555, !543, !550}
!555 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !532, size: 64)
!556 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt14__atomic_floatIdEaSERKS0_", scope: !532, file: !4, line: 1324, type: !557, scopeLine: 1324, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!557 = !DISubroutineType(types: !558)
!558 = !{!555, !559, !550}
!559 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !560, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!560 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !532)
!561 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt14__atomic_floatIdEaSEd", scope: !532, file: !4, line: 1327, type: !562, scopeLine: 1327, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!562 = !DISubroutineType(types: !563)
!563 = !{!527, !559, !527}
!564 = !DISubprogram(name: "operator=", linkageName: "_ZNSt14__atomic_floatIdEaSEd", scope: !532, file: !4, line: 1334, type: !565, scopeLine: 1334, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!565 = !DISubroutineType(types: !566)
!566 = !{!527, !543, !527}
!567 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNVKSt14__atomic_floatIdE12is_lock_freeEv", scope: !532, file: !4, line: 1341, type: !568, scopeLine: 1341, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!568 = !DISubroutineType(types: !569)
!569 = !{!35, !570}
!570 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !571, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!571 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !560)
!572 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNKSt14__atomic_floatIdE12is_lock_freeEv", scope: !532, file: !4, line: 1345, type: !573, scopeLine: 1345, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!573 = !DISubroutineType(types: !574)
!574 = !{!35, !575}
!575 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !551, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!576 = !DISubprogram(name: "store", linkageName: "_ZNVSt14__atomic_floatIdE5storeEdSt12memory_order", scope: !532, file: !4, line: 1349, type: !577, scopeLine: 1349, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!577 = !DISubroutineType(types: !578)
!578 = !{null, !559, !527, !3}
!579 = !DISubprogram(name: "store", linkageName: "_ZNSt14__atomic_floatIdE5storeEdSt12memory_order", scope: !532, file: !4, line: 1353, type: !580, scopeLine: 1353, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!580 = !DISubroutineType(types: !581)
!581 = !{null, !543, !527, !3}
!582 = !DISubprogram(name: "load", linkageName: "_ZNVKSt14__atomic_floatIdE4loadESt12memory_order", scope: !532, file: !4, line: 1357, type: !583, scopeLine: 1357, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!583 = !DISubroutineType(types: !584)
!584 = !{!527, !570, !3}
!585 = !DISubprogram(name: "load", linkageName: "_ZNKSt14__atomic_floatIdE4loadESt12memory_order", scope: !532, file: !4, line: 1361, type: !586, scopeLine: 1361, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!586 = !DISubroutineType(types: !587)
!587 = !{!527, !575, !3}
!588 = !DISubprogram(name: "operator double", linkageName: "_ZNVKSt14__atomic_floatIdEcvdEv", scope: !532, file: !4, line: 1364, type: !589, scopeLine: 1364, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!589 = !DISubroutineType(types: !590)
!590 = !{!527, !570}
!591 = !DISubprogram(name: "operator double", linkageName: "_ZNKSt14__atomic_floatIdEcvdEv", scope: !532, file: !4, line: 1365, type: !592, scopeLine: 1365, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!592 = !DISubroutineType(types: !593)
!593 = !{!527, !575}
!594 = !DISubprogram(name: "exchange", linkageName: "_ZNVSt14__atomic_floatIdE8exchangeEdSt12memory_order", scope: !532, file: !4, line: 1368, type: !595, scopeLine: 1368, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!595 = !DISubroutineType(types: !596)
!596 = !{!527, !559, !527, !3}
!597 = !DISubprogram(name: "exchange", linkageName: "_ZNSt14__atomic_floatIdE8exchangeEdSt12memory_order", scope: !532, file: !4, line: 1373, type: !598, scopeLine: 1373, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!598 = !DISubroutineType(types: !599)
!599 = !{!527, !543, !527, !3}
!600 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt14__atomic_floatIdE21compare_exchange_weakERddSt12memory_orderS2_", scope: !532, file: !4, line: 1378, type: !601, scopeLine: 1378, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!601 = !DISubroutineType(types: !602)
!602 = !{!35, !543, !603, !527, !3, !3}
!603 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !527, size: 64)
!604 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt14__atomic_floatIdE21compare_exchange_weakERddSt12memory_orderS2_", scope: !532, file: !4, line: 1388, type: !605, scopeLine: 1388, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!605 = !DISubroutineType(types: !606)
!606 = !{!35, !559, !603, !527, !3, !3}
!607 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt14__atomic_floatIdE23compare_exchange_strongERddSt12memory_orderS2_", scope: !532, file: !4, line: 1398, type: !601, scopeLine: 1398, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!608 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt14__atomic_floatIdE23compare_exchange_strongERddSt12memory_orderS2_", scope: !532, file: !4, line: 1408, type: !605, scopeLine: 1408, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!609 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt14__atomic_floatIdE21compare_exchange_weakERddSt12memory_order", scope: !532, file: !4, line: 1418, type: !610, scopeLine: 1418, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!610 = !DISubroutineType(types: !611)
!611 = !{!35, !543, !603, !527, !3}
!612 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt14__atomic_floatIdE21compare_exchange_weakERddSt12memory_order", scope: !532, file: !4, line: 1427, type: !613, scopeLine: 1427, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!613 = !DISubroutineType(types: !614)
!614 = !{!35, !559, !603, !527, !3}
!615 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt14__atomic_floatIdE23compare_exchange_strongERddSt12memory_order", scope: !532, file: !4, line: 1436, type: !610, scopeLine: 1436, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!616 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt14__atomic_floatIdE23compare_exchange_strongERddSt12memory_order", scope: !532, file: !4, line: 1445, type: !613, scopeLine: 1445, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!617 = !DISubprogram(name: "wait", linkageName: "_ZNKSt14__atomic_floatIdE4waitEdSt12memory_order", scope: !532, file: !4, line: 1455, type: !618, scopeLine: 1455, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!618 = !DISubroutineType(types: !619)
!619 = !{null, !575, !527, !3}
!620 = !DISubprogram(name: "notify_one", linkageName: "_ZNKSt14__atomic_floatIdE10notify_oneEv", scope: !532, file: !4, line: 1461, type: !621, scopeLine: 1461, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!621 = !DISubroutineType(types: !622)
!622 = !{null, !575}
!623 = !DISubprogram(name: "notify_all", linkageName: "_ZNKSt14__atomic_floatIdE10notify_allEv", scope: !532, file: !4, line: 1467, type: !621, scopeLine: 1467, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!624 = !DISubprogram(name: "fetch_add", linkageName: "_ZNSt14__atomic_floatIdE9fetch_addEdSt12memory_order", scope: !532, file: !4, line: 1474, type: !625, scopeLine: 1474, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!625 = !DISubroutineType(types: !626)
!626 = !{!627, !543, !627, !3}
!627 = !DIDerivedType(tag: DW_TAG_typedef, name: "value_type", scope: !532, file: !4, line: 1307, baseType: !527)
!628 = !DISubprogram(name: "fetch_add", linkageName: "_ZNVSt14__atomic_floatIdE9fetch_addEdSt12memory_order", scope: !532, file: !4, line: 1479, type: !629, scopeLine: 1479, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!629 = !DISubroutineType(types: !630)
!630 = !{!627, !559, !627, !3}
!631 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNSt14__atomic_floatIdE9fetch_subEdSt12memory_order", scope: !532, file: !4, line: 1484, type: !625, scopeLine: 1484, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!632 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNVSt14__atomic_floatIdE9fetch_subEdSt12memory_order", scope: !532, file: !4, line: 1489, type: !629, scopeLine: 1489, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!633 = !DISubprogram(name: "operator+=", linkageName: "_ZNSt14__atomic_floatIdEpLEd", scope: !532, file: !4, line: 1494, type: !634, scopeLine: 1494, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!634 = !DISubroutineType(types: !635)
!635 = !{!627, !543, !627}
!636 = !DISubprogram(name: "operator+=", linkageName: "_ZNVSt14__atomic_floatIdEpLEd", scope: !532, file: !4, line: 1498, type: !637, scopeLine: 1498, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!637 = !DISubroutineType(types: !638)
!638 = !{!627, !559, !627}
!639 = !DISubprogram(name: "operator-=", linkageName: "_ZNSt14__atomic_floatIdEmIEd", scope: !532, file: !4, line: 1502, type: !634, scopeLine: 1502, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!640 = !DISubprogram(name: "operator-=", linkageName: "_ZNVSt14__atomic_floatIdEmIEd", scope: !532, file: !4, line: 1506, type: !637, scopeLine: 1506, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!641 = !{!642}
!642 = !DITemplateTypeParameter(name: "_Fp", type: !527)
!643 = !DISubprogram(name: "atomic", scope: !529, file: !29, line: 1649, type: !644, scopeLine: 1649, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!644 = !DISubroutineType(types: !645)
!645 = !{null, !646}
!646 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !529, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!647 = !DISubprogram(name: "atomic", scope: !529, file: !29, line: 1652, type: !648, scopeLine: 1652, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!648 = !DISubroutineType(types: !649)
!649 = !{null, !646, !527}
!650 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt6atomicIdEaSERKS0_", scope: !529, file: !29, line: 1655, type: !651, scopeLine: 1655, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!651 = !DISubroutineType(types: !652)
!652 = !{!653, !654, !656}
!653 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !529, size: 64)
!654 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !655, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!655 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !529)
!656 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !657, size: 64)
!657 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !529)
!658 = !DISubprogram(name: "operator=", linkageName: "_ZNSt6atomicIdEaSERKS0_", scope: !529, file: !29, line: 1656, type: !659, scopeLine: 1656, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!659 = !DISubroutineType(types: !660)
!660 = !{!653, !646, !656}
!661 = !{!662}
!662 = !DITemplateTypeParameter(name: "_Tp", type: !527)
!663 = !DISubprogram(name: "Node", scope: !25, file: !1, line: 3, type: !664, scopeLine: 3, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!664 = !DISubroutineType(types: !665)
!665 = !{null, !666, !24}
!666 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !25, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!667 = !DISubprogram(name: "_S_type_size", linkageName: "_ZNSt13__atomic_baseIP4NodeE12_S_type_sizeEl", scope: !20, file: !4, line: 690, type: !668, scopeLine: 690, flags: DIFlagPrivate | DIFlagPrototyped | DIFlagStaticMember, spFlags: DISPFlagOptimized)
!668 = !DISubroutineType(types: !669)
!669 = !{!93, !93}
!670 = !DISubprogram(name: "__atomic_base", scope: !20, file: !4, line: 694, type: !671, scopeLine: 694, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!671 = !DISubroutineType(types: !672)
!672 = !{null, !673}
!673 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !20, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!674 = !DISubprogram(name: "~__atomic_base", scope: !20, file: !4, line: 695, type: !671, scopeLine: 695, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!675 = !DISubprogram(name: "__atomic_base", scope: !20, file: !4, line: 696, type: !676, scopeLine: 696, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!676 = !DISubroutineType(types: !677)
!677 = !{null, !673, !678}
!678 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !679, size: 64)
!679 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !20)
!680 = !DISubprogram(name: "operator=", linkageName: "_ZNSt13__atomic_baseIP4NodeEaSERKS2_", scope: !20, file: !4, line: 697, type: !681, scopeLine: 697, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!681 = !DISubroutineType(types: !682)
!682 = !{!683, !673, !678}
!683 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !20, size: 64)
!684 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt13__atomic_baseIP4NodeEaSERKS2_", scope: !20, file: !4, line: 698, type: !685, scopeLine: 698, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!685 = !DISubroutineType(types: !686)
!686 = !{!683, !687, !678}
!687 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !688, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!688 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !20)
!689 = !DISubprogram(name: "__atomic_base", scope: !20, file: !4, line: 701, type: !690, scopeLine: 701, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!690 = !DISubroutineType(types: !691)
!691 = !{null, !673, !23}
!692 = !DISubprogram(name: "operator Node *", linkageName: "_ZNKSt13__atomic_baseIP4NodeEcvS1_Ev", scope: !20, file: !4, line: 703, type: !693, scopeLine: 703, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!693 = !DISubroutineType(types: !694)
!694 = !{!23, !695}
!695 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !679, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!696 = !DISubprogram(name: "operator Node *", linkageName: "_ZNVKSt13__atomic_baseIP4NodeEcvS1_Ev", scope: !20, file: !4, line: 706, type: !697, scopeLine: 706, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!697 = !DISubroutineType(types: !698)
!698 = !{!23, !699}
!699 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !700, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!700 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !688)
!701 = !DISubprogram(name: "operator=", linkageName: "_ZNSt13__atomic_baseIP4NodeEaSES1_", scope: !20, file: !4, line: 710, type: !702, scopeLine: 710, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!702 = !DISubroutineType(types: !703)
!703 = !{!23, !673, !23}
!704 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt13__atomic_baseIP4NodeEaSES1_", scope: !20, file: !4, line: 717, type: !705, scopeLine: 717, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!705 = !DISubroutineType(types: !706)
!706 = !{!23, !687, !23}
!707 = !DISubprogram(name: "operator++", linkageName: "_ZNSt13__atomic_baseIP4NodeEppEi", scope: !20, file: !4, line: 724, type: !708, scopeLine: 724, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!708 = !DISubroutineType(types: !709)
!709 = !{!23, !673, !6}
!710 = !DISubprogram(name: "operator++", linkageName: "_ZNVSt13__atomic_baseIP4NodeEppEi", scope: !20, file: !4, line: 728, type: !711, scopeLine: 728, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!711 = !DISubroutineType(types: !712)
!712 = !{!23, !687, !6}
!713 = !DISubprogram(name: "operator--", linkageName: "_ZNSt13__atomic_baseIP4NodeEmmEi", scope: !20, file: !4, line: 732, type: !708, scopeLine: 732, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!714 = !DISubprogram(name: "operator--", linkageName: "_ZNVSt13__atomic_baseIP4NodeEmmEi", scope: !20, file: !4, line: 736, type: !711, scopeLine: 736, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!715 = !DISubprogram(name: "operator++", linkageName: "_ZNSt13__atomic_baseIP4NodeEppEv", scope: !20, file: !4, line: 740, type: !716, scopeLine: 740, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!716 = !DISubroutineType(types: !717)
!717 = !{!23, !673}
!718 = !DISubprogram(name: "operator++", linkageName: "_ZNVSt13__atomic_baseIP4NodeEppEv", scope: !20, file: !4, line: 745, type: !719, scopeLine: 745, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!719 = !DISubroutineType(types: !720)
!720 = !{!23, !687}
!721 = !DISubprogram(name: "operator--", linkageName: "_ZNSt13__atomic_baseIP4NodeEmmEv", scope: !20, file: !4, line: 750, type: !716, scopeLine: 750, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!722 = !DISubprogram(name: "operator--", linkageName: "_ZNVSt13__atomic_baseIP4NodeEmmEv", scope: !20, file: !4, line: 755, type: !719, scopeLine: 755, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!723 = !DISubprogram(name: "operator+=", linkageName: "_ZNSt13__atomic_baseIP4NodeEpLEl", scope: !20, file: !4, line: 760, type: !724, scopeLine: 760, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!724 = !DISubroutineType(types: !725)
!725 = !{!23, !673, !93}
!726 = !DISubprogram(name: "operator+=", linkageName: "_ZNVSt13__atomic_baseIP4NodeEpLEl", scope: !20, file: !4, line: 765, type: !727, scopeLine: 765, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!727 = !DISubroutineType(types: !728)
!728 = !{!23, !687, !93}
!729 = !DISubprogram(name: "operator-=", linkageName: "_ZNSt13__atomic_baseIP4NodeEmIEl", scope: !20, file: !4, line: 770, type: !724, scopeLine: 770, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!730 = !DISubprogram(name: "operator-=", linkageName: "_ZNVSt13__atomic_baseIP4NodeEmIEl", scope: !20, file: !4, line: 775, type: !727, scopeLine: 775, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!731 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNKSt13__atomic_baseIP4NodeE12is_lock_freeEv", scope: !20, file: !4, line: 780, type: !732, scopeLine: 780, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!732 = !DISubroutineType(types: !733)
!733 = !{!35, !695}
!734 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNVKSt13__atomic_baseIP4NodeE12is_lock_freeEv", scope: !20, file: !4, line: 788, type: !735, scopeLine: 788, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!735 = !DISubroutineType(types: !736)
!736 = !{!35, !699}
!737 = !DISubprogram(name: "store", linkageName: "_ZNSt13__atomic_baseIP4NodeE5storeES1_St12memory_order", scope: !20, file: !4, line: 796, type: !738, scopeLine: 796, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!738 = !DISubroutineType(types: !739)
!739 = !{null, !673, !23, !3}
!740 = !DISubprogram(name: "store", linkageName: "_ZNVSt13__atomic_baseIP4NodeE5storeES1_St12memory_order", scope: !20, file: !4, line: 810, type: !741, scopeLine: 810, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!741 = !DISubroutineType(types: !742)
!742 = !{null, !687, !23, !3}
!743 = !DISubprogram(name: "load", linkageName: "_ZNKSt13__atomic_baseIP4NodeE4loadESt12memory_order", scope: !20, file: !4, line: 823, type: !744, scopeLine: 823, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!744 = !DISubroutineType(types: !745)
!745 = !{!23, !695, !3}
!746 = !DISubprogram(name: "load", linkageName: "_ZNVKSt13__atomic_baseIP4NodeE4loadESt12memory_order", scope: !20, file: !4, line: 834, type: !747, scopeLine: 834, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!747 = !DISubroutineType(types: !748)
!748 = !{!23, !699, !3}
!749 = !DISubprogram(name: "exchange", linkageName: "_ZNSt13__atomic_baseIP4NodeE8exchangeES1_St12memory_order", scope: !20, file: !4, line: 845, type: !750, scopeLine: 845, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!750 = !DISubroutineType(types: !751)
!751 = !{!23, !673, !23, !3}
!752 = !DISubprogram(name: "exchange", linkageName: "_ZNVSt13__atomic_baseIP4NodeE8exchangeES1_St12memory_order", scope: !20, file: !4, line: 853, type: !753, scopeLine: 853, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!753 = !DISubroutineType(types: !754)
!754 = !{!23, !687, !23, !3}
!755 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt13__atomic_baseIP4NodeE21compare_exchange_weakERS1_S1_St12memory_orderS4_", scope: !20, file: !4, line: 860, type: !756, scopeLine: 860, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!756 = !DISubroutineType(types: !757)
!757 = !{!35, !673, !758, !23, !3, !3}
!758 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !23, size: 64)
!759 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt13__atomic_baseIP4NodeE21compare_exchange_weakERS1_S1_St12memory_orderS4_", scope: !20, file: !4, line: 871, type: !760, scopeLine: 871, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!760 = !DISubroutineType(types: !761)
!761 = !{!35, !687, !758, !23, !3, !3}
!762 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt13__atomic_baseIP4NodeE23compare_exchange_strongERS1_S1_St12memory_orderS4_", scope: !20, file: !4, line: 882, type: !756, scopeLine: 882, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!763 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt13__atomic_baseIP4NodeE23compare_exchange_strongERS1_S1_St12memory_orderS4_", scope: !20, file: !4, line: 893, type: !760, scopeLine: 893, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!764 = !DISubprogram(name: "wait", linkageName: "_ZNKSt13__atomic_baseIP4NodeE4waitES1_St12memory_order", scope: !20, file: !4, line: 905, type: !765, scopeLine: 905, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!765 = !DISubroutineType(types: !766)
!766 = !{null, !695, !23, !3}
!767 = !DISubprogram(name: "notify_one", linkageName: "_ZNKSt13__atomic_baseIP4NodeE10notify_oneEv", scope: !20, file: !4, line: 916, type: !768, scopeLine: 916, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!768 = !DISubroutineType(types: !769)
!769 = !{null, !695}
!770 = !DISubprogram(name: "notify_all", linkageName: "_ZNKSt13__atomic_baseIP4NodeE10notify_allEv", scope: !20, file: !4, line: 922, type: !768, scopeLine: 922, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!771 = !DISubprogram(name: "fetch_add", linkageName: "_ZNSt13__atomic_baseIP4NodeE9fetch_addElSt12memory_order", scope: !20, file: !4, line: 929, type: !772, scopeLine: 929, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!772 = !DISubroutineType(types: !773)
!773 = !{!23, !673, !93, !3}
!774 = !DISubprogram(name: "fetch_add", linkageName: "_ZNVSt13__atomic_baseIP4NodeE9fetch_addElSt12memory_order", scope: !20, file: !4, line: 934, type: !775, scopeLine: 934, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!775 = !DISubroutineType(types: !776)
!776 = !{!23, !687, !93, !3}
!777 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNSt13__atomic_baseIP4NodeE9fetch_subElSt12memory_order", scope: !20, file: !4, line: 939, type: !772, scopeLine: 939, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!778 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNVSt13__atomic_baseIP4NodeE9fetch_subElSt12memory_order", scope: !20, file: !4, line: 944, type: !775, scopeLine: 944, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!779 = !{!780}
!780 = !DITemplateTypeParameter(name: "_ITp", type: !24)
!781 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "atomic<P>", scope: !5, file: !29, line: 199, size: 128, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !782, templateParams: !870, identifier: "_ZTSSt6atomicI1PE")
!782 = !{!783, !784, !785, !786, !787, !791, !792, !797, !801, !806, !809, !813, !818, !821, !824, !827, !830, !833, !836, !839, !842, !845, !848, !852, !855, !858, !861, !862, !863, !864, !865, !868, !869}
!783 = !DIDerivedType(tag: DW_TAG_variable, name: "_S_min_alignment", scope: !781, file: !29, line: 205, baseType: !163, flags: DIFlagPrivate | DIFlagStaticMember, extraData: i32 16)
!784 = !DIDerivedType(tag: DW_TAG_variable, name: "_S_alignment", scope: !781, file: !29, line: 209, baseType: !163, flags: DIFlagPrivate | DIFlagStaticMember, extraData: i32 16)
!785 = !DIDerivedType(tag: DW_TAG_member, name: "_M_i", scope: !781, file: !29, line: 212, baseType: !15, size: 128, align: 128, flags: DIFlagPrivate)
!786 = !DIDerivedType(tag: DW_TAG_variable, name: "is_always_lock_free", scope: !781, file: !29, line: 287, baseType: !34, flags: DIFlagStaticMember)
!787 = !DISubprogram(name: "atomic", scope: !781, file: !29, line: 231, type: !788, scopeLine: 231, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!788 = !DISubroutineType(types: !789)
!789 = !{null, !790}
!790 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !781, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!791 = !DISubprogram(name: "~atomic", scope: !781, file: !29, line: 239, type: !788, scopeLine: 239, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!792 = !DISubprogram(name: "atomic", scope: !781, file: !29, line: 240, type: !793, scopeLine: 240, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!793 = !DISubroutineType(types: !794)
!794 = !{null, !790, !795}
!795 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !796, size: 64)
!796 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !781)
!797 = !DISubprogram(name: "operator=", linkageName: "_ZNSt6atomicI1PEaSERKS1_", scope: !781, file: !29, line: 241, type: !798, scopeLine: 241, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!798 = !DISubroutineType(types: !799)
!799 = !{!800, !790, !795}
!800 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !781, size: 64)
!801 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt6atomicI1PEaSERKS1_", scope: !781, file: !29, line: 242, type: !802, scopeLine: 242, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!802 = !DISubroutineType(types: !803)
!803 = !{!800, !804, !795}
!804 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !805, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!805 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !781)
!806 = !DISubprogram(name: "atomic", scope: !781, file: !29, line: 246, type: !807, scopeLine: 246, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!807 = !DISubroutineType(types: !808)
!808 = !{null, !790, !15}
!809 = !DISubprogram(name: "operator P", linkageName: "_ZNKSt6atomicI1PEcvS0_Ev", scope: !781, file: !29, line: 256, type: !810, scopeLine: 256, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!810 = !DISubroutineType(types: !811)
!811 = !{!15, !812}
!812 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !796, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!813 = !DISubprogram(name: "operator P", linkageName: "_ZNVKSt6atomicI1PEcvS0_Ev", scope: !781, file: !29, line: 259, type: !814, scopeLine: 259, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!814 = !DISubroutineType(types: !815)
!815 = !{!15, !816}
!816 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !817, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!817 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !805)
!818 = !DISubprogram(name: "operator=", linkageName: "_ZNSt6atomicI1PEaSES0_", scope: !781, file: !29, line: 263, type: !819, scopeLine: 263, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!819 = !DISubroutineType(types: !820)
!820 = !{!15, !790, !15}
!821 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt6atomicI1PEaSES0_", scope: !781, file: !29, line: 267, type: !822, scopeLine: 267, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!822 = !DISubroutineType(types: !823)
!823 = !{!15, !804, !15}
!824 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNKSt6atomicI1PE12is_lock_freeEv", scope: !781, file: !29, line: 271, type: !825, scopeLine: 271, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!825 = !DISubroutineType(types: !826)
!826 = !{!35, !812}
!827 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNVKSt6atomicI1PE12is_lock_freeEv", scope: !781, file: !29, line: 279, type: !828, scopeLine: 279, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!828 = !DISubroutineType(types: !829)
!829 = !{!35, !816}
!830 = !DISubprogram(name: "store", linkageName: "_ZNSt6atomicI1PE5storeES0_St12memory_order", scope: !781, file: !29, line: 292, type: !831, scopeLine: 292, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!831 = !DISubroutineType(types: !832)
!832 = !{null, !790, !15, !3}
!833 = !DISubprogram(name: "store", linkageName: "_ZNVSt6atomicI1PE5storeES0_St12memory_order", scope: !781, file: !29, line: 300, type: !834, scopeLine: 300, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!834 = !DISubroutineType(types: !835)
!835 = !{null, !804, !15, !3}
!836 = !DISubprogram(name: "load", linkageName: "_ZNKSt6atomicI1PE4loadESt12memory_order", scope: !781, file: !29, line: 308, type: !837, scopeLine: 308, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!837 = !DISubroutineType(types: !838)
!838 = !{!15, !812, !3}
!839 = !DISubprogram(name: "load", linkageName: "_ZNVKSt6atomicI1PE4loadESt12memory_order", scope: !781, file: !29, line: 317, type: !840, scopeLine: 317, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!840 = !DISubroutineType(types: !841)
!841 = !{!15, !816, !3}
!842 = !DISubprogram(name: "exchange", linkageName: "_ZNSt6atomicI1PE8exchangeES0_St12memory_order", scope: !781, file: !29, line: 326, type: !843, scopeLine: 326, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!843 = !DISubroutineType(types: !844)
!844 = !{!15, !790, !15, !3}
!845 = !DISubprogram(name: "exchange", linkageName: "_ZNVSt6atomicI1PE8exchangeES0_St12memory_order", scope: !781, file: !29, line: 337, type: !846, scopeLine: 337, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!846 = !DISubroutineType(types: !847)
!847 = !{!15, !804, !15, !3}
!848 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt6atomicI1PE21compare_exchange_weakERS0_S0_St12memory_orderS3_", scope: !781, file: !29, line: 349, type: !849, scopeLine: 349, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!849 = !DISubroutineType(types: !850)
!850 = !{!35, !790, !851, !15, !3, !3}
!851 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !15, size: 64)
!852 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt6atomicI1PE21compare_exchange_weakERS0_S0_St12memory_orderS3_", scope: !781, file: !29, line: 357, type: !853, scopeLine: 357, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!853 = !DISubroutineType(types: !854)
!854 = !{!35, !804, !851, !15, !3, !3}
!855 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt6atomicI1PE21compare_exchange_weakERS0_S0_St12memory_order", scope: !781, file: !29, line: 365, type: !856, scopeLine: 365, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!856 = !DISubroutineType(types: !857)
!857 = !{!35, !790, !851, !15, !3}
!858 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt6atomicI1PE21compare_exchange_weakERS0_S0_St12memory_order", scope: !781, file: !29, line: 371, type: !859, scopeLine: 371, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!859 = !DISubroutineType(types: !860)
!860 = !{!35, !804, !851, !15, !3}
!861 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt6atomicI1PE23compare_exchange_strongERS0_S0_St12memory_orderS3_", scope: !781, file: !29, line: 377, type: !849, scopeLine: 377, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!862 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt6atomicI1PE23compare_exchange_strongERS0_S0_St12memory_orderS3_", scope: !781, file: !29, line: 385, type: !853, scopeLine: 385, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!863 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt6atomicI1PE23compare_exchange_strongERS0_S0_St12memory_order", scope: !781, file: !29, line: 393, type: !856, scopeLine: 393, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!864 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt6atomicI1PE23compare_exchange_strongERS0_S0_St12memory_order", scope: !781, file: !29, line: 399, type: !859, scopeLine: 399, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!865 = !DISubprogram(name: "wait", linkageName: "_ZNKSt6atomicI1PE4waitES0_St12memory_order", scope: !781, file: !29, line: 406, type: !866, scopeLine: 406, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!866 = !DISubroutineType(types: !867)
!867 = !{null, !812, !15, !3}
!868 = !DISubprogram(name: "notify_one", linkageName: "_ZNSt6atomicI1PE10notify_oneEv", scope: !781, file: !29, line: 415, type: !788, scopeLine: 415, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!869 = !DISubprogram(name: "notify_all", linkageName: "_ZNSt6atomicI1PE10notify_allEv", scope: !781, file: !29, line: 419, type: !788, scopeLine: 419, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!870 = !{!871}
!871 = !DITemplateTypeParameter(name: "_Tp", type: !15)
!872 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "__atomic_base<long>", scope: !5, file: !4, line: 338, size: 64, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !873, templateParams: !996, identifier: "_ZTSSt13__atomic_baseIlE")
!873 = !{!874, !875, !877, !881, !882, !887, !891, !896, !899, !903, !908, !911, !914, !917, !920, !921, !922, !925, !928, !929, !930, !931, !932, !933, !934, !935, !936, !937, !938, !939, !940, !943, !946, !949, !952, !955, !958, !961, !964, !968, !971, !974, !977, !978, !979, !980, !981, !984, !985, !986, !987, !988, !989, !990, !991, !992, !993, !994, !995}
!874 = !DIDerivedType(tag: DW_TAG_variable, name: "_S_alignment", scope: !872, file: !4, line: 346, baseType: !163, flags: DIFlagPrivate | DIFlagStaticMember, extraData: i32 8)
!875 = !DIDerivedType(tag: DW_TAG_member, name: "_M_i", scope: !872, file: !4, line: 349, baseType: !876, size: 64, align: 64, flags: DIFlagPrivate)
!876 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int_type", scope: !872, file: !4, line: 344, baseType: !18, flags: DIFlagPrivate)
!877 = !DISubprogram(name: "__atomic_base", scope: !872, file: !4, line: 352, type: !878, scopeLine: 352, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!878 = !DISubroutineType(types: !879)
!879 = !{null, !880}
!880 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !872, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!881 = !DISubprogram(name: "~__atomic_base", scope: !872, file: !4, line: 353, type: !878, scopeLine: 353, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!882 = !DISubprogram(name: "__atomic_base", scope: !872, file: !4, line: 354, type: !883, scopeLine: 354, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!883 = !DISubroutineType(types: !884)
!884 = !{null, !880, !885}
!885 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !886, size: 64)
!886 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !872)
!887 = !DISubprogram(name: "operator=", linkageName: "_ZNSt13__atomic_baseIlEaSERKS0_", scope: !872, file: !4, line: 355, type: !888, scopeLine: 355, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!888 = !DISubroutineType(types: !889)
!889 = !{!890, !880, !885}
!890 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !872, size: 64)
!891 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt13__atomic_baseIlEaSERKS0_", scope: !872, file: !4, line: 356, type: !892, scopeLine: 356, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!892 = !DISubroutineType(types: !893)
!893 = !{!890, !894, !885}
!894 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !895, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!895 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !872)
!896 = !DISubprogram(name: "__atomic_base", scope: !872, file: !4, line: 358, type: !897, scopeLine: 358, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!897 = !DISubroutineType(types: !898)
!898 = !{null, !880, !876}
!899 = !DISubprogram(name: "operator long", linkageName: "_ZNKSt13__atomic_baseIlEcvlEv", scope: !872, file: !4, line: 360, type: !900, scopeLine: 360, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!900 = !DISubroutineType(types: !901)
!901 = !{!876, !902}
!902 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !886, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!903 = !DISubprogram(name: "operator long", linkageName: "_ZNVKSt13__atomic_baseIlEcvlEv", scope: !872, file: !4, line: 363, type: !904, scopeLine: 363, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!904 = !DISubroutineType(types: !905)
!905 = !{!876, !906}
!906 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !907, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!907 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !895)
!908 = !DISubprogram(name: "operator=", linkageName: "_ZNSt13__atomic_baseIlEaSEl", scope: !872, file: !4, line: 367, type: !909, scopeLine: 367, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!909 = !DISubroutineType(types: !910)
!910 = !{!876, !880, !876}
!911 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt13__atomic_baseIlEaSEl", scope: !872, file: !4, line: 374, type: !912, scopeLine: 374, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!912 = !DISubroutineType(types: !913)
!913 = !{!876, !894, !876}
!914 = !DISubprogram(name: "operator++", linkageName: "_ZNSt13__atomic_baseIlEppEi", scope: !872, file: !4, line: 381, type: !915, scopeLine: 381, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!915 = !DISubroutineType(types: !916)
!916 = !{!876, !880, !6}
!917 = !DISubprogram(name: "operator++", linkageName: "_ZNVSt13__atomic_baseIlEppEi", scope: !872, file: !4, line: 385, type: !918, scopeLine: 385, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!918 = !DISubroutineType(types: !919)
!919 = !{!876, !894, !6}
!920 = !DISubprogram(name: "operator--", linkageName: "_ZNSt13__atomic_baseIlEmmEi", scope: !872, file: !4, line: 389, type: !915, scopeLine: 389, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!921 = !DISubprogram(name: "operator--", linkageName: "_ZNVSt13__atomic_baseIlEmmEi", scope: !872, file: !4, line: 393, type: !918, scopeLine: 393, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!922 = !DISubprogram(name: "operator++", linkageName: "_ZNSt13__atomic_baseIlEppEv", scope: !872, file: !4, line: 397, type: !923, scopeLine: 397, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!923 = !DISubroutineType(types: !924)
!924 = !{!876, !880}
!925 = !DISubprogram(name: "operator++", linkageName: "_ZNVSt13__atomic_baseIlEppEv", scope: !872, file: !4, line: 401, type: !926, scopeLine: 401, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!926 = !DISubroutineType(types: !927)
!927 = !{!876, !894}
!928 = !DISubprogram(name: "operator--", linkageName: "_ZNSt13__atomic_baseIlEmmEv", scope: !872, file: !4, line: 405, type: !923, scopeLine: 405, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!929 = !DISubprogram(name: "operator--", linkageName: "_ZNVSt13__atomic_baseIlEmmEv", scope: !872, file: !4, line: 409, type: !926, scopeLine: 409, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!930 = !DISubprogram(name: "operator+=", linkageName: "_ZNSt13__atomic_baseIlEpLEl", scope: !872, file: !4, line: 413, type: !909, scopeLine: 413, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!931 = !DISubprogram(name: "operator+=", linkageName: "_ZNVSt13__atomic_baseIlEpLEl", scope: !872, file: !4, line: 417, type: !912, scopeLine: 417, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!932 = !DISubprogram(name: "operator-=", linkageName: "_ZNSt13__atomic_baseIlEmIEl", scope: !872, file: !4, line: 421, type: !909, scopeLine: 421, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!933 = !DISubprogram(name: "operator-=", linkageName: "_ZNVSt13__atomic_baseIlEmIEl", scope: !872, file: !4, line: 425, type: !912, scopeLine: 425, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!934 = !DISubprogram(name: "operator&=", linkageName: "_ZNSt13__atomic_baseIlEaNEl", scope: !872, file: !4, line: 429, type: !909, scopeLine: 429, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!935 = !DISubprogram(name: "operator&=", linkageName: "_ZNVSt13__atomic_baseIlEaNEl", scope: !872, file: !4, line: 433, type: !912, scopeLine: 433, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!936 = !DISubprogram(name: "operator|=", linkageName: "_ZNSt13__atomic_baseIlEoREl", scope: !872, file: !4, line: 437, type: !909, scopeLine: 437, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!937 = !DISubprogram(name: "operator|=", linkageName: "_ZNVSt13__atomic_baseIlEoREl", scope: !872, file: !4, line: 441, type: !912, scopeLine: 441, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!938 = !DISubprogram(name: "operator^=", linkageName: "_ZNSt13__atomic_baseIlEeOEl", scope: !872, file: !4, line: 445, type: !909, scopeLine: 445, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!939 = !DISubprogram(name: "operator^=", linkageName: "_ZNVSt13__atomic_baseIlEeOEl", scope: !872, file: !4, line: 449, type: !912, scopeLine: 449, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!940 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNKSt13__atomic_baseIlE12is_lock_freeEv", scope: !872, file: !4, line: 453, type: !941, scopeLine: 453, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!941 = !DISubroutineType(types: !942)
!942 = !{!35, !902}
!943 = !DISubprogram(name: "is_lock_free", linkageName: "_ZNVKSt13__atomic_baseIlE12is_lock_freeEv", scope: !872, file: !4, line: 461, type: !944, scopeLine: 461, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!944 = !DISubroutineType(types: !945)
!945 = !{!35, !906}
!946 = !DISubprogram(name: "store", linkageName: "_ZNSt13__atomic_baseIlE5storeElSt12memory_order", scope: !872, file: !4, line: 469, type: !947, scopeLine: 469, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!947 = !DISubroutineType(types: !948)
!948 = !{null, !880, !876, !3}
!949 = !DISubprogram(name: "store", linkageName: "_ZNVSt13__atomic_baseIlE5storeElSt12memory_order", scope: !872, file: !4, line: 481, type: !950, scopeLine: 481, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!950 = !DISubroutineType(types: !951)
!951 = !{null, !894, !876, !3}
!952 = !DISubprogram(name: "load", linkageName: "_ZNKSt13__atomic_baseIlE4loadESt12memory_order", scope: !872, file: !4, line: 494, type: !953, scopeLine: 494, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!953 = !DISubroutineType(types: !954)
!954 = !{!876, !902, !3}
!955 = !DISubprogram(name: "load", linkageName: "_ZNVKSt13__atomic_baseIlE4loadESt12memory_order", scope: !872, file: !4, line: 505, type: !956, scopeLine: 505, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!956 = !DISubroutineType(types: !957)
!957 = !{!876, !906, !3}
!958 = !DISubprogram(name: "exchange", linkageName: "_ZNSt13__atomic_baseIlE8exchangeElSt12memory_order", scope: !872, file: !4, line: 516, type: !959, scopeLine: 516, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!959 = !DISubroutineType(types: !960)
!960 = !{!876, !880, !876, !3}
!961 = !DISubprogram(name: "exchange", linkageName: "_ZNVSt13__atomic_baseIlE8exchangeElSt12memory_order", scope: !872, file: !4, line: 524, type: !962, scopeLine: 524, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!962 = !DISubroutineType(types: !963)
!963 = !{!876, !894, !876, !3}
!964 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt13__atomic_baseIlE21compare_exchange_weakERllSt12memory_orderS2_", scope: !872, file: !4, line: 531, type: !965, scopeLine: 531, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!965 = !DISubroutineType(types: !966)
!966 = !{!35, !880, !967, !876, !3, !3}
!967 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !876, size: 64)
!968 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt13__atomic_baseIlE21compare_exchange_weakERllSt12memory_orderS2_", scope: !872, file: !4, line: 541, type: !969, scopeLine: 541, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!969 = !DISubroutineType(types: !970)
!970 = !{!35, !894, !967, !876, !3, !3}
!971 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNSt13__atomic_baseIlE21compare_exchange_weakERllSt12memory_order", scope: !872, file: !4, line: 552, type: !972, scopeLine: 552, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!972 = !DISubroutineType(types: !973)
!973 = !{!35, !880, !967, !876, !3}
!974 = !DISubprogram(name: "compare_exchange_weak", linkageName: "_ZNVSt13__atomic_baseIlE21compare_exchange_weakERllSt12memory_order", scope: !872, file: !4, line: 560, type: !975, scopeLine: 560, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!975 = !DISubroutineType(types: !976)
!976 = !{!35, !894, !967, !876, !3}
!977 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt13__atomic_baseIlE23compare_exchange_strongERllSt12memory_orderS2_", scope: !872, file: !4, line: 568, type: !965, scopeLine: 568, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!978 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt13__atomic_baseIlE23compare_exchange_strongERllSt12memory_orderS2_", scope: !872, file: !4, line: 578, type: !969, scopeLine: 578, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!979 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNSt13__atomic_baseIlE23compare_exchange_strongERllSt12memory_order", scope: !872, file: !4, line: 589, type: !972, scopeLine: 589, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!980 = !DISubprogram(name: "compare_exchange_strong", linkageName: "_ZNVSt13__atomic_baseIlE23compare_exchange_strongERllSt12memory_order", scope: !872, file: !4, line: 597, type: !975, scopeLine: 597, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!981 = !DISubprogram(name: "wait", linkageName: "_ZNKSt13__atomic_baseIlE4waitElSt12memory_order", scope: !872, file: !4, line: 606, type: !982, scopeLine: 606, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!982 = !DISubroutineType(types: !983)
!983 = !{null, !902, !876, !3}
!984 = !DISubprogram(name: "notify_one", linkageName: "_ZNSt13__atomic_baseIlE10notify_oneEv", scope: !872, file: !4, line: 616, type: !878, scopeLine: 616, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!985 = !DISubprogram(name: "notify_all", linkageName: "_ZNSt13__atomic_baseIlE10notify_allEv", scope: !872, file: !4, line: 622, type: !878, scopeLine: 622, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!986 = !DISubprogram(name: "fetch_add", linkageName: "_ZNSt13__atomic_baseIlE9fetch_addElSt12memory_order", scope: !872, file: !4, line: 629, type: !959, scopeLine: 629, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!987 = !DISubprogram(name: "fetch_add", linkageName: "_ZNVSt13__atomic_baseIlE9fetch_addElSt12memory_order", scope: !872, file: !4, line: 634, type: !962, scopeLine: 634, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!988 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNSt13__atomic_baseIlE9fetch_subElSt12memory_order", scope: !872, file: !4, line: 639, type: !959, scopeLine: 639, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!989 = !DISubprogram(name: "fetch_sub", linkageName: "_ZNVSt13__atomic_baseIlE9fetch_subElSt12memory_order", scope: !872, file: !4, line: 644, type: !962, scopeLine: 644, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!990 = !DISubprogram(name: "fetch_and", linkageName: "_ZNSt13__atomic_baseIlE9fetch_andElSt12memory_order", scope: !872, file: !4, line: 649, type: !959, scopeLine: 649, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!991 = !DISubprogram(name: "fetch_and", linkageName: "_ZNVSt13__atomic_baseIlE9fetch_andElSt12memory_order", scope: !872, file: !4, line: 654, type: !962, scopeLine: 654, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!992 = !DISubprogram(name: "fetch_or", linkageName: "_ZNSt13__atomic_baseIlE8fetch_orElSt12memory_order", scope: !872, file: !4, line: 659, type: !959, scopeLine: 659, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!993 = !DISubprogram(name: "fetch_or", linkageName: "_ZNVSt13__atomic_baseIlE8fetch_orElSt12memory_order", scope: !872, file: !4, line: 664, type: !962, scopeLine: 664, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!994 = !DISubprogram(name: "fetch_xor", linkageName: "_ZNSt13__atomic_baseIlE9fetch_xorElSt12memory_order", scope: !872, file: !4, line: 669, type: !959, scopeLine: 669, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!995 = !DISubprogram(name: "fetch_xor", linkageName: "_ZNVSt13__atomic_baseIlE9fetch_xorElSt12memory_order", scope: !872, file: !4, line: 674, type: !962, scopeLine: 674, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!996 = !{!997}
!997 = !DITemplateTypeParameter(name: "_ITp", type: !18)
!998 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "atomic<long>", scope: !5, file: !29, line: 881, size: 64, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !999, templateParams: !1025, identifier: "_ZTSSt6atomicIlE")
!999 = !{!1000, !1001, !1002, !1006, !1007, !1012, !1016, !1021}
!1000 = !DIDerivedType(tag: DW_TAG_inheritance, scope: !998, baseType: !872, extraData: i32 0)
!1001 = !DIDerivedType(tag: DW_TAG_variable, name: "is_always_lock_free", scope: !998, file: !29, line: 898, baseType: !34, flags: DIFlagStaticMember, extraData: i1 true)
!1002 = !DISubprogram(name: "atomic", scope: !998, file: !29, line: 886, type: !1003, scopeLine: 886, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!1003 = !DISubroutineType(types: !1004)
!1004 = !{null, !1005}
!1005 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !998, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!1006 = !DISubprogram(name: "~atomic", scope: !998, file: !29, line: 887, type: !1003, scopeLine: 887, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!1007 = !DISubprogram(name: "atomic", scope: !998, file: !29, line: 888, type: !1008, scopeLine: 888, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!1008 = !DISubroutineType(types: !1009)
!1009 = !{null, !1005, !1010}
!1010 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !1011, size: 64)
!1011 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !998)
!1012 = !DISubprogram(name: "operator=", linkageName: "_ZNSt6atomicIlEaSERKS0_", scope: !998, file: !29, line: 889, type: !1013, scopeLine: 889, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!1013 = !DISubroutineType(types: !1014)
!1014 = !{!1015, !1005, !1010}
!1015 = !DIDerivedType(tag: DW_TAG_reference_type, baseType: !998, size: 64)
!1016 = !DISubprogram(name: "operator=", linkageName: "_ZNVSt6atomicIlEaSERKS0_", scope: !998, file: !29, line: 890, type: !1017, scopeLine: 890, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized | DISPFlagDeleted)
!1017 = !DISubroutineType(types: !1018)
!1018 = !{!1015, !1019, !1010}
!1019 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !1020, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!1020 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !998)
!1021 = !DISubprogram(name: "atomic", scope: !998, file: !29, line: 892, type: !1022, scopeLine: 892, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!1022 = !DISubroutineType(types: !1023)
!1023 = !{null, !1005, !1024}
!1024 = !DIDerivedType(tag: DW_TAG_typedef, name: "__integral_type", scope: !998, file: !29, line: 883, baseType: !18)
!1025 = !{!1026}
!1026 = !DITemplateTypeParameter(name: "_Tp", type: !18)
!1027 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "Q", file: !1, line: 6, size: 256, flags: DIFlagTypePassByReference | DIFlagNonTrivial, elements: !1028, identifier: "_ZTS1Q")
!1028 = !{!1029, !1030, !1031}
!1029 = !DIDerivedType(tag: DW_TAG_member, name: "p", scope: !1027, file: !1, line: 6, baseType: !781, size: 128)
!1030 = !DIDerivedType(tag: DW_TAG_member, name: "l", scope: !1027, file: !1, line: 6, baseType: !998, size: 64, offset: 128)
!1031 = !DISubprogram(name: "Q", scope: !1027, file: !1, line: 6, type: !1032, scopeLine: 6, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!1032 = !DISubroutineType(types: !1033)
!1033 = !{null, !1034}
!1034 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !1027, size: 64, flags: DIFlagArtificial | DIFlagObjectPointer)
!1035 = !{!1036, !1043, !1047, !1050, !1053, !1056, !1058, !1060, !1062, !1066, !1069, !1072, !1075, !1078, !1080, !1085, !1089, !1093, !1096, !1098, !1100, !1102, !1104, !1107, !1110, !1113, !1116, !1119}
!1036 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1037, file: !1042, line: 53)
!1037 = !DIDerivedType(tag: DW_TAG_typedef, name: "int8_t", file: !1038, line: 24, baseType: !1039)
!1038 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/stdint-intn.h", directory: "", checksumkind: CSK_MD5, checksum: "10d5fe006d042c979d10252beb26dc83")
!1039 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int8_t", file: !1040, line: 37, baseType: !1041)
!1040 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/types.h", directory: "", checksumkind: CSK_MD5, checksum: "bcb6d4a34cad6d89d16a897638e8f5b7")
!1041 = !DIBasicType(name: "signed char", size: 8, encoding: DW_ATE_signed_char)
!1042 = !DIFile(filename: "/usr/lib/gcc/x86_64-linux-gnu/15/../../../../include/c++/15/cstdint", directory: "", checksumkind: CSK_MD5, checksum: "7536ee1dcc999c08a41c991ca26edbcf")
!1043 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1044, file: !1042, line: 54)
!1044 = !DIDerivedType(tag: DW_TAG_typedef, name: "int16_t", file: !1038, line: 25, baseType: !1045)
!1045 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int16_t", file: !1040, line: 39, baseType: !1046)
!1046 = !DIBasicType(name: "short", size: 16, encoding: DW_ATE_signed)
!1047 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1048, file: !1042, line: 55)
!1048 = !DIDerivedType(tag: DW_TAG_typedef, name: "int32_t", file: !1038, line: 26, baseType: !1049)
!1049 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int32_t", file: !1040, line: 41, baseType: !6)
!1050 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1051, file: !1042, line: 56)
!1051 = !DIDerivedType(tag: DW_TAG_typedef, name: "int64_t", file: !1038, line: 27, baseType: !1052)
!1052 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int64_t", file: !1040, line: 44, baseType: !18)
!1053 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1054, file: !1042, line: 58)
!1054 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_fast8_t", file: !1055, line: 51, baseType: !1041)
!1055 = !DIFile(filename: "/usr/include/stdint.h", directory: "", checksumkind: CSK_MD5, checksum: "271af118c99df098fe315fa3d1c635c4")
!1056 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1057, file: !1042, line: 59)
!1057 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_fast16_t", file: !1055, line: 53, baseType: !18)
!1058 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1059, file: !1042, line: 60)
!1059 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_fast32_t", file: !1055, line: 54, baseType: !18)
!1060 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1061, file: !1042, line: 61)
!1061 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_fast64_t", file: !1055, line: 55, baseType: !18)
!1062 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1063, file: !1042, line: 63)
!1063 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_least8_t", file: !1064, line: 25, baseType: !1065)
!1064 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/stdint-least.h", directory: "", checksumkind: CSK_MD5, checksum: "9ef0a15f8285e72202931255f60d6d40")
!1065 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int_least8_t", file: !1040, line: 52, baseType: !1039)
!1066 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1067, file: !1042, line: 64)
!1067 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_least16_t", file: !1064, line: 26, baseType: !1068)
!1068 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int_least16_t", file: !1040, line: 54, baseType: !1045)
!1069 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1070, file: !1042, line: 65)
!1070 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_least32_t", file: !1064, line: 27, baseType: !1071)
!1071 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int_least32_t", file: !1040, line: 56, baseType: !1049)
!1072 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1073, file: !1042, line: 66)
!1073 = !DIDerivedType(tag: DW_TAG_typedef, name: "int_least64_t", file: !1064, line: 28, baseType: !1074)
!1074 = !DIDerivedType(tag: DW_TAG_typedef, name: "__int_least64_t", file: !1040, line: 58, baseType: !1052)
!1075 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1076, file: !1042, line: 68)
!1076 = !DIDerivedType(tag: DW_TAG_typedef, name: "intmax_t", file: !1055, line: 94, baseType: !1077)
!1077 = !DIDerivedType(tag: DW_TAG_typedef, name: "__intmax_t", file: !1040, line: 72, baseType: !18)
!1078 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1079, file: !1042, line: 69)
!1079 = !DIDerivedType(tag: DW_TAG_typedef, name: "intptr_t", file: !1055, line: 80, baseType: !18)
!1080 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1081, file: !1042, line: 71)
!1081 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint8_t", file: !1082, line: 24, baseType: !1083)
!1082 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/stdint-uintn.h", directory: "", checksumkind: CSK_MD5, checksum: "ec277c3090dac8ed1009245094b87678")
!1083 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint8_t", file: !1040, line: 38, baseType: !1084)
!1084 = !DIBasicType(name: "unsigned char", size: 8, encoding: DW_ATE_unsigned_char)
!1085 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1086, file: !1042, line: 72)
!1086 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint16_t", file: !1082, line: 25, baseType: !1087)
!1087 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint16_t", file: !1040, line: 40, baseType: !1088)
!1088 = !DIBasicType(name: "unsigned short", size: 16, encoding: DW_ATE_unsigned)
!1089 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1090, file: !1042, line: 73)
!1090 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint32_t", file: !1082, line: 26, baseType: !1091)
!1091 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint32_t", file: !1040, line: 42, baseType: !1092)
!1092 = !DIBasicType(name: "unsigned int", size: 32, encoding: DW_ATE_unsigned)
!1093 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1094, file: !1042, line: 74)
!1094 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint64_t", file: !1082, line: 27, baseType: !1095)
!1095 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint64_t", file: !1040, line: 45, baseType: !537)
!1096 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1097, file: !1042, line: 76)
!1097 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_fast8_t", file: !1055, line: 64, baseType: !1084)
!1098 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1099, file: !1042, line: 77)
!1099 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_fast16_t", file: !1055, line: 66, baseType: !537)
!1100 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1101, file: !1042, line: 78)
!1101 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_fast32_t", file: !1055, line: 67, baseType: !537)
!1102 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1103, file: !1042, line: 79)
!1103 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_fast64_t", file: !1055, line: 68, baseType: !537)
!1104 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1105, file: !1042, line: 81)
!1105 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_least8_t", file: !1064, line: 31, baseType: !1106)
!1106 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint_least8_t", file: !1040, line: 53, baseType: !1083)
!1107 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1108, file: !1042, line: 82)
!1108 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_least16_t", file: !1064, line: 32, baseType: !1109)
!1109 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint_least16_t", file: !1040, line: 55, baseType: !1087)
!1110 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1111, file: !1042, line: 83)
!1111 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_least32_t", file: !1064, line: 33, baseType: !1112)
!1112 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint_least32_t", file: !1040, line: 57, baseType: !1091)
!1113 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1114, file: !1042, line: 84)
!1114 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint_least64_t", file: !1064, line: 34, baseType: !1115)
!1115 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint_least64_t", file: !1040, line: 59, baseType: !1095)
!1116 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1117, file: !1042, line: 86)
!1117 = !DIDerivedType(tag: DW_TAG_typedef, name: "uintmax_t", file: !1055, line: 95, baseType: !1118)
!1118 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uintmax_t", file: !1040, line: 73, baseType: !537)
!1119 = !DIImportedEntity(tag: DW_TAG_imported_declaration, scope: !5, entity: !1120, file: !1042, line: 87)
!1120 = !DIDerivedType(tag: DW_TAG_typedef, name: "uintptr_t", file: !1055, line: 83, baseType: !537)
!1121 = !{i32 7, !"Dwarf Version", i32 5}
!1122 = !{i32 2, !"Debug Info Version", i32 3}
!1123 = !{i32 1, !"wchar_size", i32 4}
!1124 = !{i32 8, !"PIC Level", i32 2}
!1125 = !{i32 7, !"PIE Level", i32 2}
!1126 = !{i32 7, !"uwtable", i32 2}
!1127 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!1128 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!1129 = distinct !DISubprogram(name: "mk", linkageName: "_Z2mkP4Node", scope: !1, file: !1, line: 4, type: !1130, scopeLine: 4, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, retainedNodes: !1132)
!1130 = !DISubroutineType(types: !1131)
!1131 = !{!24, !24}
!1132 = !{!1133}
!1133 = !DILocalVariable(name: "n", arg: 1, scope: !1129, file: !1, line: 4, type: !24)
!1134 = !DILocation(line: 0, scope: !1129)
!1135 = !DILocation(line: 4, column: 28, scope: !1129)
!1136 = !DILocalVariable(name: "this", arg: 1, scope: !1137, type: !24, flags: DIFlagArtificial | DIFlagObjectPointer)
!1137 = distinct !DISubprogram(name: "Node", linkageName: "_ZN4NodeC2EPS_", scope: !25, file: !1, line: 3, type: !664, scopeLine: 3, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !663, retainedNodes: !1138)
!1138 = !{!1136, !1139}
!1139 = !DILocalVariable(name: "n", arg: 2, scope: !1137, file: !1, line: 3, type: !24)
!1140 = !DILocation(line: 0, scope: !1137, inlinedAt: !1141)
!1141 = distinct !DILocation(line: 4, column: 32, scope: !1129)
!1142 = !DILocalVariable(name: "this", arg: 1, scope: !1143, type: !1146, flags: DIFlagArtificial | DIFlagObjectPointer)
!1143 = distinct !DISubprogram(name: "atomic", linkageName: "_ZNSt6atomicIP4NodeEC2ES1_", scope: !28, file: !29, line: 441, type: !56, scopeLine: 441, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !55, retainedNodes: !1144)
!1144 = !{!1142, !1145}
!1145 = !DILocalVariable(name: "__p", arg: 2, scope: !1143, file: !29, line: 441, type: !58)
!1146 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !28, size: 64)
!1147 = !DILocation(line: 0, scope: !1143, inlinedAt: !1148)
!1148 = distinct !DILocation(line: 3, column: 19, scope: !1137, inlinedAt: !1141)
!1149 = !DILocalVariable(name: "this", arg: 1, scope: !1150, type: !1153, flags: DIFlagArtificial | DIFlagObjectPointer)
!1150 = distinct !DISubprogram(name: "__atomic_base", linkageName: "_ZNSt13__atomic_baseIP4NodeEC2ES1_", scope: !20, file: !4, line: 701, type: !690, scopeLine: 701, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !689, retainedNodes: !1151)
!1151 = !{!1149, !1152}
!1152 = !DILocalVariable(name: "__p", arg: 2, scope: !1150, file: !4, line: 701, type: !23)
!1153 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !20, size: 64)
!1154 = !DILocation(line: 0, scope: !1150, inlinedAt: !1155)
!1155 = distinct !DILocation(line: 441, column: 55, scope: !1143, inlinedAt: !1148)
!1156 = !DILocation(line: 701, column: 62, scope: !1150, inlinedAt: !1155)
!1157 = !{!1158, !1159, i64 0}
!1158 = !{!"_ZTSSt13__atomic_baseIP4NodeE", !1159, i64 0}
!1159 = !{!"p1 _ZTS4Node", !1160, i64 0}
!1160 = !{!"any pointer", !1161, i64 0}
!1161 = !{!"omnipotent char", !1162, i64 0}
!1162 = !{!"Simple C++ TBAA"}
!1163 = !DILocation(line: 3, column: 28, scope: !1137, inlinedAt: !1141)
!1164 = !DILocalVariable(name: "this", arg: 1, scope: !1165, type: !1168, flags: DIFlagArtificial | DIFlagObjectPointer)
!1165 = distinct !DISubprogram(name: "atomic", linkageName: "_ZNSt6atomicIiEC2Ei", scope: !157, file: !29, line: 846, type: !308, scopeLine: 846, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !307, retainedNodes: !1166)
!1166 = !{!1164, !1167}
!1167 = !DILocalVariable(name: "__i", arg: 2, scope: !1165, file: !29, line: 846, type: !310)
!1168 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !157, size: 64)
!1169 = !DILocation(line: 0, scope: !1165, inlinedAt: !1170)
!1170 = distinct !DILocation(line: 3, column: 28, scope: !1137, inlinedAt: !1141)
!1171 = !DILocalVariable(name: "this", arg: 1, scope: !1172, type: !1175, flags: DIFlagArtificial | DIFlagObjectPointer)
!1172 = distinct !DISubprogram(name: "__atomic_base", linkageName: "_ZNSt13__atomic_baseIiEC2Ei", scope: !160, file: !4, line: 358, type: !186, scopeLine: 358, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !185, retainedNodes: !1173)
!1173 = !{!1171, !1174}
!1174 = !DILocalVariable(name: "__i", arg: 2, scope: !1172, file: !4, line: 358, type: !165)
!1175 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !160, size: 64)
!1176 = !DILocation(line: 0, scope: !1172, inlinedAt: !1177)
!1177 = distinct !DILocation(line: 846, column: 56, scope: !1165, inlinedAt: !1170)
!1178 = !DILocation(line: 358, column: 58, scope: !1172, inlinedAt: !1177)
!1179 = !{!1180, !1181, i64 0}
!1180 = !{!"_ZTSSt13__atomic_baseIiE", !1181, i64 0}
!1181 = !{!"int", !1161, i64 0}
!1182 = !DILocation(line: 3, column: 34, scope: !1137, inlinedAt: !1141)
!1183 = !DILocalVariable(name: "this", arg: 1, scope: !1184, type: !1187, flags: DIFlagArtificial | DIFlagObjectPointer)
!1184 = distinct !DISubprogram(name: "atomic", linkageName: "_ZNSt6atomicIbEC2Eb", scope: !314, file: !29, line: 85, type: !464, scopeLine: 85, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !463, retainedNodes: !1185)
!1185 = !{!1183, !1186}
!1186 = !DILocalVariable(name: "__i", arg: 2, scope: !1184, file: !29, line: 85, type: !35)
!1187 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !314, size: 64)
!1188 = !DILocation(line: 0, scope: !1184, inlinedAt: !1189)
!1189 = distinct !DILocation(line: 3, column: 34, scope: !1137, inlinedAt: !1141)
!1190 = !DILocalVariable(name: "this", arg: 1, scope: !1191, type: !1194, flags: DIFlagArtificial | DIFlagObjectPointer)
!1191 = distinct !DISubprogram(name: "__atomic_base", linkageName: "_ZNSt13__atomic_baseIbEC2Eb", scope: !317, file: !4, line: 358, type: !342, scopeLine: 358, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !341, retainedNodes: !1192)
!1192 = !{!1190, !1193}
!1193 = !DILocalVariable(name: "__i", arg: 2, scope: !1191, file: !4, line: 358, type: !321)
!1194 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !317, size: 64)
!1195 = !DILocation(line: 0, scope: !1191, inlinedAt: !1196)
!1196 = distinct !DILocation(line: 85, column: 43, scope: !1184, inlinedAt: !1189)
!1197 = !DILocation(line: 358, column: 58, scope: !1191, inlinedAt: !1196)
!1198 = !{!1199, !1200, i64 0}
!1199 = !{!"_ZTSSt13__atomic_baseIbE", !1200, i64 0}
!1200 = !{!"bool", !1161, i64 0}
!1201 = !DILocation(line: 3, column: 43, scope: !1137, inlinedAt: !1141)
!1202 = !{!1203, !1181, i64 16}
!1203 = !{!"_ZTS4Node", !1204, i64 0, !1205, i64 8, !1206, i64 12, !1181, i64 16, !1207, i64 24, !1208, i64 32}
!1204 = !{!"_ZTSSt6atomicIP4NodeE", !1158, i64 0}
!1205 = !{!"_ZTSSt6atomicIiE", !1180, i64 0}
!1206 = !{!"_ZTSSt6atomicIbE", !1199, i64 0}
!1207 = !{!"double", !1161, i64 0}
!1208 = !{!"_ZTSSt6atomicIdE", !1209, i64 0}
!1209 = !{!"_ZTSSt14__atomic_floatIdE", !1207, i64 0}
!1210 = !DILocation(line: 3, column: 53, scope: !1137, inlinedAt: !1141)
!1211 = !{!1203, !1207, i64 24}
!1212 = !DILocation(line: 3, column: 61, scope: !1137, inlinedAt: !1141)
!1213 = !DILocalVariable(name: "this", arg: 1, scope: !1214, type: !1217, flags: DIFlagArtificial | DIFlagObjectPointer)
!1214 = distinct !DISubprogram(name: "atomic", linkageName: "_ZNSt6atomicIdEC2Ed", scope: !529, file: !29, line: 1652, type: !648, scopeLine: 1653, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !647, retainedNodes: !1215)
!1215 = !{!1213, !1216}
!1216 = !DILocalVariable(name: "__fp", arg: 2, scope: !1214, file: !29, line: 1652, type: !527)
!1217 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !529, size: 64)
!1218 = !DILocation(line: 0, scope: !1214, inlinedAt: !1219)
!1219 = distinct !DILocation(line: 3, column: 61, scope: !1137, inlinedAt: !1141)
!1220 = !DILocalVariable(name: "this", arg: 1, scope: !1221, type: !1224, flags: DIFlagArtificial | DIFlagObjectPointer)
!1221 = distinct !DISubprogram(name: "__atomic_float", linkageName: "_ZNSt14__atomic_floatIdEC2Ed", scope: !532, file: !4, line: 1316, type: !545, scopeLine: 1317, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !544, retainedNodes: !1222)
!1222 = !{!1220, !1223}
!1223 = !DILocalVariable(name: "__t", arg: 2, scope: !1221, file: !4, line: 1316, type: !527)
!1224 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !532, size: 64)
!1225 = !DILocation(line: 0, scope: !1221, inlinedAt: !1226)
!1226 = distinct !DILocation(line: 1652, column: 38, scope: !1214, inlinedAt: !1219)
!1227 = !DILocation(line: 1316, column: 33, scope: !1221, inlinedAt: !1226)
!1228 = !{!1209, !1207, i64 0}
!1229 = !DILocation(line: 4, column: 21, scope: !1129)
!1230 = distinct !DISubprogram(name: "mkq", linkageName: "_Z3mkqv", scope: !1, file: !1, line: 7, type: !1231, scopeLine: 7, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0)
!1231 = !DISubroutineType(types: !1232)
!1232 = !{!1233}
!1233 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !1027, size: 64)
!1234 = !DILocation(line: 7, column: 19, scope: !1230)
!1235 = !DILocalVariable(name: "this", arg: 1, scope: !1236, type: !1233, flags: DIFlagArtificial | DIFlagObjectPointer)
!1236 = distinct !DISubprogram(name: "Q", linkageName: "_ZN1QC2Ev", scope: !1027, file: !1, line: 6, type: !1032, scopeLine: 6, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !1031, retainedNodes: !1237)
!1237 = !{!1235}
!1238 = !DILocation(line: 0, scope: !1236, inlinedAt: !1239)
!1239 = distinct !DILocation(line: 7, column: 23, scope: !1230)
!1240 = !DILocalVariable(name: "__i", arg: 2, scope: !1241, file: !29, line: 246, type: !15)
!1241 = distinct !DISubprogram(name: "atomic", linkageName: "_ZNSt6atomicI1PEC2ES0_", scope: !781, file: !29, line: 246, type: !807, scopeLine: 247, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !806, retainedNodes: !1242)
!1242 = !{!1243, !1240}
!1243 = !DILocalVariable(name: "this", arg: 1, scope: !1241, type: !1244, flags: DIFlagArtificial | DIFlagObjectPointer)
!1244 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !781, size: 64)
!1245 = !DILocation(line: 0, scope: !1241, inlinedAt: !1246)
!1246 = distinct !DILocation(line: 6, column: 60, scope: !1236, inlinedAt: !1239)
!1247 = !DILocation(line: 246, column: 44, scope: !1241, inlinedAt: !1246)
!1248 = !{!1249, !1249, i64 0}
!1249 = !{!"long", !1161, i64 0}
!1250 = !DILocation(line: 6, column: 48, scope: !1236, inlinedAt: !1239)
!1251 = !DILocalVariable(name: "this", arg: 1, scope: !1252, type: !1255, flags: DIFlagArtificial | DIFlagObjectPointer)
!1252 = distinct !DISubprogram(name: "atomic", linkageName: "_ZNSt6atomicIlEC2El", scope: !998, file: !29, line: 892, type: !1022, scopeLine: 892, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !1021, retainedNodes: !1253)
!1253 = !{!1251, !1254}
!1254 = !DILocalVariable(name: "__i", arg: 2, scope: !1252, file: !29, line: 892, type: !1024)
!1255 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !998, size: 64)
!1256 = !DILocation(line: 0, scope: !1252, inlinedAt: !1257)
!1257 = distinct !DILocation(line: 6, column: 49, scope: !1236, inlinedAt: !1239)
!1258 = !DILocalVariable(name: "this", arg: 1, scope: !1259, type: !1262, flags: DIFlagArtificial | DIFlagObjectPointer)
!1259 = distinct !DISubprogram(name: "__atomic_base", linkageName: "_ZNSt13__atomic_baseIlEC2El", scope: !872, file: !4, line: 358, type: !897, scopeLine: 358, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, declaration: !896, retainedNodes: !1260)
!1260 = !{!1258, !1261}
!1261 = !DILocalVariable(name: "__i", arg: 2, scope: !1259, file: !4, line: 358, type: !876)
!1262 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !872, size: 64)
!1263 = !DILocation(line: 0, scope: !1259, inlinedAt: !1264)
!1264 = distinct !DILocation(line: 892, column: 56, scope: !1252, inlinedAt: !1257)
!1265 = !DILocation(line: 358, column: 58, scope: !1259, inlinedAt: !1264)
!1266 = !{!1267, !1249, i64 0}
!1267 = !{!"_ZTSSt13__atomic_baseIlE", !1249, i64 0}
!1268 = !DILocation(line: 7, column: 12, scope: !1230)
