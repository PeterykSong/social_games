## 게임 진행 상태 (자동 로드 "Game").
## 한 분기: 게임 매니저 턴(소식, 순위) → 팀 턴(현금 많은 순서로 한 팀씩) → 게임 매니저 턴(시뮬레이션, 결과).
## 상태는 모두 S 하나에 담고, 바뀔 때마다 저장합니다 (컴퓨터가 꺼져도 이어 하기).
extends Node

const Model = preload("res://scripts/model.gd")
const VERSION := 1

const TEAM_NAMES := ["바다빵집", "햇살빵집", "등대빵집", "갈매기빵집", "조개빵집"]
const FS_NAMES := ["안 함", "쉬움", "보통", "어려움"]
const BOARD_NAMES := ["모두 공개", "가격만 공개", "시장 전체만"]
## 재무제표 실습 빈칸 (웹판과 같음). i 손익계산서, b 자산, e 부채와 자본, c 현금흐름표
const BLANKS := [
	[],
	["i.revenue", "i.gross", "i.net"],
	["i.revenue", "i.gross", "i.op", "i.tax", "i.net", "b.cash", "e.retained", "b.assets"],
	["i.revenue", "i.cogs", "i.gross", "i.op", "i.pretax", "i.tax", "i.net", "b.cash", "b.inv", "b.assets",
		"e.retained", "e.equity", "c.op", "c.inv", "c.fin", "c.end"],
]

## phase: setup, brief(게임 매니저: 분기 시작), handoff(팀 교대 화면), review(재무제표 실습), decide(결정),
##        ready(게임 매니저: 시뮬레이션 전), results(게임 매니저: 결과), final(최종)
var S: Dictionary = {}
var save_path := "user://save.dat"

signal changed


func g() -> Dictionary:
	return S.g


func q_next() -> int:
	return S.g.q + 1


func cond_next() -> Dictionary:
	var G: Dictionary = S.g
	Model.apply_opts(G)
	return Model.conditions(G.gid, Model.ev_len(G), G.mask, G.q + 1, int(G.get("extended", 0)))


func cond_of(q: int) -> Dictionary:
	var G: Dictionary = S.g
	Model.apply_opts(G)
	return Model.conditions(G.gid, Model.ev_len(G), G.mask, q, int(G.get("extended", 0)))


func n_shops() -> int:
	return S.g.shops.size()


func team_of_turn() -> int:
	return S.order[S.turn]


# ---- 새 게임 ----
## board: 모두가 보는 게임 매니저 화면에 보일 팀별 정보. 0 모두 공개, 1 가격만 공개, 2 시장 전체만
## opts: 극적 효과 {wom, crisis, sharp, cycle} (model.gd 참고)
func new_game(gid: int, length: int, teams: int, computer: int, mask: int, fs: int, names: Array, board := 1,
		opts := {}) -> void:
	var G := Model.new_game(gid, length, teams, computer, mask, names)
	G.opts = opts.duplicate()
	Model.apply_opts(G)
	S = {"version": VERSION, "g": G, "fs": fs, "board": board, "phase": "brief", "order": [], "turn": 0, "drafts": [],
		"done": [], "prac": [], "before": null, "started": Time.get_datetime_string_from_system()}
	for i in teams:
		S.prac.append({})
	_begin_quarter()
	save()


## 분기 시작: 순서(현금 많은 순)와 기본 결정(지난 분기 그대로)을 정한다
func _begin_quarter() -> void:
	var G: Dictionary = S.g
	var idx := range(G.teams).filter(func(i): return not G.shops[i].get("bankrupt", false))   # 파산한 팀은 차례 없음
	idx.sort_custom(func(a, b):
		var ca: int = G.shops[a].cash
		var cb: int = G.shops[b].cash
		return ca > cb or (ca == cb and a < b))
	S.order = idx
	S.turn = 0
	S.drafts = []
	S.done = []
	var cond := cond_next()
	var has_choice := false
	for e in cond.events:
		if e in Model.CHOICE:
			has_choice = true
	for i in G.teams:
		S.drafts.append(default_draft(i, has_choice))
		S.done.append(false)


## 지난 분기 결정을 그대로 (한 번만 하는 결정은 빼고)
func default_draft(i: int, has_choice: bool) -> Dictionary:
	var st: Dictionary = S.g.shops[i]
	var d := Model.default_decision()
	d.workers = st.workers
	if st.hist.size() > 0:
		var r: Dictionary = st.hist[st.hist.size() - 1]
		d.price = r.price
		d.make = r.make
		d.promo = r.x.promo
		d.mat = r.x.mat
		d.ot = r.x.get("ot", 0)
		d.rd = r.x.rd if st.menus < Model.MENU_LIMIT else 0
	d.choice = -1 if has_choice else 0      # -1: 아직 고르지 않음
	return d


# ---- 팀 차례 ----
func begin_turns() -> void:
	S.phase = "handoff" if S.order.size() > 0 else "ready"
	S.turn = 0
	save()


func start_team() -> void:
	var need_review: bool = S.fs > 0 and S.g.q >= 1
	S.phase = "review" if need_review else "decide"
	save()


func to_decide() -> void:
	S.phase = "decide"
	save()


func finish_team() -> void:
	S.done[team_of_turn()] = true
	S.turn += 1
	S.phase = "ready" if S.turn >= S.order.size() else "handoff"
	save()


func back_team() -> void:
	if S.turn > 0:
		S.turn -= 1
	S.phase = "handoff"
	save()


# ---- 시뮬레이션 ----
func play() -> Array:
	S.before = S.g.duplicate(true)
	var ds := []
	for d in S.drafts:
		var e: Dictionary = d.duplicate()
		if e.choice < 0:
			e.choice = 2
		ds.append(e)
	var out := Model.play_quarter(S.g, ds)
	S.phase = "results"
	save()
	return out


## 방금 진행한 분기를 되돌린다 (팀 결정은 그대로 남음)
func undo() -> void:
	if S.before == null:
		return
	S.g = S.before
	S.before = null
	S.phase = "ready"
	save()


func next_quarter() -> void:
	S.before = null
	if S.g.q >= S.g.length:
		S.phase = "final"
	else:
		S.phase = "brief"
		_begin_quarter()
	save()


## 게임이 끝난 뒤 게임 매니저가 1년(4분기) 연장한다. 사건 일정은 처음 길이대로 둔다
func extend_year() -> void:
	var G: Dictionary = S.g
	if S.phase != "final":
		return
	G.ev_len = Model.ev_len(G)
	G.length += 4
	G.extended = int(G.get("extended", 0)) + 1
	S.before = null
	S.phase = "brief"
	_begin_quarter()
	save()


# ---- 재무제표 실습 ----
func blanks() -> Array:
	return BLANKS[S.fs]


static func rec_val(rec: Dictionary, key: String) -> int:
	var sect := key.substr(0, 1)
	var k := key.substr(2)
	if sect == "i":
		return rec.income.get(k, 0)      # 예전 저장에는 에너지비 줄이 없다
	if sect == "c":
		return rec.cash[k]
	return rec.balance[k]


## 이 팀이 이번에 채울 장부(지난 분기)와 실습 기록
func practice(team: int) -> Dictionary:
	var q: int = S.g.q
	var p: Dictionary = S.prac[team]
	if not p.has(q):
		p[q] = {"vals": {}, "tries": 0, "right": 0, "shown": false}
	return p[q]


func practice_score(team: int) -> Array:
	var right := 0
	var total := 0
	for q in S.prac[team]:
		var p: Dictionary = S.prac[team][q]
		if p.tries > 0:
			right += p.right
			total += BLANKS[S.fs].size()
	return [right, total]


# ---- 저장 ----
func save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_var(S)
	changed.emit()


func load_saved() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if not f:
		return false
	var v = f.get_var()
	if typeof(v) != TYPE_DICTIONARY or v.get("version", 0) != VERSION:
		return false
	S = v
	Model.apply_opts(S.g)
	# 예전 저장: 2호점 있음/없음(참·거짓) → 새 가게 수
	for st in S.g.shops:
		if typeof(st.branch) == TYPE_BOOL:
			st.branch = 1 if st.branch else 0
	return true


func saved_info() -> String:
	if not FileAccess.file_exists(save_path):
		return ""
	var f := FileAccess.open(save_path, FileAccess.READ)
	if not f:
		return ""
	var v = f.get_var()
	if typeof(v) != TYPE_DICTIONARY or v.get("version", 0) != VERSION or not v.has("g"):
		return ""
	var G: Dictionary = v.g
	if v.phase == "final":
		return "판 %d · %d분기 · 끝난 게임" % [G.gid, G.length]
	return "판 %d · %d분기 중 %d분기까지 진행 · %d팀" % [G.gid, G.length, G.q, G.teams]


func clear() -> void:
	S = {}
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
