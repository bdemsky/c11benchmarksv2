; CDSPass must leave naked functions alone: they have no prologue, and the
; calls it adds (cds_func_entry, cds_store32, the atomic load, and the
; invoke/landingpad of the exit cleanup) would run without a stack frame.
; Clang allows only asm in naked functions, so this is IR (not run by
; regress/run.sh).  Check by hand; the count must be 0:
;   opt-21 -load-pass-plugin $CDSPASS -passes=cds -S pass-naked.ll -o - | grep -c 'cds_'
target triple = "x86_64-pc-linux-gnu"
@g = global i32 0
define void @f() naked {
  store i32 1, ptr @g
  %v = load atomic i32, ptr @g seq_cst, align 4
  call void asm sideeffect "ret", ""()
  unreachable
}
