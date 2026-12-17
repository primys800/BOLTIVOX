from pathlib import Path
from collections import Counter
import json, random
rng=random.Random(602)
root=Path(__file__).resolve().parents[1]/'godot/levels'
def run(d, slots=2, order=None, smart=False, source=None):
    source=source or rng
    pending=list(d['words'])
    active=[]
    reserve=[]
    removed=set()
    def fill():
        while len(active)<slots and pending: active.append(list(pending.pop(0)))
    def put(c):
        for a in active:
            if c in a:
                a.remove(c); return True
        return False
    fill()
    for t in range(len(d['bolts'])):
        left=[b for b in d['bolts'] if b['id'] not in removed]
        wave=min(b['wave'] for b in left)
        options=[b for b in left if b['wave']==wave and set(b['blockedBy'])<=removed]
        if not options: return False
        if smart and not order:
            needed=[b for b in options if any(b['letter'] in a for a in active)]
            if needed: options=needed
        b=next((b for b in options if b['id']==order[t]),None) if order else source.choice(options)
        if not b: return False
        removed.add(b['id'])
        if not put(b['letter']): reserve.append(b['letter'])
        while True:
            n=len(active);active[:]=[a for a in active if a];changed=n!=len(active);fill()
            n=len(reserve);reserve[:]=[c for c in reserve if not put(c)];changed|=n!=len(reserve)
            if not changed: break
        if len(reserve)>=5: return False
    return not active and not reserve and not pending
limits=[.70,.42,.32,.45,.22,.38,.18,.24,.30,.10]
all_levels=[]
for i,p in enumerate(sorted(root.glob('level_*.json'))):
    d=json.loads(p.read_text())
    all_levels.append(d)
    assert d['id']==i+1 and len(d['solution'])==len(d['bolts'])
    ids={b['id'] for b in d['bolts']}
    assert len(ids)==len(d['bolts']) and set(d['solution'])==ids
    assert all(b['kind'] in (0,1) and len(b['letter'])==1 for b in d['bolts'])
    assert all(set(b['blockedBy'])<=ids-{b['id']} for b in d['bolts'])
    assert d['reward'] in (50,75,100,150,250)
    assert Counter(''.join(d['words']))==Counter(''.join(b['letter'] for b in d['bolts']))
    counts=Counter(b['plate'] for b in d['bolts'])
    shapes={'ring':1,'capsule':2,'triangle':3,'elbow':3,'square':4,'diamond':4,'cross':5,'zigzag':5,'rocket_nose':3,'rocket_body':4,'rocket_fins':5,'robot_head':3,'robot_arms':4,'robot_legs':4,'robot_antenna':2,'robot_chest':4,'robot_hip':2}
    shapes.update({f'gear_bar_{n}':n for n in range(1,6)})
    assert len(set(counts.values()))>=3
    assert all(counts[p['id']]==shapes[p['shape']] for p in d['plates'])
    if 'figure' in d:
        assert all(len(p['pose'])==4 and 60<=p['pose'][0]<=480 and 310<=p['pose'][1]<=710 and -2<=p['pose'][2]<=2 and abs(p['pose'][3])<=180 for p in d['plates'])
        assert all('color' in p and len(p['color'])==7 and p['color'].startswith('#') for p in d['plates'])
    assert all(run(d,s,d['solution']) for s in (2,3,4)),p
    wins=sum(run(d) for _ in range(1000))
    print(f'{p.name}: solution 2/3/4 frames PASS; random wins {wins}/1000')
    assert wins/1000<=limits[i],f'{p.name}: excessive random wins'
    smart_rng=random.Random(7600+i)
    informed=sum(run(d,smart=True,source=smart_rng) for _ in range(2000))
    print(f'{p.name}: needed-letter strategy {informed}/2000')
    assert informed>=100,f'{p.name}: excessive dead ends for simple informed strategy'
    if i==9: assert informed<=1000,f'{p.name}: final level too easy'

assert len(all_levels)==10
base=sum(d['reward'] for d in all_levels)
print(f'CAMPAIGN rewards={base}, starting=300, base total={300+base}, maximum clean bonus=250')
assert all(run(d,2,d['solution']) for d in all_levels)
