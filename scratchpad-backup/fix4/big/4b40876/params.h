#ifndef __PARAMS_H__
#define __PARAMS_H__

/**
 * Model checker parameter structure. Holds run-time configuration options for
 * the model checker.
 */
struct model_params {
	int maxexecutions;
	bool nofork;
	modelclock_t traceminsize;
	modelclock_t checkthreshold;
	bool removevisible;
	/** @brief Exhaustive TruSt (GenMC-style) exploration */
	bool trust;
	/** @brief In TruSt mode, keep exploring after a bug */
	bool trustall;
	/** @brief In TruSt mode, events per execution before it is cut off */
	int trustbound;
	/** @brief In TruSt mode, steps of one SC consistency search before
	 *  it gives up (0: no limit) */
	int trustsclimit;
	/** @brief In TruSt mode, timeouts in a row at one call site with no
	 *  atomic write in between before the next one blocks */
	int trusttimeouts;

	/** @brief Verbosity (0 = quiet; 1 = noisy; 2 = noisier) */
	int verbose;
};

void param_defaults(struct model_params *params);

#endif	/* __PARAMS_H__ */
