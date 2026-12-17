import random, sys

K = 1000.0
SEED = 3.0
SAVE = 0.10     # share of food set aside in a normal year
CAPY = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0  # store cap in years of need
DECAY = 0.10    # store loss per year
STORE = True    # toggle storage rule
BARREN_R = 50   # 5% of K
BARREN_YEARS = 3
NOISE = False   # yearly randomness (climate, natural fire, rule-breaking)
CLIM = 0.15     # sd of yearly regrowth multiplier
FIRE_P = 0.02   # chance of a natural fire per year
FIRE_LOSS = 0.25
FREE_SAVE = 0.0  # free village: share of surplus (food beyond need) each household keeps
# private village: fence cost grows with landless people; hungry landless poach inside the fence
FENCE_PER, FENCE_MAX = 0.002, 0.25
POACH, POACH_MAX = 0.6, 0.10
EMERG_MAX = 0.05  # owners who would starve cut beyond regrowth, up to this share of the forest a year


def run(greed=0.5, rate=0.25, events=None, seed=1, years=100, verbose=True, store=None):
    use_store = STORE if store is None else store
    rnd = random.Random(seed)
    events = events or {}
    V = {k: dict(R=800.0, pop=50.0, quota=0.0, S=0.0, low=0, barren=0, open=False, hist=[])
         for k in ['free', 'private', 'gov', 'comm']}
    cost = dict(free=0, private=0.08, gov=0.15, comm=0.05)
    drought = 0
    for year in range(1, years + 1):
        ev = events.get(year)
        if ev == 'drought':
            drought = 6
        r = rate * (0.35 if drought > 0 else 1)
        if drought > 0:
            drought -= 1
        nat_fire = False
        if NOISE:
            r *= max(0.3, 1 + rnd.gauss(0, CLIM))   # yearly climate, shared by all villages
            nat_fire = rnd.random() < FIRE_P          # natural fire year, shared
        for k, v in V.items():
            if v['barren']:
                v['hist'].append((year, v['R'] / K, 0, 0, 0))
                continue
            if ev == 'fire':
                v['R'] *= 0.6
            if nat_fire:
                v['R'] *= 1 - FIRE_LOSS
            if ev == 'migrate':
                v['pop'] *= 1.6
            R, pop = v['R'], v['pop']
            g = r * R * (1 - R / K)
            v['S'] *= (1 - DECAY)
            base = min(pop, 50) if k == 'private' else pop
            want_save = min(SAVE * base, max(0, base * CAPY - v['S'])) if (use_store and k != 'free') else 0
            ck = min(FENCE_MAX, cost[k] + FENCE_PER * max(0, pop - 50)) if k == 'private' else cost[k]
            want = (pop * (1 + 1.2 * greed) + want_save) / (1 - ck)
            cap = 0.35 * R
            if k == 'free':
                H = min(want, cap)
            elif k == 'private':
                target = max(0, 0.95 * g + max(0, R - 0.6 * K) * 0.15)
                H = min(want, target)
            elif k == 'gov':
                if year % 5 == 1:
                    est = R * (1 + (rnd.random() - 0.5) * 0.5)
                    v['quota'] = max(0, rate * est * (1 - est / K) + (est - 0.5 * K) * 0.1)
                    # granary opens only if hunger was seen at survey time
                    v['open'] = v['hist'][-1][3] > 0.05 if v['hist'] else False
                cheat = 0.25 * greed * (rnd.uniform(0.5, 1.5) if NOISE else 1)
                H = min(want, v['quota'] * (1 + cheat), cap)
            else:
                q = max(0, 0.95 * g + (R - 0.55 * K) * 0.1)
                cheat = min(0.8, greed * (0.04 + 0.6 * max(0, (pop - 80) / 80)) * (rnd.uniform(0.5, 1.5) if NOISE else 1))
                H = min(want, q * (1 + cheat), cap)
            H = min(H, R)
            nR = R + g - H + SEED
            v['R'] = max(0, min(K, nR))
            food = H * (1 - ck)
            if k == 'private':
                O = min(pop, 50)
                L = pop - O
                of = min(food, O * 1.3)
                rest = food - of
                if use_store:
                    if of >= O * 0.95:  # normal year: owners set aside a share first
                        put = min(want_save, of)
                        v['S'] += put; of -= put
                    else:  # bad year: owners draw for themselves only
                        take = min(v['S'], O - of)
                        v['S'] -= take; of += take
                if of < O:  # emergency felling: hungry owners eat into the forest itself
                    ex = min((O - of) / (1 - ck), EMERG_MAX * v['R'])
                    v['R'] -= ex; of += ex * (1 - ck)
                # the thinner the forest, the fewer trees there are to take unseen
                short_l = max(0, L - rest)
                poach = min(short_l * POACH * min(1, R / (0.6 * K)), POACH_MAX * v['R'])
                v['R'] -= poach
                hungry = max(0, O - of) + max(0, short_l - poach)
                eaten = of + rest + poach
            else:
                eaten = food
                if k == 'free' and FREE_SAVE > 0:
                    if food >= pop * 0.95:
                        put = min(FREE_SAVE * max(0, food - pop), max(0, pop * CAPY - v['S']))
                        v['S'] += put; eaten -= put
                    else:
                        take = min(v['S'], pop - food)
                        v['S'] -= take; eaten += take
                elif use_store and k != 'free':
                    if food >= pop * 0.95:
                        put = min(want_save, food)
                        v['S'] += put; eaten -= put
                    elif k == 'comm' or v['open']:
                        take = min(v['S'], pop - food)
                        v['S'] -= take; eaten += take
                hungry = max(0, pop - eaten)
            fpc = eaten / pop
            birth = pop * 0.03 * min(1.5, max(0, (fpc - 0.95) * 4))
            death = hungry * 0.3 + pop * 0.005
            v['pop'] = max(3, pop + birth - death)
            # barren check
            v['low'] = v['low'] + 1 if v['R'] < BARREN_R else 0
            if v['low'] >= BARREN_YEARS:
                v['barren'] = year
                v['pop'] = 0
            v['hist'].append((year, v['R'] / K, v['pop'], hungry / pop, v['S']))
    if verbose:
        for k, v in V.items():
            row = ' '.join(f"{y:>3}:{f*100:3.0f}%/{p:4.0f}/{h*100:2.0f}%" for (y, f, p, h, s) in v['hist'] if y % 10 == 0)
            b = f"  [barren y{v['barren']}]" if v['barren'] else ''
            print(f"{k:8} {row}{b}")
        print()
    return V


def peak_hunger(V, k, y0, y1):
    return max(h for (y, f, p, h, s) in V[k]['hist'] if y0 <= y <= y1)


if __name__ == '__main__':
    for st in (False, True):
        print(f'===== store={st} =====')
        print('default greed .5 (forest%/pop/hungry%)')
        run(store=st)
        print('greed 0')
        run(greed=0, store=st)
        print('greed 1')
        run(greed=1, store=st)
        print('drought y30, migrate y60')
        V = run(events={30: 'drought', 60: 'migrate'}, store=st)
        print('peak hunger y30-45:', {k: round(peak_hunger(V, k, 30, 45) * 100) for k in V})
        print('min pop y30-45:', {k: round(min(p for (y, f, p, h, s) in V[k]['hist'] if 30 <= y <= 45)) for k in V})
        print('mean hunger y30-45:', {k: round(sum(h for (y, f, p, h, s) in V[k]['hist'] if 30 <= y <= 45) / 16 * 100) for k in V})
        print('fire y40')
        run(events={40: 'fire'}, store=st)
