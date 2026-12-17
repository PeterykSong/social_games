"""그물섬: 네 마을 40년 저축 실험 - Python 참조 구현.

index.html 의 step() 과 같은 모형입니다. 표준 라이브러리만 씁니다.
python model/sim.py            기본 설정으로 한 판
python model/sim.py golden     자동저축마을 저축률별 소비 (황금률 확인)
"""
import random, sys

N = 20            # households per village
CMIN = 8.0        # fish a household must eat in a year
P = 20.0          # price of one net, in fish
DELTA = 0.10      # nets wear out: share lost each year
A, ALPHA = 8.0, 0.5   # extra catch from k nets: A * k**ALPHA (diminishing returns)
WEATHER = 0.10    # sd of the yearly catch multiplier shared by the island
LUCK = 0.10       # sd of each household's own yearly luck
BETA = 0.5        # present bias: the resolute village saves only BETA of what it planned
TEMPT = 0.10      # ... and spends this share of its store on feasts each year
STORM_CATCH, STORM_NET = 0.6, 0.7
GROUP = 10        # gye members per group
IDS = ['spend', 'resolve', 'auto', 'gye']


def base_catch(i):
    """hand catch of household i: the poorest catches just enough to live"""
    return 8.0 + 6.0 * i / (N - 1)


def new_world(s=0.2, seed=1, ev=None, evp=None):
    rnd = random.Random(seed * 7919 + 13)
    order = list(range(GROUP))
    rnd.shuffle(order)
    V = {}
    for k in IDS:
        V[k] = dict(h=[dict(k=0.0, m=0.0, c=0.0, y=0.0, hungry=False, owe=0.0) for _ in range(N)],
                    turn=0, carry=[0.0] * (N // GROUP), own=[0.0] * N, hist=[], last_y=[base_catch(i) for i in range(N)])
    return dict(s=s, seed=seed, year=0, rnd=rnd, erng=random.Random(seed * 104729 + 7),
                ev=ev or {}, evp=dict(storm=0.05, sick=0.10, **(evp or {})), order=order,
                V=V, sched={})


def step(w):
    s, rnd, er = w['s'], w['rnd'], w['erng']
    w['year'] += 1
    y_ = w['year']
    weather = max(0.5, 1 + rnd.gauss(0, WEATHER))
    luck = [max(0.4, 1 + rnd.gauss(0, LUCK)) for _ in range(N)]
    r_storm, r_sick, who = er.random(), er.random(), er.randrange(N)
    r_run = [er.random() for _ in range(N // GROUP)]   # drawn every year so other events stay put
    storm = w['ev'].get('storm') and r_storm < w['evp']['storm']
    sick = who if (w['ev'].get('sick') and r_sick < w['evp']['sick']) else -1
    if storm or sick >= 0:
        w['sched'][y_] = (['storm'] if storm else []) + (['sick'] if sick >= 0 else [])
    for key, v in w['V'].items():
        H = v['h']
        if storm:
            for h in H:
                h['k'] *= STORM_NET
        ys = []
        for i, h in enumerate(H):
            y = (base_catch(i) + A * h['k'] ** ALPHA) * weather * luck[i]
            if storm:
                y *= STORM_CATCH
            if i == sick:
                y = 0.0
            ys.append(y)
        save = [0.0] * N
        feast = [0.0] * N
        if key == 'resolve':
            for i, h in enumerate(H):
                save[i] = min(BETA * s * ys[i], max(0.0, ys[i] - CMIN))
                feast[i] = TEMPT * h['m']
        elif key == 'auto':
            for i in range(N):
                save[i] = min(s * ys[i], max(0.0, ys[i] - CMIN))
        elif key == 'gye':
            # only households that can count on paying the dues may join: the ten better-off ones.
            # the rest save on their own, like the auto village but without the account
            mem_all = [i for i in range(N) if base_catch(i) >= CMIN + P / GROUP + 1]
            for i in range(N):
                if i not in mem_all:
                    own = min(s * ys[i], max(0.0, ys[i] - CMIN))
                    save[i] = 0.0
                    H[i]['m'] += own
                    v['own'][i] = own
            for g in range(len(mem_all) // GROUP):
                mem = mem_all[g * GROUP:(g + 1) * GROUP]
                # ten members split the price of one net, so each year's pot buys one net
                # (Besley, Coate & Loury 1993); saving intended beyond the dues is kept at home
                dues = P / GROUP
                pot = v['carry'][g]
                for i in mem:
                    pay = min(dues, max(0.0, ys[i] - CMIN))
                    own = min(max(0.0, s * ys[i] - pay), max(0.0, ys[i] - CMIN - pay))
                    save[i] = -pay
                    H[i]['m'] += own
                    v['own'][i] = own
                    pot += pay
                    H[i]['owe'] += dues - pay   # dues a member could not pay are taken off their own pot
                if w['ev'].get('runaway') and r_run[g] < w['evp'].get('runaway', 0.03):
                    w['sched'].setdefault(y_, []).append('runaway')
                    pot = 0.0
                rec = mem[w['order'][v['turn'] % GROUP]]
                cut = min(pot, H[rec]['owe'])
                H[rec]['owe'] = 0.0
                H[rec]['m'] += pot - cut
                v['carry'][g] = cut   # what was held back goes to the next member's pot
            v['turn'] += 1
        for i, h in enumerate(H):
            y = ys[i]
            if key == 'gye':
                c = y + save[i] - v['own'][i]   # save[i] is minus the dues
            else:
                h['m'] += save[i] - feast[i]
                c = y - save[i] + feast[i]
            if c < CMIN and h['m'] > 0:  # bad year: eat from the store
                t = min(h['m'], CMIN - c)
                h['m'] -= t
                c += t
            h['k'] *= 1 - DELTA
            while h['m'] >= P:           # buy a net as soon as the store can pay for one
                h['m'] -= P
                h['k'] += 1
                h.setdefault('first', y_)
            h['c'], h['y'], h['hungry'] = c, y, c < CMIN - 1e-9
        v['hist'].append(dict(
            k=sum(h['k'] for h in H) / N,
            c=sum(h['c'] for h in H) / N,
            y=sum(h['y'] for h in H) / N,
            m=sum(h['m'] for h in H) / N,
            hungry=sum(h['hungry'] for h in H),
            poor_c=sum(H[i]['c'] for i in range(5)) / 5,
            poor_k=sum(H[i]['k'] for i in range(5)) / 5))
        v['last_y'] = ys


def run(years=40, **kw):
    w = new_world(**kw)
    for _ in range(years):
        step(w)
    return w


def summary(w):
    out = {}
    for k, v in w['V'].items():
        h = v['hist']
        out[k] = dict(k=h[-1]['k'], c_last=h[-1]['c'], c_avg=sum(q['c'] for q in h) / len(h),
                      hungry=sum(q['hungry'] for q in h), poor_k=h[-1]['poor_k'], poor_c=h[-1]['poor_c'])
    return out


def show(w):
    for k, r in summary(w).items():
        print(f"{k:8} nets {r['k']:5.2f}  eat(last) {r['c_last']:5.1f}  eat(avg) {r['c_avg']:5.1f}  "
              f"hungry hh-yrs {r['hungry']:3d}  poorest5 nets {r['poor_k']:4.2f} eat {r['poor_c']:4.1f}")
    print()


if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == 'golden':
        print('auto village: saving rate vs consumption after 40 and 80 years (mean of 30 runs)')
        for s in [0.05, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.8]:
            cs40 = cs80 = ks = 0
            for seed in range(1, 31):
                w = run(years=80, s=s, seed=seed)
                h = w['V']['auto']['hist']
                cs40 += sum(q['c'] for q in h[30:40]) / 10
                cs80 += sum(q['c'] for q in h[70:80]) / 10
                ks += h[-1]['k']
            print(f"s={s:.2f}  eat y31-40 {cs40/30:5.2f}  eat y71-80 {cs80/30:5.2f}  nets {ks/30:5.2f}")
    else:
        print('default s=0.2, no events')
        show(run())
        print('storms + sickness')
        show(run(ev=dict(storm=1, sick=1)))
        print('s=0.4')
        show(run(s=0.4))
