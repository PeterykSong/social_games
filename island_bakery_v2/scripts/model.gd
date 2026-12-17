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
const OVEN_MAX := 6
const WORKER_CAP := 4500
const WAGE0 := 3000000
## 연장근로(오버타임): 가게를 더 오래 열면 오븐은 한 대가 한 번 더 돌 수 있어 두 배(18,000개)까지 되지만,
## 직원은 한 명이 최대 20%(5,400개)까지만 더 만든다. 그래서 결국 사람 손에서 막힌다. 수당은 근로기준법 제56조에 따라
## 통상임금의 50% 이상을 더해 준다 (1.5배). 20%는 주 40시간 기준 8시간으로 주 52시간 한도(연장 12시간) 안이다.
## 만들 개수가 직원 정규 능력(직원 수 × 4,500)을 넘을 때만, 넘은 만큼 직원 모두에게 수당이 나간다.
const OT_PREMIUM := 1.5
const OT_STEP := 5
## 에너지비(가스·전기): 오븐을 한 번(한 대가 한 분기 정규 시간) 켜면 60만 원. 만들 개수에 맞춰 켜고 끈다:
## 켜는 횟수 = 올림(만들 개수 ÷ 9,000). 오븐 수 안은 정규 가동, 넘는 만큼은 연장 가동(유지관리비 10% 더해 66만 원).
const ENERGY_RUN := 600000
## 폐기 처리비: 버린 빵 한 개에 30원 (음식물 쓰레기 수거·처리비, 빵 한 개 약 100g)
const DISPOSAL_FEE := 30
const ENERGY_OT := 1.1
const RENT := 1500000
const BRANCH_PRICE := 15000000
const BRANCH_DEP := 375000
const BRANCH_RENT := 1000000
# BRANCH_GROW(2호점 동네 손님, 한 빵집 손님 대비)는 아래 "규칙"에서 정합니다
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
const EVENTS := ["flour", "order", "cartel", "eco", "wage", "franchise", "rate", "boom", "slump", "tour", "factory", "housing", "invest"]
const CHOICE := ["order", "cartel", "eco", "wage"]
const INFO := ["flour", "franchise", "rate", "boom", "slump", "tour", "factory", "housing"]
const ALL_EVENTS := 511          # 웹판에도 있는 사건 9개
## 인구 사건 (2판): 관광지 개발은 잠깐, 공장 이전·주택단지 개발은 끝까지 섬 손님을 늘린다
const POP_EVENTS := ["tour", "factory", "housing"]
const POP_MASK := 3584           # 인구 사건 3개의 비트
## 투자자 제안 (2판): 연말 결산마다 인기와 배당을 보고 새 가게 돈을 대고 지분을 받는다 (일정 없이 해마다)
const INVEST_BIT := 12
const INVEST_MASK := 4096
## 점수 → [투자자 지분, 새 가게 값에 더 얹어 주는 운영자금]
const INVEST_TERMS := {4: [0.20, 5000000], 3: [0.25, 0], 2: [0.35, 0]}
const TOUR_POP := 1.3            # 관광지 개발: 이번 분기와 다음 분기 섬 손님 ×1.3
const TOUR_Q := 2
const FACTORY_POP := 1.5         # 공장 이전: 공장 가족이 이사 와서 끝까지 ×1.5
const HOUSING_POP := 1.5         # 주택단지 개발: 새 아파트 입주로 끝까지 ×1.5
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

# ---- 게임 설정에서 고르는 "극적 효과" (g.opts). 없으면 모두 꺼짐 = 웹판과 같음 ----
#  wom    입소문: 지난 분기에 많이 판 가게는 인기가 오르고, 적게 판 가게는 내린다 (잘하면 더 잘된다)
#  crisis 경영 위기와 파산: 긴급 대출이 남은 채로 분기를 마치면 위기(인기 ×0.92).
#         위기가 3분기 이어지거나 긴급 대출이 3,000만 원을 넘으면 파산 → 은행이 가게를 맡는다
#  sharp  가격 효과 강화: 빵집끼리 값 차이에 손님이 더 민감하다 (10% 싸면 손님 약 +20% → +30%)
#  cycle  경기 흐름 강화: 8분기 주기 경기 물결(±12%), 호황 ×1.5 · 불황 ×0.6, 분기 흔들림 ±10%
const WOM_EXP := 0.8
const WOM_KEEP := 0.5
const CRISIS_POP := 0.92
const BANKRUPT_Q := 3
const BANKRUPT_EMG := 30000000
const GOAL_EQUITY := 100000000      # 성공 표시: 자본(회사 가치) 1억 원
const BOOM_BIG := 1.5
const SLUMP_BIG := 0.6
const CYCLE_AMP := 0.12
const NOISE_BIG := 0.10
const OPT_KEYS := ["wom", "crisis", "sharp", "cycle"]
static var WOM := false
static var CRISIS := false
static var CYCLE := false
static var EPS_SH := EPS_SHARE
static var NOISE_V := NOISE


## 이 판의 설정을 계산에 반영한다 (play_quarter 와 화면 미리 보기 전에)
static func apply_opts(g: Dictionary) -> void:
	var o: Dictionary = g.get("opts", {})
	WOM = o.get("wom", false)
	CRISIS = o.get("crisis", false)
	CYCLE = o.get("cycle", false)
	EPS_SH = 3.0 if o.get("sharp", false) else EPS_SHARE
	NOISE_V = NOISE_BIG if CYCLE else NOISE
	OWNER_PAY = int(o.get("owner_pay", o.get("min_div", 0)))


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
#  마. 새 메뉴를 2개 넘게 계속 만들 수 있다. 메뉴마다 인기 +15%, +12.75%, ... (앞 메뉴의 85%),
#      개발 목표는 300만, 400만, 500만 원 ... 으로 커진다. 가격 상한 4,000원 → 8,000원
#  라. 새 가게 동네 손님 (한 빵집 기본 손님 9,000명 대비): 웹판은 2호점 하나에 0.4.
#      2판은 2·3·4호점까지 열 수 있고 0.6, 0.5, 0.4 (먼 동네일수록 작다). 가게마다 오븐 1대를 더 둘 자리가 생긴다
static var BRAND_EFF := 0.06
static var MAT_KNOTS: Array = MAT_KNOTS_V2
static var MKT_EXP := 0.3
static var BRANCH_GROWS: Array = [0.6, 0.5, 0.4]
static var BRANCH_ROOM := true      # 가게마다 오븐 둘 자리 +1
static var MENU_LIMIT := 99
static var PRICE_MAX := 8000


static var OT_MAX := 20         # 연장근로 최대 % (웹판 0)
static var ENERGY := ENERGY_RUN  # 오븐 한 번 켜는 에너지비 (웹판 0)
static var DISPOSAL := DISPOSAL_FEE  # 버린 빵 한 개 처리비 (웹판 0)
## 배당 = 주인 몫의 월급. 2판은 분기마다 정한다 (웹판은 연말 결산에만)
static var DIV_ANY_Q := true
## 대표 급여 (분기, 원): 게임 설정에서 고른다. 주인(대표)이 받는 월급이라 인건비처럼 비용이고, 이익이 없어도 나간다.
## 배당은 이익이 있을 때만 주는 추가 보상 (상법: 배당가능이익 안에서만)
static var OWNER_PAY := 0


static func use_web_rules() -> void:
	BRAND_EFF = 0.08
	MAT_KNOTS = MAT_KNOTS_WEB
	MKT_EXP = 0.0
	BRANCH_GROWS = [0.4]
	BRANCH_ROOM = false
	MENU_LIMIT = MENU_MAX
	PRICE_MAX = 4000
	OT_MAX = 0
	ENERGY = 0
	DISPOSAL = 0
	DIV_ANY_Q = false


static func use_v2_rules() -> void:
	BRAND_EFF = 0.06
	MAT_KNOTS = MAT_KNOTS_V2
	MKT_EXP = 0.3
	BRANCH_GROWS = [0.6, 0.5, 0.4]
	BRANCH_ROOM = true
	MENU_LIMIT = 99
	PRICE_MAX = 8000
	OT_MAX = 20
	ENERGY = ENERGY_RUN
	DISPOSAL = DISPOSAL_FEE
	DIV_ANY_Q = true
const MAT_MIN := 400
const MAT_MAX := 1200
const MAT_STEP := 50
## 연구개발: 모은 개발비가 목표(첫 메뉴 300만 원)에 닿으면 새 메뉴 결과가 나온다 (성공 70%). 한 분기 최대 500만 원
const RD_GOAL := 3000000
const RD_GOAL_UP := 1000000      # 2판: 메뉴가 하나 늘 때마다 목표 +100만 원
const RD_MAX := 5000000
const MENU_STEP := 0.15          # 2판: 첫 새 메뉴 인기 +15%
const MENU_FADE := 0.85          # 2판: 다음 메뉴는 앞 메뉴 효과의 85%
const RD_STEP := 100000

const COMPUTER := [
	{"name": "싼빵집", "price": 1700, "promo": 0, "qual": 0},
	{"name": "광고빵집", "price": 2300, "promo": 2, "qual": 1},
	{"name": "고급빵집", "price": 2700, "promo": 1, "qual": 1},     # 2판: 컴퓨터 빵집을 4곳까지
	{"name": "동네빵집", "price": 2000, "promo": 0, "qual": 0},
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


## 사건 일정을 짠 게임 길이. 연장해도 이미 정한 사건 일정은 그대로 둔다 (연장한 분기에는 새 사건 없음)
static func ev_len(g: Dictionary) -> int:
	return int(g.get("ev_len", g.length))


## 연장한 해의 사건 일정을 더한다. 한 해에 선택 사건 1개와 정보 사건 2개.
## 여러 번 일어나도 되는 사건(단체 주문, 담합 제안, 임금 인상, 밀가루, 호황, 불황, 관광)은 다시 나오고,
## 한 번이면 끝인 사건(친환경 포장, 금리 인상, 프랜차이즈, 공장, 주택단지)은 아직 안 일어났을 때만 나온다.
## 해마다 따로 뽑으므로 연장을 더 해도 앞의 해 일정은 바뀌지 않는다.
const EXT_ONCE := ["eco", "rate", "franchise", "factory", "housing"]


static func schedule_all(gid: int, length: int, mask: int, ext: int) -> Dictionary:
	var S := schedule(gid, length, mask)
	var seen := {}
	for k in S:
		for e in S[k]:
			seen[e] = true
	for y in range(1, ext + 1):
		var w0 := length + 4 * (y - 1)          # 이 해는 w0+1 ~ w0+4 분기
		var on := []
		for i in EVENTS.size():
			var e: String = EVENTS[i]
			if (mask >> i) & 1 and e != "invest" and not (e in EXT_ONCE and seen.has(e)):
				on.append(e)
		var ch := shuffled(CHOICE.filter(func(e): return e in on), gid, 300 + 40 * y)
		var inf := shuffled(INFO.filter(func(e): return e in on), gid, 500 + 40 * y)
		if inf.size() >= 2 and ((inf[0] == "boom" and inf[1] == "slump") or (inf[0] == "slump" and inf[1] == "boom")):
			inf.remove_at(1)                    # 같은 해에 호황과 불황을 함께 두지 않는다
		var picks := []
		if ch.size() > 0:
			picks.append([w0 + 1 + floori(rand(gid, 0, 700 + y) * 3), ch[0]])          # 선택 사건: 1~3번째 분기
		var iq := [w0 + 1 + floori(rand(gid, 0, 720 + y) * 2), w0 + 3 + floori(rand(gid, 0, 740 + y) * 2)]
		for k in mini(2, inf.size()):
			picks.append([iq[k], inf[k]])
		for p in picks:
			if not S.has(p[0]):
				S[p[0]] = []
			S[p[0]].append(p[1])
			seen[p[1]] = true
	return S


## q분기의 시장 형편: 계절, 경기, 재료비 배율, 이자율, 프랜차이즈, 이번 분기 사건
## length 는 처음 게임 길이, ext 는 연장한 해 수
static func conditions(gid: int, length: int, mask: int, q: int, ext := 0) -> Dictionary:
	var S := schedule_all(gid, length, mask, ext) if ext > 0 else schedule(gid, length, mask)
	var happened := {}
	for k in S:
		for e in S[k]:
			if k <= q and k > int(happened.get(e, 0)):
				happened[e] = k             # 여러 번 일어난 사건은 가장 최근 분기
	var within := func(e: String, n: int) -> bool:
		return happened.has(e) and q - happened[e] < n
	var boom: bool = within.call("boom", 2)
	var slump: bool = within.call("slump", 3)
	var flour_on: bool = within.call("flour", 2)
	var tour: bool = within.call("tour", TOUR_Q)
	var pop: float = (TOUR_POP if tour else 1.0) * (FACTORY_POP if happened.has("factory") else 1.0) * (HOUSING_POP if happened.has("housing") else 1.0)
	var econ: float = (BOOM if boom else 1.0) * (SLUMP if slump else 1.0)
	if CYCLE:
		econ = (BOOM_BIG if boom else 1.0) * (SLUMP_BIG if slump else 1.0)
		econ *= 1.0 + CYCLE_AMP * sin(TAU * (q - 1) / 8.0 + rand(gid, 0, 95) * TAU)
	return {
		"season": SEASON[(q - 1) % 4], "econ": econ,
		"flour": FLOUR if flour_on else 1.0,
		"rate": RATE[1] if happened.has("rate") else RATE[0],
		"franchise": happened.has("franchise"),
		"events": S.get(q, []),
		"boom": boom, "slump": slump, "flour_on": flour_on,
		"pop": pop, "tour": tour, "factory": happened.has("factory"), "housing": happened.has("housing"),
	}


# ---- 빵집 상태와 결정 ----
static func new_bakery(name: String) -> Dictionary:
	return {
		"name": name, "cash": START_CASH, "ar": 0, "inv": 0, "inv_cost": 0, "ovens": 1, "book": OVEN_PRICE,
		"branch": 0, "workers": 2, "wage": WAGE0, "loan": 0, "emg": 0, "retained": 0,
		"b": 0.0, "menus": 0, "rd": 0, "eco": false, "strike": 0, "cartel": 0, "rep": 0, "member": false,
		"cum_net": 0, "cum_div": 0, "cum_pay": 0, "hist": [],
		"capital": CAPITAL, "owner": 1.0, "cum_own": 0, "cum_own_div": 0,     # 투자자 출자를 받으면 자본금이 늘고 주인 몫이 준다
		"word": 1.0, "crisis": 0, "bankrupt": false, "bank_q": 0, "goal_q": 0,
	}


## promo: 홍보비(원), mat: 빵 한 개 재료비(원), rd: 연구개발비(원)
## loan: 백만 원 (+빌림, -갚음), div: 백만 원, choice: 0 사건 없음, 1 예, 2 아니오
static func default_decision() -> Dictionary:
	return {"price": 2000, "make": 8000, "promo": 0, "mat": 600, "rd": 0, "workers": 2, "ot": 0, "buy": 0, "loan": 0,
		"branch": 0, "div": 0, "choice": 0}


## 새 가게(2·3·4호점) 동네 손님 몫의 합. n: 새 가게 수
static func branch_local(n: int) -> float:
	var s := 0.0
	for k in mini(n, BRANCH_GROWS.size()):
		s += BRANCH_GROWS[k]
	return s


## 오븐을 둘 수 있는 최대 대수 (본점 6대, 2판에서는 새 가게마다 1대 더)
## 다음 새 메뉴의 개발 목표 (원)
static func rd_goal(menus: int) -> int:
	return RD_GOAL if MENU_LIMIT <= MENU_MAX else RD_GOAL + RD_GOAL_UP * menus


## 새 메뉴 n개의 인기 배수
static func menu_pop(n: int) -> float:
	if MENU_LIMIT <= MENU_MAX:
		return pow(MENU_POP, n)
	var s := 1.0
	for k in n:
		s += MENU_STEP * pow(MENU_FADE, k)
	return s


static func oven_max(st: Dictionary) -> int:
	return OVEN_MAX + (st.branch if BRANCH_ROOM else 0)


static func capital(st: Dictionary) -> int:
	return st.get("capital", CAPITAL)


## 주인 몫 누적 순이익 (투자자가 없으면 누적 순이익과 같다)
static func own_net(st: Dictionary) -> int:
	return st.get("cum_own", st.cum_net)


static func invest_on(g: Dictionary) -> bool:
	return (int(g.mask) >> INVEST_BIT) & 1 == 1


## 투자자 제안. 인기: 지난 4분기 우리 판매 몫 ÷ 빵집 한 곳 평균 몫 (1.2배 이상 2점, 1.0배 이상 1점)
## 배당: (누적 배당 + 이번에 정한 배당) ÷ 누적 순이익 (30% 이상 2점, 조금이라도 주면 1점). 2점 이상이면 제안 (stake, cash)
static func invest_offer(g: Dictionary, i: int, q: int, div_now := 0) -> Dictionary:
	if not invest_on(g) or not year_end(q) or i >= g.teams:
		return {}
	var st: Dictionary = g.shops[i]
	if st.get("bankrupt", false) or st.get("crisis", 0) > 0 or st.emg > 0 or st.branch >= BRANCH_GROWS.size():
		return {}
	var own := 0.0
	var all := 0.0
	var n := 1
	for lg in g.log.slice(maxi(0, g.log.size() - 4)):
		own += lg.sold[i]
		n = lg.sold.size()
		for s in lg.sold:
			all += s
	var share: float = own / all * n if all > 0 else 0.0
	var paid: int = st.cum_div + clampi(div_now, 0, maxi(0, st.retained))
	var payout: float = float(paid) / st.cum_net if st.cum_net > 0 else 0.0
	var pp := 2 if share >= 1.2 else (1 if share >= 1.0 else 0)
	var dp := 2 if payout >= 0.3 else (1 if paid > 0 else 0)
	var o := {"share": share, "payout": payout, "pop_pts": pp, "div_pts": dp, "score": pp + dp}
	if INVEST_TERMS.has(pp + dp):
		o.stake = INVEST_TERMS[pp + dp][0]
		o.cash = BRANCH_PRICE + INVEST_TERMS[pp + dp][1]
	return o


## 이번 분기에 배당을 정할 수 있나
static func div_q(q: int) -> bool:
	return (DIV_ANY_Q and q > 1) or year_end(q)


## 주인이 실제로 받은 돈: 대표 급여 + 주인 몫 배당
static func owner_got(st: Dictionary) -> int:
	return int(st.get("cum_pay", 0)) + int(st.get("cum_own_div", st.cum_div))


## 팀 결정에 대표 급여와 투자 받기를 반영한다 (파산한 팀과 컴퓨터 빵집은 대표 급여 없음)
static func apply_team(g: Dictionary, i: int, q: int, d: Dictionary) -> void:
	d.owner_pay = OWNER_PAY
	apply_invest(g, i, q, d)


## 결정에 투자 받기를 반영한다: 받으면 새 가게를 연다 (돈은 투자자가)
static func apply_invest(g: Dictionary, i: int, q: int, d: Dictionary) -> void:
	var o := invest_offer(g, i, q, int(d.get("div", 0)) * MILLION) if int(d.get("invest", 0)) == 1 else {}
	if o.has("stake"):
		d.invest = 1
		d.branch = 1
		d.inv_cash = o.cash
		d.inv_stake = o.stake
	else:
		d.invest = 0
		d.inv_cash = 0
		d.inv_stake = 0.0


## 연말 결산 직후의 분기(5, 9, 13분기): 배당과 새 가게를 정한다
static func year_end(q: int) -> bool:
	return q > 1 and q % 4 == 1


## 오븐을 켜는 횟수 [정규, 연장]. 한 번 = 오븐 한 대가 한 분기 정규 시간 동안 (9,000개)
static func oven_runs(make: int, ovens: int) -> Array:
	var total := ceili(float(make) / OVEN_CAP)
	return [mini(total, ovens), maxi(0, total - ovens)]


static func energy_cost(make: int, ovens: int) -> int:
	var r := oven_runs(make, ovens)
	return r[0] * ENERGY + r[1] * rint(ENERGY * ENERGY_OT)


## 연장근로 수당: 직원 수 × 임금 × 연장근로 비율 × 1.5
static func ot_pay(workers: int, wage: int, used: float) -> int:
	return rint(workers * wage * used * OT_PREMIUM)


## 결정을 규칙에 맞게 고치고 이번 분기 값(가격, 만들 수 있는 양, 인기)을 정한다
static func prepare(st: Dictionary, d0: Dictionary, cond: Dictionary, _gid: int, q: int, _team: int) -> Dictionary:
	var d := d0.duplicate()
	d.workers = maxi(1, mini(15, d.workers))
	d.buy = maxi(0, mini(mini(3, oven_max(st) - st.ovens), d.buy))
	var settle_q := year_end(q)
	d.branch = 1 if (settle_q and d.branch and st.branch < BRANCH_GROWS.size()) else 0
	d.promo = clampi(d.promo / PROMO_STEP * PROMO_STEP, 0, PROMO_MAX)
	d.mat = clampi(d.mat / MAT_STEP * MAT_STEP, MAT_MIN, MAT_MAX)
	d.rd = 0 if st.menus >= MENU_LIMIT else clampi(d.rd / RD_STEP * RD_STEP, 0, RD_MAX)
	var debt: int = st.loan + st.emg
	if d.loan > 0:
		d.loan = maxi(0, mini(d.loan, floori(float(LOAN_MAX - debt) / MILLION)))
	else:
		d.loan = -mini(-d.loan, ceili(float(debt) / MILLION))
	d.div = maxi(0, mini(d.div, maxi(0, st.retained) / MILLION)) if div_q(q) else 0
	d.price = maxi(1000, mini(PRICE_MAX, d.price / 100 * 100))
	if st.cartel > 0 and st.member:
		d.price = maxi(d.price, CARTEL_MIN)
	var ovens: int = st.ovens + d.buy + d.branch
	var prod := STRIKE if (st.strike > 0 or ("wage" in cond.events and d.choice == 2)) else 1.0
	d.ot = clampi(int(d.get("ot", 0)) / OT_STEP * OT_STEP, 0, OT_MAX)
	var oven_cap := ovens * OVEN_CAP                       # 오븐 정규 능력
	var labor := floori(d.workers * WORKER_CAP * prod)     # 직원 정규 능력
	# 연장근로를 하면 오븐은 두 배까지, 직원은 최대 20% 더. 결국 둘 중 작은 쪽
	var cap := mini(oven_cap * (2 if d.ot > 0 else 1), floori(labor * (1.0 + d.ot / 100.0)))
	d.make = maxi(0, mini(cap, d.make / 100 * 100))
	d.cap = cap
	d.base_cap = mini(oven_cap, labor)                     # 연장근로 없이 만들 수 있는 양
	d.labor_cap = labor
	# 직원 정규 능력을 넘게 만드는 만큼만 연장근로 수당 (직원 모두가 똑같이 더 오래)
	d.ot_used = clampf(float(d.make - labor) / labor, 0.0, d.ot / 100.0) if labor > 0 else 0.0
	var b: float = BRAND_KEEP * st.b + promo_level(d.promo)
	var eco: bool = st.eco or ("eco" in cond.events and d.choice == 1)
	var pop: float = (mat_pop(d.mat) * (1 + BRAND_EFF * b) * menu_pop(st.menus) * (ECO_POP if eco else 1.0)
		* (CARTEL_REP if st.rep > 0 else 1.0))
	if WOM:
		pop *= pow(st.get("word", 1.0), WOM_EXP)
	if CRISIS and st.get("crisis", 0) > 0:
		pop *= CRISIS_POP
	d.pop = pop
	d.local = branch_local(st.branch + d.branch)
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
	var noise := 1 + NOISE_V * (2 * rand(gid, q, 1) - 1)
	var k: float = cond.season * cond.econ * noise * cond.get("pop", 1.0)
	var popsum := 0.0
	for s in shops:
		popsum += s[1]
	var Q: float = BASE * n0 * k * pow(P_REF / pbar, EPS_TOTAL) * pow(popsum / shops.size(), MKT_EXP)
	var A := []
	var own := []
	for s in shops:
		A.append(s[1] * pow(float(P_REF) / s[0], EPS_SH))
		own.append(BASE * s[3] * k * pow(float(P_REF) / s[0], EPS_TOTAL) if s[3] > 0 else 0.0)
	var tot := 0.0
	for a in A:
		tot += a
	var first := []
	var want := []          # 이 가게에 오려던 손님 (빵이 모자라도 줄은 선다)
	var left := []
	var unmet := 0.0
	for i in shops.size():
		var x: float = Q * A[i] / tot + own[i]
		var av: float = shops[i][2]
		first.append(minf(x, av))
		want.append(x)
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
	return [sold, rint(Q + own_sum), want]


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
	var otp := ot_pay(d.workers, st.wage, d.get("ot_used", 0.0))
	var wages: int = d.workers * st.wage + otp
	var capex: int = d.buy * OVEN_PRICE + d.branch * BRANCH_PRICE
	st.ovens += d.buy + d.branch        # 새 가게에는 오븐 한 대가 딸려 있다
	st.branch += d.branch
	st.book += capex
	var br: int = st.branch
	var dep: int = mini(st.book, (st.ovens - br) * OVEN_DEP + br * BRANCH_DEP)
	st.book -= dep
	var rent: int = RENT + BRANCH_RENT * br
	var energy: int = energy_cost(d.make, st.ovens)
	var opay: int = d.get("owner_pay", 0)            # 대표 급여
	var promo: int = d.promo
	var dev: int = d.rd
	var borrow: int = d.loan * MILLION if d.loan > 0 else 0
	var repay: int = mini(-d.loan * MILLION, st.loan + st.emg) if d.loan < 0 else 0
	var from_emg: int = mini(repay, st.emg)          # 긴급 대출부터 갚는다
	st.emg -= from_emg
	st.loan -= repay - from_emg
	st.loan += borrow
	var div: int = d.div * MILLION
	var inv_in: int = d.get("inv_cash", 0) if (d.get("invest", 0) == 1 and d.branch > 0) else 0
	var owner0: float = st.get("owner", 1.0)          # 올해 배당은 투자 전 주인 몫으로
	st.capital = capital(st) + inv_in
	if inv_in > 0:
		st.owner = owner0 * (1.0 - d.inv_stake)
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
	var thrown: int = (st.inv - inv_used) + (left_new - keep)     # 버린 빵 개수
	var disposal: int = thrown * DISPOSAL
	var inv0: int = st.inv
	st.inv = keep
	st.inv_cost = m
	var sales_cash: int = sold * d.price
	var order_rev: int = d.order * ORDER_P
	var revenue: int = sales_cash + order_rev
	var collected: int = st.ar
	st.ar = order_rev
	var sga: int = wages + severance + opay + rent + energy + disposal + promo + dep + dev
	var op: int = revenue - cogs - waste - sga
	var fine: int = CARTEL_FINE if cartel_fine else 0
	var penalty: int = d.order_short * ORDER_FINE
	var pretax: int = op - interest - fine - penalty
	var tax: int = maxi(0, pretax) * TAX / 100
	var net: int = pretax - tax
	# 현금
	var cash0: int = st.cash
	var op_in: int = sales_cash + collected
	var op_out: int = material + wages + severance + opay + rent + energy + disposal + promo + dev + interest + tax + fine + penalty
	st.cash = cash0 + op_in - op_out - capex + borrow - repay - div + inv_in
	var emg := 0
	if st.cash < 0:
		emg = ceili(float(-st.cash) / MILLION) * MILLION
		st.emg += emg
		st.cash += emg
	st.retained += net - div
	st.cum_net += net
	st.cum_div += div
	st.cum_pay = st.get("cum_pay", 0) + opay
	st.cum_own = st.get("cum_own", st.cum_net - net) + rint(net * st.get("owner", 1.0))
	st.cum_own_div = st.get("cum_own_div", st.cum_div - div) + rint(div * owner0)
	# 다음 분기로 넘기는 상태
	st.workers = d.workers
	st.b = d.b
	# 연구개발: 모은 개발비가 목표에 닿으면 새 메뉴 결과 (많이 쓰면 빨리 닿는다)
	var menu_result := 0    # 0 아직, 1 성공, 2 실패
	st.rd += d.rd
	var goal := rd_goal(st.menus)
	if st.rd >= goal:
		st.rd -= goal
		if rand(gid, q, 20 + team) < MENU_P:
			st.menus += 1
			menu_result = 1
		else:
			menu_result = 2
	if st.menus >= MENU_LIMIT:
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
	var equity: int = capital(st) + st.retained
	assert(assets == debt + equity, "장부가 맞지 않습니다: %s %d" % [st.name, q])
	var rec := {
		"q": q, "price": d.price, "make": d.make, "cap": d.cap, "sold": sold, "order": d.order,
		"income": {"revenue": revenue, "sales": sales_cash, "order": order_rev, "cogs": cogs, "waste": waste,
			"gross": revenue - cogs - waste, "wages": wages + severance, "owner_pay": opay, "rent": rent, "energy": energy, "disposal": disposal, "promo": promo,
			"dep": dep, "dev": dev, "op": op, "interest": interest, "fine": fine + penalty,
			"pretax": pretax, "tax": tax, "net": net},
		"balance": {"cash": st.cash, "ar": st.ar, "inv": inv_val, "equip": st.book, "assets": assets,
			"loan": debt, "capital": capital(st), "retained": st.retained, "equity": equity},
		"cash": {"start": cash0, "op_in": op_in, "op_out": op_out, "op": op_in - op_out, "inv": -capex,
			"fin": borrow + emg - repay - div + inv_in, "borrow": borrow, "emg": emg, "repay": repay, "div": div, "invest": inv_in,
			"end": st.cash},
		# 화면에 보여 줄 때 쓰는 값 (계산에는 쓰지 않음)
		"x": {"promo": d.promo, "mat": d.mat, "rd": d.rd, "rd_saved": st.rd, "workers": d.workers, "ot": d.get("ot", 0),
			"ot_used": d.get("ot_used", 0.0), "ot_pay": otp, "runs": oven_runs(d.make, st.ovens), "thrown": thrown, "inv_in": inv_in, "stake": 1.0 - st.get("owner", 1.0), "own_div": rint(div * owner0),
			"owner_pay": opay, "buy": d.buy, "loan": d.loan,
			"branch": d.branch, "branches": st.branch, "div": d.div, "choice": d.choice, "m": m, "fired": fired, "severance": severance,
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


## 파산한 가게: 은행이 맡아 지난 값으로 조심스럽게 장사한다 (홍보·개발·투자·배당 없음)
static func bank_decision(st: Dictionary, cond: Dictionary) -> Dictionary:
	var d := default_decision()
	if st.hist.size() > 0:
		d.price = st.hist[-1].price
	d.workers = maxi(1, st.workers)
	var expect := rint(BASE * cond.season * cond.econ * 0.9)
	d.make = mini(st.ovens * OVEN_CAP, expect / 100 * 100)
	d.choice = 2 if cond.events.any(func(e): return e in CHOICE) else 0
	return d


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
	apply_opts(g)
	g.q += 1
	var q: int = g.q
	var gid: int = g.gid
	var cond := conditions(gid, ev_len(g), g.mask, q, int(g.get("extended", 0)))
	var ds := decisions.duplicate()
	for i in g.teams:
		if g.shops[i].get("bankrupt", false):
			ds[i] = bank_decision(g.shops[i], cond)
		else:
			ds[i] = ds[i].duplicate()
			apply_team(g, i, q, ds[i])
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
	# 입소문: 손님이 평균보다 많이 몰린 가게(빵이 모자라 줄만 선 손님도 포함)는 다음 분기 인기가 오른다
	var crisis_now := []
	var broke := []
	var goal := []
	if WOM:
		var ssum := 0.0
		var want: Array = mk[2]
		for i in g.shops.size():
			ssum += want[i]
		var savg: float = ssum / g.shops.size()
		for i in g.shops.size():
			var ratio: float = want[i] / savg if savg > 0 else 1.0
			var s: Dictionary = g.shops[i]
			s.word = clampf(WOM_KEEP * s.get("word", 1.0) + (1.0 - WOM_KEEP) * ratio, 0.4, 2.5)
	for i in g.teams:
		var s: Dictionary = g.shops[i]
		if CRISIS and not s.get("bankrupt", false):
			s.crisis = s.get("crisis", 0) + 1 if s.emg > 0 else 0
			if s.crisis >= BANKRUPT_Q or s.emg >= BANKRUPT_EMG:
				s.bankrupt = true
				s.bank_q = q
				broke.append(i)
			elif s.crisis > 0:
				crisis_now.append(i)
		if s.get("goal_q", 0) == 0 and capital(s) + s.retained >= GOAL_EQUITY:
			s.goal_q = q
			goal.append(i)
	g.log.append({"q": q, "cond": cond, "total": total, "avg": avg, "sold": sold,
		"franchise": sold[sold.size() - 1] if cond.franchise else 0, "formed": formed, "members": members,
		"caught": caught, "fined": active if caught else [], "crisis": crisis_now, "bankrupt": broke, "goal": goal,
		"want": mk[2]})
	return out
