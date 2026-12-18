// Built WITHOUT the CDSPass plugin: an uninstrumented library routine.
extern "C" void lib_append(char *buf, char c) { int n = 0; while (buf[n]) n++; buf[n] = c; }
