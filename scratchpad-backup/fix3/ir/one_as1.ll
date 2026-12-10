; ModuleID = 'sw_latch.ll'
source_filename = "sw_latch.ll"
target triple = "x86_64-pc-linux-gnu"

define i32 @as1(ptr addrspace(1) %p) {
  %n = load atomic i32, ptr addrspace(1) %p seq_cst, align 4
  store atomic i32 %n, ptr addrspace(1) %p seq_cst, align 4
  %v = load volatile i32, ptr addrspace(1) %p, align 4
  %o = atomicrmw add ptr addrspace(1) %p, i32 1 seq_cst, align 4
  ret i32 %v
}
