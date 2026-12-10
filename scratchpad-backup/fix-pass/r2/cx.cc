#include <atomic>
#include <mutex>
#include <string>
std::atomic<int> flag; std::mutex m; int data;
struct G { ~G(); };
int f(std::string &s) {
	G g;
	while (!flag.load(std::memory_order_acquire)) ;
	for (;;) { std::lock_guard<std::mutex> l(m); if (data) break; }
	s += "x";
	return 0;
}
