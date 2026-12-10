; Loop inversion with a preheader that branches to the header twice
; (br i1 %c, %h, %h): the header phi has an entry per edge, and removing
; only one left the function broken for the verifier.  Such loops are no
; longer inverted.  Not run by regress/run.sh; check by hand (must succeed):
;   opt-21 -load-pass-plugin $CDSPASS -passes=cds pass-invert-dup-edge.ll -o /dev/null
target triple = "x86_64-pc-linux-gnu"
@x = external global i32
define i32 @f(i1 %c) {
entry:
  br i1 %c, label %h, label %h
h:
  %ok = phi i32 [ 0, %entry ], [ 0, %entry ], [ %v, %body ]
  %t = icmp eq i32 %ok, 0
  br i1 %t, label %body, label %exit
body:
  %v = load atomic i32, ptr @x seq_cst, align 4
  br label %h
exit:
  ret i32 0
}
