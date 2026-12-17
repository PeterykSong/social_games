"""절약의 역설: 네 섬 30년 실험 - Python 참조 구현.

index.html 의 step() 과 같은 모형입니다. 표준 라이브러리만 씁니다.
python model/sim.py            기본 설정
python model/sim.py sweep      새 저축률별 결과
"""
import random, sys

N = 20            # households per island
CMIN = 6.0        # fish a household eats no matter what (from savings if it must)
S0 = 0.2          # usual share of income above CMIN that households set aside
K0 = 100.0        # nets (in fish) at the start
DELTA = 0.10      # nets wear out
ALPHA = 0.3       # capacity = Y0 * (K/K0) ** ALPHA
Y0 = 200.0        # island catch at the start, at full use of its boats
X0 = 6.0          # fish the next island buys every year (outside demand)
ACC = 2.0         # workshop orders new nets as delta*K*use**ACC: idle boats mean fewer orders
PULL = 0.5        # ... and orders this share of last year's unmet demand as extra nets
GOV = 0.5         # government spending closes this share of last year's gap
NOISE = 0.05      # sd of outside demand
IDS = ['usual', 'alone', 'jar', 'bank']


def new_world(s1=0.4, start=5, length=None, gov=False, seed=1):
    V = {k: dict(K=K0, Y=Y0, W=[0.0] * N, debt=0.0, hist=[]) for k in IDS}
    return dict(s1=s1, start=start, length=length, gov=gov, rnd=random.Random(seed), year=0, V=V)


def rate(w, k, i):
    """saving rate of household i on island k this year"""
    y = w['year']
    on = y > w['start'] and (w['length'] is None or y <= w['start'] + w['length'])
    if not on or k == 'usual' or (k == 'alone' and i != 0):
        return S0
    return w['s1']


def step(w):
    w['year'] += 1
    X = X0 * max(0.5, 1 + w['rnd'].gauss(0, NOISE))
    for k, v in w['V'].items():
        cap = Y0 * (v['K'] / K0) ** ALPHA
        y_prev = v['Y'] / N                 # everyone shares the island's catch equally
        rates = [rate(w, k, i) for i in range(N)]
        # consumption: what you must eat, plus the part of last year's surplus you do not save
        C = [CMIN + (1 - rates[i]) * max(0.0, y_prev - CMIN) for i in range(N)]
        D = cap
        if k == 'bank':
            # the bank lends every saved fish to the net workshop, lowering its interest rate as far as
            # it must: spending always matches what the boats can catch (loanable funds)
            Y = cap
            I = Y - sum(C) - X
            G = 0.0
        else:
            last = v['hist'][-1] if v['hist'] else dict(use=1.0, short=0.0)
            I = DELTA * v['K'] * last['use'] ** ACC + PULL * last['short']
            G = GOV * max(0.0, cap - v['Y']) if w['gov'] else 0.0
            D = sum(C) + I + X + G
            Y = min(cap, D)
        v['debt'] += G
        y = Y / N
        for i in range(N):
            # what is not eaten is saved; a household short of CMIN eats from its savings
            v['W'][i] = max(0.0, v['W'][i] + y - C[i])
        v['K'] = (1 - DELTA) * v['K'] + max(0.0, I)
        saved = Y - sum(C)                  # the island's saving this year
        v['Y'] = Y
        v['hist'].append(dict(Y=Y, y=y, use=Y / cap, cap=cap, K=v['K'], I=I, S=saved, G=G,
                              debt=v['debt'], short=max(0.0, D - cap), me=v['W'][0], others=sum(v['W'][1:]) / (N - 1),
                              eat=sum(C) / N))


def run(years=30, **kw):
    w = new_world(**kw)
    for _ in range(years):
        step(w)
    return w


def show(w, every=5):
    for k, v in w['V'].items():
        row = ' '.join(f"{i+1:>2}:{q['y']:4.1f}/{q['use']*100:3.0f}%/S{q['S']:4.1f}" for i, q in enumerate(v['hist']) if (i + 1) % every == 0)
        print(f"{k:6} {row}")
    a = w['V']['alone']['hist'][-1]
    print(f"alone: my savings {a['me']:.1f} vs neighbours {a['others']:.1f}")
    print()


if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == 'sweep':
        for s1 in (0.2, 0.3, 0.4, 0.5, 0.6, 0.8):
            w = run(s1=s1)
            r = {k: v['hist'] for k, v in w['V'].items()}
            print(f"s1={s1:.1f}  jar: y10 {r['jar'][9]['y']:4.1f} y30 {r['jar'][-1]['y']:4.1f} saving y4 {r['jar'][3]['S']:4.1f} y10 {r['jar'][9]['S']:4.1f}"
                  f"  bank: y30 {r['bank'][-1]['y']:4.1f} eat {r['bank'][-1]['eat']:4.1f}  usual eat {r['usual'][-1]['eat']:4.1f}")
    else:
        print('year: income per household / boats in use / island saving')
        print('everyone saves 40% from year 6')
        show(run())
        print('saving lasts 10 years')
        show(run(length=10))
        print('with government spending')
        show(run(gov=True))
