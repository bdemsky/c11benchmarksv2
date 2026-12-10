// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: pruned \(inconsistent\) executions: 0
// C++ timed waits read the clock (steady_clock) in libstdc++: in -g the
// real clock made replays of this program diverge (review round 2,
// finding 9).  See virtual-clock.c.
#include <semaphore>
#include <thread>
#include <chrono>
std::counting_semaphore<4> s(0);
int main(){ std::thread t([&]{ s.release(); });
	while (!s.try_acquire_for(std::chrono::milliseconds(1))) ;
	t.join(); return 0; }
