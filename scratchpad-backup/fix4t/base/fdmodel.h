/** @file fdmodel.h
 *  @brief Pipes and eventfds as model objects (pipe.cc).
 */
#ifndef __FDMODEL_H__
#define __FDMODEL_H__

#define FDM_IN 1	/* data (or an eventfd count) to read */
#define FDM_HUP 2	/* every write end of the pipe is closed */

/** Readability of a modelled read end, by an acquire load of its channel
 *  word: FDM_IN|FDM_HUP bits, or -1 if 'fd' is not a modelled read end. */
int fdm_readable(int fd);

#endif
