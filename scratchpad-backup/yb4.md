| Test | c11 execs (complete/buggy) | c11 wall | outcome | native (3 reps) |
|---|---|---|---|---|
| log-test-LogTest.TestReuseLastSegment | -/- | 44.3 s | killed by signal 9 (rc 137) | 0.8 s |
| log-test-LogTest.TestReuseLastSegmentWithDirectIO | -/- | 45.2 s | killed by signal 9 (rc 137) | 1.3 s |
| log-test-LogTest.TestMultipleEntriesInABatch | -/- | 45.5 s | killed by signal 9 (rc 137) | 0.6 s |
| log-test-LogTest.TestFsync | 3/0 | 2.3 s | gtest pass 3, fail 0 | 0.6 s |
| log-test-LogTest.TestFsyncInterval | -/- | 46.7 s | killed by signal 9 (rc 137) | 0.6 s |
| log-test-LogTest.TestFsyncIntervalPhysical | -/- | 45.7 s | killed by signal 9 (rc 137) | 0.7 s |
| log-test-LogTest.TestFsyncDataSize | -/- | 90.9 s | timeout, no execution finished | 4.8 s |
| log-test-LogTest.TestOverdueEntrySyncsWithoutFurtherAppends | 3/0 | 2.0 s | gtest pass 3, fail 0 | 1.0 s |
| log-test-LogTest.TestBackgroundSyncIsNoOpUnderDurableWalWrite | 3/0 | 2.1 s | gtest pass 3, fail 0 | 0.6 s |
| log-test-LogTest.TestNoBackgroundSyncWhenIntervalDisabled | 3/0 | 2.1 s | gtest pass 3, fail 0 | 1.2 s |
| log-test-LogTest.WalStateAfterTailReplacedByEarlierTerm | -/- | 50.1 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.WalStateOfReplayedEntriesWithoutActiveSegment | -/- | 47.4 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.WalStateOfReplayedEntriesAfterCloseWithoutActiveSegment | -/- | 46.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestSizeIsMaintained | -/- | 46.7 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestLogNotTrimmed | 3/0 | 2.3 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.TestBlankLogFile | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.TestTruncateLogInEntry | -/- | 46.8 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestTruncateLogInHeader | -/- | 44.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestCorruptLogInEntry | -/- | 46.0 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestCorruptLogInHeader | -/- | 45.9 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestLogMetrics | -/- | 91.1 s | timeout, no execution finished | 1.8 s |
| log-test-LogTest.TestLogMetricsWithSegmentReuse | -/- | 90.9 s | timeout, no execution finished | 0.9 s |
| log-test-LogTest.TestWalSyncOverdueMetric | -/- | 44.9 s | killed by signal 9 (rc 137) | 4.8 s |
| log-test-LogTest.TestWalSyncOverdueMetricUnderDurableWalWrite | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.6 s |
| log-test-LogTest.TestWalSyncOverdueMetricWhenIntervalDisabled | 3/0 | 2.6 s | gtest pass 3, fail 0 | 1.2 s |
| log-test-LogTest.TestSegmentRollover | -/- | 90.9 s | timeout, no execution finished | 1.7 s |
| log-test-LogTest.TestWriteAndReadToAndFromInProgressSegment | -/- | 47.0 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestGCWithLogRunning | -/- | 46.4 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.ReadReplicatesInRangeDuringConcurrentLogClose | -/- | 46.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestGCOfIndexChunks | -/- | 46.7 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestRetentionDiagnostics | -/- | 46.7 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestWaitUntilAllFlushed | -/- | 1.3 s | killed by signal 11 (rc 139); 1 race reports | 0.5 s |
| log-test-LogTest.TestLogReopenAndGC | -/- | 47.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestWriteManyBatches | -/- | 48.3 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestLogReader | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.TestLogReaderReturnsLatestSegmentIfIndexEmpty | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.TestOpIdUtils | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.TestReadLogWithReplacedReplicates | -/- | 46.1 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestReadReplicatesHighIndex | -/- | 44.7 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestReadReplicatesWithInsufficientMemory | -/- | 41.6 s | killed by signal 9 (rc 137) | 0.9 s |
| log-test-LogTest.TestReadReplicatesWithOnlyPartialMemory | -/- | 76.8 s | killed by signal 9 (rc 137) | 0.9 s |
| log-test-LogTest.TestReadReplicatesInRangeWithZeroMaxBytes | -/- | 45.0 s | killed by signal 9 (rc 137) | 0.6 s |
| log-test-LogTest.AllocateSegmentAndRollOver | -/- | 42.4 s | killed by signal 9 (rc 137); 1 race reports | 0.5 s |
| log-test-LogTest.ConcurrentAllocateSegmentAndRollOver | -/- | 41.6 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.CopyTo | -/- | 42.3 s | killed by signal 9 (rc 137) | 0.6 s |
| log-test-LogTest.CopyToWithConcurrentGc | -/- | 55.9 s | killed by signal 9 (rc 137) | 0.7 s |
| log-test-LogTest.CopyUpTo | -/- | 46.9 s | killed by signal 9 (rc 137) | 0.9 s |
| log-test-LogTest.CopyUpToPastOverwrittenEntryWithSameIndex | -/- | 47.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.CopyUpToLastEntryOfSegmentSkipsRead | -/- | 46.4 s | killed by signal 9 (rc 137) | 0.4 s |
| log-test-LogTest.CopyToFromInitializedStateReusingLastSegment | -/- | 46.5 s | killed by signal 9 (rc 137) | 0.7 s |
| log-test-LogTest.CopyToFromInitializedStateRebuildingLastSegment | -/- | 47.8 s | killed by signal 9 (rc 137) | 0.4 s |
| log-test-LogTest.CopyToFromInitializedStateFooterlessSingleSegment | -/- | 49.1 s | killed by signal 9 (rc 137) | 0.7 s |
| log-test-LogTest.TestLogIndex | -/- | 46.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.AsyncRolloverMarker | -/- | 49.3 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestSegmentAllocationFailureAndRecovery | -/- | 45.6 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.LazySegmentAllocation | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.QuiescentMarker | -/- | 1.1 s | killed by signal 11 (rc 139) | 0.5 s |
| log-test-LogTest.QuiescentMarkerLeftoverSegments | -/- | 47.8 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.CloseActiveSegmentDropsAllocatedSegment | -/- | 47.2 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.QuiescentMarkerResetsSegmentSize | -/- | 48.4 s | killed by signal 9 (rc 137) | 0.7 s |
| mt-log-test-MultiThreadedLogTest.TestAppends | 3/0 | 2.4 s | gtest pass 3, fail 0; 2 race reports | 0.5 s |
| tablet_peer-test-TabletPeerTest.TestLogAnchorsAndGC | -/- | 38.7 s | killed by signal 9 (rc 137) | 0.5 s |
| tablet_peer-test-TabletPeerTest.TestActiveOperationPreventsLogGC | -/- | 39.1 s | killed by signal 9 (rc 137) | 0.5 s |
| tablet_peer-test-TabletPeerTest.TestRollLogAfterTabletPeerShutdown | -/- | 38.9 s | killed by signal 9 (rc 137) | 0.4 s |
