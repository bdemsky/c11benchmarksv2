/** @file main.cc
 *  @brief Entry point for the model checker.
 */

#include <unistd.h>
#include <getopt.h>
#include <string.h>
#include <dlfcn.h>

#include "common.h"
#include "output.h"

#include "datarace.h"

/* global "model" object */
#include "model.h"
#include "params.h"
#include "snapshot-interface.h"
#include "plugins.h"

void param_defaults(struct model_params *params)
{
	params->verbose = !!DBG_ENABLED();
	params->maxexecutions = 10;
	params->traceminsize = 0;
	params->checkthreshold = 500000;
	params->removevisible = false;
	params->nofork = false;
	params->trust = false;
	params->trustall = false;
	params->trustbound = 100000;
	params->trustsclimit = 1000000;
	params->trusttimeouts = 2;
}

static void print_usage(struct model_params *params)
{
	ModelVector<TraceAnalysis *> * registeredanalysis=getRegisteredTraceAnalysis();
	/* Reset defaults before printing */
	param_defaults(params);

	model_print(
		"Copyright (c) 2013 Regents of the University of California. All rights reserved.\n"
		"Distributed under the GPLv2\n"
		"Written by Brian Norris and Brian Demsky\n"
		"\n"
		"Usage: C11TESTER=[MODEL-CHECKER OPTIONS]\n"
		"\n"
		"MODEL-CHECKER OPTIONS can be any of the model-checker options listed below. Arguments\n"
		"provided after the `--' (the PROGRAM ARGS) are passed to the user program.\n"
		"\n"
		"Model-checker options:\n"
		"-h, --help                  Display this help message and exit\n"
		"-v[NUM], --verbose[=NUM]    Print verbose execution information. NUM is optional:\n"
		"                              0 is quiet; 1 shows valid executions; 2 is noisy;\n"
		"                              3 is noisier.\n"
		"                              Default: %d\n"
		"-t, --analysis=NAME         Use Analysis Plugin.\n"
		"-o, --options=NAME          Option for previous analysis plugin.  \n"
		"-x, --maxexec=NUM           Maximum number of executions.\n"
		"                            Default: %u\n"
		"                            -o help for a list of options\n"
		"-n                          No fork\n"
		"-m, --minsize=NUM           Minimum number of actions to keep (not with -g)\n"
		"                            Default: %u\n"
		"-f, --freqfree=NUM          Frequency to free actions\n"
		"                            Default: %u\n"
		"-r, --removevisible         Free visible writes\n"
		"-g, --genmc                 Exhaustive exploration of all reads-from\n"
		"                            equivalence classes (TruSt / GenMC algorithm)\n"
		"-G, --genmc-all             Like -g, but keep exploring after a bug\n"
		"-b, --genmc-bound=NUM       With -g: cut off an execution after NUM events\n"
		"                            and count it as blocked (non-terminating loops).\n"
		"                            Default: %d\n"
		"-S, --genmc-sc-limit=NUM    With -g: steps of one SC consistency search\n"
		"                            before it gives up (0: no limit); a check that\n"
		"                            gives up is reported and makes the exploration\n"
		"                            incomplete.  Default: %d\n"
		"-T, --genmc-timeouts=NUM    With -g: a timed wait, sleep or yield times out\n"
		"                            at most NUM times in a row at one call site with\n"
		"                            no atomic write in between; the next one blocks\n"
		"                            until a write changes what the loop read (raise\n"
		"                            it for retry loops that give up after more).\n"
		"                            Default: %d\n",
		params->verbose,
		params->maxexecutions,
		params->traceminsize,
		params->checkthreshold,
		params->trustbound,
		params->trustsclimit,
		params->trusttimeouts);
	model_print("Analysis plugins:\n");
	for(unsigned int i=0;i<registeredanalysis->size();i++) {
		TraceAnalysis * analysis=(*registeredanalysis)[i];
		model_print("%s\n", analysis->name());
	}
	exit(EXIT_SUCCESS);
}

bool install_plugin(char * name) {
	ModelVector<TraceAnalysis *> * registeredanalysis=getRegisteredTraceAnalysis();
	ModelVector<TraceAnalysis *> * installedanalysis=getInstalledTraceAnalysis();

	for(unsigned int i=0;i<registeredanalysis->size();i++) {
		TraceAnalysis * analysis=(*registeredanalysis)[i];
		if (strcmp(name, analysis->name())==0) {
			installedanalysis->push_back(analysis);
			return false;
		}
	}
	model_print("Analysis %s Not Found\n", name);
	return true;
}

void parse_options(struct model_params *params) {
	const char *shortopts = "hrngGb:S:T:t:o:x:v::m:f:";
	const struct option longopts[] = {
		{"help", no_argument, NULL, 'h'},
		{"genmc", no_argument, NULL, 'g'},
		{"genmc-all", no_argument, NULL, 'G'},
		{"genmc-bound", required_argument, NULL, 'b'},
		{"genmc-sc-limit", required_argument, NULL, 'S'},
		{"genmc-timeouts", required_argument, NULL, 'T'},
		{"removevisible", no_argument, NULL, 'r'},
		{"analysis", required_argument, NULL, 't'},
		{"options", required_argument, NULL, 'o'},
		{"maxexecutions", required_argument, NULL, 'x'},
		{"verbose", optional_argument, NULL, 'v'},
		{"minsize", required_argument, NULL, 'm'},
		{"freqfree", required_argument, NULL, 'f'},
		{0, 0, 0, 0}	/* Terminator */
	};
	int opt, longindex;
	bool error = false;
	char * options = getenv("C11TESTER");

	if (options == NULL)
		return;
	int argc = 1;
	int index;
	for(index = 0;options[index]!=0;index++) {
		if (options[index] == ' ')
			argc++;
	}
	argc++;	//first parameter is executable name
	char optcpy[index + 1];
	real_memcpy(optcpy, options, index+1);
	char * argv[argc + 1];
	argv[0] = (char *) "c11tester";
	argv[1] = optcpy;
	int count = 2;
	for(index = 0;optcpy[index]!=0;index++) {
		if (optcpy[index] == ' ') {
			argv[count++] = &optcpy[index+1];
			optcpy[index] = 0;
		}
	}
	argv[count] = NULL;

	/* The program may already have run getopt: start a fresh scan (0
	 * also resets glibc's internal state) and give it back its state. */
	int saved_optind = optind, saved_opterr = opterr, saved_optopt = optopt;
	char *saved_optarg = optarg;
	optind = 0;

	/* The program may define its own getopt_long (tracy-capture links a
	 * minimal POSIX port that exports getopt/getopt_long/optind): the
	 * dynamic linker then binds our call to it, and that port neither
	 * understands optind = 0 nor long options.  Use libc's. */
	typedef int (*getopt_long_t)(int, char *const *, const char *, const struct option *, int *);
	static getopt_long_t libc_getopt_long = NULL;
	if (libc_getopt_long == NULL) {
		libc_getopt_long = (getopt_long_t)dlsym(RTLD_NEXT, "getopt_long");
		if (libc_getopt_long == NULL)
			libc_getopt_long = getopt_long;
	}

	while (!error && (opt = libc_getopt_long(argc, argv, shortopts, longopts, &longindex)) != -1) {
		switch (opt) {
		case 'h':
			print_usage(params);
			break;
		case 'G':
			params->trustall = true;
			/* fall through */
		case 'g':
			params->trust = true;
			break;
		case 'b':
			params->trustbound = atoi(optarg);
			break;
		case 'S':
			params->trustsclimit = atoi(optarg);
			break;
		case 'T':
			params->trusttimeouts = atoi(optarg);
			if (params->trusttimeouts < 1)
				params->trusttimeouts = 1;
			break;
		case 'n':
			params->nofork = true;
			break;
		case 'x':
			params->maxexecutions = atoi(optarg);
			break;
		case 'v':
			params->verbose = optarg ? atoi(optarg) : 1;
			break;
		case 't':
			if (install_plugin(optarg))
				error = true;
			break;
		case 'm':
			params->traceminsize = atoi(optarg);
			break;
		case 'f':
			params->checkthreshold = atoi(optarg);
			break;
		case 'r':
			params->removevisible = true;
			break;
		case 'o':
		{
			ModelVector<TraceAnalysis *> * analyses = getInstalledTraceAnalysis();
			if ( analyses->size() == 0 || (*analyses)[analyses->size()-1]->option(optarg))
				error = true;
		}
		break;
		default:	/* '?' */
			error = true;
			break;
		}
	}

	optind = saved_optind;
	opterr = saved_opterr;
	optopt = saved_optopt;
	optarg = saved_optarg;

	if (error)
		print_usage(params);
	/* -m frees old actions during an execution (collectActions), but TruSt
	 * keeps every action of the execution (its graph's execAct, the SC
	 * check, the revisit computation) until the execution ends */
	if (params->trust && params->traceminsize != 0) {
		model_print("C11Tester: -g/-G cannot be combined with -m (freeing actions)\n");
		exit(EXIT_FAILURE);
	}
}

void install_trace_analyses(ModelExecution *execution) {
	ModelVector<TraceAnalysis *> * installedanalysis=getInstalledTraceAnalysis();
	for(unsigned int i=0;i<installedanalysis->size();i++) {
		TraceAnalysis * ta=(*installedanalysis)[i];
		ta->setExecution(execution);
		model->add_trace_analysis(ta);
		/** Call the installation event for each installed plugin */
		ta->actionAtInstallation();
	}
}
