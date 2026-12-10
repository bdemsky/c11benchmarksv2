#include "action.h"
#include <stdio.h>
int main(){printf("%d %d %d %d %d %d %d\n",ATOMIC_WRITE,ATOMIC_RMW,ATOMIC_READ,ATOMIC_RMWR,ATOMIC_NOP,READY_FREE,NONATOMIC_WRITE);}
