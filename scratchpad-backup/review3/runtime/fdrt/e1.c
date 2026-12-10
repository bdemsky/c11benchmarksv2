// single-threaded semantics; output compared with a native run
#define _GNU_SOURCE
#include <unistd.h>
#include <fcntl.h>
#include <poll.h>
#include <errno.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <signal.h>
#include <sys/eventfd.h>
#include <sys/select.h>
#include <sys/epoll.h>
#include <sys/ioctl.h>
#include <sys/uio.h>
#include <sys/socket.h>
#define P(...) do { printf(__VA_ARGS__); fflush(stdout);} while(0)
static int pl(int fd, short ev){ struct pollfd pf={fd,ev,0}; int k=poll(&pf,1,0); return k*1000+pf.revents; }
static int sel(int fd){ fd_set r; FD_ZERO(&r); FD_SET(fd,&r); struct timeval tv={0,0}; int k=select(fd+1,&r,0,0,&tv); return k*10+!!FD_ISSET(fd,&r); }
int main(){ int p[2]; char b[70000]; uint64_t v; int n;
  signal(SIGPIPE, SIG_IGN);
  // 1 nonblocking pipe
  pipe2(p, O_NONBLOCK|O_CLOEXEC);
  n=read(p[0],b,4); P("1a %d %d\n",n,n<0?errno:0);
  P("1b %d\n",pl(p[0],POLLIN)); P("1b2 %d\n",pl(p[1],POLLOUT));
  n=write(p[1],"hello",5); P("1c %d\n",n);
  P("1d %d %d\n",pl(p[0],POLLIN),sel(p[0]));
  n=read(p[0],b,0); P("1e %d\n",n);
  n=read(p[0],b,2); P("1f %d\n",n);
  ioctl(p[0],FIONREAD,&n); P("1g %d\n",n);
  n=read(p[0],b,10); P("1h %d\n",n);
  n=read(p[0],b,10); P("1i %d %d\n",n,n<0?errno:0);
  // fill
  memset(b,0,sizeof b); long tot=0; while((n=write(p[1],b,sizeof b))>0) tot+=n; P("1j %ld %d\n",tot,errno);
  P("1k %d\n",pl(p[1],POLLOUT)); 
  tot=0; while((n=read(p[0],b,sizeof b))>0) tot+=n; P("1l %ld %d\n",tot,errno);
  // dup and EOF
  int d=dup(p[1]); close(p[1]); P("2a %d\n",pl(p[0],POLLIN));
  n=read(p[0],b,1); P("2b %d %d\n",n,n<0?errno:0);
  write(d,"x",1); close(d); P("2c %d\n",pl(p[0],POLLIN));
  n=read(p[0],b,4); P("2d %d\n",n); P("2e %d\n",pl(p[0],POLLIN)); n=read(p[0],b,4); P("2f %d\n",n); P("2g %d\n",sel(p[0]));
  close(p[0]);
  // blocking pipe, EOF with dup2
  pipe(p); int d2=dup2(p[1],100); close(p[1]); write(100,"ab",2); n=read(p[0],b,1); P("3a %d\n",n); close(100); n=read(p[0],b,5); P("3b %d\n",n); n=read(p[0],b,5); P("3c %d\n",n);
  close(p[0]);
  // EPIPE
  pipe(p); close(p[0]); n=write(p[1],"x",1); P("4a %d %d\n",n,n<0?errno:0); P("4b %d\n",pl(p[1],POLLOUT)); close(p[1]);
  // fd reuse: new pipe on same numbers after data left in old
  pipe(p); write(p[1],"abc",3); close(p[0]); close(p[1]); int q[2]; pipe2(q,O_NONBLOCK); P("5a %d %d\n", q[0]==p[0], pl(q[0],POLLIN)); n=read(q[0],b,3); P("5b %d\n",n); close(q[0]); close(q[1]);
  // reuse by a socketpair and a file
  pipe(p); write(p[1],"abc",3); close(p[0]); close(p[1]); int s[2]; socketpair(AF_UNIX,SOCK_STREAM,0,s); P("5c %d %d\n", s[0]==p[0], pl(s[0],POLLIN)); write(s[1],"zz",2); P("5d %d\n",pl(s[0],POLLIN)); n=read(s[0],b,5); P("5e %d\n",n); close(s[0]); close(s[1]);
  // eventfd
  int e=eventfd(3,EFD_NONBLOCK); P("6a %d\n",pl(e,POLLIN|POLLOUT)); n=read(e,&v,8); P("6b %d %lu\n",n,v); n=read(e,&v,8); P("6c %d %d\n",n,errno);
  v=0; n=write(e,&v,8); P("6d %d %d\n",n,pl(e,POLLIN)); v=5; write(e,&v,8); v=7; write(e,&v,8); n=read(e,&v,8); P("6e %d %lu\n",n,v);
  n=read(e,&v,4); P("6f %d %d\n",n,errno); v=1; write(e,&v,8); n=read(e,&v,4); P("6g %d %d\n",n,errno); n=write(e,&v,4); P("6h %d %d\n",n,errno);
  v=~0ull; n=write(e,&v,8); P("6i %d %d\n",n,errno); v=~0ull-1; n=write(e,&v,8); P("6i2 %d %d\n",n,errno);
  eventfd_t ev; n=eventfd_read(e,&ev); P("6j %d %lu\n",n,ev); n=eventfd_write(e,2); n=eventfd_read(e,&ev); P("6k %d %lu\n",n,ev);
  int ed=dup(e); close(e); v=4; write(ed,&v,8); P("6l %d\n",pl(ed,POLLIN)); n=read(ed,&v,8); P("6m %d %lu\n",n,v); close(ed);
  e=eventfd(2,EFD_SEMAPHORE|EFD_NONBLOCK); n=read(e,&v,8); P("7a %d %lu\n",n,v); n=read(e,&v,8); P("7b %d %lu\n",n,v); n=read(e,&v,8); P("7c %d %d\n",n,errno); close(e);
  // readv/writev/recv on pipe
  pipe2(p,O_NONBLOCK); struct iovec iv={"hey",3}; n=writev(p[1],&iv,1); P("8a %d %d\n",n,pl(p[0],POLLIN)); n=read(p[0],b,8); P("8b %d\n",n);
  write(p[1],"hey",3); struct iovec ir={b,8}; n=readv(p[0],&ir,1); P("8c %d %d\n",n,pl(p[0],POLLIN)); n=read(p[0],b,8); P("8d %d %d\n",n,n<0?errno:0);
  close(p[0]); close(p[1]);
  // epoll on pipe and eventfd
  pipe(p); e=eventfd(0,0); int ep=epoll_create1(0); struct epoll_event ee={EPOLLIN,{.fd=p[0]}}, eo[4]; epoll_ctl(ep,EPOLL_CTL_ADD,p[0],&ee); ee.data.fd=e; ee.events=EPOLLIN|EPOLLET; epoll_ctl(ep,EPOLL_CTL_ADD,e,&ee);
  n=epoll_wait(ep,eo,4,0); P("9a %d\n",n); n=epoll_wait(ep,eo,4,5); P("9a2 %d\n",n); write(p[1],"x",1); v=1; write(e,&v,8); n=epoll_wait(ep,eo,4,-1); P("9b %d\n",n); n=epoll_wait(ep,eo,4,-1); P("9c %d %d\n",n,eo[0].data.fd==p[0]);
  read(p[0],b,1); n=epoll_pwait(ep,eo,4,3,0); P("9d %d\n",n); close(p[1]); n=epoll_wait(ep,eo,4,-1); P("9e %d %x\n",n,eo[0].events);
  // poll misc
  struct pollfd pf[3]={{-1,POLLIN,0},{p[0],POLLIN,0},{0,0,0}}; n=poll(pf,2,-1); P("10a %d %d %d\n",n,pf[0].revents,pf[1].revents);
  n=poll(0,0,20); P("10b %d\n",n); n=poll(pf,1,20); P("10c %d\n",n);
  struct timeval tv={0,5000}; n=select(0,0,0,0,&tv); P("10d %d %ld\n",n,(long)tv.tv_usec);
  fd_set w; FD_ZERO(&w); pipe(q); FD_SET(q[1],&w); fd_set r; FD_ZERO(&r); FD_SET(q[0],&r); n=select(q[1]+1,&r,&w,0,0); P("10e %d %d %d\n",n,!!FD_ISSET(q[0],&r),!!FD_ISSET(q[1],&w));
  write(q[1],"x",1); FD_SET(q[0],&r); struct timespec ts={1,0}; n=pselect(q[1]+1,&r,&w,0,&ts,0); P("10f %d %d %d\n",n,!!FD_ISSET(q[0],&r),!!FD_ISSET(q[1],&w));
  struct pollfd pg[2]={{q[0],POLLIN,0},{q[1],POLLOUT,0}}; n=ppoll(pg,2,&ts,0); P("10g %d %d %d\n",n,pg[0].revents,pg[1].revents);
  int fl=open("/etc/passwd",O_RDONLY); struct pollfd ph[2]={{fl,POLLIN,0},{e,POLLIN,0}}; n=poll(ph,2,-1); P("10h %d %d %d\n",n,ph[0].revents,ph[1].revents);
  return 0; }
