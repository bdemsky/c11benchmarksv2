import sys
R=sys.argv[1]
def edit(p, pairs):
    p=R+'/'+p; s=open(p).read()
    for a,b in pairs:
        assert s.count(a)==1,(p,a)
        s=s.replace(a,b)
    open(p,'w').write(s)
edit('include/mutex.h',[('	uint64_t word;	/* TruSt mode: the lock is an atomic word (0 free, 1 held) */',
'''	uint64_t word;	/* TruSt mode: the lock is an atomic word (0 free, 1 held) */
	uint64_t *wordp;	/* where the word lives: &word, or the user's
				   pthread_mutex_t, whose address is stable
				   across executions */'''),
('	struct mutex_state * get_state() {return &state;}','''	struct mutex_state * get_state() {return &state;}
	/** TruSt mode: keep the lock word at p (at least 8 bytes owned by
	 *  this mutex, e.g. the pthread_mutex_t it implements). */
	void set_word_location(void *p);''')])
edit('mutex.cc',[('''	state.word = 0;
	if (trust)
		resetShadow(&state.word, sizeof(state.word));
}''','''	state.word = 0;
	state.wordp = &state.word;
	if (trust)
		resetShadow(&state.word, sizeof(state.word));
}

void mutex::set_word_location(void *p)
{
	state.wordp = (uint64_t *) p;
	*state.wordp = 0;
	if (trust)
		resetShadow(state.wordp, sizeof(uint64_t));
}'''),
('''	uint64_t old = model_rmwrcas_action_helper(&state->word, TRUST_ACQ, 0, sizeof(state->word), pos);
	if (old == 0) {
		model_rmw_action_helper(&state->word, 1, TRUST_ACQ, pos);
		state->word = 1;
		return true;
	}
	model_rmwc_action_helper(&state->word, TRUST_ACQ, pos);''','''	uint64_t old = model_rmwrcas_action_helper(state->wordp, TRUST_ACQ, 0, sizeof(uint64_t), pos);
	if (old == 0) {
		model_rmw_action_helper(state->wordp, 1, TRUST_ACQ, pos);
		*state->wordp = 1;
		return true;
	}
	model_rmwc_action_helper(state->wordp, TRUST_ACQ, pos);'''),
('		cds_atomic_store64(&state.word, 0, TRUST_REL, "mutex unlock");','		cds_atomic_store64(state.wordp, 0, TRUST_REL, "mutex unlock");')])
edit('pthread.cc',[('''	cdsc::snapmutex *m = new cdsc::snapmutex(mutex_type);
''','''	cdsc::snapmutex *m = new cdsc::snapmutex(mutex_type);
	if (trust)
		m->set_word_location(p_mutex);
''')])
