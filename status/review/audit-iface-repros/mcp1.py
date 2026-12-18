import json,sys
from c11t.mcp import Server
s=Server(lib='/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/audit-iface/wt')
r=s.call_tool('program_random',{'program':'/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/audit-iface/many','runs':2000,'seed':5})
d=r['structuredContent'] if 'structuredContent' in r else json.loads(r['content'][0]['text'])
d=json.loads(r['content'][0]['text'])
print(d['buggy'], len(d['bugs']), {k:d.get(k) for k in ('bugs_more','status')})
