set pagination off
set follow-fork-mode child
run
frame 5
print *this
print model->execution->get_num_threads()
