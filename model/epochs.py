import sys, statistics as st
sys.argv = ['x', '1']
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sim
sim.NOISE = True

NAMES = ['free', 'private', 'gov', 'comm']


def pct(xs, p):
    xs = sorted(xs)
    return xs[min(len(xs) - 1, int(p * len(xs)))]


def epochs(n, greed=0.5, start=0):
    out = {k: [] for k in NAMES}
    for s in range(start, start + n):
        V = sim.run(greed=greed, seed=s, verbose=False)
        for k in NAMES:
            h = V[k]['hist']
            alive = [x for x in h if x[2] > 0]
            out[k].append(dict(
                barren=1 if V[k]['barren'] else 0,
                byear=V[k]['barren'],
                forest=sum(x[1] for x in h) / len(h),
                hunger=sum(x[3] for x in alive) / max(1, len(alive)),
                peak=max(x[3] for x in h),
                pop=h[-1][2]))
    return out


def report(out, label):
    print(label)
    for k in NAMES:
        r = out[k]
        b = sum(x['barren'] for x in r) / len(r)
        bys = [x['byear'] for x in r if x['barren']]
        f = [x['forest'] for x in r]; hu = [x['hunger'] for x in r]; pk = [x['peak'] for x in r]; p = [x['pop'] for x in r]
        by = f" barren-yr {min(bys)}-{max(bys)} med {pct(bys, .5)}" if bys else ''
        print(f"  {k:8} barren {b*100:3.0f}%{by} | forest {pct(f,.1)*100:3.0f}/{st.mean(f)*100:3.0f}/{pct(f,.9)*100:3.0f} | hunger avg {st.mean(hu)*100:4.1f} | peak {pct(pk,.1)*100:3.0f}/{st.mean(pk)*100:3.0f}/{pct(pk,.9)*100:3.0f} | pop {pct(p,.1):4.0f}/{st.mean(p):4.0f}/{pct(p,.9):4.0f}")


for g in (0.3, 0.5, 0.8):
    report(epochs(200, greed=g), f'greed {g}, 200 epochs (p10/mean/p90)')

# how many epochs are enough? spread of barren-rate estimate over independent batches
print('\nbarren-rate estimate across 20 batches, greed 0.3')
for n in (5, 10, 30, 100):
    ests = {k: [] for k in NAMES}
    for b in range(20):
        o = epochs(n, greed=0.3, start=10000 + b * n)
        for k in NAMES:
            ests[k].append(sum(x['barren'] for x in o[k]) / n)
    print(f"  n={n:3}: " + ' '.join(f"{k} {min(e)*100:3.0f}-{max(e)*100:3.0f}%" for k, e in ests.items()))
print('\ngov mean-hunger estimate across 20 batches, greed 0.5')
for n in (5, 10, 30, 100):
    e = []
    for b in range(20):
        o = epochs(n, greed=0.5, start=20000 + b * n)
        e.append(st.mean(x['peak'] for x in o['gov']))
    print(f"  n={n:3}: gov mean peak hunger {min(e)*100:3.0f}-{max(e)*100:3.0f}%")
