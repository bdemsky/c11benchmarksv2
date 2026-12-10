; ModuleID = 'msr.c'
source_filename = "msr.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@buf = dso_local local_unnamed_addr global [200 x i8] zeroinitializer, align 16, !dbg !0

; Function Attrs: nounwind sanitize_thread uwtable
define dso_local range(i32 0, 2) i32 @main() local_unnamed_addr #0 !dbg !17 {
  %1 = alloca i64, align 8, !DIAssignID !26
    #dbg_assign(i1 poison, !22, !DIExpression(), !26, ptr %1, !DIExpression(), !27)
  call void @llvm.lifetime.start.p0(i64 8, ptr nonnull %1) #6, !dbg !28
  %2 = call i32 @pthread_create(ptr noundef nonnull %1, ptr noundef null, ptr noundef nonnull @t, ptr noundef null) #6, !dbg !29
  br label %3, !dbg !30

3:                                                ; preds = %3, %0
  %4 = phi i64 [ 0, %0 ], [ %7, %3 ], !dbg !30
  %5 = shl i64 %4, 3, !dbg !30
  %6 = getelementptr inbounds i8, ptr @buf, i64 %5, !dbg !30
  call void @cds_store64(ptr %6), !dbg !30
  %7 = add nuw nsw i64 %4, 1, !dbg !30
  %8 = icmp eq i64 %7, 25, !dbg !30
  br i1 %8, label %9, label %3, !dbg !30

9:                                                ; preds = %3
  call void @llvm.memset.inline.p0.i64(ptr nonnull align 16 @buf, i8 0, i64 200, i1 false), !dbg !30
  call void @cds_load64(ptr %1), !dbg !31
  %10 = load i64, ptr %1, align 8, !dbg !31, !tbaa !32
  %11 = call i32 @pthread_join(i64 noundef %10, ptr noundef null) #6, !dbg !36
  call void @cds_load8(ptr getelementptr inbounds nuw (i8, ptr @buf, i64 150)), !dbg !37
  %12 = load i8, ptr getelementptr inbounds nuw (i8, ptr @buf, i64 150), align 2, !dbg !37, !tbaa !38
  %13 = icmp eq i8 %12, 7, !dbg !39
  %14 = zext i1 %13 to i32, !dbg !39
  call void @llvm.lifetime.end.p0(i64 8, ptr nonnull %1) #6, !dbg !40
  ret i32 %14, !dbg !41
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare !dbg !42 i32 @pthread_create(ptr noundef, ptr noundef, ptr noundef, ptr noundef) local_unnamed_addr #2

; Function Attrs: mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: none, inaccessiblemem: none) uwtable
define internal noalias noundef ptr @t(ptr readnone captures(none) %0) #3 !dbg !65 {
    #dbg_value(ptr poison, !67, !DIExpression(), !68)
  call void @cds_store8(ptr getelementptr inbounds nuw (i8, ptr @buf, i64 150)), !dbg !69
  store i8 1, ptr getelementptr inbounds nuw (i8, ptr @buf, i64 150), align 2, !dbg !69, !tbaa !38
  ret ptr null, !dbg !70
}

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.inline.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #4

declare !dbg !71 i32 @pthread_join(i64 noundef, ptr noundef) local_unnamed_addr #5

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nounwind
declare void @cds_load8(ptr) #6

; Function Attrs: nounwind
declare void @cds_store8(ptr) #6

; Function Attrs: nounwind
declare void @cds_load64(ptr) #6

; Function Attrs: nounwind
declare void @cds_store64(ptr) #6

attributes #0 = { nounwind sanitize_thread uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nofree norecurse nosync nounwind sanitize_thread willreturn memory(write, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { mustprogress nocallback nofree nounwind willreturn memory(argmem: write) }
attributes #5 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #6 = { nounwind }

!llvm.dbg.cu = !{!2}
!llvm.module.flags = !{!9, !10, !11, !12, !13, !14, !15}
!llvm.ident = !{!16}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(name: "buf", scope: !2, file: !3, line: 6, type: !5, isLocal: false, isDefinition: true)
!2 = distinct !DICompileUnit(language: DW_LANG_C11, file: !3, producer: "Ubuntu clang version 21.1.8 (6ubuntu1)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !4, splitDebugInlining: false, nameTableKind: None)
!3 = !DIFile(filename: "msr.c", directory: "/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix-pass/r2", checksumkind: CSK_MD5, checksum: "cad6fdf3a8c4c784e56c9b0566b72d4c")
!4 = !{!0}
!5 = !DICompositeType(tag: DW_TAG_array_type, baseType: !6, size: 1600, elements: !7)
!6 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!7 = !{!8}
!8 = !DISubrange(count: 200)
!9 = !{i32 7, !"Dwarf Version", i32 5}
!10 = !{i32 2, !"Debug Info Version", i32 3}
!11 = !{i32 1, !"wchar_size", i32 4}
!12 = !{i32 8, !"PIC Level", i32 2}
!13 = !{i32 7, !"PIE Level", i32 2}
!14 = !{i32 7, !"uwtable", i32 2}
!15 = !{i32 7, !"debug-info-assignment-tracking", i1 true}
!16 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!17 = distinct !DISubprogram(name: "main", scope: !3, file: !3, line: 8, type: !18, scopeLine: 8, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !21)
!18 = !DISubroutineType(types: !19)
!19 = !{!20}
!20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!21 = !{!22}
!22 = !DILocalVariable(name: "p", scope: !17, file: !3, line: 9, type: !23)
!23 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_t", file: !24, line: 27, baseType: !25)
!24 = !DIFile(filename: "/usr/include/x86_64-linux-gnu/bits/pthreadtypes.h", directory: "", checksumkind: CSK_MD5, checksum: "cbf5435bd7bfed052b1a09633f314dde")
!25 = !DIBasicType(name: "unsigned long", size: 64, encoding: DW_ATE_unsigned)
!26 = distinct !DIAssignID()
!27 = !DILocation(line: 0, scope: !17)
!28 = !DILocation(line: 9, column: 2, scope: !17)
!29 = !DILocation(line: 10, column: 2, scope: !17)
!30 = !DILocation(line: 11, column: 2, scope: !17)
!31 = !DILocation(line: 12, column: 15, scope: !17)
!32 = !{!33, !33, i64 0}
!33 = !{!"long", !34, i64 0}
!34 = !{!"omnipotent char", !35, i64 0}
!35 = !{!"Simple C/C++ TBAA"}
!36 = !DILocation(line: 12, column: 2, scope: !17)
!37 = !DILocation(line: 13, column: 9, scope: !17)
!38 = !{!34, !34, i64 0}
!39 = !DILocation(line: 13, column: 18, scope: !17)
!40 = !DILocation(line: 14, column: 1, scope: !17)
!41 = !DILocation(line: 13, column: 2, scope: !17)
!42 = !DISubprogram(name: "pthread_create", scope: !43, file: !43, line: 202, type: !44, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!43 = !DIFile(filename: "/usr/include/pthread.h", directory: "", checksumkind: CSK_MD5, checksum: "c665ae672368d86b0545524d35407e96")
!44 = !DISubroutineType(types: !45)
!45 = !{!20, !46, !48, !60, !64}
!46 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !47)
!47 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !23, size: 64)
!48 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !49)
!49 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !50, size: 64)
!50 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !51)
!51 = !DIDerivedType(tag: DW_TAG_typedef, name: "pthread_attr_t", file: !24, line: 62, baseType: !52)
!52 = distinct !DICompositeType(tag: DW_TAG_union_type, name: "pthread_attr_t", file: !24, line: 56, size: 448, elements: !53)
!53 = !{!54, !58}
!54 = !DIDerivedType(tag: DW_TAG_member, name: "__size", scope: !52, file: !24, line: 58, baseType: !55, size: 448)
!55 = !DICompositeType(tag: DW_TAG_array_type, baseType: !6, size: 448, elements: !56)
!56 = !{!57}
!57 = !DISubrange(count: 56)
!58 = !DIDerivedType(tag: DW_TAG_member, name: "__align", scope: !52, file: !24, line: 59, baseType: !59, size: 64)
!59 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!60 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !61, size: 64)
!61 = !DISubroutineType(types: !62)
!62 = !{!63, !63}
!63 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
!64 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !63)
!65 = distinct !DISubprogram(name: "t", scope: !3, file: !3, line: 7, type: !61, scopeLine: 7, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition | DISPFlagOptimized, unit: !2, retainedNodes: !66)
!66 = !{!67}
!67 = !DILocalVariable(name: "arg", arg: 1, scope: !65, file: !3, line: 7, type: !63)
!68 = !DILocation(line: 0, scope: !65)
!69 = !DILocation(line: 7, column: 38, scope: !65)
!70 = !DILocation(line: 7, column: 43, scope: !65)
!71 = !DISubprogram(name: "pthread_join", scope: !43, file: !43, line: 219, type: !72, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!72 = !DISubroutineType(types: !73)
!73 = !{!20, !23, !74}
!74 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !63, size: 64)
