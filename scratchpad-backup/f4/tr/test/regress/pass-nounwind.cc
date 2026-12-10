// The cds_spin_* and cds_zne_* calls CDSPass adds do not throw; declared
// without nounwind, the exit cleanup the pass adds for C++ functions with
// atomics turned each of them into an invoke with a landing pad.  The run
// checks only that the program works; to check the IR by hand (count 0):
//   clang++-21 -std=c++20 -O1 -fpass-plugin=$CDSPASS -S -emit-llvm -o - \
//     pass-nounwind.cc | grep -cE 'invoke .*@cds_(spin|zne)'
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g -v1 => TruSt: complete executions: 1$
#include <atomic>
#include <mutex>
#include <string>
#include <thread>
std::atomic<int> flag;
std::mutex m;
int data;
struct G { std::string s; ~G() { s.clear(); } };
__attribute__((noinline)) int f(std::string &s) {
	G g;
	while (!flag.load(std::memory_order_acquire))
		;
	for (;;) { std::lock_guard<std::mutex> l(m); if (data) break; }
	s += "x";
	return 0;
}
int main() {
	std::thread t([] { { std::lock_guard<std::mutex> l(m); data = 1; } flag.store(1, std::memory_order_release); });
	std::string s;
	f(s);
	t.join();
	return 0;
}
