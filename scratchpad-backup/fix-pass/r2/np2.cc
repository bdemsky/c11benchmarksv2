#include <atomic>
struct Node { std::atomic<Node*> next; std::atomic<int> c; std::atomic<bool> b; int plain; double d; std::atomic<double> ad;
  Node(Node *n) : next(n), c(3), b(true), plain(1), d(2.0), ad(1.5) {} };
Node *mk(Node *n) { return new Node(n); }
struct P { long a, b; };
struct Q { std::atomic<P> p; std::atomic<long> l{9}; Q() : p(P{1,2}) {} };
Q *mkq() { return new Q(); }
