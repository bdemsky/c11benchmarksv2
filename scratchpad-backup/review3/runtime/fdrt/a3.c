// fdopen/fclose on pipe ends, then fd number reuse by a regular file
#include <unistd.h>
#include <fcntl.h>
#include <pthread.h>
#include <stdio.h>
#include <assert.h>
int main(){ int p[2]; pipe(p);
  FILE *r = fdopen(p[0],"r"), *w = fdopen(p[1],"w");
  fclose(w); fclose(r);
  int fd = open("/etc/passwd", O_RDONLY); char b[8];
  int n = read(fd,b,8); printf("fd=%d p0=%d rc=%d\n",fd,p[0],n); assert(n==8);
  close(fd); return 0; }
