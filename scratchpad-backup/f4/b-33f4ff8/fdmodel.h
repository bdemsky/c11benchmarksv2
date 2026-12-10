/** @file fdmodel.h
 *  @brief Pipes and eventfds as model objects (pipe.cc).
 */
#ifndef __FDMODEL_H__
#define __FDMODEL_H__

#define FDM_IN 1	/* data (or an eventfd count) to read */
#define FDM_HUP 2	/* every write end of the pipe is closed */

#include <stdint.h>

/** Is fd the read end of a channel in the model (no load)? */
bool fdm_modelled(int fd);
/** Readability of a modelled read end, by an acquire load of its channel
 *  word: FDM_IN|FDM_HUP bits, or -1 if 'fd' is not a modelled read end.
 *  kernel_in: the kernel says it is readable (if the model says it is
 *  empty, a writer the model does not see wrote: the channel leaves the
 *  model, -1). */
int fdm_readable(int fd, bool kernel_in);
/** Fuzzing: the channels' change count, and a wait until it differs from
 *  gen (a futex wait: a write, close or escape of any channel ends it). */
uint32_t fdm_gen();
void fdm_wait(uint32_t gen);
/** fd was closed: drop it from the kept epoll interest lists (epoll.cc). */
void epm_closed(int fd);

#endif
