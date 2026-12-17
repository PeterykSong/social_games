## 계산 모형 시험.
## 1. 대조: sim.py 가 만든 정답(dump)과 model.gd 의 결과를 1원까지 비교합니다.
##    웹판의 단계 결정(홍보 0/1/2, 재료 0/1, 새 메뉴 시작)은 2판의 금액 결정으로 바꿔 넣습니다.
## 2. 무작위 결정: 아무 값이나 넣어도 장부(자산 = 부채 + 자본, 현금흐름표 = 현금)가 맞는지.
## 3. 균형: 같은 가격·같은 양·같은 직원으로, 홍보와 재료만 다른 전략을 판 30개에서 비교합니다 (웹판 규칙 / 2판 규칙).
##   python ../island_bakery/model/sim.py dump > golden.json
##   Godot --headless --path . --script res://tests/verify.gd -- golden.json
extends SceneTree

const Model = preload("res://scripts/model.gd")


func _init() -> void:
	Model.use_web_rules()
	var bad := _golden()
	Model.use_v2_rules()
	bad += _fuzz()
	Model.use_web_rules()
	_balance("웹판 규칙")
	Model.use_v2_rules()
	_balance("2판 규칙")
	quit(0 if bad == 0 else 1)


## 웹판 결정 → 2판 결정. dev: 팀별 '개발 중' 남은 분기 (웹판 규칙대로 따라감)
static func from_web(d: Dictionary, st: Dictionary, dev: Array, i: int) -> Dictionary:
	var e := {}
	for k in d:
		e[k] = int(d[k])
	if e.menu and dev[i] == 0 and st.menus < Model.MENU_MAX:
		dev[i] = 2
	e.rd = Model.MENU_COST if dev[i] > 0 else 0
	e.promo = Model.PROMO_COST[e.promo]
	e.mat = Model.MAT[e.qual]
	e.erase("menu")
	e.erase("qual")
	return e


func _golden() -> int:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else "golden.json"
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		printerr("정답 파일을 읽지 못했습니다: ", path)
		return 1
	var cases = JSON.parse_string(text)
	var bad := 0
	var checked := 0
	for c in cases:
		var g := Model.new_game(int(c.gid), int(c.length), int(c.teams), int(c.computer), int(c.mask))
		var dev := []
		for i in int(c.teams):
			dev.append(0)
		for qi in int(c.length):
			var ds := []
			for i in c.decisions[qi].size():
				ds.append(from_web(c.decisions[qi][i], g.shops[i], dev, i))
			var out := Model.play_quarter(g, ds)
			for i in dev.size():
				if dev[i] > 0:
					dev[i] -= 1
			for t in out.size():
				for k in ["sold", "total", "avg", "formed", "fined"]:
					var want = c.results[qi][t][k]
					var got = out[t][k]
					if (int(want) if typeof(want) == TYPE_FLOAT else want) != got:
						bad += 1
						if bad <= 10:
							printerr("판 %d %d분기 팀 %d %s: 정답 %s, 계산 %s" % [c.gid, qi + 1, t, k, want, got])
		for si in g.shops.size():
			var hist: Array = g.shops[si].hist
			for qi in hist.size():
				var want: Dictionary = c.shops[si][qi]
				var got: Dictionary = hist[qi]
				checked += 1
				if int(want.sold) != got.sold:
					bad += 1
				for sect in ["income", "balance", "cash"]:
					for k in want[sect]:
						if int(want[sect][k]) != got[sect][k]:
							bad += 1
							if bad <= 10:
								printerr("판 %d 빵집 %d %d분기 %s.%s: 정답 %s, 계산 %s" % [c.gid, si, qi + 1, sect, k,
									int(want[sect][k]), got[sect][k]])
	print("1. 웹판 대조: 빵집·분기 %d개, 다른 값 %d개" % [checked, bad])
	return bad


func _fuzz() -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var bad := 0
	var n := 0
	for game in 40:
		var teams := rng.randi_range(2, 5)
		var length: int = [8, 12, 16][rng.randi_range(0, 2)]
		var g := Model.new_game(rng.randi_range(1, 1023), length, teams, rng.randi_range(0, 2), Model.ALL_EVENTS | Model.POP_MASK | Model.INVEST_MASK)
		g.opts = {"owner_pay": rng.randi_range(0, 3) * 1000000}     # 대표 급여도 섞어서
		var ext := rng.randi_range(0, 2)                             # 1년 연장도 섞어서
		if ext > 0:
			g.ev_len = length
			g.extended = ext
			g.length = length + 4 * ext
		for q in g.length:
			var ds := []
			for i in teams:
				ds.append({"price": rng.randi_range(5, 45) * 100, "make": rng.randi_range(0, 400) * 100,
					"promo": rng.randi_range(0, 210) * 100000, "mat": rng.randi_range(300, 1300),
					"rd": rng.randi_range(0, 35) * 100000, "workers": rng.randi_range(0, 16), "ot": rng.randi_range(-1, 5) * 5, "invest": rng.randi_range(0, 1), "buy": rng.randi_range(0, 4),
					"loan": rng.randi_range(-60, 60), "branch": rng.randi_range(0, 1), "div": rng.randi_range(0, 30),
					"choice": rng.randi_range(0, 2)})
			Model.play_quarter(g, ds)
		for s in g.shops:
			var cash0: int = Model.START_CASH
			for r in s.hist:
				n += 1
				var b: Dictionary = r.balance
				var c: Dictionary = r.cash
				var ok: bool = b.assets == b.loan + b.equity and c.start == cash0 \
					and c.end == c.start + c.op + c.inv + c.fin and c.end == b.cash and b.cash >= 0 \
					and r.income.net == r.income.pretax - r.income.tax and r.x.promo <= Model.PROMO_MAX and r.x.rd <= Model.RD_MAX
				cash0 = c.end
				if not ok:
					bad += 1
					if bad <= 5:
						printerr("장부가 맞지 않음: ", s.name, " ", r.q)
	print("2. 무작위 결정: 빵집·분기 %d개, 장부가 맞지 않는 곳 %d개" % [n, bad])
	return bad


## 전략: [이름, 홍보비, 재료비]. 가격 2,100원, 직원 2명, 오븐 1대, 9,000개로 모두 같게
const PLANS := [["아무것도 안 함", 0, 600], ["홍보 80만", 800000, 600], ["홍보 180만", 1800000, 600],
	["좋은 재료 800원", 0, 800], ["좋은 재료 + 홍보 80만", 800000, 800], ["홍보 500만", 5000000, 600]]


func _balance(title: String) -> void:
	var tot := []
	var wins := []
	var sold := []
	for p in PLANS:
		tot.append(0)
		wins.append(0)
		sold.append(0)
	var market := 0
	for gid in range(1, 31):
		var g := Model.new_game(gid, 16, PLANS.size(), 0, Model.ALL_EVENTS)
		for q in 16:
			var cond := Model.conditions(gid, 16, Model.ALL_EVENTS, q + 1)
			var ds := []
			for p in PLANS:
				ds.append({"price": 2100, "make": 9000, "promo": p[1], "mat": p[2], "rd": 0, "workers": 2, "buy": 0,
					"loan": 0, "branch": 0, "div": 0, "choice": 1 if "wage" in cond.events else 2})
			var out := Model.play_quarter(g, ds)
			market += g.log[g.log.size() - 1].total
		var best := 0
		for i in PLANS.size():
			tot[i] += g.shops[i].cum_net
			for r in g.shops[i].hist:
				sold[i] += r.sold
			if g.shops[i].cum_net > g.shops[best].cum_net:
				best = i
		wins[best] += 1
	print("3. 균형 · %s (16분기 판 30개, 섬 전체 손님 분기 평균 %d명)" % [title, market / 30 / 16])
	for i in PLANS.size():
		print("   %-16s 누적 순이익 %7.0f만 원  분기 판매 %5d개  1등 %2d판" % [PLANS[i][0], tot[i] / 30.0 / 10000.0,
			sold[i] / 30 / 16, wins[i]])