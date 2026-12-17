"""섬마을 빵집: 팀별 경영 실험 - Python 참조 구현.

index.html 의 시장 계산(교사 기기)과 회계(팀 기기)와 같은 모형입니다. 표준 라이브러리만 씁니다.
돈은 모두 원 단위 정수, 빵은 개 단위 정수입니다.

python model/sim.py            전략별 16분기 결과와 회계 검사
python model/sim.py golden     코드 왕복과 고정 판 결과 (index.html 과 대조용)
python model/sim.py sweep      판 번호 30개 평균
"""
import math, sys

# ---- 기본값 (명세서 3.1) -------------------------------------------------
P_REF = 2000           # 기준 가격 (원)
BASE = 9000            # 기준 가격, 보통 계절에 빵집 한 곳이 파는 개수 (분기)
SEASON = [0.9, 1.0, 0.85, 1.25]   # 1~3월, 4~6월, 7~9월, 10~12월
EPS_TOTAL = 0.8        # 섬 전체 수요의 가격 민감도
EPS_SHARE = 2.0        # 빵집 사이 손님 나누기의 가격 민감도
NOISE = 0.05           # 섬 전체 수요의 흔들림 (+-5%)
SPILL = 0.5            # 빵이 없어 못 산 손님 중 다른 빵집으로 가는 비율
MAT = [600, 800]       # 빵 한 개 재료비: 보통, 좋은 재료
QUAL = [1.0, 1.15]     # 재료 등급에 따른 인기
PROMO_COST = [0, 800_000, 1_800_000]
BRAND_KEEP = 0.6       # 인지도: b <- 0.6 b + 홍보 단계
BRAND_EFF = 0.08       # 인기 = 1 + 0.08 b
OVEN_PRICE = 10_000_000
OVEN_CAP = 9000        # 오븐 한 대가 분기에 구울 수 있는 빵
OVEN_DEP = 500_000     # 오븐 감가상각 (분기, 20분기)
WORKER_CAP = 4500      # 직원 한 명이 분기에 만드는 빵
WAGE0 = 3_000_000      # 직원 한 명 분기 임금
RENT = 1_500_000       # 가게 한 곳 분기 임대료
BRANCH_PRICE = 15_000_000
BRANCH_DEP = 375_000   # 2호점 시설 감가상각 (분기, 40분기)
BRANCH_RENT = 1_000_000 # 2호점 임대료 (분기)
BRANCH_GROW = 0.4      # 2호점 동네 손님 (빵집 0.4곳 몫, 그 빵집만 받음)
MENU_COST = 1_500_000  # 새 메뉴 개발비, 2분기 동안 분기마다
MENU_P = 0.7           # 개발 성공 확률
MENU_POP = 1.15        # 성공한 메뉴 하나당 인기
MENU_MAX = 2
RATE = [2, 3]          # 대출 이자율 (분기, %): 평소, 금리 인상 뒤
EMG_RATE = 6           # 긴급 대출 이자율 (분기, %)
LOAN_MAX = 50_000_000
TAX = 10               # 세율 (%), 이익이 났을 때만
CAPITAL = 30_000_000   # 자본금
START_CASH = 20_000_000
MILLION = 1_000_000

# 사건 (명세서 3.5): 번호는 코드의 비트 순서
EVENTS = ['flour', 'order', 'cartel', 'eco', 'wage', 'franchise', 'rate', 'boom', 'slump']
CHOICE = ['order', 'cartel', 'eco', 'wage']
INFO = ['flour', 'franchise', 'rate', 'boom', 'slump']
FLOUR = 1.4            # 밀가루 값 급등: 재료비 x1.4, 2분기
ORDER_N, ORDER_P, ORDER_FINE = 1500, 1600, 500
CARTEL_MIN, CARTEL_FINE, CARTEL_CATCH, CARTEL_REP = 2800, 5_000_000, 0.25, 0.9
ECO_COST, ECO_POP = 100, 1.1
WAGE_UP, STRIKE = 1.1, 0.8
BOOM, SLUMP = 1.25, 0.8


def rint(x):
    return math.floor(x + 0.5)


def rand(gid, q, salt):
    """mulberry32 한 번: index.html 과 같은 난수"""
    a = (gid * 7919 + q * 101 + salt * 13 + 1) & 0xFFFFFFFF
    a = (a + 0x6D2B79F5) & 0xFFFFFFFF
    t = a
    t = ((t ^ (t >> 15)) * (t | 1)) & 0xFFFFFFFF
    t ^= (t + (((t ^ (t >> 7)) * (t | 61)) & 0xFFFFFFFF)) & 0xFFFFFFFF
    return ((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296


# ---- 사건 일정 (판 번호와 길이로 정해짐: 교사와 팀 기기가 같은 일정을 계산) ------------
def spread(n, lo, hi):
    """lo..hi 사이에 n개를 고르게"""
    if n == 0:
        return []
    if n == 1:
        return [rint((lo + hi) / 2)]
    return [rint(lo + k * (hi - lo) / (n - 1)) for k in range(n)]


def shuffled(items, gid, salt):
    items = list(items)
    for i in range(len(items) - 1, 0, -1):
        j = math.floor(rand(gid, 0, salt + i) * (i + 1))
        items[i], items[j] = items[j], items[i]
    return items


def schedule(gid, length, mask):
    """{분기: [사건]}. 선택 사건은 2..L-1 분기, 정보 사건은 3..L 분기에 하나씩."""
    on = [e for i, e in enumerate(EVENTS) if mask >> i & 1]
    ch = shuffled([e for e in CHOICE if e in on], gid, 50)
    inf = shuffled([e for e in INFO if e in on], gid, 70)
    if 'boom' in inf and 'slump' in inf:
        # 호황과 불황은 떨어뜨려 둔다: 하나는 첫 자리, 하나는 가운데 자리
        inf.remove('boom'); inf.remove('slump')
        first, second = ('boom', 'slump') if rand(gid, 0, 90) < 0.5 else ('slump', 'boom')
        mid = (len(inf) + 2) // 2
        inf = [first] + inf[:mid - 1] + [second] + inf[mid - 1:]
    S = {}
    for q, e in zip(spread(len(ch), 2, length - 1), ch):
        S.setdefault(q, []).append(e)
    for q, e in zip(spread(len(inf), 3, length), inf):
        S.setdefault(q, []).append(e)
    return S


def conditions(gid, length, mask, q):
    """q분기의 시장 형편: 계절, 경기, 재료비 배율, 이자율, 프랜차이즈, 이번 분기 사건"""
    S = schedule(gid, length, mask)
    happened = {e: k for k, es in S.items() for e in es if k <= q}
    def within(e, n):
        return e in happened and q - happened[e] < n
    econ = (BOOM if within('boom', 2) else 1.0) * (SLUMP if within('slump', 3) else 1.0)
    return dict(season=SEASON[(q - 1) % 4], econ=econ,
                flour=FLOUR if within('flour', 2) else 1.0,
                rate=RATE[1] if 'rate' in happened else RATE[0],
                franchise='franchise' in happened,
                events=S.get(q, []))


# ---- 빵집 상태와 결정 -------------------------------------------------------
def new_bakery(name):
    return dict(name=name, cash=START_CASH, ar=0, inv=0, inv_cost=0, ovens=1, book=OVEN_PRICE,
                branch=False, workers=2, wage=WAGE0, loan=0, emg=0, retained=0,
                b=0.0, menus=0, dev=0, eco=False, strike=0, cartel=0, rep=0, member=False,
                cum_net=0, cum_div=0, hist=[])


def default_decision():
    return dict(price=2000, make=8000, promo=0, qual=0, workers=2, buy=0, loan=0,
                menu=0, branch=0, div=0, choice=0)   # loan: 백만 원 (+빌림, -갚음), div: 백만 원


def year_end(q):
    """연말 결산 직후의 분기(5, 9, 13분기): 지난 4분기의 결산을 보고 배당과 2호점을 정한다"""
    return q > 1 and q % 4 == 1


def prepare(st, d, cond, gid, q, team):
    """결정을 규칙에 맞게 고치고 이번 분기 값(가격, 만들 수 있는 양, 인기)을 정한다.
    교사 기기와 팀 기기가 똑같이 부르는 함수."""
    d = dict(d)
    d['workers'] = max(1, min(15, d['workers']))
    d['buy'] = max(0, min(3, 6 - st['ovens'], d['buy']))
    settle_q = year_end(q)       # 배당과 2호점은 연말 결산 직후에만
    d['branch'] = 1 if settle_q and d['branch'] and not st['branch'] else 0
    d['menu'] = 1 if d['menu'] and st['dev'] == 0 and st['menus'] < MENU_MAX else 0
    debt = st['loan'] + st['emg']
    if d['loan'] > 0:
        d['loan'] = max(0, min(d['loan'], (LOAN_MAX - debt) // MILLION))   # 긴급 대출로 한도를 넘었으면 0
    else:
        d['loan'] = -min(-d['loan'], math.ceil(debt / MILLION))
    d['div'] = max(0, min(d['div'], max(0, st['retained']) // MILLION)) if settle_q else 0
    d['price'] = max(1000, min(4000, d['price'] // 100 * 100))
    if st['cartel'] > 0 and st['member']:
        d['price'] = max(d['price'], CARTEL_MIN)
    ovens = st['ovens'] + d['buy'] + d['branch']
    prod = STRIKE if (st['strike'] > 0 or ('wage' in cond['events'] and d['choice'] == 2)) else 1.0
    cap = min(ovens * OVEN_CAP, math.floor(d['workers'] * WORKER_CAP * prod))
    d['make'] = max(0, min(cap, d['make'] // 100 * 100))
    d['cap'] = cap
    b = BRAND_KEEP * st['b'] + d['promo']
    eco = st['eco'] or ('eco' in cond['events'] and d['choice'] == 1)
    pop = (QUAL[d['qual']] * (1 + BRAND_EFF * b) * MENU_POP ** st['menus'] * (ECO_POP if eco else 1.0)
           * (CARTEL_REP if st['rep'] > 0 else 1.0))
    d['pop'] = pop
    d['local'] = 1 if (st['branch'] or d['branch']) else 0
    d['b'] = b
    d['eco'] = eco
    order = 'order' in cond['events'] and d['choice'] == 1
    d['order'] = min(ORDER_N, st['inv'] + d['make']) if order else 0
    d['order_short'] = ORDER_N - d['order'] if order else 0
    d['avail'] = st['inv'] + d['make'] - d['order']
    return d


# ---- 시장 (교사 기기) -------------------------------------------------------
def market(shops, cond, gid, q, n0):
    """shops: [(price, pop, avail, local)]. 섬 전체 수요를 인기에 따라 나누고, 못 산 손님 절반을 남은 빵집에.
    local = 1 이면 2호점이 있는 빵집: 새 동네 손님은 그 빵집만 받는다.
    n0: 처음 빵집 수 (+ 프랜차이즈가 데려온 손님). 돌려주는 값: (판매 개수 목록, 섬 전체 수요)"""
    pbar = sum(s[0] for s in shops) / len(shops)
    noise = 1 + NOISE * (2 * rand(gid, q, 1) - 1)
    k = cond['season'] * cond['econ'] * noise
    Q = BASE * n0 * k * (P_REF / pbar) ** EPS_TOTAL
    A = [pop * (P_REF / p) ** EPS_SHARE for p, pop, _, _ in shops]
    own = [BASE * BRANCH_GROW * k * (P_REF / p) ** EPS_TOTAL if loc else 0.0 for p, _, _, loc in shops]
    tot = sum(A)
    d = [Q * a / tot + o for a, o in zip(A, own)]
    first = [min(x, s[2]) for x, s in zip(d, shops)]
    unmet = SPILL * sum(max(0.0, x - s[2]) for x, s in zip(d, shops))
    left = [s[2] - f for f, s in zip(first, shops)]
    al = sum(a for a, l in zip(A, left) if l > 0)
    sold = []
    for a, f, l, s in zip(A, first, left, shops):
        extra = min(l, unmet * a / al) if (l > 0 and al > 0) else 0.0
        sold.append(min(s[2], rint(f + extra)))
    return sold, rint(Q + sum(own))


# ---- 회계 (팀 기기와 교사 기기가 똑같이) ----------------------------------------
def settle(st, d, cond, sold, gid, q, team, cartel_fine=False):
    """한 분기 장부를 정리하고 재무제표 세 개를 돌려준다. st 를 바꾼다."""
    rate = cond['rate']
    interest = st['loan'] * rate // 100 + st['emg'] * EMG_RATE // 100
    # 결정에 따른 돈
    fired = max(0, st['workers'] - d['workers'])
    severance = fired * st['wage'] // 2
    refused = 'wage' in cond['events'] and d['choice'] == 2
    if 'wage' in cond['events'] and d['choice'] == 1:
        st['wage'] = rint(st['wage'] * WAGE_UP)
    wages = d['workers'] * st['wage']
    capex = d['buy'] * OVEN_PRICE + d['branch'] * BRANCH_PRICE
    st['ovens'] += d['buy'] + d['branch']        # 2호점에는 오븐 한 대가 딸려 있다
    st['branch'] = st['branch'] or bool(d['branch'])
    st['book'] += capex
    br = 1 if st['branch'] else 0
    dep = min(st['book'], (st['ovens'] - br) * OVEN_DEP + br * BRANCH_DEP)
    st['book'] -= dep
    rent = RENT + BRANCH_RENT * br
    promo = PROMO_COST[d['promo']]
    dev = MENU_COST if (d['menu'] or st['dev'] > 0) else 0
    borrow = d['loan'] * MILLION if d['loan'] > 0 else 0
    repay = min(-d['loan'] * MILLION, st['loan'] + st['emg']) if d['loan'] < 0 else 0
    from_emg = min(repay, st['emg'])             # 긴급 대출부터 갚는다
    st['emg'] -= from_emg
    st['loan'] -= repay - from_emg
    st['loan'] += borrow
    div = d['div'] * MILLION
    st['eco'] = d['eco']
    # 빵
    m = rint(MAT[d['qual']] * cond['flour']) + (ECO_COST if st['eco'] else 0)
    material = d['make'] * m
    out = d['order'] + sold
    inv_used = min(st['inv'], out)
    new_used = out - inv_used
    cogs = inv_used * st['inv_cost'] + new_used * m
    waste_old = (st['inv'] - inv_used) * st['inv_cost']
    left_new = d['make'] - new_used
    keep = left_new // 2
    waste = waste_old + (left_new - keep) * m
    st['inv'], st['inv_cost'] = keep, m
    sales_cash = sold * d['price']
    order_rev = d['order'] * ORDER_P
    revenue = sales_cash + order_rev
    collected = st['ar']
    st['ar'] = order_rev
    sga = wages + severance + rent + promo + dep + dev
    op = revenue - cogs - waste - sga
    fine = CARTEL_FINE if cartel_fine else 0
    penalty = d['order_short'] * ORDER_FINE
    pretax = op - interest - fine - penalty
    tax = max(0, pretax) * TAX // 100
    net = pretax - tax
    # 현금
    cash0 = st['cash']
    op_in = sales_cash + collected
    op_out = material + wages + severance + rent + promo + dev + interest + tax + fine + penalty
    st['cash'] = cash0 + op_in - op_out - capex + borrow - repay - div
    emg = 0
    if st['cash'] < 0:
        emg = math.ceil(-st['cash'] / MILLION) * MILLION
        st['emg'] += emg
        st['cash'] += emg
    st['retained'] += net - div
    st['cum_net'] += net
    st['cum_div'] += div
    # 다음 분기로 넘기는 상태
    st['workers'] = d['workers']
    st['b'] = d['b']
    if d['menu']:
        st['dev'] = 2
    if st['dev'] > 0:
        st['dev'] -= 1
        if st['dev'] == 0 and rand(gid, q, 20 + team) < MENU_P:
            st['menus'] += 1
    st['strike'] = 1 if refused else max(0, st['strike'] - 1)   # 거절하면 이번 분기와 다음 분기
    st['cartel'] = max(0, st['cartel'] - 1)
    st['rep'] = max(0, st['rep'] - 1)
    if cartel_fine:
        st['cartel'], st['rep'] = 0, 4
    inv_val = st['inv'] * st['inv_cost']
    assets = st['cash'] + st['ar'] + inv_val + st['book']
    debt = st['loan'] + st['emg']
    equity = CAPITAL + st['retained']
    assert assets == debt + equity, (st['name'], q, assets, debt, equity)
    rec = dict(q=q, price=d['price'], make=d['make'], cap=d['cap'], sold=sold, order=d['order'],
               income=dict(revenue=revenue, sales=sales_cash, order=order_rev, cogs=cogs, waste=waste,
                           gross=revenue - cogs - waste, wages=wages + severance, rent=rent, promo=promo,
                           dep=dep, dev=dev, op=op, interest=interest, fine=fine + penalty,
                           pretax=pretax, tax=tax, net=net),
               balance=dict(cash=st['cash'], ar=st['ar'], inv=inv_val, equip=st['book'], assets=assets,
                            loan=debt, capital=CAPITAL, retained=st['retained'], equity=equity),
               cash=dict(start=cash0, op_in=op_in, op_out=op_out, op=op_in - op_out, inv=-capex,
                         fin=borrow + emg - repay - div, borrow=borrow, emg=emg, repay=repay, div=div,
                         end=st['cash']))
    st['hist'].append(rec)
    return rec


# ---- 한 판 (교사 기기의 분기 진행) ---------------------------------------------
COMPUTER = [dict(name='싼빵집', price=1700, promo=0, qual=0), dict(name='광고빵집', price=2300, promo=2, qual=1)]
FRANCHISE = dict(price=1900, pop=1.0, promo=1, grow=0.5)   # grow: 새로 끌어오는 손님 (빵집 0.5곳 몫)


def new_game(gid=1, length=16, teams=4, computer=0, mask=(1 << 9) - 1):
    shops = [new_bakery(f'팀{i + 1}') for i in range(teams)] + [new_bakery(c['name']) for c in COMPUTER[:computer]]
    return dict(gid=gid, length=length, teams=teams, computer=computer, mask=mask, q=0, shops=shops,
                n0=teams + computer, last_total=BASE * (teams + computer), fb=0.0)


def computer_decision(st, k, g, cond):
    c = COMPUTER[k]
    expect = rint(BASE * cond['season'] * cond['econ'])
    return dict(default_decision(), price=c['price'], promo=c['promo'], qual=c['qual'],
                make=min(OVEN_CAP, expect // 100 * 100), choice=1 if 'wage' in cond['events'] else 2)


def play_quarter(g, decisions):
    """decisions: 팀 수만큼의 결정 dict. 돌려주는 값: 팀별 결과 코드에 담는 값"""
    g['q'] += 1
    q, gid = g['q'], g['gid']
    cond = conditions(gid, g['length'], g['mask'], q)
    ds = list(decisions) + [computer_decision(s, k, g, cond) for k, s in enumerate(g['shops'][g['teams']:])]
    prep = [prepare(s, d, cond, gid, q, i) for i, (s, d) in enumerate(zip(g['shops'], ds))]
    offers = [(p['price'], p['pop'], p['avail'], p['local']) for p in prep]
    if cond['franchise']:
        g['fb'] = BRAND_KEEP * g['fb'] + FRANCHISE['promo']
        offers.append((FRANCHISE['price'], FRANCHISE['pop'] * (1 + BRAND_EFF * g['fb']), 10 ** 9, 0))
    n0 = g['n0'] + (FRANCHISE['grow'] if cond['franchise'] else 0)
    sold, total = market(offers, cond, gid, q, n0)
    # 담합: 이번 분기에 제안이 오면 응한 팀이 둘 이상일 때 다음 2분기 동안 묶인다
    formed = False
    if 'cartel' in cond['events']:
        members = [i for i, d in enumerate(ds[:g['teams']]) if d['choice'] == 1]
        formed = len(members) >= 2
    active = [i for i, s in enumerate(g['shops']) if s['cartel'] > 0 and s['member']]
    caught = bool(active) and rand(gid, q, 7) < CARTEL_CATCH
    avg = rint(sum(p['price'] for p in prep) / len(prep) / 100) * 100
    out = []
    for i, (s, d) in enumerate(zip(g['shops'], prep)):
        fined = caught and i in active
        settle(s, d, cond, sold[i], gid, q, i, fined)
        if formed and i < g['teams']:
            s['member'] = ds[i]['choice'] == 1
            if s['member']:
                s['cartel'] = 2
        if i < g['teams']:
            out.append(dict(gid=gid, q=q, team=i, sold=sold[i], total=min(total, 262143), avg=avg,
                            formed=formed and s['member'], fined=fined))
    g['last_total'] = total
    return out


# ---- 코드 (명세서 3.6) ----------------------------------------------------
ALPHA = '0123456789ABCDEFGHJKMNPQRSTVWXYZ'   # Crockford base32: I L O U 없음


def pack(fields):
    bits = ''.join(format(v, f'0{n}b') for v, n in fields)
    bits += '0' * (-len(bits) % 5)
    g = [int(bits[i:i + 5], 2) for i in range(0, len(bits), 5)]
    chk = sum((2 * i + 1) * x for i, x in enumerate(g)) % 32
    s = ''.join(ALPHA[x] for x in g + [chk])
    return '-'.join(s[i:i + 4] for i in range(0, len(s), 4))


def unpack(code, widths):
    s = code.upper().replace('-', '').replace(' ', '').replace('O', '0').replace('I', '1').replace('L', '1')
    g = [ALPHA.index(c) for c in s]
    data, chk = g[:-1], g[-1]
    if sum((2 * i + 1) * x for i, x in enumerate(data)) % 32 != chk:
        raise ValueError('코드를 다시 확인해 주세요')
    bits = ''.join(format(x, '05b') for x in data)
    out, i = [], 0
    for n in widths:
        out.append(int(bits[i:i + n], 2)); i += n
    return out


START_W = [10, 2, 2, 2, 9]
DEC_W = [10, 4, 3, 5, 9, 2, 1, 4, 2, 6, 1, 1, 5, 2]
RES_W = [10, 4, 3, 16, 18, 5, 1, 1, 1, 5]   # ... 담합 성립, 적발, 대신 정함, 결정 확인값


def start_code(gid, length, teams, computer, mask):
    return pack(zip([gid, (length - 8) // 4, teams - 2, computer, mask], START_W))


def decision_code(gid, q, team, d):
    v = [gid, q - 1, team, (d['price'] - 1000) // 100, d['make'] // 100, d['promo'], d['qual'], d['workers'],
         d['buy'], d['loan'] + 31, d['menu'], d['branch'], d['div'], d['choice']]
    return pack(zip(v, DEC_W))


def decision_check(gid, q, team, d):
    """결과 코드에 넣는 결정 확인값: 결정 코드의 검사 문자 값"""
    return ALPHA.index(decision_code(gid, q, team, d)[-1])


def substitute(prev):
    """코드를 내지 못한 팀의 결정: 지난 분기 그대로, 한 번만 하는 결정은 하지 않음, 사건 선택은 아니오"""
    return dict(prev or default_decision(), buy=0, loan=0, menu=0, branch=0, div=0, choice=2)


def read_decision(code):
    gid, q, team, p, mk, pr, ql, w, b, ln, mn, br, dv, ch = unpack(code, DEC_W)
    return gid, q + 1, team, dict(price=1000 + 100 * p, make=100 * mk, promo=pr, qual=ql, workers=w, buy=b,
                                  loan=ln - 31, menu=mn, branch=br, div=dv, choice=ch)


def result_code(r):
    v = [r['gid'], r['q'] - 1, r['team'], r['sold'], r['total'], (r['avg'] - 1000) // 100, int(r['formed']), int(r['fined']),
         int(r.get('subst', False)), r.get('check', 0)]
    return pack(zip(v, RES_W))


# ---- 시험용 전략 ----------------------------------------------------------
def strategy(kind):
    """학생 팀 대신 쓰는 간단한 전략. (상태, 시장 형편, 분기) -> 결정"""
    def f(st, cond, q, g):
        exp = BASE * cond['season'] * cond['econ']
        d = default_decision()
        d['workers'] = st['workers']
        if kind == 'steady':
            d.update(price=2000, make=rint(exp * 1.05))
        elif kind == 'cheap':
            d.update(price=1500, make=rint(exp * 1.4))
        elif kind == 'cartel':
            d.update(price=2000, make=rint(exp * 1.05), choice=1)
        elif kind == 'promo':
            d.update(price=2100, promo=1, make=rint(exp * 1.15))
        elif kind == 'premium':
            d.update(price=2300, qual=1, promo=1, make=rint(exp * 1.0))
        elif kind == 'grow':
            # 2분기에 대출로 오븐과 직원을 늘리고, 새 메뉴와 홍보로 손님을 모은다
            d.update(price=2000, promo=2, make=rint(exp * 1.5))
            if q == 2:
                d.update(buy=1, workers=3, loan=10, menu=1)
            if q == 6:
                d.update(menu=1)
            if q >= 9 and st['cash'] > 15_000_000:
                d.update(loan=-5)
        elif kind == 'branch':
            # 첫 연말 결산 뒤(5분기) 대출로 2호점을 열고 직원을 늘린다
            d.update(price=2000, promo=1, make=rint(exp * 1.05 * (1.4 if st['branch'] or q == 5 else 1)))
            if q == 5:
                d.update(branch=1, workers=3, loan=15)
            if q >= 9 and st['cash'] > 15_000_000:
                d.update(loan=-5)
        elif kind == 'overmake':
            d.update(price=2000, make=20000, workers=5, buy=1 if q == 1 else 0)
        if 'order' in cond['events'] and kind in ('steady', 'grow', 'overmake'):
            d['choice'] = 1
            d['make'] += ORDER_N
        if 'eco' in cond['events'] and kind in ('premium', 'grow'):
            d['choice'] = 1
        if 'wage' in cond['events']:
            d['choice'] = 1 if kind in ('steady', 'premium', 'grow') else 2
        if st['cartel'] > 0 and st['member']:
            d['price'] = max(d['price'], CARTEL_MIN)
        if year_end(q) and st['retained'] > 5_000_000 and kind in ('steady', 'premium'):
            d['div'] = 2
        d['make'] = d['make'] // 100 * 100
        return d
    return f


def run(kinds, gid=1, length=16, computer=0, mask=(1 << 9) - 1):
    g = new_game(gid, length, len(kinds), computer, mask)
    plays = [strategy(k) for k in kinds]
    for _ in range(length):
        cond = conditions(gid, length, mask, g['q'] + 1)
        play_quarter(g, [f(s, cond, g['q'] + 1, g) for f, s in zip(plays, g['shops'])])
    return g


def won(x):
    return f'{x / 10000:,.0f}만'


def show(g, kinds):
    print(f"판 {g['gid']}, {g['length']}분기, 사건 일정 {schedule(g['gid'], g['length'], g['mask'])}")
    names = list(kinds) + [s['name'] for s in g['shops'][g['teams']:]]
    for k, s in zip(names, g['shops']):
        h = s['hist']
        sold = sum(r['sold'] + r['order'] for r in h)
        print(f"{k:9} 누적 순이익 {won(s['cum_net']):>8}  현금 {won(s['cash']):>7}  빚 {won(s['loan'] + s['emg']):>6}"
              f"  판매 {sold:6}  오븐 {s['ovens']} 직원 {s['workers']} 메뉴 {s['menus']}"
              f"  적자 분기 {sum(r['income']['net'] < 0 for r in h):2}  긴급대출 {sum(r['cash']['emg'] > 0 for r in h)}")
    print()


if __name__ == '__main__':
    arg = sys.argv[1] if len(sys.argv) > 1 else ''
    if arg == 'dump':
        # index.html 대조용: 여러 판의 결정과 결과를 JSON 으로 (python model/sim.py dump > golden.json)
        import json
        cases = []
        for gid, L, kinds, comp, mask in [(1, 16, ['steady', 'cheap', 'promo', 'premium', 'grow'], 0, 511),
                                          (7, 8, ['steady', 'branch'], 2, 511), (300, 12, ['cartel', 'cartel', 'promo'], 1, 511),
                                          (1023, 16, ['overmake', 'branch', 'steady', 'cartel'], 0, 0b101010101),
                                          (55, 16, ['branch', 'grow', 'premium', 'cartel'], 2, 511)]:
            g = new_game(gid, L, len(kinds), comp, mask)
            plays = [strategy(k) for k in kinds]
            decs, outs = [], []
            for _ in range(L):
                cond = conditions(gid, L, mask, g['q'] + 1)
                ds = [f(s, cond, g['q'] + 1, g) for f, s in zip(plays, g['shops'])]
                decs.append(ds)
                outs.append(play_quarter(g, ds))
            cases.append(dict(gid=gid, length=L, teams=len(kinds), computer=comp, mask=mask, decisions=decs,
                              results=outs, shops=[[dict(sold=r['sold'], income=r['income'], balance=r['balance'],
                                                         cash=r['cash']) for r in s['hist']] for s in g['shops']]))
        print(json.dumps(cases, ensure_ascii=False))
    elif arg == 'golden':
        sc = start_code(1, 16, 4, 0, 511)
        print('start', sc, unpack(sc, START_W))
        d = dict(default_decision(), price=2300, make=9000, promo=1, qual=1, workers=3, buy=1, loan=-5, menu=1, div=2, choice=1)
        c = decision_code(1, 5, 2, d)
        print('decision', c, read_decision(c))
        g = run(['steady', 'cheap', 'promo', 'premium'], gid=1)
        for s in g['shops']:
            r = s['hist'][0]
            print(s['name'], 'Q1 sold', r['sold'], 'net', r['income']['net'], 'cash', r['balance']['cash'],
                  '| Q16 net', s['hist'][-1]['income']['net'], 'cum', s['cum_net'])
        r = dict(gid=1, q=1, team=0, sold=g['shops'][0]['hist'][0]['sold'], total=31234, avg=2000, formed=False, fined=False)
        print('result', result_code(r), unpack(result_code(r), RES_W))
    elif arg == 'sweep':
        kinds = ['steady', 'cheap', 'promo', 'premium', 'grow']
        tot = {k: 0 for k in kinds}
        wins = {k: 0 for k in kinds}
        for gid in range(1, 31):
            g = run(kinds, gid=gid)
            vals = [s['cum_net'] for s in g['shops']]
            for k, v in zip(kinds, vals):
                tot[k] += v
            wins[kinds[vals.index(max(vals))]] += 1
        for k in kinds:
            print(f'{k:9} 평균 누적 순이익 {won(tot[k] / 30):>8}  1등 {wins[k]}판')
    else:
        for kinds in (['steady'] * 4, ['steady', 'cheap', 'promo', 'premium', 'grow'],
                      ['cartel', 'cartel', 'steady', 'promo'], ['steady', 'overmake'], ['cheap'] * 3):
            show(run(kinds), kinds)
        print('8분기, 팀 2 + 컴퓨터 빵집 2')
        show(run(['steady', 'grow'], length=8, computer=2), ['steady', 'grow'])
