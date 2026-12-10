set follow-fork-mode child
set pagination off
handle SIGSEGV nostop noprint
run gtp -model tests/models/b1c6nbt.bin.gz -config configs/gtp_example.cfg -override-config numSearchThreads=1,maxVisits=40,logDir=,logToStderr=false,numNNServerThreadsPerModel=1,nnMaxBatchSize=4,ponderingEnabled=false,numEigenThreadsPerModel=1 < /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gtp.in
frame function Search::runWholeSearch
info locals
thread apply all bt 6
