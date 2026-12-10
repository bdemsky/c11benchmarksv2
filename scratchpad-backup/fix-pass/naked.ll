target triple = "x86_64-pc-linux-gnu"
@g = global i32 0
define void @f() naked {
  store i32 1, ptr @g
  %v = load atomic i32, ptr @g seq_cst, align 4
  call void asm sideeffect "ret", ""()
  unreachable
}
