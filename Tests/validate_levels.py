from pathlib import Path
from collections import Counter
import json
paths=sorted((Path(__file__).resolve().parents[1]/'Assets/Boltivox/Resources').glob('level_*.json'))
assert len(paths)==10
for path in paths:
 d=json.loads(path.read_text()); bolts={b['id']:b for b in d['bolts']}
 assert len(bolts)==len(d['bolts'])
 assert Counter(''.join(d['words']))==Counter(''.join(b['letter'] for b in bolts.values()))
 active=[];queue=list(d['words']);reserve=[];removed=set();completed=0
 def fill():
  while len(active)<2 and queue:active.append(list(queue.pop(0)))
 def put(c):
  for a in active:
   if c in a:a.remove(c);return True
  return False
 fill()
 for id in d['solution']:
  b=bolts[id];assert id not in removed and set(b['blockedBy'])<=removed
  assert b['wave']==min(x['wave'] for x in bolts.values() if x['id'] not in removed)
  removed.add(id)
  for c in b['letter']:
   if not put(c):reserve.append(c)
   while True:
    old=len(active);active[:]=[a for a in active if a];completed+=old-len(active);changed=old!=len(active);fill()
    remaining=[c for c in reserve if not put(c)]
    changed|=len(remaining)!=len(reserve);reserve=remaining
    if not changed:break
  assert len(reserve)<5
 assert len(removed)==len(bolts) and completed==len(d['words']) and not reserve
 print(path.name,'PASS',len(d['words']),'words',len(bolts),'bolts')
