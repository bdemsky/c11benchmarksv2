/* BLAS/LAPACK stubs: the image has no libblas/liblapack. faiss (vector index) is
   linked into arangodbtests but never called by the workloads; abort if it is. */
#include <stdlib.h>
int dgemm_(void) { abort(); }
int dgesvd_(void) { abort(); }
int dgetrf_(void) { abort(); }
int dgetri_(void) { abort(); }
int dsyev_(void) { abort(); }
int sgelsd_(void) { abort(); }
int sgemm_(void) { abort(); }
int sgemv_(void) { abort(); }
int sgeqrf_(void) { abort(); }
int sgesvd_(void) { abort(); }
int sgetrf_(void) { abort(); }
int sgetri_(void) { abort(); }
int sorgqr_(void) { abort(); }
int ssyrk_(void) { abort(); }
