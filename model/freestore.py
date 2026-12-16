import sys, statistics as st
sys.argv = ['x', '1']
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sim
sim.NOISE = True

def stats(fs, greed, n=200, events=None):
    sim.FREE_SAVE = fs
    by, pk, hu, yrs_hungry, pop_at_barren, avgf = [], [], [], [], [], []
    for s in range(n):
        V = sim.run(greed=greed, seed=s, verbose=False, events=events)
        v = V['free']; h = v['hist']
        alive = [x for x in h if x[2] > 0]
        by.append(v['barren'] or 101)
        pk.append(max(x[3] for x in h))
        hu.append(st.mean(x[3] for x in alive))
        yrs_hungry.append(sum(1 for x in alive if x[3] > 0.1))
        avgf.append(st.mean(x[1] for x in h))
        pop_at_barren.append(max(x[2] for x in h))
    b = sum(1 for y in by if y <= 100) / n
    return f"barren {b*100:3.0f}% yr med {sorted(by)[n//2]:3} | peak hunger {st.mean(pk)*100:3.0f}% | mean hunger {st.mean(hu)*100:4.1f}% | hungry>10% yrs {st.mean(yrs_hungry):4.1f} | max pop {st.mean(pop_at_barren):4.0f} | avg forest {st.mean(avgf)*100:3.0f}%"

for g in (0.3, 0.5, 0.8):
    print(f'greed {g}')
    for fs in (0, 0.2, 0.5):
        print(f'  save {fs:.1f}: ' + stats(fs, g))
print('greed 0.5, drought at 15')
for fs in (0, 0.2, 0.5):
    print(f'  save {fs:.1f}: ' + stats(fs, 0.5, events={15: 'drought'}))
