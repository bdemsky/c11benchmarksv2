# Build-only fixes for the community (non-enterprise) build at the pinned SHA.
# None touches atomics or concurrency code. Run from src/arangodb after checkout.
import re
def edit(p, f):
    s = open(p).read(); t = f(s); assert t != s, p; open(p, 'w').write(t)

# 1. algorithm-aliases.h names enterprise::SmartGraphProvider (only in std::is_same_v).
edit('arangod/Graph/algorithm-aliases.h', lambda s: s.replace(
    '#include "Enterprise/Graph/Providers/SmartGraphProvider.h"\n#endif',
    '#include "Enterprise/Graph/Providers/SmartGraphProvider.h"\n#else\n'
    'namespace arangodb::graph::enterprise {\ntemplate<class StepImpl>\nclass SmartGraphProvider;\n}\n#endif', 1))
# 2. ClusterHotBackup.cpp uses methods::Version without including it.
edit('arangod/Cluster/ClusterHotBackup.cpp', lambda s: s.replace(
    '#include "Utils/ExecContext.h"\n',
    '#include "Utils/ExecContext.h"\n#include "VocBase/Methods/Version.h"\n', 1))
# 3. ExecutionEngine.cpp includes two Enterprise headers unguarded.
a = ('#include "Enterprise/VocBase/VirtualClusterSmartEdgeCollection.h"\n'
     '#include "Enterprise/VocBase/VirtualSmartEdgeCollection.h"\n')
edit('arangod/Aql/ExecutionEngine.cpp', lambda s: s.replace(a, '#ifdef USE_ENTERPRISE\n' + a + '#endif\n', 1))
# 4. HandleViews.cpp community stub: unqualified Variable / functions::.
def hv(s):
    i = s.index('#ifndef USE_ENTERPRISE\nVariable const* replaceOffsetInfo('); j = s.index('#endif', i)
    b = s[i:j].replace('\nVariable const*', '\naql::Variable const*').replace(
        ' functions::NotImplementedEE', ' aql::functions::NotImplementedEE')
    return s[:i] + b + s[j:]
edit('arangod/Aql/Optimizer/Rule/HandleViews.cpp', hv)
# 5. ArangodServer.cpp: EncryptionOptions(Provider) exist only in Enterprise.
def srv(s):
    s = s.replace('void assertNoEncryptionAtRestWithFips(',
                  '#ifndef USE_ENTERPRISE\nstruct EncryptionOptions {};\n#endif\nvoid assertNoEncryptionAtRestWithFips(', 1)
    b = '  auto const& encryptionOptions = getOptions<EncryptionOptionsProvider>();\n'
    return s.replace(b, '#ifdef USE_ENTERPRISE\n' + b + '#else\n  EncryptionOptions const encryptionOptions{};\n#endif\n', 1)
edit('arangod/RestServer/ArangodServer.cpp', srv)
# 6. arangodb_schedulerperftest (EXCLUDE_FROM_ALL) does not link: its MockServer needs the server libs (same as arangodbtests).
edit('tests/Scheduler/CMakeLists.txt', lambda s: s.replace(
    '    arango_tests_basics \n    arango_lightweight)',
    '    arango_tests_basics \n    arango_scheduler\n    arangoserver\n    arango_rocksdb\n    arango_cluster_engine\n    arango_agency\n    arango\n    arango_icu\n    arango_lightweight)', 1))
