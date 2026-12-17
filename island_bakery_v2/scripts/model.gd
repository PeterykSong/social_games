## 섬마을 빵집 계산 모형.
## island_bakery/model/sim.py 를 줄 단위로 옮겼습니다. 같은 판 번호와 같은 결정이면 1원까지 같아야 합니다
## (tests/verify.gd 로 대조). 돈은 원 단위 정수, 빵은 개 단위 정수입니다.
## 소수 계산은 Python 과 같은 순서로 곱하고 나눕니다. 순서를 바꾸면 반올림이 달라질 수 있습니다.
extends RefCounted

# ---- 기본값 (명세서 3.1) ----
const P_REF := 2000
const BASE := 9000
const SEASON := [0.9, 1.0, 0.85, 1.25]
const EPS_TOTAL := 0.8
const EPS_SHARE := 2.0
const NOISE := 0.05
const SPILL := 0.5
const MAT := [600, 800]
const QUAL := [1.0, 1.15]
const PROMO_COST := [0, 800000, 1800000]
const BRAND_KEEP := 0.6
# BRAND_EFF(인지도 효과), 재료 인기 곡선, 시장 확대는 아래 "규칙"에서 정합니다 (웹판 규칙 / 2판 규칙)
const OVEN_PRICE := 10000000
const OVEN_CAP := 9000
const OVEN_DEP := 500000
const WORKER_CAP := 4500
const WAGE0 := 3000000
const RENT := 1500000
const BRANCH_PRICE := 15000000
const BRANCH_DEP := 375000
const BRANCH_RENT := 1000000
const BRANCH_GROW := 0.4
const MENU_COST := 1500000
const MENU_P := 0.7
const MENU_POP := 1.15
const MENU_MAX := 2
const RATE := [2, 3]
const EMG_RATE := 6
const LOAN_MAX := 50000000
const TAX := 10
const CAPITAL := 30000000
const START_CASH := 20000000
const MILLION := 1000000

# ---- 사건 (번호는 사건 켜기/끄기 비트 순서) ----
const EVENTS := ["flour", "order", "cartel", "eco", "wage", "franchise", "rate", "boom", "slump"]
const CHOICE := ["order", "cartel", "eco", "wage"]
const INFO := ["flour", "franchise", "rate", "boom", "slump"]
const ALL_EVENTS := 511
const FLOUR := 1.4
const ORDER_N := 1500
const ORDER_P := 1600
const ORDER_FINE := 500
const CARTEL_MIN := 2800
const CARTEL_FINE := 5000000
const CARTEL_CATCH := 0.25
const CARTEL_REP := 0.9
const ECO_COST := 100
const ECO_POP := 1.1
const WAGE_UP := 1.1
const STRIKE := 0.8
const BOOM := 1.25
const SLUMP := 0.8

# ---- 2판에서 자유롭게 정하는 값 (홍보비, 재료비, 연구개발비) ----
# 웹판의 단계 값(홍보 0/80만/180만, 재료 600/800원, 개발 2분기 × 150만)은 아래 곡선 위의 점이라,
# 그 값을 넣으면 웹판과 1원까지 같습니다.
## 홍보비(원) → 이번 분기 홍보 세기. 쓸수록 효과가 덜 늘어난다 (다음 1단계마다 돈이 두 배쯤 든다)
const PROMO_KNOTS := [[0, 0.0], [800000, 1.0], [1800000, 2.0], [3800000, 3.0], [7800000, 4.0], [15800000, 5.0], [31800000, 6.0]]
const PROMO_MAX := 20000000
const PROMO_STEP := 100000
## 빵 한 개 재료비(원) → 인기. 싼 재료는 손님이 덜 좋아하고, 비싼 재료는 갈수록 효과가 줄어든다
const MAT_KNOTS_WEB := [[400, 0.8], [600, 1.0], [800, 1.15], [1000, 1.25], [1200, 1.3]]
const MAT_KNOTS_V2 := [[400, 0.8], [600, 1.0], [800, 1.2], [1000, 1.3], [1200, 1.36]]

# ---- 규칙 ----
# 웹판 규칙: 웹판(sim.py)과 1원까지 같게. 2판 규칙: 홍보가 혼자 이기지 않도록 고친 값.
#  가. 인지도 효과 0.08 → 0.06 (홍보 180만 원을 몇 분기 하면 인기 ×1.4 → ×1.3)
#  나. 좋은 재료 800원의 인기 ×1.15 → ×1.2
#  다. 섬 전체 빵집의 평균 인기(품질·홍보·메뉴·친환경을 모두 합친 것)가 높으면 빵을 찾는 손님도 조금 는다:
#      섬 전체 손님 × (평균 인기)^0.3. 평균 인기 1.3이면 약 8% 더.
static var BRAND_EFF := 0.06
static var MAT_KNOTS: Array = MAT_KNOTS_V2
static var MKT_EXP := 0.3


static func use_web_rules() -> void:
	BRAND_EFF = 0.08
	MAT_KNOTS = MAT_KNOTS_WEB
	MKT_EXP = 0.0


static func use_v2_rules() -> void:
	BRAND_EFF = 0.06
	MAT_KNOTS = MAT_KNOTS_V2
	MKT_EXP = 0.3
const MAT_MIN := 400
const MAT_MAX := 1200
const MAT_STEP := 50
## 연구개발: 모은 개발비가 300만 원이 되면 새 메뉴 결과가 나온다 (성공 70%). 한 분기 최대 300만 원
const RD_GOAL := 3000000
const RD_MAX := 3000000
const RD_STEP := 100000

const COMPUTER := [
	{"name": "싼빵집", "price": 1700, "promo": 0, "qual": 0},
	{"name": "광고빵집", "price": 2300, "promo": 2, "qual": 1},
]
const FRANCHISE := {"price": 1900, "pop": 1.0, "promo": 1, "grow": 0.5}


static func rint(x: float) -> int:
	return floori(x + 0.5)


## 꺾인 선 위의 값. 꺾이는 점에서는 그 점의 값을 그대로 돌려준다 (소수 오차 없음)
static func knot(x: float, k: Array) -> float:
	if x <= k[0][0]:
		return k[0][1]
	for j in range(k.size() - 1):
		if x < k[j + 1][0]:
			return k[j][1] + (k[j + 1][1] - k[j][1]) * (x - k[j][0]) / (k[j + 1][0] - k[j][0])
	return k[k.size() - 1][1]


static func promo_level(won: int) -> float:
	return knot(won, PROMO_KNOTS)


static func mat_pop(won: int) -> float:
	return knot(won, MAT_KNOTS)


## 32비트 곱셈 (64비트 넘침 없이 아래 32비트만)
static func _mul32(a: int, b: int) -> int:
	return ((a & 0xFFFF) * b + ((((a >> 16) * b) & 0xFFFF) << 16)) & 0xFFFFFFFF


## mulberry32 한 번: sim.py, 웹판과 같은 난수
static func rand(gid: int, q: int, salt: int) -> float:
	var a: int = (gid * 7919 + q * 101 + salt * 13 + 1) & 0xFFFFFFFF
	a = (a + 0x6D2B79F5) & 0xFFFFFFFF
	var t: int = a
	t = _mul32(t ^ (t >> 15), t | 1)
	t ^= (t + _mul32(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF
	return float((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0


# ---- 사건 일정 ----
static func spread(n: int, lo: int, hi: int) -> Array:
	if n == 0:
		return []
	if n == 1:
		return [rint((lo + hi) / 2.0)]
	var out := []
	for k in n:
		out.append(rint(lo + float(k * (hi - lo)) / (n - 1)))
	return out


static func shuffled(items: Array, gid: int, salt: int) -> Array:
	var a := items.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := floori(rand(gid, 0, salt + i) * (i + 1))
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
	return a


## {분기: [사건]}. 선택 사건은 2..L-1 분기, 정보 사건은 3..L 분기에 하나씩.
static func schedule(gid: int, length: int, mask: int) -> Dictionary:
	var on := []
	for i in EVENTS.size():
		if (mask >> i) & 1:
			on.append(EVENTS[i])
	var ch := shuffled(CHOICE.filter(func(e): return e in on), gid, 50)
	var inf := shuffled(INFO.filter(func(e): return e in on), gid, 70)
	if "boom" in inf and "slump" in inf:
		# 호황과 불황은 떨어뜨려 둔다: 하나는 첫 자리, 하나는 가운데 자리
		inf.erase("boom")
		inf.erase("slump")
		var first := "boom"
		var second := "slump"
		if not (rand(gid, 0, 90) < 0.5):
			first = "slump"
			second = "boom"
		var mid := (inf.size() + 2) / 2
		inf = [first] + inf.slice(0, mid - 1) + [second] + inf.slice(mid - 1)
	var S := {}
	var qs := spread(ch.size(), 2, length - 1)
	for k in ch.size():
		if not S.has(qs[k]):
			S[qs[k]] = []
		S[qs[k]].append(ch[k])
	qs = spread(inf.size(), 3, length)
	for k in inf.size():
		if not S.has(qs[k]):
			S[qs[k]] = []
		S[qs[k]].append(inf[k])
	return S


## q분기의 시장 형편: 계절, 경기, 재료비 배율, 이자율, 프랜차이즈, 이번 분기 사건
static func conditions(gid: int, length: int, mask: int, q: int) -> Dictionary:
	var S := schedule(gid, length, mask)
	var happened := {}
	for k in S:
		for e in S[k]:
			if k <= q:
				happened[e] = k
	var within := func(e: String, n: int) -> bool:
		return happened.has(e) and q - happened[e] < n
	var boom: bool = within.call("boom", 2)
	var slump: bool = within.call("slump", 3)
	var flour_on: bool = within.call("flour", 2)
	var econ: float = (BOOM if boom else 1.0) * (SLUMP if slump else 1.0)
	return {
		"season": SEASON[(q - 1) % 4], "econ": econ,
		"flour": FLOUR if flour_on else 1.0,
		"rate": RATE[1] if happened.has("rate") else RATE[0],
		"franchise": happened.has("franchise"),
		"events": S.get(q, []),
		"boom": boom, "slump": slump, "flour_on": flour_on,
	}


# ---- 빵집 상태와 결정 ----
static func new_bakery(name: String) -> Dictionary:
	return {
		"name": name, "cash": START_CASH, "ar": 0, "inv": 0, "inv_cost": 0, "ovens": 1, "book": OVEN_PRICE,
		"branch": false, "workers": 2, "wage": WAGE0, "loan": 0, "emg": 0, "retained": 0,
		"b": 0.0, "menus": 0, "rd": 0, "eco": false, "strike": 0, "cartel": 0, "rep": 0, "member": false,
		"cum_net": 0, "cum_div": 0, "hist": [],
	}


## promo: 홍보비(원), mat: 빵 한 개 재료비(원), rd: 연구개발비(원)
## loan: 백만 원 (+빌림, -갚음), div: 백만 원, choice: 0 사건 없음, 1 예, 2 아니오
static func default_decision() -> Dictionary:
	return {"price": 2000, "make": 8000, "promo": 0, "mat": 600, "rd": 0, "workers": 2, "buy": 0, "loan": 0,
		"branch": 0, "div": 0, "choice": 0}


## 연말 결산 직후의 분기(5, 9, 13분기): 배당과 2호점을 정한다
static func year_end(q: int) -> bool:
	return q > 1 and q % 4 == 1


## 결정을 규칙에 맞게 고치고 이번 분기 값(가격, 만들 수 있는 양, 인기)을 정한다
static func prepare(st: Dictionary, d0: Dictionary, cond: Dictionary, _gid: int, q: int, _team: int) -> Dictionary:
	var d := d0.duplicate()
	d.workers = maxi(1, mini(15, d.workers))
	d.buy = maxi(0, mini(mini(3, 6 - st.ovens), d.buy))
	var settle_q := year_end(q)
	d.branch = 1 if (settle_q and d.branch and not st.branch) else 0
	d.promo = clampi(d.promo / PROMO_STEP * PROMO_STEP, 0, PROMO_MAX)
	d.mat = clampi(d.mat / MAT_STEP * MAT_STEP, MAT_MIN, MAT_MAX)
	d.rd = 0 if st.menus >= MENU_MAX else clampi(d.rd / RD_STEP * RD_STEP, 0, RD_MAX)
	var debt: int = st.loan + st.emg
	if d.loan > 0:
		d.loan = maxi(0, mini(d.loan, floori(float(LOAN_MAX - debt) / MILLION)))
	else:
		d.loan = -mini(-d.loan, ceili(float(debt) / MILLION))
	d.div = maxi(0, mini(d.div, maxi(0, st.retained) / MILLION)) if settle_q else 0
	d.price = maxi(1000, mini(4000, d.price / 100 * 100))
	if st.cartel > 0 and st.member:
		d.price = maxi(d.price, CARTEL_MIN)
	var ovens: int = st.ovens + d.buy + d.branch
	var prod := STRIKE if (st.strike > 0 or ("wage" in cond.events and d.choice == 2)) else 1.0
	var cap := mini(ovens * OVEN_CAP, floori(d.workers * WORKER_CAP * prod))
	d.make = maxi(0, mini(cap, d.make / 100 * 100))
	d.cap = cap
	var b: float = BRAND_KEEP * st.b + promo_level(d.promo)
	var eco: bool = st.eco or ("eco" in cond.events and d.choice == 1)
	var pop: float = (mat_pop(d.mat) * (1 + BRAND_EFF * b) * pow(MENU_POP, st.menus) * (ECO_POP if eco else 1.0)
		* (CARTEL_REP if st.rep > 0 else 1.0))
	d.pop = pop
	d.local = 1 if (st.branch or d.branch) else 0
	d.b = b
	d.eco = eco
	var order: bool = "order" in cond.events and d.choice == 1
	d.order = mini(ORDER_N, st.inv + d.make) if order else 0
	d.order_short = ORDER_N - d.order if order else 0
	d.avail = st.inv + d.make - d.order
	return d


# ---- 시장 ----
## shops: [[가격, 인기, 팔 수 있는 개수, 2호점 여부]]. 돌려주는 값: [판매 개수 목록, 섬 전체 수요]
static func market(shops: Array, cond: Dictionary, gid: int, q: int, n0: float) -> Array:
	var psum := 0
	for s in shops:
		psum += s[0]
	var pbar := float(psum) / shops.size()
	var noise := 1 + NOISE * (2 * rand(gid, q, 1) - 1)
	var k: float = cond.season * cond.econ * noise
	var popsum := 0.0
	for s in shops:
		popsum += s[1]
	var Q: float = BASE * n0 * k * pow(P_REF / pbar, EPS_TOTAL) * pow(popsum / shops.size(), MKT_EXP)
	var A := []
	var own := []
	for s in shops:
		A.append(s[1] * pow(float(P_REF) / s[0], EPS_SHARE))
		own.append(BASE * BRANCH_GROW * k * pow(float(P_REF) / s[0], EPS_TOTAL) if s[3] else 0.0)
	var tot := 0.0
	for a in A:
		tot += a
	var first := []
	var left := []
	var unmet := 0.0
	for i in shops.size():
		var x: float = Q * A[i] / tot + own[i]
		var av: float = shops[i][2]
		first.append(minf(x, av))
		unmet += maxf(0.0, x - av)
		left.append(av - first[i])
	unmet = SPILL * unmet
	var al := 0.0
	for i in shops.size():
		if left[i] > 0:
			al += A[i]
	var sold := []
	for i in shops.size():
		var extra := 0.0
		if left[i] > 0 and al > 0:
			extra = minf(left[i], unmet * A[i] / al)
		sold.append(mini(shops[i][2], rint(first[i] + extra)))
	var own_sum := 0.0
	for o in own:
		own_sum += o
	return [sold, rint(Q + own_sum)]


# ---- 회계: 한 분기 장부를 정리하고 재무제표 세 개를 돌려준다 (st 를 바꾼다) ----
static func settle(st: Dictionary, d: Dictionary, cond: Dictionary, sold: int, gid: int, q: int, team: int,
		cartel_fine: bool = false) -> Dictionary:
	var rate: int = cond.rate
	var interest: int = st.loan * rate / 100 + st.emg * EMG_RATE / 100
	var fired: int = maxi(0, st.workers - d.workers)
	var severance: int = fired * st.wage / 2
	var refused: bool = "wage" in cond.events and d.choice == 2
	if "wage" in cond.events and d.choice == 1:
		st.wage = rint(st.wage * WAGE_UP)
	var wages: int = d.workers * st.wage
	var capex: int = d.buy * OVEN_PRICE + d.branch * BRANCH_PRICE
	st.ovens += d.buy + d.branch        # 2호점에는 오븐 한 대가 딸려 있다
	st.branch = st.branch or bool(d.branch)
	st.book += capex
	var br := 1 if st.branch else 0
	var dep: int = mini(st.book, (st.ovens - br) * OVEN_DEP + br * BRANCH_DEP)
	st.book -= dep
	var rent: int = RENT + BRANCH_RENT * br
	var promo: int = d.promo
	var dev: int = d.rd
	var borrow: int = d.loan * MILLION if d.loan > 0 else 0
	var repay: int = mini(-d.loan * MILLION, st.loan + st.emg) if d.loan < 0 else 0
	var from_emg: int = mini(repay, st.emg)          # 긴급 대출부터 갚는다
	st.emg -= from_emg
	st.loan -= repay - from_emg
	st.loan += borrow
	var div: int = d.div * MILLION
	st.eco = d.eco
	# 빵
	var m: int = rint(d.mat * cond.flour) + (ECO_COST if st.eco else 0)
	var material: int = d.make * m
	var out: int = d.order + sold
	var inv_used: int = mini(st.inv, out)
	var new_used: int = out - inv_used
	var cogs: int = inv_used * st.inv_cost + new_used * m
	var waste_old: int = (st.inv - inv_used) * st.inv_cost
	var left_new: int = d.make - new_used
	var keep: int = left_new / 2
	var waste: int = waste_old + (left_new - keep) * m
	var inv0: int = st.inv
	st.inv = keep
	st.inv_cost = m
	var sales_cash: int = sold * d.price
	var order_rev: int = d.order * ORDER_P
	var revenue: int = sales_cash + order_rev
	var collected: int = st.ar
	st.ar = order_rev
	var sga: int = wages + severance + rent + promo + dep + dev
	var op: int = revenue - cogs - waste - sga
	var fine: int = CARTEL_FINE if cartel_fine else 0
	var penalty: int = d.order_short * ORDER_FINE
	var pretax: int = op - interest - fine - penalty
	var tax: int = maxi(0, pretax) * TAX / 100
	var net: int = pretax - tax
	# 현금
	var cash0: int = st.cash
	var op_in: int = sales_cash + collected
	var op_out: int = material + wages + severance + rent + promo + dev + interest + tax + fine + penalty
	st.cash = cash0 + op_in - op_out - capex + borrow - repay - div
	var emg := 0
	if st.cash < 0:
		emg = ceili(float(-st.cash) / MILLION) * MILLION
		st.emg += emg
		st.cash += emg
	st.retained += net - div
	st.cum_net += net
	st.cum_div += div
	# 다음 분기로 넘기는 상태
	st.workers = d.workers
	st.b = d.b
	# 연구개발: 모은 개발비가 목표에 닿으면 새 메뉴 결과 (많이 쓰면 빨리 닿는다)
	var menu_result := 0    # 0 아직, 1 성공, 2 실패
	st.rd += d.rd
	if st.rd >= RD_GOAL:
		st.rd -= RD_GOAL
		if rand(gid, q, 20 + team) < MENU_P:
			st.menus += 1
			menu_result = 1
		else:
			menu_result = 2
	if st.menus >= MENU_MAX:
		st.rd = 0
	st.strike = 1 if refused else maxi(0, st.strike - 1)   # 거절하면 이번 분기와 다음 분기
	st.cartel = maxi(0, st.cartel - 1)
	st.rep = maxi(0, st.rep - 1)
	if cartel_fine:
		st.cartel = 0
		st.rep = 4
	var inv_val: int = st.inv * st.inv_cost
	var assets: int = st.cash + st.ar + inv_val + st.book
	var debt: int = st.loan + st.emg
	var equity: int = CAPITAL + st.retained
	assert(assets == debt + equity, "장부가 맞지 않습니다: %s %d" % [st.name, q])
	var rec := {
		"q": q, "price": d.price, "make": d.make, "cap": d.cap, "sold": sold, "order": d.order,
		"income": {"revenue": revenue, "sales": sales_cash, "order": order_rev, "cogs": cogs, "waste": waste,
			"gross": revenue - cogs - waste, "wages": wages + severance, "rent": rent, "promo": promo,
			"dep": dep, "dev": dev, "op": op, "interest": interest, "fine": fine + penalty,
			"pretax": pretax, "tax": tax, "net": net},
		"balance": {"cash": st.cash, "ar": st.ar, "inv": inv_val, "equip": st.book, "assets": assets,
			"loan": debt, "capital": CAPITAL, "retained": st.retained, "equity": equity},
		"cash": {"start": cash0, "op_in": op_in, "op_out": op_out, "op": op_in - op_out, "inv": -capex,
			"fin": borrow + emg - repay - div, "borrow": borrow, "emg": emg, "repay": repay, "div": div,
			"end": st.cash},
		# 화면에 보여 줄 때 쓰는 값 (계산에는 쓰지 않음)
		"x": {"promo": d.promo, "mat": d.mat, "rd": d.rd, "rd_saved": st.rd, "workers": d.workers, "buy": d.buy, "loan": d.loan,
			"branch": d.branch, "div": d.div, "choice": d.choice, "m": m, "fired": fired, "severance": severance,
			"inv0": inv0, "inv_used": inv_used, "kept": keep, "wasted": left_new - keep + (inv0 - inv_used),
			"menu_result": menu_result, "emg": emg, "fined": cartel_fine, "order_short": d.order_short},
	}
	st.hist.append(rec)
	return rec


# ---- 한 판 ----
static func new_game(gid: int = 1, length: int = 16, teams: int = 4, computer: int = 0, mask: int = ALL_EVENTS,
		names: Array = []) -> Dictionary:
	var shops := []
	for i in teams:
		shops.append(new_bakery(names[i] if i < names.size() else "팀%d" % (i + 1)))
	for k in computer:
		shops.append(new_bakery(COMPUTER[k].name))
	return {"gid": gid, "length": length, "teams": teams, "computer": computer, "mask": mask, "q": 0,
		"shops": shops, "n0": teams + computer, "last_total": BASE * (teams + computer), "fb": 0.0, "log": []}


static func computer_decision(_st: Dictionary, k: int, cond: Dictionary) -> Dictionary:
	var c: Dictionary = COMPUTER[k]
	var expect := rint(BASE * cond.season * cond.econ)
	var d := default_decision()
	d.price = c.price
	d.promo = PROMO_COST[c.promo]
	d.mat = MAT[c.qual]
	d.make = mini(OVEN_CAP, expect / 100 * 100)
	d.choice = 1 if "wage" in cond.events else 2
	return d


## 다음 분기를 진행한다. decisions: 팀 수만큼의 결정. 돌려주는 값: 팀별 결과 (sim.py 의 결과 코드 값과 같음)
static func play_quarter(g: Dictionary, decisions: Array) -> Array:
	g.q += 1
	var q: int = g.q
	var gid: int = g.gid
	var cond := conditions(gid, g.length, g.mask, q)
	var ds := decisions.duplicate()
	for k in g.computer:
		ds.append(computer_decision(g.shops[g.teams + k], k, cond))
	var prep := []
	for i in g.shops.size():
		prep.append(prepare(g.shops[i], ds[i], cond, gid, q, i))
	var offers := []
	for p in prep:
		offers.append([p.price, p.pop, p.avail, p.local])
	if cond.franchise:
		g.fb = BRAND_KEEP * g.fb + FRANCHISE.promo
		offers.append([FRANCHISE.price, FRANCHISE.pop * (1 + BRAND_EFF * g.fb), 1000000000, 0])
	var n0: float = g.n0 + (FRANCHISE.grow if cond.franchise else 0.0)
	var mk := market(offers, cond, gid, q, n0)
	var sold: Array = mk[0]
	var total: int = mk[1]
	# 담합: 제안이 온 분기에 응한 팀이 둘 이상이면 다음 2분기 동안 묶인다
	var formed := false
	var members := []
	if "cartel" in cond.events:
		for i in g.teams:
			if ds[i].choice == 1:
				members.append(i)
		formed = members.size() >= 2
	var active := []
	for i in g.shops.size():
		if g.shops[i].cartel > 0 and g.shops[i].member:
			active.append(i)
	var caught: bool = active.size() > 0 and rand(gid, q, 7) < CARTEL_CATCH
	var psum := 0
	for p in prep:
		psum += p.price
	var avg := rint(float(psum) / prep.size() / 100) * 100
	var out := []
	for i in g.shops.size():
		var s: Dictionary = g.shops[i]
		var fined: bool = caught and i in active
		settle(s, prep[i], cond, sold[i], gid, q, i, fined)
		if formed and i < g.teams:
			s.member = ds[i].choice == 1
			if s.member:
				s.cartel = 2
		if i < g.teams:
			out.append({"gid": gid, "q": q, "team": i, "sold": sold[i], "total": mini(total, 262143), "avg": avg,
				"formed": formed and s.member, "fined": fined})
	g.last_total = total
	g.log.append({"q": q, "cond": cond, "total": total, "avg": avg, "sold": sold,
		"franchise": sold[sold.size() - 1] if cond.franchise else 0, "formed": formed, "members": members,
		"caught": caught, "fined": active if caught else []})
	return out
