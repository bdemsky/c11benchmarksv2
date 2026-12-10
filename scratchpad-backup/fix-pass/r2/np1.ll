; ModuleID = 'np1.c'
source_filename = "np1.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@0 = private unnamed_addr constant [12 x i8] c"np1.c:16:26\00", align 1
@1 = private unnamed_addr constant [4 x i8] c"get\00", align 1

; Function Attrs: mustprogress nofree nounwind sanitize_thread willreturn memory(write, argmem: none, inaccessiblemem: readwrite) uwtable
define dso_local noalias noundef ptr @mk(ptr noundef %0) local_unnamed_addr #0 !dbg !10 {
    #dbg_value(ptr %0, !33, !DIExpression(), !35)
  %2 = tail call noalias dereferenceable_or_null(24) ptr @malloc(i64 noundef 24) #6, !dbg !36
    #dbg_value(ptr %2, !34, !DIExpression(), !35)
  call void @cds_store64(ptr %2), !dbg !37
  store ptr %0, ptr %2, align 8, !dbg !37, !tbaa !38
  %3 = getelementptr inbounds nuw i8, ptr %2, i64 8, !dbg !41
  call void @cds_store64(ptr %3), !dbg !42
  store i64 7, ptr %3, align 8, !dbg !42, !tbaa !38
  %4 = getelementptr inbounds nuw i8, ptr %2, i64 16, !dbg !43
  call void @cds_store8(ptr %4), !dbg !44
  store i8 1, ptr %4, align 1, !dbg !44, !tbaa !38
  %5 = getelementptr inbounds nuw i8, ptr %2, i64 18, !dbg !45
  call void @cds_store16(ptr %5), !dbg !46
  store i16 3, ptr %5, align 2, !dbg !46, !tbaa !38
  %6 = getelementptr inbounds nuw i8, ptr %2, i64 20, !dbg !47
  store i32 4, ptr %6, align 4, !dbg !48, !tbaa !49
  ret ptr %2, !dbg !52
}

; Function Attrs: mustprogress nofree nounwind willreturn allockind("alloc,uninitialized") allocsize(0) memory(inaccessiblemem: readwrite)
declare !dbg !53 noalias noundef ptr @malloc(i64 noundef) local_unnamed_addr #1

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(argmem: readwrite) uwtable
define dso_local void @cp(ptr noundef writeonly captures(none) initializes((0, 24)) %0, ptr noundef readonly captures(none) %1) local_unnamed_addr #2 !dbg !61 {
    #dbg_value(ptr %0, !65, !DIExpression(), !67)
    #dbg_value(ptr %1, !66, !DIExpression(), !67)
  %3 = call ptr @memcpy(ptr %0, ptr %1, i64 24), !dbg !68
  ret void, !dbg !69
}

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(argmem: write) uwtable
define dso_local void @init(ptr noundef writeonly captures(none) initializes((0, 4)) %0) local_unnamed_addr #3 !dbg !70 {
    #dbg_value(ptr %0, !75, !DIExpression(), !76)
  store i32 5, ptr %0, align 4, !dbg !77, !tbaa !78
  ret void, !dbg !79
}

; Function Attrs: mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(argmem: readwrite) uwtable
define dso_local i32 @get(ptr noundef readonly captures(none) %0) local_unnamed_addr #4 !dbg !80 {
  call void @cds_func_entry(ptr @1), !dbg !85
    #dbg_value(ptr %0, !84, !DIExpression(), !86)
  %2 = call i32 @cds_atomic_load32(ptr %0, i32 2, ptr @0), !dbg !85
  call void @cds_func_exit(ptr @1), !dbg !87
  ret i32 %2, !dbg !87
}

; Function Attrs: nounwind
declare void @cds_func_entry(ptr) #5

; Function Attrs: nounwind
declare void @cds_func_exit(ptr) #5

; Function Attrs: nounwind
declare void @cds_store8(ptr) #5

; Function Attrs: nounwind
declare void @cds_store16(ptr) #5

; Function Attrs: nounwind
declare i32 @cds_atomic_load32(ptr, i32, ptr) #5

; Function Attrs: nounwind
declare void @cds_store64(ptr) #5

; Function Attrs: nounwind
declare ptr @memcpy(ptr, ptr, i64) #5

attributes #0 = { mustprogress nofree nounwind sanitize_thread willreturn memory(write, argmem: none, inaccessiblemem: readwrite) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nofree nounwind willreturn allockind("alloc,uninitialized") allocsize(0) memory(inaccessiblemem: readwrite) "alloc-family"="malloc" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(argmem: readwrite) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(argmem: write) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { mustprogress nofree norecurse nounwind sanitize_thread willreturn memory(argmem: readwrite) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind }
attributes #6 = { nounwind allocsize(0) }

!llvm.dbg.cu = !{!0}
!llvm.module.flags = !{!2, !3, !4, !5, !6, !7, !8}
!llvm.ident = !{!9}

!0 = distinct !DICompileUnit(language: DW_LANG_C11, file: !1, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, splitDebugInlining: false, nameTableKind: None)
!1 = !DIFile(filename: "np1.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/pass", checksumkind: CSK_MD5, checksum: "ff86fe54612b2cdb3c66a4465aa19a0b")
!2 = !{i32 7, !"Dwarf Version", i32 5}
!3 = !{i32 2, !"Debug Info Version", i32 3}
!4 = !{i32 1, !"wchar_size", i32 4}
!5 = !{i32 8, !"PIC Level", i32 2}
!6 = !{i32 7, !"PIE Level", i32 2}
!7 = !{i32 7, !"uwtable", i32 2}
!8 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!9 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!10 = distinct !DISubprogram(name: "mk", scope: !1, file: !1, line: 4, type: !11, scopeLine: 4, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, retainedNodes: !32)
!11 = !DISubroutineType(types: !12)
!12 = !{!13, !13}
!13 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !14, size: 64)
!14 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "node", file: !1, line: 3, size: 192, elements: !15)
!15 = !{!16, !18, !23, !27, !30}
!16 = !DIDerivedType(tag: DW_TAG_member, name: "next", scope: !14, file: !1, line: 3, baseType: !17, size: 64)
!17 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !13)
!18 = !DIDerivedType(tag: DW_TAG_member, name: "cnt", scope: !14, file: !1, line: 3, baseType: !19, size: 64, offset: 64)
!19 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_long", file: !20, line: 106, baseType: !21)
!20 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/stdatomic.h", directory: "", checksumkind: CSK_MD5, checksum: "f17199a988fe91afffaf0f943ef87096")
!21 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !22)
!22 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!23 = !DIDerivedType(tag: DW_TAG_member, name: "b", scope: !14, file: !1, line: 3, baseType: !24, size: 8, offset: 128)
!24 = !DIDerivedType(tag: DW_TAG_typedef, name: "atomic_bool", file: !20, line: 97, baseType: !25)
!25 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !26)
!26 = !DIBasicType(name: "_Bool", size: 8, encoding: DW_ATE_boolean)
!27 = !DIDerivedType(tag: DW_TAG_member, name: "s", scope: !14, file: !1, line: 3, baseType: !28, size: 16, offset: 144)
!28 = !DIDerivedType(tag: DW_TAG_atomic_type, baseType: !29)
!29 = !DIBasicType(name: "short", size: 16, encoding: DW_ATE_signed)
!30 = !DIDerivedType(tag: DW_TAG_member, name: "plain", scope: !14, file: !1, line: 3, baseType: !31, size: 32, offset: 160)
!31 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!32 = !{!33, !34}
!33 = !DILocalVariable(name: "n", arg: 1, scope: !10, file: !1, line: 4, type: !13)
!34 = !DILocalVariable(name: "p", scope: !10, file: !1, line: 5, type: !13)
!35 = !DILocation(line: 0, scope: !10)
!36 = !DILocation(line: 5, column: 19, scope: !10)
!37 = !DILocation(line: 6, column: 2, scope: !10)
!38 = !{!39, !39, i64 0}
!39 = !{!"omnipotent char", !40, i64 0}
!40 = !{!"Simple C/C++ TBAA"}
!41 = !DILocation(line: 7, column: 18, scope: !10)
!42 = !DILocation(line: 7, column: 2, scope: !10)
!43 = !DILocation(line: 8, column: 18, scope: !10)
!44 = !DILocation(line: 8, column: 2, scope: !10)
!45 = !DILocation(line: 9, column: 18, scope: !10)
!46 = !DILocation(line: 9, column: 2, scope: !10)
!47 = !DILocation(line: 10, column: 5, scope: !10)
!48 = !DILocation(line: 10, column: 11, scope: !10)
!49 = !{!50, !51, i64 20}
!50 = !{!"node", !39, i64 0, !39, i64 8, !39, i64 16, !39, i64 18, !51, i64 20}
!51 = !{!"int", !39, i64 0}
!52 = !DILocation(line: 11, column: 2, scope: !10)
!53 = !DISubprogram(name: "malloc", scope: !54, file: !54, line: 676, type: !55, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!54 = !DIFile(filename: "/usr/include/stdlib.h", directory: "", checksumkind: CSK_MD5, checksum: "70a7e0604cc4c4a352d0e5389fa91c9d")
!55 = !DISubroutineType(types: !56)
!56 = !{!57, !58}
!57 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!58 = !DIDerivedType(tag: DW_TAG_typedef, name: "size_t", file: !59, line: 18, baseType: !60)
!59 = !DIFile(filename: "/usr/lib/llvm-21/lib/clang/21/include/__stddef_size_t.h", directory: "", checksumkind: CSK_MD5, checksum: "2c44e821a2b1951cde2eb0fb2e656867")
!60 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!61 = distinct !DISubprogram(name: "cp", scope: !1, file: !1, line: 13, type: !62, scopeLine: 13, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, retainedNodes: !64)
!62 = !DISubroutineType(types: !63)
!63 = !{null, !13, !13}
!64 = !{!65, !66}
!65 = !DILocalVariable(name: "a", arg: 1, scope: !61, file: !1, line: 13, type: !13)
!66 = !DILocalVariable(name: "b", arg: 2, scope: !61, file: !1, line: 13, type: !13)
!67 = !DILocation(line: 0, scope: !61)
!68 = !DILocation(line: 13, column: 48, scope: !61)
!69 = !DILocation(line: 13, column: 52, scope: !61)
!70 = distinct !DISubprogram(name: "init", scope: !1, file: !1, line: 15, type: !71, scopeLine: 15, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, retainedNodes: !74)
!71 = !DISubroutineType(types: !72)
!72 = !{null, !73}
!73 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !31, size: 64)
!74 = !{!75}
!75 = !DILocalVariable(name: "p", arg: 1, scope: !70, file: !1, line: 15, type: !73)
!76 = !DILocation(line: 0, scope: !70)
!77 = !DILocation(line: 15, column: 24, scope: !70)
!78 = !{!51, !51, i64 0}
!79 = !DILocation(line: 15, column: 29, scope: !70)
!80 = distinct !DISubprogram(name: "get", scope: !1, file: !1, line: 16, type: !81, scopeLine: 16, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !0, retainedNodes: !83)
!81 = !DISubroutineType(types: !82)
!82 = !{!31, !73}
!83 = !{!84}
!84 = !DILocalVariable(name: "p", arg: 1, scope: !80, file: !1, line: 16, type: !73)
!85 = !DILocation(line: 16, column: 26, scope: !80)
!86 = !DILocation(line: 0, scope: !80)
!87 = !DILocation(line: 16, column: 19, scope: !80)
