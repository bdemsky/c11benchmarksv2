set follow-fork-mode child
set detach-on-fork on
set pagination off
handle SIGSEGV stop print
run gtp -model tests/models/b1c6nbt.bin.gz -config configs/gtp_example.cfg -override-config numSearchThreads=2,maxVisits=40,logDir=,logToStderr=false,numNNServerThreadsPerModel=1,nnMaxBatchSize=4,ponderingEnabled=false,numEigenThreadsPerModel=1 < /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gtp.in
bt 6
frame 1
info locals
print model->execution->get_last_action(model->get_current_thread_id())
print *$
print *($$->reads_from)
print $$2->reads_from->cv
