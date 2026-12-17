## 섬마을 빵집 2: 화면 (1단계, 2D).
## 화면은 모두 코드로 만듭니다. Game.S.phase 에 따라 한 화면씩 다시 그립니다.
## 단축키: B 화면 가리기/다시 보기, F11 전체 화면.
extends Control

const Model = preload("res://scripts/model.gd")
const Island = preload("res://scripts/island.gd")

# ---- 색 ----
const BG := Color("fff8ec")
const PANEL := Color("ffffff")
const LINE := Color("e8dcc8")
const INK := Color("2b2420")
const SOFT := Color("6b5e55")
const ACCENT := Color("c8641e")
const ACCENT_SOFT := Color("fdebd8")
const GOOD := Color("2e8b57")
const BAD := Color("c0392b")
const TEAM_COL := [Color("257de0"), Color("f47230"), Color("00a888"), Color("6a4ce2"), Color("e24d8b")]
const COMP_COL := [Color("8d8478"), Color("b08a3e"), Color("6b8e9e"), Color("a0705a")]
const FR_COL := Color("5b6773")

const SEASON_NAME := ["1~3월", "4~6월", "7~9월", "10~12월"]
const EV := {
	"flour": {"t": "밀가루 값 급등", "d": "이번 분기와 다음 분기에 재료비가 1.4배가 됩니다. 값을 올릴까요, 이익을 줄이고 버틸까요?"},
	"order": {"t": "큰 단체 주문", "d": "학교 행사에서 빵 1,500개를 개당 1,600원에 주문했습니다. 돈은 다음 분기에 받습니다(받을 돈). 빵이 모자라 못 보내면 개당 500원을 물어 줍니다.",
		"yes": "주문 받기", "no": "거절하기", "yd": "만들 개수에 1,500개를 더 넣으세요. 단체 주문에 먼저 보내고 남은 빵을 손님에게 팝니다.", "nd": "평소대로 장사합니다."},
	"cartel": {"t": "\"같이 값을 올리자\"는 제안", "d": "다른 빵집이 다음 두 분기 동안 모두 2,800원 이상 받자고 몰래 제안했습니다. 두 팀 이상 응하면 약속이 됩니다. 들키면(분기마다 25%) 벌금 500만 원을 내고 4분기 동안 나쁜 소문이 납니다.",
		"yes": "응한다", "no": "거절한다", "yd": "약속이 되면 다음 두 분기 동안 2,800원보다 싸게 팔 수 없습니다. 담합은 법으로 금지되어 있습니다.", "nd": "값은 우리가 정합니다."},
	"eco": {"t": "친환경 포장", "d": "종이 포장으로 바꾸면 빵 한 개당 100원이 더 들지만 손님이 좋아합니다(인기 1.1배). 한 번 바꾸면 끝까지 갑니다.",
		"yes": "도입한다", "no": "안 한다", "yd": "이번 분기부터 재료비 +100원, 인기 1.1배.", "nd": "지금 포장을 그대로 씁니다."},
	"wage": {"t": "직원들의 임금 인상 요구", "d": "직원들이 임금을 10% 올려 달라고 합니다. 거절하면 이번 분기와 다음 분기에 직원들이 덜 만듭니다(생산 능력 0.8배).",
		"yes": "올려 준다", "no": "거절한다", "yd": "임금이 분기 300만 원에서 330만 원으로(끝까지).", "nd": "이번 분기와 다음 분기 직원 한 명이 3,600개만 만듭니다."},
	"franchise": {"t": "대형 프랜차이즈 진출", "d": "1,900원에 홍보까지 하는 큰 빵집이 섬에 들어와 끝까지 장사합니다. 섬에 손님이 조금 늘지만 나눠 가져야 합니다."},
	"rate": {"t": "금리 인상", "d": "은행 대출 이자가 분기 2%에서 3%로 오릅니다(끝까지)."},
	"boom": {"t": "빵 유행", "d": "이번 분기와 다음 분기에 섬 사람들이 빵을 1.25배 더 찾습니다."},
	"slump": {"t": "경기 침체", "d": "이번 분기부터 세 분기 동안 섬 전체 손님이 0.8배로 줄어듭니다."},
	"tour": {"t": "관광지 개발", "d": "섬 해변이 관광지로 알려져 이번 분기와 다음 분기에 관광객이 몰려옵니다. 섬 전체 손님이 1.3배가 되고, 그 뒤에는 원래대로 돌아옵니다."},
	"factory": {"t": "공장 이전", "d": "육지의 공장이 섬으로 옮겨 와 일하는 사람과 가족이 이사 옵니다. 이번 분기부터 끝까지 섬 전체 손님이 1.5배가 됩니다."},
	"invest": {"t": "투자자 제안 (연말 결산마다)", "d": "육지의 투자자가 장사가 잘되고 이익을 나눌 줄 아는 빵집을 찾습니다. 인기와 배당을 보고 새 가게를 열 돈을 대는 대신 지분(빵집의 몫)을 받습니다."},
	"housing": {"t": "주택단지 개발", "d": "섬에 새 아파트 단지가 들어서 사람들이 입주합니다. 이번 분기부터 끝까지 섬 전체 손님이 1.5배가 됩니다."},
}
## 재무제표 줄: [키, 이름, 종류(0 보통, 1 합계, 2 비용), 계산 방법]
## 게임 설정의 극적 효과: [키, 이름, 설명]
const OPTS := [
	["wom", "입소문", "지난 분기에 많이 판 가게는 인기가 오르고, 적게 판 가게는 내립니다. 잘하는 팀은 점점 더 잘됩니다."],
	["crisis", "경영 위기와 파산", "긴급 대출이 남은 채로 분기를 마치면 '경영 위기'(인기 ×0.92). 3분기 이어지거나 긴급 대출이 3,000만 원을 넘으면 파산하고, 은행이 가게를 맡습니다(팀 차례 없음)."],
	["sharp", "가격 효과 강화", "빵집끼리 값 차이에 손님이 더 민감합니다. 10% 싸면 손님이 약 20% → 30% 늘어납니다."],
	["cycle", "경기 흐름 강화", "8분기 주기로 경기가 오르내리고(±12%), 호황 ×1.5 · 불황 ×0.6, 분기마다 손님 수가 ±10% 흔들립니다."],
]
const LINES := {
	"i": [["revenue", "매출 (빵 판 돈)", 1, "판매 개수 × 가격 + 단체 주문 개수 × 1,600원"],
		["cogs", "매출원가 (팔린 빵의 재료비)", 2, "팔린 빵 개수 × 빵 한 개 재료비 (냉동 반죽에서 판 빵은 지난 분기 재료비)"],
		["waste", "버린 빵", 2, "버린 빵 개수 × 빵 한 개 재료비"],
		["gross", "매출총이익", 1, "매출 − 매출원가 − 버린 빵"],
		["wages", "인건비", 2, "직원 수 × 임금 + 연장근로 수당 (+ 내보낸 직원 위로금)"], ["owner_pay", "대표 급여 (주인 월급)", 2, "게임 설정에서 정한 분기 금액 (이익이 없어도 나감)"],
		["rent", "임대료", 2, ""],
		["energy", "에너지비 (가스·전기)", 2, "오븐 켠 횟수 × 60만 원 (오븐 수를 넘는 연장 가동은 66만 원)"],
		["disposal", "폐기 처리비", 2, "버린 빵 개수 × 30원"], ["promo", "홍보비", 2, ""],
		["dep", "감가상각비 (오븐이 낡은 만큼)", 2, "오븐 한 대 50만 원 (2호점은 37.5만 원)"], ["dev", "개발비", 2, ""],
		["op", "영업이익", 1, "매출총이익 − 인건비 − 대표 급여 − 임대료 − 에너지비 − 폐기 처리비 − 홍보비 − 감가상각비 − 개발비"],
		["interest", "이자비용", 2, "분기 초 대출 × 이자율 (긴급 대출은 6%)"], ["fine", "벌금·위약금", 2, ""],
		["pretax", "세전이익", 1, "영업이익 − 이자비용 − 벌금·위약금"],
		["tax", "세금", 2, "세전이익이 0보다 크면 그 10% (1원 아래 버림), 아니면 0"],
		["net", "순이익", 1, "세전이익 − 세금"]],
	"b": [["cash", "현금", 0, "현금흐름표의 분기 말 현금"], ["ar", "받을 돈 (외상)", 0, "이번 분기 단체 주문 매출 (다음 분기에 받음)"],
		["inv", "재고 (냉동 반죽)", 0, "남은 빵의 절반 × 이번 분기 재료비"], ["equip", "설비 (오븐·2호점)", 0, "지난 분기 설비 + 이번에 산 것 − 감가상각비"],
		["assets", "자산 합계", 1, "현금 + 받을 돈 + 재고 + 설비"]],
	"e": [["loan", "빌린 돈 (대출)", 0, "대출 + 긴급 대출"], ["capital", "자본금", 0, "처음 3,000만 원 + 투자자 출자"],
		["retained", "모은 이익 (이익잉여금)", 0, "지난 분기 모은 이익 + 이번 분기 순이익 − 배당"],
		["equity", "부채와 자본 합계", 1, "빌린 돈 + 자본금 + 모은 이익. 자산 합계와 같아야 합니다"]],
	"c": [["start", "분기 초 현금", 0, ""], ["op_in", "들어온 돈: 빵 판 돈 (지난 분기 외상 포함)", 2, "현금으로 판 매출 + 지난 분기 받을 돈"],
		["op_out", "나간 돈: 재료비·인건비·대표 급여·임대료·홍보비·개발비·이자·세금·벌금", 2, "만든 빵 전부의 재료비 + 인건비 + 대표 급여 + 임대료 + 홍보비 + 개발비 + 이자 + 세금 + 벌금·위약금"],
		["op", "영업활동 현금흐름", 1, "들어온 돈 − 나간 돈"], ["inv", "투자활동 현금흐름 (오븐·2호점)", 1, "− (오븐 값 + 2호점 값)"],
		["fin", "재무활동 현금흐름 (대출·상환·배당·투자)", 1, "빌린 돈 + 긴급 대출 − 갚은 돈 − 배당 + 투자자 출자"],
		["end", "분기 말 현금", 1, "분기 초 현금 + 영업 + 투자 + 재무"]],
}

var font: SystemFont
var bold: SystemFont
var top_q: Label
var top_phase: Label
var top_phase_box: PanelContainer
var scroll: ScrollContainer
var content: VBoxContainer
var bottom: HBoxContainer
var curtain: Control
var curtain_note: Label
var dialog: ConfirmationDialog
var dialog_ok: Callable
var screen := "title"          # title, setup, game
var setup := {}
var reveal := false          # 게임 매니저가 잠시 팀별 숫자를 보이는 중
var preview_box: VBoxContainer
var sale_l: Label            # 만들 빵 개수 아래: 다 팔면 매출과 이익
var shots_dir := ""
var island               # 3D 섬 (하나를 만들어 두고 화면마다 붙였다 뗀다)
var showing := false     # 분기 진행 연출 중
var show_skip := false
var show_done := false
var show_layer: Control
var show_title: Label
var show_sub: Label
var show_top: PanelContainer
var show_card: PanelContainer
var show_btns: HBoxContainer
var show_fade: ColorRect
var show_shots := ""     # 화면 찍기: 연출 장면을 찍을 때 이름 앞부분


# =================================================================== 시작
func _ready() -> void:
	_build_theme()
	_build_layout()
	island = Island.new()
	island.setup(bold)
	get_window().min_size = Vector2i(1200, 700)
	_reset_setup()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.substr(8)
	if shots_dir != "":
		Game.save_path = "user://demo.dat"
		_run_shots.call_deferred()
		return
	render()


func _reset_setup() -> void:
	setup = {"gid": 1 + randi() % 1023, "length": 12, "teams": 4, "computer": 0, "fs": 1, "board": 1, "mask": Model.ALL_EVENTS | Model.POP_MASK | Model.INVEST_MASK,
		"names": Game.TEAM_NAMES.duplicate(), "opts": {"wom": true, "crisis": true, "sharp": true, "cycle": true, "owner_pay": 1000000}}


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if showing and ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			if show_btns.get_child_count() > 1:
				show_done = true
			else:
				show_skip = true
			get_viewport().set_input_as_handled()
		elif ev.keycode == KEY_B:
			toggle_curtain()
			get_viewport().set_input_as_handled()
		elif ev.keycode == KEY_ESCAPE and curtain.visible:
			toggle_curtain()
			get_viewport().set_input_as_handled()
		elif ev.keycode == KEY_F11:
			toggle_fullscreen()
			get_viewport().set_input_as_handled()


func toggle_fullscreen() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func toggle_curtain() -> void:
	curtain.visible = not curtain.visible
	if curtain.visible:
		var t := "화면을 가렸습니다"
		if screen == "game" and Game.S.phase in ["handoff", "review", "decide"]:
			t = "%s 차례 · 화면을 가렸습니다" % shop_name(Game.team_of_turn())
		curtain_note.text = t


# =================================================================== 테마와 틀
func _sb(bg: Color, border: Color, bw := 2, radius := 10, pad_h := 14, pad_v := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


func _build_theme() -> void:
	var names := PackedStringArray(["Malgun Gothic", "맑은 고딕", "Noto Sans KR", "Noto Sans CJK KR", "Apple SD Gothic Neo", "NanumGothic"])
	font = SystemFont.new()
	font.font_names = names
	bold = SystemFont.new()
	bold.font_names = names
	bold.font_weight = 700
	var th := Theme.new()
	th.default_font = font
	th.default_font_size = 21
	th.set_color("font_color", "Label", INK)
	for t in ["Button", "CheckBox"]:
		th.set_color("font_color", t, INK)
		th.set_color("font_hover_color", t, INK)
		th.set_color("font_focus_color", t, INK)
		th.set_color("font_pressed_color", t, Color.WHITE)
		th.set_color("font_hover_pressed_color", t, Color.WHITE)
		th.set_color("font_disabled_color", t, Color("b8aea3"))
	th.set_stylebox("normal", "Button", _sb(PANEL, LINE))
	th.set_stylebox("hover", "Button", _sb(Color("fff3e3"), Color("e0b98f")))
	th.set_stylebox("pressed", "Button", _sb(ACCENT, ACCENT))
	th.set_stylebox("hover_pressed", "Button", _sb(Color("b55716"), Color("b55716")))
	th.set_stylebox("disabled", "Button", _sb(Color("f6f1ea"), LINE))
	th.set_stylebox("focus", "Button", _sb(Color(0, 0, 0, 0), Color("e0b98f"), 2))
	th.set_stylebox("panel", "PanelContainer", _sb(PANEL, LINE, 1, 14, 20, 16))
	th.set_stylebox("normal", "LineEdit", _sb(PANEL, LINE, 2, 8, 10, 6))
	th.set_stylebox("focus", "LineEdit", _sb(PANEL, ACCENT, 2, 8, 10, 6))
	th.set_color("font_color", "LineEdit", INK)
	th.set_color("font_placeholder_color", "LineEdit", Color("b8aea3"))
	th.set_color("font_color", "CheckBox", INK)
	for t in ["normal", "pressed", "hover", "hover_pressed", "focus", "disabled"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = 4
		e.content_margin_top = 4
		e.content_margin_bottom = 4
		th.set_stylebox(t, "CheckBox", e)
	for k in ["font_pressed_color", "font_hover_pressed_color", "font_hover_color", "font_focus_color"]:
		th.set_color(k, "CheckBox", INK)
	th.set_stylebox("panel", "AcceptDialog", _sb(PANEL, LINE, 1, 12, 20, 16))
	# 조절바: 굵은 막대와 큰 손잡이 (교실 화면에서 잘 보이게)
	th.set_stylebox("slider", "HSlider", _sb(Color("eadfce"), Color("eadfce"), 0, 6, 0, 5))
	th.set_stylebox("grabber_area", "HSlider", _sb(ACCENT, ACCENT, 0, 6, 0, 5))
	th.set_stylebox("grabber_area_highlight", "HSlider", _sb(Color("b55716"), Color("b55716"), 0, 6, 0, 5))
	var knob := _circle(15, ACCENT)
	th.set_icon("grabber", "HSlider", knob)
	th.set_icon("grabber_highlight", "HSlider", _circle(15, Color("b55716")))
	th.set_icon("grabber_disabled", "HSlider", _circle(15, Color("cfc4b5")))
	get_window().theme = th


## 흰 테두리가 있는 동그라미 그림 (조절바 손잡이)
func _circle(r: int, c: Color) -> ImageTexture:
	var img := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	for y in r * 2:
		for x in r * 2:
			var dist := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			var a := clampf(r - dist, 0.0, 1.0)
			var cc: Color = c if dist < r - 3.5 else Color.WHITE
			if dist > r - 1.5:
				cc = Color("d8c9b4")
			img.set_pixel(x, y, Color(cc.r, cc.g, cc.b, a))
	return ImageTexture.create_from_image(img)


func _build_layout() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 28)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	# 위 띠
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top.add_child(L("섬마을 빵집 2", 26, ACCENT, true))
	top.add_child(spacer())
	top_q = L("", 22, INK, true)
	top.add_child(top_q)
	top_phase_box = PanelContainer.new()
	top_phase = L("", 19, Color.WHITE, true)
	top_phase_box.add_child(top_phase)
	top.add_child(top_phase_box)
	top.add_child(B("화면 가리기 (B)", toggle_curtain))
	top.add_child(B("전체 화면 (F11)", toggle_fullscreen))
	v.add_child(top)
	# 가운데 (스크롤)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)
	v.add_child(scroll)
	# 아래 띠
	bottom = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	bottom.custom_minimum_size.y = 56
	v.add_child(bottom)
	# 가림막
	curtain = ColorRect.new()
	(curtain as ColorRect).color = Color("2b2420")
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	curtain.visible = false
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	curtain_note = L("화면을 가렸습니다", 40, Color.WHITE, true)
	curtain_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(curtain_note)
	var hint := L("B 키를 누르거나 화면을 누르면 다시 보입니다", 22, Color("d9cbbb"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(hint)
	cc.add_child(cv)
	curtain.add_child(cc)
	curtain.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			toggle_curtain())
	var layer := CanvasLayer.new()
	layer.layer = 10
	layer.add_child(curtain)
	add_child(layer)
	# 확인 창
	dialog = ConfirmationDialog.new()
	dialog.title = "확인"
	dialog.cancel_button_text = "취소"
	dialog.confirmed.connect(func():
		if dialog_ok.is_valid():
			dialog_ok.call())
	add_child(dialog)


func ask(text: String, ok_text: String, cb: Callable) -> void:
	dialog.dialog_text = text
	dialog.ok_button_text = ok_text
	dialog_ok = cb
	dialog.popup_centered(Vector2i(720, 0))


# =================================================================== 작은 부품
func L(text: String, size := 0, color = null, b := false) -> Label:
	var l := Label.new()
	l.text = text
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	if color != null:
		l.add_theme_color_override("font_color", color)
	if b:
		l.add_theme_font_override("font", bold)
	return l


## 줄바꿈 되는 글
func P(text: String, size := 0, color = null, b := false) -> Label:
	var l := L(text, size, color, b)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 80
	return l


func B(text: String, cb: Callable, kind := "") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 46
	if kind == "primary" or kind == "big":
		b.add_theme_stylebox_override("normal", _sb(ACCENT, ACCENT, 2, 12, 22, 10))
		b.add_theme_stylebox_override("hover", _sb(Color("b55716"), Color("b55716"), 2, 12, 22, 10))
		b.add_theme_stylebox_override("pressed", _sb(Color("9c4a12"), Color("9c4a12"), 2, 12, 22, 10))
		b.add_theme_stylebox_override("disabled", _sb(Color("e8d5c2"), Color("e8d5c2"), 2, 12, 22, 10))
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_color_override("font_disabled_color", Color("fff8ec"))
		b.add_theme_font_override("font", bold)
		if kind == "big":
			b.add_theme_font_size_override("font_size", 30)
			b.custom_minimum_size = Vector2(420, 84)
	b.pressed.connect(cb)
	return b


func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


func gap(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


func row(items: Array, sep := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	for it in items:
		h.add_child(it if it is Control else L(str(it)))
	return h


func col(items: Array, sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	for it in items:
		v.add_child(it if it is Control else L(str(it)))
	return v


func card(items: Array, accent = null, sep := 10) -> PanelContainer:
	var p := PanelContainer.new()
	if accent != null:
		var s := _sb(PANEL, accent, 1, 14, 20, 16)
		s.border_width_left = 8
		p.add_theme_stylebox_override("panel", s)
	p.add_child(col(items, sep))
	return p


func badge(text: String, c: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(c, c, 0, 999, 12, 3))
	p.add_child(L(text, 17, Color.WHITE, true))
	return p


func chip(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(Color("fbf4ea"), LINE, 1, 999, 12, 3))
	p.add_child(L(text, 17, SOFT))
	return p


func flow(items: Array, sep := 8) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", sep)
	f.add_theme_constant_override("v_separation", sep)
	for it in items:
		f.add_child(it)
	return f


## 고르기 단추 묶음. opts: [[값, 이름], ...]
func seg(opts: Array, cur, cb: Callable, enabled := true) -> HFlowContainer:
	var items := []
	for o in opts:
		var b := Button.new()
		b.text = o[1]
		b.toggle_mode = true
		b.button_pressed = o[0] == cur
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 46
		b.disabled = not enabled
		var v = o[0]
		b.pressed.connect(func(): cb.call(v))
		items.append(b)
	return flow(items, 6)


## [−] 값 [+]
func stepper(val: int, lo: int, hi: int, cb: Callable, text: String, step := 1) -> HBoxContainer:
	var minus := B("−", func(): cb.call(maxi(lo, val - step)))
	var plus := B("+", func(): cb.call(mini(hi, val + step)))
	minus.custom_minimum_size.x = 48
	plus.custom_minimum_size.x = 48
	minus.disabled = val <= lo
	plus.disabled = val >= hi
	var l := L(text, 22, INK, true)
	l.custom_minimum_size.x = 150
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return row([minus, l, plus], 6)


func slider(lo: float, hi: float, step: float, val: float, cb: Callable, width := 420) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = val
	s.custom_minimum_size = Vector2(width, 32)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(cb)
	return s


## 막대 하나 (frac 0..1)
func hbar(frac: float, c: Color, w := 240, h := 18) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(w, h)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var back := ColorRect.new()
	back.color = Color("f3ebdf")
	back.size = Vector2(w, h)
	box.add_child(back)
	var fg := ColorRect.new()
	fg.color = c
	fg.size = Vector2(maxf(0.0, minf(1.0, frac)) * w, h)
	box.add_child(fg)
	return box


## 0 을 가운데에 두고 양쪽으로 뻗는 막대
func dbar(v: float, maxabs: float, w := 200, h := 16) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(w, h)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var back := ColorRect.new()
	back.color = Color("f3ebdf")
	back.size = Vector2(w, h)
	box.add_child(back)
	var half := w / 2.0
	var ln := 0.0 if maxabs <= 0 else minf(1.0, absf(v) / maxabs) * half
	var fg := ColorRect.new()
	fg.color = GOOD if v >= 0 else BAD
	fg.position = Vector2(half if v >= 0 else half - ln, 0)
	fg.size = Vector2(ln, h)
	box.add_child(fg)
	var mid := ColorRect.new()
	mid.color = SOFT
	mid.position = Vector2(half - 1, -2)
	mid.size = Vector2(2, h + 4)
	box.add_child(mid)
	return box


func swatch(c: Color, s := 16) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.custom_minimum_size = Vector2(s, s)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


## 표. cells 는 한 줄씩 [칸, 칸, ...]. 칸은 글이나 Control. right: 오른쪽 정렬할 칸 번호들
func table(head: Array, rows: Array, right: Array = []) -> GridContainer:
	var g := GridContainer.new()
	g.columns = head.size()
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 8)
	var has_head := false
	for h in head:
		if h != "":
			has_head = true
	for i in head.size():
		if not has_head:
			break
		var l := L(head[i], 17, SOFT, true)
		if i in right:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_child(l)
	for r in rows:
		for i in r.size():
			var c = r[i]
			if c is Control:
				g.add_child(c)
			else:
				var l := L(str(c))
				if i in right:
					l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				g.add_child(l)
	return g


## 지표 칸: 작은 이름, 큰 값, 작은 설명
func kpi(label: String, value: String, sub := "", c = null) -> PanelContainer:
	var items: Array = [L(label, 17, SOFT), L(value, 30, c if c != null else INK, true)]
	if sub != "":
		items.append(P(sub, 16, SOFT))
	var p := card(items, null, 2)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p


# =================================================================== 글자
static func fmt(n) -> String:
	var v := int(round(float(n)))
	var s := str(absi(v))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "," + out
	return ("−" if v < 0 else "") + out


static func won(n) -> String:
	return fmt(n) + "원"


static func man(n) -> String:
	if n == 0:
		return "0원"
	var v := float(n) / 10000.0
	var a := absf(v)
	var t := ""
	if a < 100:
		t = ("%.1f" % a).trim_suffix(".0")
	else:
		t = fmt(roundi(a))
	return ("−" if v < 0 else "") + t + "만 원"


static func q_name(q: int) -> String:
	return "%d년차 %d분기" % [ceili(q / 4.0), (q - 1) % 4 + 1]


static func q_long(q: int) -> String:
	return "%s (%s)" % [q_name(q), SEASON_NAME[(q - 1) % 4]]


## 몇 번째 턴이고 몇 턴 남았나 (한 분기 = 한 턴). 남은 턴은 이번 턴을 빼고 센다
func turn_text(q: int) -> String:
	var n: int = Game.S.g.length
	if q >= n:
		return "%d턴 중 %d번째 · 마지막 턴" % [n, q]
	return "%d턴 중 %d번째 · %d턴 남음" % [n, q, n - q]


## 턴 막대: 지난 턴은 채우고, 이번 턴은 진하게, 남은 턴은 비워 둔다 (4턴=1년마다 조금 띄움)
func turn_meter(q: int, cell := 16) -> HBoxContainer:
	var n: int = Game.S.g.length
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 3)
	for k in range(1, n + 1):
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(cell, cell)
		c.color = Color("e6b48c") if k < q else (ACCENT if k == q else LINE)
		bar.add_child(c)
		if k % 4 == 0 and k < n:
			var g := Control.new()
			g.custom_minimum_size.x = 6
			bar.add_child(g)
	var r := row([bar, L(turn_text(q), 20, ACCENT if q >= n else SOFT, q >= n)], 10)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


static func parse_num(s: String):
	var t := s.replace("−", "-").replace("–", "-").replace(",", "").replace(" ", "").replace("원", "")
	if t == "" or not (t.is_valid_int()):
		return null
	return t.to_int()


func shop_name(i: int) -> String:
	return Game.S.g.shops[i].name


const MAX_SHOPS := 8          # 팀 + 컴퓨터 빵집 (섬에 빵집이 들어설 자리)


## 컴퓨터 빵집 수 고르기: 혼자 할 때는 1곳 이상, 팀과 합쳐 8곳까지
func _comp_opts() -> Array:
	var out := []
	for n in range(1 if setup.teams == 1 else 0, mini(Model.COMPUTER.size(), MAX_SHOPS - setup.teams) + 1):
		out.append([n, "없음" if n == 0 else "%d곳" % n])
	return out


func shop_col(i: int) -> Color:
	var G: Dictionary = Game.S.g
	if i < G.teams:
		return TEAM_COL[i]
	if i < G.shops.size():
		return COMP_COL[i - G.teams]
	return FR_COL


## 경영 위기, 파산, 자본 1억 돌파 표시
func status_badges(i: int) -> Array:
	var G: Dictionary = Game.S.g
	var out := []
	if i >= G.teams:
		return out
	var s: Dictionary = G.shops[i]
	if s.get("bankrupt", false):
		out.append(badge("파산 · 은행 관리 (%d분기)" % s.bank_q, BAD))
	elif s.get("crisis", 0) > 0:
		out.append(badge("경영 위기 %d분기째" % s.crisis, Color("d68910")))
	if s.get("goal_q", 0) > 0:
		out.append(badge("자본 1억 돌파 (%d분기)" % s.goal_q, GOOD))
	if s.get("owner", 1.0) < 0.999:
		out.append(badge("투자자 지분 %.0f%%" % ((1.0 - s.owner) * 100), Color("2e86c1")))
	return out


func shop_label_st(i: int, size := 21) -> HBoxContainer:
	return row([shop_label(i, size)] + status_badges(i), 8)


func shop_label(i: int, size := 21) -> HBoxContainer:
	var G: Dictionary = Game.S.g
	var t: String = shop_name(i) + ("" if i < G.teams else " (컴퓨터)")
	return row([swatch(shop_col(i)), L(t, size, INK, true)], 8)


# =================================================================== 그리기
func render(keep_scroll := false) -> void:
	if showing:
		return
	var sv := scroll.scroll_vertical
	if island.get_parent():
		island.get_parent().remove_child(island)
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	for c in bottom.get_children():
		bottom.remove_child(c)
		c.queue_free()
	preview_box = null
	var phase := screen
	if screen == "game":
		phase = Game.S.phase
	match phase:
		"title": _title()
		"setup": _setup()
		"brief": _brief()
		"handoff": _handoff()
		"review": _review()
		"decide": _decide()
		"ready": _ready_screen()
		"results": _results()
		"final": _final()
	_top_bar(phase)
	if keep_scroll:
		_restore_scroll.call_deferred(sv)
	else:
		scroll.scroll_vertical = 0


func _restore_scroll(sv: int) -> void:
	await get_tree().process_frame
	scroll.scroll_vertical = sv


func _top_bar(phase: String) -> void:
	var team_turn := phase in ["handoff", "review", "decide"]
	var c := ACCENT
	var t := ""
	top_q.text = ""
	if screen == "game":
		var G: Dictionary = Game.S.g
		var q: int = G.q if phase in ["results", "final"] else G.q + 1
		top_q.text = "판 %d · %s · %d / %d턴" % [G.gid, q_long(mini(q, G.length)), mini(q, G.length), G.length]
		if team_turn:
			var i := Game.team_of_turn()
			t = "%s 차례 (%d/%d)" % [shop_name(i), Game.S.turn + 1, G.teams]
			c = shop_col(i)
		elif phase == "final":
			t = "최종 결과"
		else:
			t = "게임 매니저 턴"
			c = INK
	elif screen == "setup":
		t = "새 게임 만들기"
		c = INK
	top_phase_box.visible = t != ""
	top_phase.text = t
	top_phase_box.add_theme_stylebox_override("panel", _sb(c, c, 0, 999, 16, 4))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(island) and island.get_parent() == null:
		island.free()


# =================================================================== 3D 섬
## 섬을 화면에 붙입니다. focus: 카메라가 다가갈 빵집 (-1 이면 섬 전체)
func island_view(h: int, focus := -1) -> Control:
	island.sync(_island_infos())
	island.town(_town_flags(_town_cond()) if screen == "game" else {})
	if not (screen == "game" and Game.S.phase == "results"):
		island.clear_crowd()           # 손님 줄과 팻말은 결과 화면까지만
		island.mood("normal")
	island.focus(focus)
	island.custom_minimum_size = Vector2(0, h)
	island.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(PANEL, LINE, 2, 14, 3, 3))
	p.add_child(island)
	return p


## 빵집마다 겉모습에 드러나는 것: 오븐, 2호점, 새 메뉴, 지난 분기 홍보와 재료, 친환경 포장, 빵을 만들었는지,
## 매대 위 남은 빵. selling 이면 (분기 진행 연출) 매대에 이번 분기 팔 빵을 모두 올려 둔다
func _island_infos(selling := false) -> Array:
	var out := []
	if screen != "game":
		for k in 4:
			out.append({"name": Game.TEAM_NAMES[k], "col": TEAM_COL[k], "kind": "team", "ovens": 1, "branch": 0,
				"menus": k % 3, "promo": 0.0, "good": false, "eco": false, "smoke": true, "bread_max": 3000, "bread": 3000})
		return out
	var G: Dictionary = Game.S.g
	for i in G.shops.size():
		var s: Dictionary = G.shops[i]
		var has_last: bool = s.hist.size() > 0
		var x: Dictionary = s.hist[-1].x if has_last else {}
		out.append({"name": shop_name(i) + (" (은행 관리)" if s.get("bankrupt", false) else ""), "col": shop_col(i), "kind": "team" if i < G.teams else "comp",
			"ovens": s.ovens, "branch": s.branch, "menus": s.menus,
			"promo": snappedf(Model.promo_level(x.get("promo", 0)), 0.1), "good": x.get("mat", 600) >= 800,
			"eco": s.eco, "smoke": (not has_last) or s.hist[-1].make > 0,
			"broke": s.get("bankrupt", false), "goal": s.get("goal_q", 0) > 0, "inv": s.get("owner", 1.0) < 0.999,
			"bread_max": _bread_on_sale(s) if selling else _bread_left(s), "bread": _bread_on_sale(s) if selling else _bread_left(s)})
	if _town_cond().franchise:
		out.append({"name": "프랜차이즈", "col": FR_COL, "kind": "fr"})
	return out


## 섬 모습에 쓰는 시장 형편: 분기를 시작한 뒤(브리핑~결정)에는 이번 분기, 결과·마지막 화면에서는 방금 끝난 분기
func _town_cond() -> Dictionary:
	if Game.S.phase in ["results", "final"] or Game.S.g.q >= Game.S.g.length:
		return Game.S.g.log[-1].cond if Game.S.g.log.size() > 0 else {"franchise": false}
	return Game.cond_next()


func _town_flags(cond: Dictionary) -> Dictionary:
	return {"tour": cond.get("tour", false), "factory": cond.get("factory", false), "housing": cond.get("housing", false)}


## 지난 분기에 팔려고 내놓은 빵 (만든 빵 + 냉동 반죽으로 만든 빵 - 단체 주문으로 보낸 빵)
func _bread_on_sale(s: Dictionary) -> int:
	if s.hist.size() == 0:
		return 0
	var r: Dictionary = s.hist[-1]
	return maxi(0, r.make + r.x.inv0 - r.order)


## 팔고 남은 빵
func _bread_left(s: Dictionary) -> int:
	if s.hist.size() == 0:
		return 0
	return maxi(0, _bread_on_sale(s) - s.hist[-1].sold)


func go(s: String) -> void:
	screen = s
	render()


# =================================================================== 첫 화면
func _title() -> void:
	content.add_child(island_view(380))
	var cc := CenterContainer.new()
	var items: Array = [
		L("섬마을 빵집 2", 64, ACCENT, true),
		P("손님도, 가게도, 날씨도 똑같은 섬에서 팀마다 빵집을 하나씩 맡습니다.\n한 분기(3개월)가 한 턴입니다. 게임 매니저 턴에 소식과 순위를 보고, 현금이 많은 팀부터 차례로 컴퓨터 앞에서 결정을 입력합니다.\n모든 팀이 정하면 다시 게임 매니저 턴으로 돌아와 한 분기를 진행합니다.", 22, SOFT),
		gap(10),
		B("새 게임 만들기", func():
			_reset_setup()
			go("setup"), "big"),
	]
	var info := Game.saved_info()
	if info != "":
		items.append(B("이어 하기 · " + info, func():
			if Game.load_saved():
				go("game")))
	items.append(B("끝내기", func(): get_tree().quit()))
	var v := col(items, 16)
	v.custom_minimum_size.x = 900
	cc.add_child(v)
	content.add_child(cc)


# =================================================================== 새 게임 설정
func _setup() -> void:
	var gid := SpinBox.new()
	gid.min_value = 1
	gid.max_value = 1023
	gid.value = setup.gid
	gid.custom_minimum_size.x = 150
	gid.value_changed.connect(func(v): setup.gid = int(v))
	var left := col([
		L("판 번호", 22, INK, true),
		row([gid, B("새로 뽑기", func():
			setup.gid = 1 + randi() % 1023
			render(true))]),
		P("판 번호가 같으면 사건 순서와 손님 수의 흔들림이 같습니다. 다른 반과 비교하려면 같은 번호를 쓰세요.", 17, SOFT),
		gap(6),
		L("게임 길이", 22, INK, true),
		seg([[8, "8분기 (2년)"], [12, "12분기 (3년)"], [16, "16분기 (4년)"]], setup.length, func(v):
			setup.length = v
			render(true)),
		gap(6),
		L("팀 수", 22, INK, true),
		seg([[1, "1팀 (혼자)"], [2, "2팀"], [3, "3팀"], [4, "4팀"], [5, "5팀"]], setup.teams, func(v):
			setup.teams = v
			setup.computer = clampi(setup.computer, 1 if v == 1 else 0, mini(Model.COMPUTER.size(), MAX_SHOPS - v))
			render(true)),
		gap(6),
		L("컴퓨터 빵집", 22, INK, true),
		seg(_comp_opts(), setup.computer, func(v):
			setup.computer = v
			render(true)),
		P("싼빵집(1,700원), 광고빵집(2,300원, 좋은 재료, 홍보 많이), 고급빵집(2,700원, 좋은 재료, 홍보 조금), 동네빵집(2,000원) 순서로 들어옵니다. 팀이 적을 때 시장을 채웁니다." + (" 혼자 할 때는 1곳 이상이 필요합니다." if setup.teams == 1 else ""), 17, SOFT),
		gap(6),
		L("재무제표 실습", 22, INK, true),
		seg([[0, "안 함"], [1, "쉬움 (3칸)"], [2, "보통 (8칸)"], [3, "어려움 (16칸)"]], setup.fs, func(v):
			setup.fs = v
			render(true)),
		P("켜면 팀 차례가 올 때마다 먼저 지난 분기 장부의 빈칸을 채우고 결정합니다. 끄면 결과 요약을 보고 바로 결정합니다.", 17, SOFT),
		gap(6),
		L("게임 매니저 화면(모두가 보는 화면)에 보일 팀 정보", 22, INK, true),
		seg([[1, "가격만 공개"], [2, "시장 전체만"], [0, "모두 공개"]], setup.board, func(v):
			setup.board = v
			render(true)),
		P(["모든 빵집의 판매량, 매출, 이익, 현금을 보여 줍니다. 서로의 성적을 보며 따라 하거나 경쟁합니다. (재무제표 실습 중에는 팀이 채울 칸만 가립니다.)",
			"가격만 보여 줍니다. 가게 앞 가격표처럼 누구나 볼 수 있는 정보입니다. 판매량과 돈은 각 팀이 자기 차례에 자기 것만 봅니다.",
			"섬 전체 손님과 평균 가격만 보여 줍니다. 다른 빵집의 가격도 각자 짐작해야 합니다."][setup.board], 17, SOFT),
		P("최종 결과 화면에서는 모두 공개합니다. 토론할 때는 게임 매니저 화면의 '팀별 숫자 보이기'로 잠시 보일 수 있습니다.", 17, SOFT),
	], 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 팀 이름과 사건
	var names := []
	for i in setup.teams:
		var e := LineEdit.new()
		e.text = setup.names[i]
		e.max_length = 12
		e.custom_minimum_size.x = 260
		var k: int = i
		e.text_changed.connect(func(t): setup.names[k] = t)
		names.append(row([swatch(TEAM_COL[i], 22), L("%d팀" % (i + 1), 21, SOFT), e], 10))
	var evs := []
	var pop_evs := []
	for i in Model.EVENTS.size():
		var e: String = Model.EVENTS[i]
		var cb := CheckBox.new()
		cb.text = EV[e].t + (" (팀이 고름)" if (e in Model.CHOICE or e == "invest") else (" (잠깐)" if e == "tour" else (" (끝까지)" if e in Model.POP_EVENTS else "")))
		cb.button_pressed = ((setup.mask >> i) & 1) == 1
		cb.focus_mode = Control.FOCUS_NONE
		var bit: int = i
		cb.toggled.connect(func(on):
			setup.mask = (setup.mask | (1 << bit)) if on else (setup.mask & ~(1 << bit)))
		(pop_evs if e in Model.POP_EVENTS else evs).append(cb)
	var opts := []
	for o in OPTS:
		var cb := CheckBox.new()
		cb.text = o[1]
		cb.button_pressed = setup.opts.get(o[0], false)
		cb.focus_mode = Control.FOCUS_NONE
		var key: String = o[0]
		cb.toggled.connect(func(on): setup.opts[key] = on)
		opts.append(col([cb, P(o[2], 16, SOFT)], 0))
	var right := col([L("팀 이름", 22, INK, true)] + names + [gap(10), L("사건 카드", 22, INK, true),
		P("켠 사건만 게임 중에 한 번씩 일어납니다. 언제 일어나는지는 판 번호로 정해집니다.", 17, SOFT)] + evs
		+ [gap(10), L("인구 변화 사건", 22, INK, true),
		P("섬에 사람이 늘어 손님이 많아집니다. 관광지 개발은 두 분기 동안만(×1.3), 공장 이전(×1.5)과 주택단지 개발(×1.5)은 끝까지 갑니다. 손님이 늘면 누가 먼저 오븐과 직원, 가게를 늘릴까요?", 17, SOFT)] + pop_evs
		+ [gap(10), L("극적 효과 (성패가 빨리 갈림)", 22, INK, true),
		P("켜면 12분기 안에 잘하는 팀과 못하는 팀이 뚜렷하게 갈립니다. 모두 끄면 웹판과 같은 규칙입니다.", 17, SOFT)] + opts
		+ [gap(10), L("대표 급여 (주인 월급, 분기마다)", 22, INK, true),
		seg([[0, "없음"], [1000000, "100만 원"], [2000000, "200만 원"], [3000000, "300만 원 (직원 임금만큼)"]], int(setup.opts.get("owner_pay", 0)), func(v):
			setup.opts["owner_pay"] = v
			render(true)),
		P("주인(대표)도 가게에서 일하니 월급을 받습니다. 직원 임금처럼 비용이라 이익이 없어도 매 분기 나갑니다. 배당은 이와 따로, 이익이 남았을 때만 주는 보너스입니다 (상법: 배당은 이익 안에서만).", 17, SOFT)], 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := card([left])
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var r := card([right])
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(row([l, r], 18))
	bottom.add_child(B("← 처음으로", func(): go("title")))
	bottom.add_child(spacer())
	bottom.add_child(B("게임 시작 ▶", _start_game, "primary"))


func _start_game() -> void:
	var names := []
	for i in setup.teams:
		var n: String = setup.names[i].strip_edges()
		names.append(n if n != "" else "%d팀" % (i + 1))
	var go_on := func():
		Game.new_game(setup.gid, setup.length, setup.teams, setup.computer, setup.mask, setup.fs, names, setup.board, setup.opts)
		reveal = false
		go("game")
	if Game.saved_info() != "":
		ask("저장된 게임이 있습니다. 지우고 새 게임을 시작할까요?", "새 게임 시작", go_on)
	else:
		go_on.call()


# =================================================================== 게임 매니저 턴: 분기 시작
func news_cards(cond: Dictionary) -> Array:
	var out := []
	for e in cond.events:
		var choice: bool = e in Model.CHOICE
		out.append(card([L(("선택 사건 · " if choice else "새 소식 · ") + EV[e].t, 23, INK, true), P(EV[e].d, 19, SOFT)]
			+ ([P("각 팀이 차례에 예/아니오를 고릅니다.", 17, ACCENT)] if choice else []), ACCENT if choice else FR_COL, 6))
	if out.is_empty():
		out.append(card([L("새 소식 없음", 23, INK, true), P("이번 분기에는 특별한 사건이 없습니다.", 19, SOFT)], LINE, 6))
	return out


func cond_chips(cond: Dictionary, q: int) -> HFlowContainer:
	var ch := [chip("계절 손님 ×%s" % cond.season)]
	if cond.boom:
		ch.append(chip("빵 유행 ×1.25"))
	if cond.slump:
		ch.append(chip("경기 침체 ×0.8"))
	if cond.get("tour", false):
		ch.append(chip("관광객 ×%s" % Model.TOUR_POP))
	if cond.get("factory", false):
		ch.append(chip("공장 이전 ×%s" % Model.FACTORY_POP))
	if cond.get("housing", false):
		ch.append(chip("주택단지 ×%s" % Model.HOUSING_POP))
	if cond.flour_on:
		ch.append(chip("밀가루 값 ×1.4"))
	ch.append(chip("대출 이자 분기 %d%%" % cond.rate))
	if cond.franchise:
		ch.append(chip("프랜차이즈 영업 중"))
	if Model.year_end(q):
		ch.append(chip("연말 결산: 2호점 결정" if Model.DIV_ANY_Q else "연말 결산: 배당·2호점 결정"))
	return flow(ch)


## 게임 매니저 화면은 모든 플레이어가 함께 봅니다. 팀별 숫자를 보일지 정합니다.
## f: price 가격, sales 만든·판 개수, cash 현금, loan 빌린 돈, money 매출·이익
## - 공개 범위(board) 1 "가격만 공개": 가격만 보이고 나머지는 각 팀이 자기 차례에만 봅니다
## - 공개 범위 2 "시장 전체만": 가격도 가립니다 (섬 전체 손님과 평균 가격만)
## - 공개 범위 0 "모두 공개": 재무제표 실습 중이면 팀이 채울 칸이 드러나는 숫자만 가립니다
## 게임 매니저가 "팀별 숫자 보이기"를 누르면 (토론할 때) 그 화면에서 잠시 모두 보입니다.
func hid(f: String) -> bool:
	if reveal or Game.S.g.q == 0:
		return false
	var b: int = Game.S.get("board", 1)
	if f == "price":
		return b >= 2
	if b >= 1:
		return true
	if Game.S.fs == 0:
		return false
	if f == "money":
		return true
	if f == "cash":
		return "b.cash" in Game.blanks()
	return false


func can_hide() -> bool:
	return Game.S.g.q > 0 and (Game.S.get("board", 1) > 0 or Game.S.fs > 0)


func hidden_note() -> String:
	var b: int = Game.S.get("board", 1)
	if b == 2:
		return "모두가 보는 화면이라 빵집마다의 가격, 판매량, 돈을 가렸습니다. 각 팀은 자기 차례에 자기 숫자만 봅니다."
	if b == 1:
		return "모두가 보는 화면이라 빵집마다의 판매량과 돈을 가렸습니다. 각 팀은 자기 차례에 자기 숫자만 봅니다. 가격은 가게 앞에 붙어 있으니 공개합니다."
	return "재무제표 실습 중이라 팀이 채울 칸이 드러나는 숫자를 가렸습니다. 팀들이 장부를 채운 뒤 '팀별 숫자 보이기'를 누르세요."


## 칸을 골라 보이는 표. cols: [[머리, 가릴지, 오른쪽 정렬, func(줄 번호) -> 칸]]
func ctable(cols: Array, n: int) -> GridContainer:
	var head := []
	var right := []
	var makers := []
	for c in cols:
		if c[1]:
			continue
		if c[2]:
			right.append(head.size())
		head.append(c[0])
		makers.append(c[3])
	var rows := []
	for r in n:
		var cells := []
		for f in makers:
			cells.append(f.call(r))
		rows.append(cells)
	return table(head, rows, right)


func _brief() -> void:
	var G: Dictionary = Game.S.g
	var q := Game.q_next()
	var cond := Game.cond_next()
	content.add_child(row([L(q_long(q), 40, INK, true), badge("게임 매니저 턴: 이번 분기 소식", INK), spacer(), turn_meter(q)], 16))
	content.add_child(island_view(330))
	var news := news_cards(cond)
	var nr := row(news, 14)
	for n in news:
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(nr)
	content.add_child(cond_chips(cond, q))
	if q == 1:
		content.add_child(card([L("모든 팀이 똑같이 출발합니다", 23, INK, true),
			P("자본금 3,000만 원 = 오븐 1대 1,000만 원 + 현금 2,000만 원. 빚은 없고, 직원 2명이 있습니다. 가게 임대료는 분기 150만 원, 직원 임금은 한 명에 분기 300만 원입니다.", 19, SOFT)], ACCENT, 6))
	if Model.year_end(q):
		content.add_child(_year_card(q))
	# 순위와 순서
	var maxc := 1.0
	for i in G.shops.size():
		maxc = maxf(maxc, absf(G.shops[i].cash))
	var ids: Array = Game.S.order + range(G.teams).filter(func(k): return not k in Game.S.order) + range(G.teams, G.shops.size())
	var n_turn: int = Game.S.order.size()
	var first := q == 1
	var cols := [
		["차례", false, false, func(r): return L("%d번째" % (r + 1) if r < n_turn else "-", 21, INK, true)],
		["빵집", false, false, func(r): return shop_label_st(ids[r])],
		["지난 분기 가격", first or hid("price"), true, func(r): return won(G.shops[ids[r]].hist[-1].price)],
		["지난 분기 판매", first or hid("sales"), true, func(r): return fmt(G.shops[ids[r]].hist[-1].sold) + "개"],
		["현금", hid("cash"), true, func(r): return man(G.shops[ids[r]].cash)],
		["", hid("cash"), false, func(r): return hbar(G.shops[ids[r]].cash / maxc, shop_col(ids[r]), 200)],
		["빌린 돈", hid("loan"), true, func(r): return man(G.shops[ids[r]].loan + G.shops[ids[r]].emg)],
		["누적 순이익", first or hid("money"), true, func(r): return man(G.shops[ids[r]].cum_net)],
	]
	var items: Array = [row([L("이번 분기 차례 (현금이 많은 팀부터)", 23, INK, true), spacer()]
		+ ([_hide_toggle()] if can_hide() else [])), ctable(cols, ids.size())]
	if first:
		items.append(P("첫 분기는 현금이 모두 같아서 팀 번호 순서입니다.", 17, SOFT))
	elif hid("cash"):
		items.append(P(hidden_note(), 17, SOFT))
	content.add_child(card(items))
	var on_opts := []
	for o in OPTS:
		if G.get("opts", {}).get(o[0], false):
			on_opts.append(o[1])
	var info := "판 %d · %d분기 · %d팀%s · 재무제표 실습: %s · 게임 매니저 화면: %s" % [G.gid, G.length, G.teams,
		(" + 컴퓨터 %d곳" % G.computer) if G.computer > 0 else "", Game.FS_NAMES[Game.S.fs], Game.BOARD_NAMES[Game.S.get("board", 1)]]
	info += " · 극적 효과: %s" % (", ".join(on_opts) if on_opts.size() > 0 else "끔")
	bottom.add_child(P(info, 16, SOFT))
	bottom.add_child(spacer())
	bottom.add_child(B("저장하고 처음 화면으로", func(): go("title")))
	bottom.add_child(B("팀 차례 시작 ▶", func():
		Game.begin_turns()
		render(), "primary"))


func _hide_toggle() -> Button:
	return B("다시 가리기" if reveal else "팀별 숫자 보이기", func():
		reveal = not reveal
		render(true))


func _year_card(q: int) -> PanelContainer:
	var G: Dictionary = Game.S.g
	var y := (q - 1) / 4
	var items: Array = [L("%d년차 연말 결산" % y, 23, INK, true),
		P("이번 분기에는 2호점 열기를 정할 수 있습니다." if Model.DIV_ANY_Q else "이번 분기에는 배당(모은 이익 중 주인에게 나눠 주기)과 2호점 열기를 정할 수 있습니다.", 19, SOFT)]
	if Model.invest_on(G):
		items.append(P("투자자가 찾아왔습니다. 인기가 높고 배당을 해 온 빵집에게 새 가게를 열 돈을 대고 지분을 받겠다고 합니다. 조건은 각 팀이 자기 차례에 봅니다.", 19, Color("2e86c1")))
	if hid("money"):
		items.append(P("빵집마다의 올해 이익은 각 팀이 자기 차례에 봅니다.", 17, SOFT))
	else:
		# 화면에 넣을 때만 칸을 만든다 (만들고 안 넣으면 메모리에 남는다)
		var rows := []
		for i in G.shops.size():
			var s: Dictionary = G.shops[i]
			var yn := 0
			for r in s.hist:
				if r.q > (y - 1) * 4 and r.q <= y * 4:
					yn += r.income.net
			rows.append([shop_label(i), man(yn), dbar(yn, 15000000), man(s.retained)])
		items.append(table(["빵집", "올해 순이익", "", "모은 이익"], rows, [1, 3]))
	return card(items, ACCENT)


# =================================================================== 팀 교대
func _handoff() -> void:
	var G: Dictionary = Game.S.g
	var i := Game.team_of_turn()
	var c: Color = shop_col(i)
	content.add_child(island_view(250, i))
	var cc := CenterContainer.new()
	var box := PanelContainer.new()
	var s := _sb(PANEL, c, 4, 24, 56, 24)
	box.add_theme_stylebox_override("panel", s)
	var v := col([
		L("차례 %d / %d" % [Game.S.turn + 1, G.teams], 22, SOFT),
		L(shop_name(i), 60, c, true),
		L("%d팀 · %s · %s" % [i + 1, q_long(Game.q_next()), turn_text(Game.q_next())], 22, SOFT),
		P("혼자 하는 게임입니다. 준비되면 아래 단추를 누르세요." if G.teams == 1 else "다른 팀은 화면을 보지 않습니다. 이 팀이 컴퓨터 앞에 오면 아래 단추를 누르세요.", 20, INK),
		gap(2),
		B("우리 팀 시작 ▶", func():
			Game.start_team()
			render(), "big"),
	], 8)
	for ch in v.get_children():
		if ch is Label:
			ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ch.size_flags_horizontal = Control.SIZE_FILL
		else:
			ch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.custom_minimum_size.x = 760
	box.add_child(v)
	cc.add_child(box)
	content.add_child(cc)
	if Game.S.turn > 0:
		bottom.add_child(B("← 앞 팀 결정 고치기", func():
			Game.back_team()
			render()))
	bottom.add_child(spacer())
	bottom.add_child(B("이 팀은 지난 분기 그대로 (게임 매니저가 대신)", func():
		ask("%s의 결정을 지난 분기 그대로 두고 넘어갈까요? 이번 분기 사건에는 '아니오'로 답합니다." % shop_name(i), "그대로 넘기기", func():
			var d: Dictionary = Game.S.drafts[i]
			if d.choice < 0:
				d.choice = 2
			Game.finish_team()
			render())))


# =================================================================== 재무제표 실습
func _review() -> void:
	var i := Game.team_of_turn()
	var st: Dictionary = Game.S.g.shops[i]
	var rec: Dictionary = st.hist[st.hist.size() - 1]
	var P_: Dictionary = Game.practice(i)
	var bl := Game.blanks()
	content.add_child(row([L(shop_name(i), 36, shop_col(i), true),
		L("지난 분기(%s) 장부 채우기" % q_name(rec.q), 30, INK, true)], 16))
	content.add_child(P("빈칸 %d개를 계산해서 적고 '채점하기'를 누르세요. 아래 '계산에 필요한 정보'와 다른 줄의 숫자를 쓰면 됩니다." % bl.size(), 19, SOFT))
	var x: Dictionary = rec.x
	var facts := [
		"판 빵 %s개 × %s" % [fmt(rec.sold), won(rec.price)] + ((" · 단체 주문 %s개 × 1,600원 (돈은 다음 분기에)" % fmt(rec.order)) if rec.order > 0 else ""),
		"만든 빵 %s개 · 빵 한 개 재료비 %s · 지난 분기에서 넘어온 냉동 반죽 %s개" % [fmt(rec.make), won(x.m), fmt(x.inv0)],
		"남은 빵의 절반은 냉동 반죽(재고)으로 %s개, 나머지 %s개는 버렸습니다" % [fmt(x.kept), fmt(x.wasted)],
		"세금: 세전이익이 0보다 크면 그 10%, 아니면 0",
	]
	var fl := []
	for f in facts:
		fl.append(P("· " + f, 19, INK))
	content.add_child(card([L("계산에 필요한 정보", 22, INK, true)] + fl, ACCENT, 4))
	var left := card([L("손익계산서", 24, INK, true), _stmt(rec, "i", bl, P_)])
	var right := card([L("재무상태표", 24, INK, true), L("자산", 19, SOFT, true), _stmt(rec, "b", bl, P_),
		L("부채와 자본", 19, SOFT, true), _stmt(rec, "e", bl, P_), gap(6),
		L("현금흐름표", 24, INK, true), _stmt(rec, "c", bl, P_)])
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(row([left, right], 16))
	if P_.tries > 0:
		var t := "%d칸 중 %d칸 맞았습니다." % [bl.size(), P_.right]
		bottom.add_child(L(t, 22, GOOD if P_.right == bl.size() else ACCENT, true))
	bottom.add_child(spacer())
	bottom.add_child(B("채점하기", func():
		var right_n := 0
		for k in bl:
			if parse_num(str(P_.vals.get(k, ""))) == Game.rec_val(rec, k):
				right_n += 1
		P_.tries += 1
		P_.right = right_n
		Game.save()
		render(true)))
	if P_.tries > 0 and not P_.shown:
		bottom.add_child(B("정답 보기", func():
			P_.shown = true
			Game.save()
			render(true)))
	bottom.add_child(B("결정하러 가기 ▶" if P_.tries > 0 else "건너뛰고 결정하러 가기 ▶", func():
		Game.to_decide()
		render(), "primary"))


func _stmt(rec: Dictionary, sect: String, bl: Array, P_: Dictionary) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 4)
	for ln in LINES[sect]:
		var key: String = sect + "." + ln[0]
		var v := Game.rec_val(rec, key)
		var kind: int = ln[2]
		var nm := L(("    " if kind == 2 else "") + ln[1], 19, INK, kind == 1)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(nm)
		if key in bl:
			var e := LineEdit.new()
			e.text = str(P_.vals.get(key, ""))
			e.placeholder_text = "원"
			e.custom_minimum_size.x = 190
			e.alignment = HORIZONTAL_ALIGNMENT_RIGHT
			e.text_changed.connect(func(t): P_.vals[key] = t)
			g.add_child(e)
			var mark := L("", 19)
			if P_.tries > 0:
				var ok: bool = parse_num(str(P_.vals.get(key, ""))) == v
				mark.text = "✓" if ok else ("✗ " + won(v) if P_.shown else "✗")
				mark.add_theme_color_override("font_color", GOOD if ok else BAD)
			elif ln[3] != "":
				mark.text = "?"
				mark.tooltip_text = ln[3]
				mark.mouse_filter = Control.MOUSE_FILTER_STOP
				mark.add_theme_color_override("font_color", SOFT)
			g.add_child(mark)
		else:
			var vl := L(won(v), 19, INK, kind == 1)
			vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			g.add_child(vl)
			g.add_child(L(""))
	return g


# =================================================================== 팀 결정
func _decide() -> void:
	var G: Dictionary = Game.S.g
	var i := Game.team_of_turn()
	var st: Dictionary = G.shops[i]
	var q := Game.q_next()
	var cond := Game.cond_next()
	var d: Dictionary = Game.S.drafts[i]
	var c: Color = shop_col(i)
	content.add_child(row([L(shop_name(i), 36, c, true), L("결정하기 · " + q_long(q), 30, INK, true), spacer(), turn_meter(q, 13)], 16))
	# ---- 왼쪽: 우리 빵집 계기판 ----
	var fixed: int = st.workers * st.wage + Model.RENT + Model.BRANCH_RENT * st.branch + Model.OWNER_PAY
	var k1 := row([kpi("현금", man(st.cash), "", c), kpi("빌린 돈", man(st.loan + st.emg), "이자 분기 %d%%" % cond.rate)], 10)
	var k2 := row([kpi("누적 순이익", man(st.cum_net), "주인이 받은 돈 %s" % man(Model.owner_got(st)) + (" · 투자자 지분 %.0f%%" % ((1.0 - st.owner) * 100) if st.get("owner", 1.0) < 0.999 else ""), GOOD if st.cum_net >= 0 else BAD),
		kpi("분기마다 꼭 나가는 돈", man(fixed), "인건비 + 임대료%s · 현금으로 약 %.1f분기" % [(" + 대표 급여" if Model.OWNER_PAY > 0 else ""), float(st.cash) / fixed])], 10)
	var left_items: Array = [k1, k2]
	if st.hist.size() > 0:
		var r: Dictionary = st.hist[st.hist.size() - 1]
		var lg: Dictionary = G.log[G.log.size() - 1]
		var share := float(r.sold) / maxf(1.0, lg.total)
		left_items.append(card([L("지난 분기 (%s)" % q_name(r.q), 22, INK, true),
			P("만든 빵 %s개%s 중 %s개 팔림%s · 가격 %s" % [fmt(r.make),
				(" + 냉동 반죽 %s개" % fmt(r.x.inv0)) if r.x.inv0 > 0 else "", fmt(r.sold),
				(" (단체 주문 %s개 따로)" % fmt(r.order)) if r.order > 0 else "", won(r.price)], 19, INK),
			P("매출 %s · 순이익 %s" % [man(r.income.revenue), man(r.income.net)], 19, INK),
			P("섬 평균 빵값 %s · 섬 전체 손님 %s명 중 우리 손님 %.0f%%" % [won(lg.avg), fmt(lg.total), share * 100], 19, SOFT),
			row([hbar(share, c, 360, 14)])], c, 4))
		if Game.S.get("board", 1) < 2:
			var others := []
			for j in G.shops.size():
				if j != i:
					others.append(chip("%s %s" % [shop_name(j), won(G.shops[j].hist[-1].price)]))
			if lg.cond.franchise:
				others.append(chip("프랜차이즈 %s" % won(Model.FRANCHISE.price)))
			left_items.append(col([L("지난 분기 다른 빵집 가격", 18, SOFT, true), flow(others)], 4))
	var chips := [chip("오븐 %d대" % st.ovens), chip("직원 %d명 (임금 %s)" % [st.workers, man(st.wage)]), chip("새 메뉴 %d개" % st.menus)]
	if st.rd > 0:
		chips.append(chip("모은 개발비 %s / %s" % [man(st.rd), man(Model.rd_goal(st.menus))]))
	if st.branch > 0:
		chips.append(chip("가게 %d곳 (본점 + %d)" % [st.branch + 1, st.branch]))
	if st.eco:
		chips.append(chip("친환경 포장"))
	if st.cartel > 0 and st.member:
		chips.append(chip("담합 약속 중 (2,800원 이상)"))
	if st.rep > 0:
		chips.append(chip("나쁜 소문 (인기 ×0.9)"))
	if st.strike > 0:
		chips.append(chip("직원 불만 (생산 ×0.8)"))
	if st.emg > 0:
		chips.append(chip("긴급 대출 %s (이자 6%%)" % man(st.emg)))
	if st.get("crisis", 0) > 0 and G.get("opts", {}).get("crisis", false):
		chips.append(badge("경영 위기 %d분기째: 긴급 대출을 갚지 못하고 %d분기 더 가면 파산" % [st.crisis, Model.BANKRUPT_Q - st.crisis], BAD))
	left_items.append(flow(chips))
	var info_cond := cond.duplicate()
	info_cond.events = cond.events.filter(func(e): return not e in Model.CHOICE)
	if info_cond.events.size() > 0 or cond.events.is_empty():
		for n in news_cards(info_cond):
			left_items.append(n)
	left_items.append(cond_chips(cond, q))
	var left := col(left_items, 12)
	left.custom_minimum_size.x = 600
	# ---- 오른쪽: 결정 ----
	var pv := Model.prepare(st, _for_preview(d, i), cond, G.gid, q, i)
	var form: Array = []
	var choice_ev := ""
	for e in cond.events:
		if e in Model.CHOICE:
			choice_ev = e
	if choice_ev != "":
		var ev: Dictionary = EV[choice_ev]
		form.append(card([L("선택 사건 · " + ev.t, 23, INK, true), P(ev.d, 18, SOFT),
			seg([[1, ev.yes], [2, ev.no]], d.choice, func(v):
				d.choice = v
				Game.save()
				render(true)),
			P(ev.yd if d.choice == 1 else (ev.nd if d.choice == 2 else "예 또는 아니오를 꼭 골라 주세요."), 17,
				ACCENT if d.choice < 0 else SOFT)], ACCENT, 6))
	var avg_hint := ""
	if G.log.size() > 0:
		avg_hint = "지난 분기 섬 평균 %s" % won(G.log[G.log.size() - 1].avg)
	var price_l := L(won(d.price), 26, INK, true)
	price_l.custom_minimum_size.x = 130
	var price_s := slider(1000, Model.PRICE_MAX, 100, d.price, func(v):
		d.price = int(v)
		price_l.text = won(d.price)
		Game.save()
		_refresh_preview(i), 460)
	var price_items: Array = [row([L("빵 한 개 가격", 22, INK, true), spacer(), L(avg_hint, 17, SOFT)]), row([price_s, price_l])]
	if st.cartel > 0 and st.member:
		price_items.append(P("담합 약속 때문에 2,800원보다 싸게 팔 수 없습니다.", 17, BAD))
	form.append(col(price_items, 4))
	form.append(amount_box(i, "mat", "빵 한 개 재료비", Model.MAT_MIN, Model.MAT_MAX, Model.MAT_STEP,
		[[600, "권장: 보통 600원"], [800, "권장: 좋은 재료 800원"]]))
	form.append(amount_box(i, "promo", "홍보비 (이번 분기)", 0, Model.PROMO_MAX, Model.PROMO_STEP,
		[[0, "안 함"], [800000, "권장: 조금 80만 원"], [1800000, "권장: 많이 180만 원"]]))
	var hire := "지금 %d명" % st.workers
	if d.workers > st.workers:
		hire = "%d명 새로 뽑기" % (d.workers - st.workers)
	elif d.workers < st.workers:
		hire = "%d명 내보내기 (위로금 한 명에 %s)" % [st.workers - d.workers, man(st.wage / 2)]
	form.append(col([row([L("직원", 22, INK, true), spacer(), L(hire, 17, SOFT)]),
		row([stepper(d.workers, 1, 15, func(v):
			d.workers = v
			_changed(), "%d명" % d.workers), P("한 명이 분기에 빵 4,500개를 만들고, 임금은 분기 %s입니다." % man(st.wage), 16, SOFT)])], 4))
	if Model.OT_MAX > 0:
		var ots := []
		for k in range(0, Model.OT_MAX + 1, Model.OT_STEP):
			ots.append([k, "안 함" if k == 0 else "최대 %d%%" % k])
		form.append(col([row([L("연장근로 (오버타임)", 22, INK, true), spacer(),
			L("연장근로 없이 %s개 → 최대 %s개" % [fmt(pv.base_cap), fmt(pv.cap)], 17, SOFT)]),
			seg(ots, d.get("ot", 0), func(v):
				d.ot = v
				_changed()),
			P("가게를 더 오래 열면 오븐은 한 대가 한 번 더 돌 수 있어 두 배(18,000개)까지 되지만, 직원은 한 명이 최대 20%%(5,400개)까지만 더 만듭니다. 결국 사람 손에서 막힙니다. 근로기준법(제56조)에 따라 연장근로 수당은 임금의 1.5배(50%% 더해서)입니다. 만들 개수가 직원 정규 능력(한 명 4,500개)을 넘을 때만, 넘은 만큼 직원 모두에게 나갑니다. 지금 임금이면 직원 한 명이 10%% 더 일할 때 %s입니다." % man(Model.ot_pay(1, st.wage, 0.1)), 16, SOFT)], 4))
	var max_buy := mini(3, Model.oven_max(st) - st.ovens)
	form.append(col([L("오븐 사기", 22, INK, true),
		row([stepper(d.buy, 0, max_buy, func(v):
			d.buy = v
			_changed(), "+%d대" % d.buy), P("한 대 1,000만 원, 분기에 빵 9,000개. 지금 %d대 (최대 %d대%s)." % [st.ovens, Model.oven_max(st), ", 새 가게마다 1대 더" if Model.BRANCH_ROOM else ""], 16, SOFT)])], 4))
	if st.menus < Model.MENU_LIMIT:
		var left_rd: int = maxi(0, Model.rd_goal(st.menus) - st.rd)
		form.append(amount_box(i, "rd", "연구개발비 (%d번째 새 메뉴)" % (st.menus + 1), 0, Model.RD_MAX, Model.RD_STEP,
			[[0, "안 함"], [1500000, "권장: 천천히 150만 원 (%d분기)" % maxi(1, ceili(left_rd / 1500000.0))],
			[3000000, "권장: 빠르게 300만 원 (%d분기)" % maxi(1, ceili(left_rd / 3000000.0))]]))
	else:
		form.append(col([L("연구개발비 (새 메뉴)", 22, INK, true), P("새 메뉴 %d개를 모두 만들었습니다." % Model.MENU_LIMIT, 17, SOFT)], 4))
	if Model.year_end(q):
		var yr := []
		var nb: int = st.branch
		if nb < Model.BRANCH_GROWS.size():
			var ho := "%d호점" % (nb + 2)
			yr.append(L(ho + " 열기" + ("" if nb == 0 else " (지금 가게 %d곳)" % (nb + 1)), 22, INK, true))
			yr.append(seg([[0, "안 연다"], [1, "연다 (1,500만 원, 오븐 1대 포함)"]], 1 if (d.branch or d.get("invest", 0) == 1) else 0, func(v):
				d.branch = v
				if v == 0:
					d.invest = 0
				_changed()))
			if d.get("invest", 0) == 1:
				yr.append(P("투자자 돈으로 엽니다 (아래 투자자 제안).", 16, Color("2e86c1")))
			yr.append(P("%s 동네 손님이 우리 가게에만 분기 약 %s명 더 옵니다(값과 계절에 따라 달라짐). 먼 동네일수록 손님이 적습니다. 오븐이 1대 늘지만 직원과 만들 개수도 늘려야 합니다. 임대료가 분기 100만 원 더 듭니다." % [ho, fmt(Model.rint(Model.BASE * Model.BRANCH_GROWS[nb]))], 16, SOFT))
		if not Model.DIV_ANY_Q:
			yr.append(_div_box(i, d))
		var off := Model.invest_offer(G, i, q, int(d.div) * Model.MILLION)
		if not off.is_empty():
			yr.append(_invest_box(i, off, d, nb))
		if not yr.is_empty():
			form.append(card([L("연말 결산 결정", 23, ACCENT, true)] + yr, ACCENT, 6))
	if Model.DIV_ANY_Q and Model.div_q(q):
		form.append(_div_box(i, d))
	# 대출
	var debt: int = st.loan + st.emg
	var can_borrow := maxi(0, (Model.LOAN_MAX - debt) / Model.MILLION)
	var can_repay := ceili(float(debt) / Model.MILLION)
	var loan_l := L(_loan_text(d.loan), 20, INK, true)
	var loan_items: Array = [row([L("대출", 22, INK, true), spacer(), L("지금 빌린 돈 %s · 한도 5,000만 원" % man(debt), 17, SOFT)])]
	if can_borrow + can_repay > 0:
		loan_items.append(row([slider(-can_repay, can_borrow, 1, clampi(d.loan, -can_repay, can_borrow), func(v):
			d.loan = int(v)
			loan_l.text = _loan_text(d.loan)
			Game.save()
			_refresh_preview(i), 460), loan_l]))
	form.append(col(loan_items, 4))
	# 만들 개수
	var cap: int = pv.cap
	if d.make > cap:
		d.make = cap
	var expect := Model.rint(Model.BASE * cond.season * cond.econ)
	if choice_ev == "order" and d.choice == 1:
		expect += Model.ORDER_N
	var make_l := L(fmt(d.make) + "개", 26, INK, true)
	make_l.custom_minimum_size.x = 130
	var make_s := slider(0, cap, 100, d.make, func(v):
		d.make = int(v)
		make_l.text = fmt(d.make) + "개"
		Game.save()
		_refresh_preview(i), 460)
	sale_l = L("", 19, INK, true)
	var ovens_now: int = st.ovens + d.buy + (1 if (Model.year_end(q) and d.branch and st.branch < Model.BRANCH_GROWS.size()) else 0)
	form.append(col([row([L("만들 빵 개수", 22, INK, true), spacer(),
		L("최대 %s개 = 오븐 %d대 × %s 과 직원 %d명 × %s 중 작은 쪽" % [fmt(cap), ovens_now, "18,000 (연장 가동)" if pv.ot > 0 else "9,000", d.workers,
			fmt(floori(Model.WORKER_CAP * (Model.STRIKE if (st.strike > 0 or (choice_ev == "wage" and d.choice == 2)) else 1.0) * (1.0 + pv.ot / 100.0)))], 16, SOFT)]),
		row([make_s, make_l]),
		sale_l,
		P("참고: 2,000원에 파는 보통 빵집 한 곳이 이번 계절에 파는 양은 약 %s개입니다%s. 남은 빵은 절반만 냉동 반죽으로 남고 나머지는 버립니다%s." % [
			fmt(expect), " (단체 주문 1,500개 포함)" if expect > Model.rint(Model.BASE * cond.season * cond.econ) else "",
			" (버리는 빵 한 개에 처리비 %s원)" % fmt(Model.DISPOSAL) if Model.DISPOSAL > 0 else ""], 16, SOFT)], 4))
	preview_box = VBoxContainer.new()
	form.append(preview_box)
	var right := card([col(form, 16)])
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	content.add_child(row([left, right], 18))
	_refresh_preview(i)
	if Game.S.fs > 0 and st.hist.size() > 0:
		bottom.add_child(B("← 장부 다시 보기", func():
			Game.S.phase = "review"
			Game.save()
			render()))
	bottom.add_child(spacer())
	bottom.add_child(B("결정 완료 → 다음 차례", func(): _confirm_decision(i), "primary"))


## 금액 조절바 + 권장값 단추 + 효과 설명. key: mat, promo, rd
func amount_box(i: int, key: String, title: String, lo: int, hi: int, step: int, presets: Array) -> VBoxContainer:
	var d: Dictionary = Game.S.drafts[i]
	var val_l := L(_amount_text(key, d[key]), 24, INK, true)
	val_l.custom_minimum_size.x = 150
	var eff := P(_amount_effect(i, key), 16, SOFT)
	var s := slider(lo, hi, step, clampi(d[key], lo, hi), func(v):
		d[key] = int(v)
		val_l.text = _amount_text(key, d[key])
		eff.text = _amount_effect(i, key)
		Game.save()
		_refresh_preview(i), 460)
	var btns := []
	for p in presets:
		var v: int = p[0]
		var b := B(p[1], func():
			d[key] = v
			_changed())
		b.custom_minimum_size.y = 38
		b.add_theme_font_size_override("font_size", 17)
		if d[key] == v:
			b.add_theme_stylebox_override("normal", _sb(ACCENT_SOFT, ACCENT, 2))
		btns.append(b)
	return col([L(title, 22, INK, true), row([s, val_l]), flow(btns, 6), eff], 4)


func _amount_text(key: String, v: int) -> String:
	if key == "mat":
		return won(v)
	return man(v)


func _amount_effect(i: int, key: String) -> String:
	var st: Dictionary = Game.S.g.shops[i]
	var d: Dictionary = Game.S.drafts[i]
	if key == "mat":
		return "손님 인기 ×%.2f (보통 600원이 ×1.00). 싼 재료는 손님이 덜 좋아하고, 비쌀수록 좋아지는 정도가 줄어듭니다." % Model.mat_pop(d.mat)
	if key == "promo":
		var lv := Model.promo_level(d.promo)
		var b: float = Model.BRAND_KEEP * st.b + lv
		return "이번 분기 홍보 세기 %.1f단계 → 인지도로 손님 인기 ×%.2f (지난 홍보의 60%%가 남은 몫 포함). 많이 쓸수록 효과가 덜 늘어납니다: 한 단계 더 올리려면 돈이 두 배쯤 듭니다. 섬의 빵집들이 모두 인기가 높으면 빵을 찾는 손님도 조금 늘어납니다." % [lv, 1 + Model.BRAND_EFF * b]
	# 연구개발
	var saved: int = st.rd
	if d.rd <= 0:
		return "개발을 쉽니다. 모은 개발비 %s / %s (모은 돈은 남아 있습니다)." % [man(saved), man(Model.rd_goal(st.menus))]
	var goal: int = Model.rd_goal(st.menus)
	var n := maxi(1, ceili(float(goal - saved) / d.rd))
	var gain: float = Model.menu_pop(st.menus + 1) / Model.menu_pop(st.menus)
	return "개발비가 %s 모이면 %d번째 새 메뉴 결과가 나옵니다 (성공 70%%, 성공하면 인기 ×%.2f). 메뉴가 늘수록 목표는 커지고 효과는 줄어듭니다. 지금 %s 모음 → 이대로면 %d분기 뒤 결과." % [man(goal), st.menus + 1, gain, man(saved), n]


## 배당 칸: 배당 = 주인 몫의 월급. 최저 배당 이상 (모은 이익 안에서)
func _div_box(i: int, d: Dictionary) -> VBoxContainer:
	var st: Dictionary = Game.S.g.shops[i]
	var need := 0
	var max_div := maxi(0, st.retained) / Model.MILLION
	d.div = clampi(int(d.div), 0, max_div)
	var owner: float = st.get("owner", 1.0)
	var items: Array = [row([L("배당 (이익 나누기)", 22, INK, true), spacer(), L("주인이 받은 돈: 대표 급여 %s + 배당 %s" % [man(st.get("cum_pay", 0)), man(st.get("cum_own_div", st.cum_div))], 16, SOFT)]),
		row([stepper(d.div, need, max_div, func(v):
			d.div = v
			_changed(), man(d.div * Model.MILLION)), P("모은 이익 %s 안에서 100만 원 단위로. 이익이 없으면 배당할 수 없습니다 (빌린 돈으로도 안 됨)." % man(st.retained), 16, SOFT)])]
	var note := ("대표 급여 %s은(는) 비용으로 따로 나갑니다. " % man(Model.OWNER_PAY) if Model.OWNER_PAY > 0 else "") + "배당은 이익이 남았을 때 주인에게 주는 보너스입니다. 회사 현금이 주인 주머니로 갑니다. 회사 돈(현금)과 주인 돈(받은 급여와 배당)은 다른 돈입니다."
	if owner < 0.999:
		note += " 투자자 지분 %.0f%%: 배당 %s 중 주인 몫은 %s입니다." % [(1.0 - owner) * 100, man(d.div * Model.MILLION), man(Model.rint(d.div * Model.MILLION * owner))]
	items.append(P(note, 16, SOFT))
	return col(items, 4)


## 연말 결산 카드 안의 투자자 제안: 우리 점수, 조건, 받기/안 받기
func _invest_box(i: int, off: Dictionary, d: Dictionary, nb: int) -> PanelContainer:
	var st: Dictionary = Game.S.g.shops[i]
	var ho := "%d호점" % (nb + 2)
	var items: Array = [L("투자자 제안 · " + ho, 22, Color("2e86c1"), true),
		P("인기: 지난 4분기 우리 판매 몫이 빵집 평균의 %.2f배 → %d점 (1.2배 이상 2점, 1.0배 이상 1점)" % [off.share, off.pop_pts], 16, INK),
		P("배당: 지금까지 번 돈 중 %.0f%%를 주인에게 나눔 (이번에 정한 배당 포함) → %d점 (30%% 이상 2점, 조금이라도 주면 1점)" % [off.payout * 100, off.div_pts], 16, INK)]
	if not off.has("stake"):
		items.append(P("합계 %d점: 투자자가 \"아직은 믿고 맡기기 어렵습니다\"라며 돌아갔습니다. 2점이 넘으면 다시 옵니다. 인기를 높이거나 배당을 해 보세요." % off.score, 17, BAD))
		return card(items, Color("2e86c1"), 4)
	var own_after: float = st.get("owner", 1.0) * (1.0 - off.stake)
	items.append(P("합계 %d점: 투자자가 %s를 대겠다고 합니다%s. 대신 지분 %.0f%%를 받습니다." % [off.score, man(off.cash),
		" (%s 값 %s + 운영자금 %s)" % [ho, man(Model.BRANCH_PRICE), man(off.cash - Model.BRANCH_PRICE)] if off.cash > Model.BRANCH_PRICE else " (%s 값 전부)" % ho, off.stake * 100], 18, INK, true))
	items.append(seg([[0, "받지 않는다"], [1, "투자 받아 %s 열기" % ho]], int(d.get("invest", 0)), func(v):
		d.invest = v
		if v == 1:
			d.branch = 0
		_changed()))
	items.append(P("받으면 투자금이 자본금으로 들어옵니다 (갚을 필요도 이자도 없음). 그 대신 앞으로의 배당 중 주인 몫이 %.0f%%로 줄어듭니다. 가게는 커지지만(베이커리 챔피언), 주인이 받는 배당은 나눠집니다(오너 챔피언)." % (own_after * 100), 16, SOFT))
	return card(items, Color("2e86c1"), 4)


func _changed() -> void:
	Game.save()
	render(true)


func _for_preview(d: Dictionary, i := -1) -> Dictionary:
	var e := d.duplicate()
	if e.choice < 0:
		e.choice = 0
	if i >= 0:
		Model.apply_team(Game.S.g, i, Game.q_next(), e)
	return e


func _loan_text(n: int) -> String:
	if n > 0:
		return "%s 빌리기" % man(n * Model.MILLION)
	if n < 0:
		return "%s 갚기" % man(-n * Model.MILLION)
	return "그대로"


## 이번 분기 나갈 돈 미리 보기
func _refresh_preview(i: int) -> void:
	if preview_box == null:
		return
	for ch in preview_box.get_children():
		preview_box.remove_child(ch)
		ch.queue_free()
	var G: Dictionary = Game.S.g
	var st: Dictionary = G.shops[i]
	var q := Game.q_next()
	var cond := Game.cond_next()
	var d: Dictionary = Game.S.drafts[i]
	var pv := Model.prepare(st, _for_preview(d, i), cond, G.gid, q, i)
	var wage: int = st.wage
	if "wage" in cond.events and pv.choice == 1:
		wage = Model.rint(st.wage * Model.WAGE_UP)
	var m: int = Model.rint(pv.mat * cond.flour) + (Model.ECO_COST if pv.eco else 0)
	var material: int = pv.make * m
	var otp := Model.ot_pay(pv.workers, wage, pv.ot_used)
	var wages: int = pv.workers * wage + otp + maxi(0, st.workers - pv.workers) * st.wage / 2
	var opay: int = pv.get("owner_pay", 0)
	var br: int = st.branch + pv.branch
	var rent: int = Model.RENT + Model.BRANCH_RENT * br
	var runs: Array = Model.oven_runs(pv.make, st.ovens + pv.buy + pv.branch)
	var energy: int = Model.energy_cost(pv.make, st.ovens + pv.buy + pv.branch)
	var promo: int = pv.promo
	var dev: int = pv.rd
	var interest: int = st.loan * cond.rate / 100 + st.emg * Model.EMG_RATE / 100
	var capex: int = pv.buy * Model.OVEN_PRICE + pv.branch * Model.BRANCH_PRICE
	var borrow: int = pv.loan * Model.MILLION if pv.loan > 0 else 0
	var repay: int = mini(-pv.loan * Model.MILLION, st.loan + st.emg) if pv.loan < 0 else 0
	var div: int = pv.div * Model.MILLION
	var ovens: int = st.ovens + pv.buy + pv.branch
	var dep: int = mini(st.book + capex, (ovens - br) * Model.OVEN_DEP + br * Model.BRANCH_DEP)
	var before: int = st.cash + st.ar + borrow - repay - div - material - wages - opay - rent - energy - promo - dev - interest - capex
	var cost: int = material + wages + opay + rent + energy + promo + dev + interest + dep
	var be := ceili(float(cost) / pv.price)
	# 다 팔았을 때 (손님에게 팔 빵 = 만든 빵 + 냉동 반죽 − 단체 주문)
	var sell_all: int = pv.avail * pv.price + pv.order * Model.ORDER_P
	var profit_all: int = sell_all - cost - st.inv * st.inv_cost
	var out_total: int = material + wages + opay + rent + energy + promo + dev + interest + capex + repay + div
	var inv_in: int = pv.get("inv_cash", 0) if pv.get("invest", 0) == 1 else 0
	before += inv_in
	var in_total: int = borrow + st.ar + inv_in
	if is_instance_valid(sale_l):
		sale_l.text = "다 팔면 매출 %s · 이익 약 %s (세금 전)" % [man(sell_all), man(profit_all)]
		sale_l.add_theme_color_override("font_color", GOOD if profit_all >= 0 else BAD)
	var lines := [
		["빵 재료비", "%s개 × %s" % [fmt(pv.make), won(m)], material],
		["인건비", "%d명" % pv.workers + (" + 연장근로 %.0f%% 수당 %s" % [pv.ot_used * 100, man(otp)] if otp > 0 else ""), wages], ["대표 급여 (주인 월급)", "", opay], ["임대료", "", rent],
		["에너지비 (가스·전기)", "오븐 %d번 켬" % runs[0] + (" + 연장 가동 %d번" % runs[1] if runs[1] > 0 else ""), energy], ["홍보비", "", promo], ["연구개발비", "", dev],
		["이자", "", interest], ["오븐·2호점 사기", "", capex], ["대출 갚기 / 배당 (주인 몫)", "", repay + div],
	]
	var rows := []
	for ln in lines:
		if ln[2] != 0:
			rows.append([ln[0], L(ln[1], 17, SOFT), "−" + man(ln[2])])
	if borrow > 0:
		rows.append(["대출 받기", "", "+" + man(borrow)])
	if st.ar > 0:
		rows.append(["지난 분기 외상 받기", "", "+" + man(st.ar)])
	if inv_in > 0:
		rows.append(["투자자 출자 받기", L("지분 %.0f%%" % (pv.inv_stake * 100), 17, SOFT), "+" + man(inv_in)])
	var items: Array = [L("이번 분기 돈 계획 (빵을 팔기 전)", 21, INK, true), table(["", "", ""], rows, [2]),
		row([L("나가는 돈 합계", 20, INK, true), spacer(), L("−" + man(out_total), 21, BAD, true)])]
	if in_total > 0:
		items.append(row([L("들어오는 돈 합계 (빵 판 돈 빼고)", 20, INK, true), spacer(), L("+" + man(in_total), 21, GOOD, true)]))
	items.append(row([L("빵을 팔기 전 현금", 21, INK, true), spacer(), L(man(before), 24, GOOD if before >= 0 else BAD, true)]))
	items.append(row([L("빵 %s개를 다 팔면 분기 말 현금" % fmt(pv.avail + pv.order), 21, INK, true), spacer(),
		L("약 " + man(before + pv.avail * pv.price), 24, GOOD if before + pv.avail * pv.price >= 0 else BAD, true)]))
	items.append(P("다 팔면 매출 %s%s, 이익 약 %s (감가상각 포함, 세금 전). 다 못 팔면 남은 빵의 절반은 버리고 처리비가 듭니다." % [
		man(pv.avail * pv.price), " + 단체 주문 %s (다음 분기에 받음)" % man(pv.order * Model.ORDER_P) if pv.order > 0 else "", man(profit_all)], 17, SOFT))
	if before < 0:
		items.append(P("팔기 전에 현금이 모자랍니다. 빵이 충분히 팔리지 않으면 은행이 긴급 대출(분기 이자 6%)을 해 줍니다.", 17, BAD))
	items.append(P("비용을 모두 되찾으려면(이익 0) 약 %s개를 %s에 팔아야 합니다. (감가상각 %s 포함, 세금 제외)" % [fmt(be), won(pv.price), man(dep)], 17, SOFT))
	if be > pv.make:
		items.append(P("만들기로 한 %s개를 다 팔아도 이번 분기는 손해입니다. 값, 만들 개수, 비용을 다시 살펴보세요." % fmt(pv.make), 17, BAD))
	preview_box.add_child(card(items, LINE, 6))


func _confirm_decision(i: int) -> void:
	var G: Dictionary = Game.S.g
	var d: Dictionary = Game.S.drafts[i]
	if d.choice < 0:
		ask("이번 분기 선택 사건에 아직 답하지 않았습니다. 위쪽 사건 카드에서 예 또는 아니오를 골라 주세요.", "확인", func(): pass)
		return
	var st: Dictionary = G.shops[i]
	var pv := Model.prepare(st, d, Game.cond_next(), G.gid, Game.q_next(), i)
	var parts := ["가격 %s" % won(pv.price), "만들기 %s개" % fmt(pv.make),
		"홍보비 %s" % man(pv.promo), "재료비 한 개 %s" % won(pv.mat), "직원 %d명" % pv.workers + (" (연장근로 %.0f%%)" % (pv.ot_used * 100) if pv.ot_used > 0 else "")]
	if pv.buy > 0:
		parts.append("오븐 +%d대" % pv.buy)
	if pv.loan != 0:
		parts.append(_loan_text(pv.loan))
	if pv.rd > 0:
		parts.append("연구개발비 %s" % man(pv.rd))
	if pv.branch:
		parts.append("%d호점 열기" % (st.branch + 2))
	if pv.div > 0:
		parts.append("배당 " + man(pv.div * Model.MILLION))
	for e in Game.cond_next().events:
		if e in Model.CHOICE:
			parts.append(EV[e].t + ": " + (EV[e].yes if d.choice == 1 else EV[e].no))
	ask("%s의 결정\n\n%s\n\n이대로 정할까요? 다음 팀 차례로 넘어갑니다." % [shop_name(i), "\n".join(parts)], "결정 완료", func():
		Game.finish_team()
		render())


# =================================================================== 게임 매니저 턴: 시뮬레이션 전
func _ready_screen() -> void:
	var G: Dictionary = Game.S.g
	var cc := CenterContainer.new()
	cc.custom_minimum_size.y = 620
	var items: Array = [L("모든 팀이 정했습니다", 48, INK, true), L("게임 매니저 턴 · %s" % q_long(Game.q_next()), 24, SOFT), turn_meter(Game.q_next()), gap(6)]
	for i in Game.S.order:
		items.append(row([L("✓", 26, GOOD, true), shop_label(i, 24)], 10))
	items.append(gap(10))
	items.append(B("분기 진행 ▶", func():
		Game.play()
		reveal = false
		_play_show(), "big"))
	var v := col(items, 10)
	cc.add_child(v)
	content.add_child(cc)
	bottom.add_child(B("← 마지막 팀 결정 고치기", func():
		Game.S.turn = G.teams - 1
		Game.S.phase = "handoff"
		Game.save()
		render()))


# =================================================================== 게임 매니저 턴: 결과
func _results() -> void:
	var G: Dictionary = Game.S.g
	var lg: Dictionary = G.log[G.log.size() - 1]
	var q: int = lg.q
	content.add_child(row([L("결과 · " + q_long(q), 40, INK, true), badge("게임 매니저 턴", INK), spacer(), turn_meter(q)]
		+ ([_hide_toggle()] if can_hide() else [])))
	content.add_child(island_view(300))
	if hid("money"):
		content.add_child(P(hidden_note(), 17, SOFT))
	# 지표
	var sold_sum := 0
	for s in lg.sold:
		sold_sum += s
	var best_sold := 0
	var best_net := 0
	for i in G.shops.size():
		if G.shops[i].hist[-1].sold > G.shops[best_sold].hist[-1].sold:
			best_sold = i
		if G.shops[i].hist[-1].income.net > G.shops[best_net].hist[-1].income.net:
			best_net = i
	var prev_avg := ""
	if G.log.size() > 1:
		var diff: int = lg.avg - G.log[G.log.size() - 2].avg
		prev_avg = "지난 분기보다 %s%s" % ["+" if diff > 0 else "", won(diff)] if diff != 0 else "지난 분기와 같음"
	var lost: int = maxi(0, lg.total - sold_sum)
	var kpis := [kpi("섬 전체 손님", fmt(lg.total) + "명", "빵을 산 손님 %s명" % fmt(sold_sum)),
		kpi("섬 평균 빵값", won(lg.avg), prev_avg)]
	if hid("sales"):
		kpis.append(kpi("빵이 없어 못 산 손님", fmt(lost) + "명", "빵이 모자란 가게에서 돌아간 손님"))
	else:
		kpis.append(kpi("가장 많이 판 곳", shop_name(best_sold), "%s개" % fmt(G.shops[best_sold].hist[-1].sold), shop_col(best_sold)))
	if not hid("money"):
		kpis.append(kpi("이번 분기 가장 많이 번 곳", shop_name(best_net), man(G.shops[best_net].hist[-1].income.net), shop_col(best_net)))
	content.add_child(row(kpis, 10))
	# 사건 결과 (빵집 형편이 드러나는 소식은 숫자를 가릴 때 뺀다)
	var notes := _result_notes(lg, hid("money"))
	if notes.size() > 0:
		var ps := []
		for n in notes:
			ps.append(P("· " + n, 19, INK))
		content.add_child(card([L("이번 분기에 생긴 일", 22, INK, true)] + ps, ACCENT, 4))
	# 손님 나누기
	var share_rows := []
	var shops_n: int = G.shops.size()
	var names := []
	if hid("sales"):
		names.append([shops_n, "섬의 빵집들이 판 빵 (모두 합쳐서)", sold_sum])
	else:
		for i in lg.sold.size():
			names.append([i, shop_name(i) if i < shops_n else "프랜차이즈", lg.sold[i]])
	for it in names:
		share_rows.append([row([swatch(shop_col(it[0])), L(it[1], 20)], 8), hbar(float(it[2]) / maxf(1.0, lg.total), shop_col(it[0]), 520),
			"%s명 (%.0f%%)" % [fmt(it[2]), 100.0 * it[2] / maxf(1.0, lg.total)]])
	share_rows.append([row([swatch(LINE), L("빵이 없어 못 산 손님", 20, SOFT)], 8), hbar(float(lost) / maxf(1.0, lg.total), Color("cfc4b5"), 520),
		"%s명 (%.0f%%)" % [fmt(lost), 100.0 * lost / maxf(1.0, lg.total)]])
	content.add_child(card([L("섬 손님은 어디로 갔나" if hid("sales") else "누가 섬 손님을 가져갔나", 22, INK, true),
		table(["", "", ""], share_rows, [2])]))
	# 빵집 비교 (가린 칸은 빼고)
	var maxn := 1.0
	var maxc := 1.0
	for s in G.shops:
		maxn = maxf(maxn, absf(s.hist[-1].income.net))
		maxc = maxf(maxc, absf(s.cum_net))
	var hs := hid("sales")
	var hm := hid("money")
	var cols := [
		["빵집", false, false, func(i): return shop_label(i)],
		["가격", hid("price"), true, func(i): return won(G.shops[i].hist[-1].price)],
		["만든 빵", hs, true, func(i): return fmt(G.shops[i].hist[-1].make)],
		["판 빵", hs, true, func(i): return fmt(G.shops[i].hist[-1].sold)],
		["남은 빵", hs, true, func(i): return fmt(maxi(0, G.shops[i].hist[-1].make + G.shops[i].hist[-1].x.inv0 - G.shops[i].hist[-1].sold - G.shops[i].hist[-1].order))],
		["매출", hm, true, func(i): return man(G.shops[i].hist[-1].income.revenue)],
		["", hm, false, func(i): return dbar(G.shops[i].hist[-1].income.net, maxn, 140)],
		["순이익", hm, true, func(i): return man(G.shops[i].hist[-1].income.net)],
		["", hm, false, func(i): return dbar(G.shops[i].cum_net, maxc, 140)],
		["누적 순이익", hm, true, func(i): return man(G.shops[i].cum_net)],
		["현금", hid("cash"), true, func(i): return man(G.shops[i].cash)],
		["빌린 돈", hid("loan"), true, func(i): return man(G.shops[i].loan + G.shops[i].emg)],
	]
	if not hid("price"):
		content.add_child(card([L("빵집 가격" if hs else "빵집 비교", 22, INK, true), ctable(cols, G.shops.size())]))
	bottom.add_child(B("↶ 이 분기 되돌리기", func():
		ask("%s 진행을 되돌릴까요? 팀들의 결정은 남아 있고, 고친 뒤 다시 진행할 수 있습니다." % q_name(q), "되돌리기", func():
			Game.undo()
			render())))
	bottom.add_child(spacer())
	var last: bool = G.q >= G.length
	bottom.add_child(B("최종 결과 ▶" if last else "다음 분기 ▶", func():
		Game.next_quarter()
		reveal = false
		render(), "primary"))


func _result_notes(lg: Dictionary, private := false) -> Array:
	var G: Dictionary = Game.S.g
	var out := []
	var cond: Dictionary = lg.cond
	# 담합은 몰래 하는 약속이라, 숫자를 가릴 때는 누가 응했는지 알리지 않는다 (들켰을 때만 알림)
	if "cartel" in cond.events and not private:
		var ms := []
		for i in lg.members:
			ms.append(shop_name(i))
		if lg.formed:
			out.append("%s이(가) 값을 같이 올리자는 약속(담합)을 했습니다. 다음 두 분기 동안 2,800원 이상만 받습니다." % ", ".join(ms))
		elif ms.size() == 1:
			out.append("담합 제안에 %s만 응해서 약속이 되지 않았습니다." % ms[0])
		else:
			out.append("모든 팀이 담합 제안을 거절했습니다.")
	if lg.caught:
		var fs := []
		for i in lg.fined:
			fs.append(shop_name(i))
		out.append("담합이 들켰습니다! %s이(가) 벌금 500만 원을 내고 4분기 동안 나쁜 소문이 납니다." % ", ".join(fs))
	for i in G.shops.size():
		var r: Dictionary = G.shops[i].hist[-1]
		if r.x.menu_result == 1:
			out.append("%s의 %d번째 새 메뉴 개발이 성공했습니다." % [shop_name(i), G.shops[i].menus])
		elif r.x.menu_result == 2:
			out.append("%s의 새 메뉴 개발이 실패했습니다." % shop_name(i))
		if private:
			if r.x.branch:
				out.append("%s이(가) %d호점을 열었습니다." % [shop_name(i), r.x.get("branches", 1) + 1])
			continue
		if r.x.emg > 0:
			out.append("%s의 현금이 모자라 은행이 긴급 대출 %s을 했습니다 (분기 이자 6%%)." % [shop_name(i), man(r.x.emg)])
		if r.x.order_short > 0:
			out.append("%s이(가) 단체 주문 빵 %s개를 못 보내 위약금을 냈습니다." % [shop_name(i), fmt(r.x.order_short)])
		if r.x.branch:
			out.append("%s이(가) %d호점을 열었습니다." % [shop_name(i), r.x.get("branches", 1) + 1])
		if r.x.get("inv_in", 0) > 0:
			out.append("%s이(가) 투자자에게서 %s을 받고 지분 %.0f%%를 내주었습니다." % [shop_name(i), man(r.x.inv_in), r.x.stake * 100])
		if r.x.div > 0:
			out.append("%s이(가) 주인에게 배당 %s을 했습니다." % [shop_name(i), man(r.x.div * Model.MILLION)])
	# 극적 효과: 경영 위기, 파산, 자본 1억 돌파 (모두 공개: 은행과 동네에 소문이 나는 일)
	for i in lg.get("bankrupt", []):
		out.append("%s이(가) 파산했습니다! 긴급 대출을 갚지 못해 은행이 가게를 맡습니다. 이 팀은 이제 차례가 없습니다." % shop_name(i))
	for i in lg.get("crisis", []):
		out.append("%s이(가) 경영 위기입니다 (%d분기째). 긴급 대출을 갚지 못하면 파산합니다." % [shop_name(i), G.shops[i].crisis])
	for i in lg.get("goal", []):
		out.append("%s의 자본(회사 가치)이 1억 원을 넘었습니다!" % shop_name(i))
	if "wage" in cond.events:
		for i in G.teams:
			if G.shops[i].hist[-1].x.choice == 2:
				out.append("%s은(는) 임금 인상을 거절해서 직원들이 덜 만들고 있습니다." % shop_name(i))
	return out


# =================================================================== 최종 결과
func _final() -> void:
	var G: Dictionary = Game.S.g
	content.add_child(row([L("최종 결과", 44, INK, true), L("판 %d · %d분기 (%d년)" % [G.gid, G.length, G.length / 4], 24, SOFT)], 16))
	# 두 가지 시상 (F1 의 드라이버 챔피언과 컨스트럭터 챔피언처럼)
	# 베이커리 챔피언: 가게가 번 돈 (누적 순이익). 오너 챔피언: 주인이 실제로 받은 배당 (주인 몫의 월급)
	var idx := range(G.shops.size())
	idx.sort_custom(func(a, b): return G.shops[a].cum_net > G.shops[b].cum_net)
	var maxc := 1.0
	for s in G.shops:
		maxc = maxf(maxc, absf(s.cum_net))
	var rows := []
	var rank := 0
	for i in idx:
		var s: Dictionary = G.shops[i]
		rank += 1
		var sc := ""
		if i < G.teams and Game.S.fs > 0:
			var p := Game.practice_score(i)
			sc = "%d / %d칸" % [p[0], p[1]] if p[1] > 0 else "-"
		rows.append([L("%d등" % rank, 24, ACCENT if rank == 1 else INK, true), shop_label_st(i, 22), dbar(s.cum_net, maxc, 120),
			man(s.cum_net), man(Model.capital(s) + s.retained), man(s.cash), man(s.loan + s.emg)]
			+ ([sc] if Game.S.fs > 0 else []))
	var head := ["", "빵집", "", "누적 순이익", "회사 자본", "현금", "빌린 돈"] + (["장부 실습"] if Game.S.fs > 0 else [])
	var oidx := range(G.teams)
	oidx.sort_custom(func(a, b): return Model.owner_got(G.shops[a]) > Model.owner_got(G.shops[b]))
	var maxo := 1.0
	for k in oidx:
		maxo = maxf(maxo, float(Model.owner_got(G.shops[k])))
	var orows := []
	rank = 0
	for i in oidx:
		var s: Dictionary = G.shops[i]
		rank += 1
		var od: int = s.get("cum_own_div", s.cum_div)
		var got := Model.owner_got(s)
		orows.append([L("%d등" % rank, 24, ACCENT if rank == 1 else INK, true), shop_label_st(i, 22), hbar(got / maxo, shop_col(i), 120),
			man(got), man(s.get("cum_pay", 0)), man(od), man(s.cum_div - od) if s.cum_div > od else "-",
			"%.0f%%" % (s.get("owner", 1.0) * 100)])
	var ohead := ["", "빵집", "", "주인이 받은 돈", "대표 급여", "배당 (주인 몫)", "투자자에게 간 배당", "주인 지분"]
	var champ := func(title: String, who: String, c: Color) -> Control:
		return col([L(title, 20, SOFT, true), L(who, 34, c, true)], 2)
	var b_win: int = idx[0]
	var o_win: int = oidx[0] if oidx.size() > 0 else -1
	content.add_child(row([
		card([champ.call("베이커리 챔피언 · 가게가 가장 많이 번 빵집", shop_name(b_win), shop_col(b_win)),
			P("누적 순이익 %s" % man(G.shops[b_win].cum_net), 18, INK)], ACCENT, 4),
		card([champ.call("오너 챔피언 · 주인이 가장 많이 받은 빵집", shop_name(o_win) if o_win >= 0 else "-", shop_col(o_win) if o_win >= 0 else INK),
			P("주인이 받은 돈 %s (대표 급여 + 배당)" % man(Model.owner_got(G.shops[o_win])) if o_win >= 0 else "", 18, INK)], Color("2e86c1"), 4),
	], 18))
	content.add_child(card([L("베이커리 챔피언 순위 · 누적 순이익 (가게 성적)", 24, INK, true), table(head, rows, [3, 4, 5, 6, 7]),
		P("가게가 번 돈입니다. 대표 급여는 비용이라 이미 빠져 있고, 배당과 투자자가 넣은 돈은 순이익과 상관없습니다.", 16, SOFT)]))
	content.add_child(card([L("오너 챔피언 순위 · 주인이 받은 돈 (대표 급여 + 배당)", 24, INK, true), table(ohead, orows, [3, 4, 5, 6, 7]),
		P("주인 주머니로 실제로 들어간 돈입니다. 대표 급여는 가게가 이익을 못 내도 받지만, 배당은 이익이 남아야 받습니다. 회사 현금은 회사 돈이라 들어가지 않습니다. 투자를 받으면 배당 중 투자자 지분만큼은 투자자에게 갑니다. 가게가 파산해도 이미 받은 배당은 주인에게 남습니다.", 16, SOFT)], Color("2e86c1"), 6))
	var series := []
	for i in G.shops.size():
		var vals := []
		var acc := 0
		for r in G.shops[i].hist:
			acc += r.income.net
			vals.append(acc)
		series.append({"name": shop_name(i), "color": shop_col(i), "vals": vals})
	var ch := LineChart.new()
	ch.series = series
	ch.custom_minimum_size = Vector2(0, 360)
	ch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lg := []
	for s in series:
		lg.append(row([swatch(s.color), L(s.name, 18)], 6))
	content.add_child(card([L("분기마다 쌓인 순이익", 24, INK, true), ch, flow(lg, 16)]))
	content.add_child(card([L("함께 생각해 보기", 24, INK, true),
		P("· 1등 빵집은 무엇이 달랐나요? 가격, 홍보, 만든 양, 투자 중에서 찾아보세요.", 20),
		P("· 현금이 많은 빵집과 이익이 많은 빵집은 같았나요? 왜 다를 수 있을까요?", 20),
		P("· 빌린 돈으로 오븐이나 2호점을 산 빵집은 그만큼 더 벌었나요?", 20),
		P("· 베이커리 챔피언과 오너 챔피언이 같은 빵집인가요? 가게에 돈을 남겨 키우는 것과 주인이 많이 받아 가는 것은 어떻게 다를까요?", 20),
		P("· 대표 급여와 배당은 무엇이 다른가요? 가게가 손해를 볼 때 둘 중 무엇을 받을 수 있나요?", 20)], ACCENT, 6))
	content.add_child(card([L("게임 매니저: 1년 더 할까요?", 24, INK, true),
		P("'1년 연장'을 누르면 지금 상태 그대로 4분기(%s ~ %s)를 더 합니다. 빵집, 현금, 빌린 돈, 지분이 모두 이어지고, 최종 결과는 연장이 끝난 뒤 다시 냅니다. 이미 일어난 사건의 효과(공장, 아파트, 금리 등)는 남고, 연장한 해에도 새 사건 카드가 나옵니다(한 해에 고르는 사건 1개와 소식 2개). 되돌릴 수 없습니다.%s" % [q_long(G.length + 1), q_long(G.length + 4),
			(" (지금까지 %d번 연장)" % G.extended if G.get("extended", 0) > 0 else "")], 18, SOFT)], ACCENT, 6))
	bottom.add_child(spacer())
	bottom.add_child(B("처음 화면으로", func(): go("title")))
	bottom.add_child(B("1년 연장 (4분기 더)", func():
		Game.extend_year()
		go("game")))
	bottom.add_child(B("새 게임 만들기", func():
		_reset_setup()
		go("setup"), "primary"))


## 꺾은선 그래프 (분기별 누적 순이익)
class LineChart extends Control:
	var series: Array = []

	func _draw() -> void:
		var f := get_theme_default_font()
		var W := size.x
		var H := size.y
		var Lm := 110.0
		var Rm := 20.0
		var Tm := 14.0
		var Bm := 34.0
		var n := 0
		var lo := 0.0
		var hi := 0.0
		for s in series:
			n = maxi(n, s.vals.size())
			for v in s.vals:
				lo = minf(lo, v)
				hi = maxf(hi, v)
		if n == 0:
			return
		if hi == lo:
			hi += 1
		var raw := (hi - lo) / 4.0
		var mag := pow(10.0, floor(log(raw) / log(10.0)))
		var stp := mag
		for m in [1.0, 2.0, 5.0, 10.0]:
			if m * mag >= raw:
				stp = m * mag
				break
		lo = floor(lo / stp) * stp
		hi = ceil(hi / stp) * stp
		var X := func(i: int) -> float: return Lm + (0.0 if n <= 1 else (W - Lm - Rm) * i / (n - 1))
		var Y := func(v: float) -> float: return Tm + (H - Tm - Bm) * (1.0 - (v - lo) / (hi - lo))
		var v := lo
		while v <= hi + stp / 2:
			var y: float = Y.call(v)
			draw_line(Vector2(Lm, y), Vector2(W - Rm, y), Color("eee4d6"), 1.0)
			var t: String = (str(roundi(v / 10000.0)) + "만") if v != 0 else "0"
			draw_string(f, Vector2(4, y + 6), t, HORIZONTAL_ALIGNMENT_RIGHT, Lm - 12, 16, Color("6b5e55"))
			v += stp
		draw_line(Vector2(Lm, Y.call(0.0)), Vector2(W - Rm, Y.call(0.0)), Color("6b5e55"), 1.5)
		for i in n:
			draw_string(f, Vector2(X.call(i) - 20, H - 8), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 16, Color("6b5e55"))
		for s in series:
			var pts := PackedVector2Array()
			for i in s.vals.size():
				pts.append(Vector2(X.call(i), Y.call(s.vals[i])))
			if pts.size() > 1:
				draw_polyline(pts, s.color, 3.0, true)
			for p in pts:
				draw_circle(p, 4.5, s.color)


# =================================================================== 분기 진행 연출 (3단계)
## "분기 진행"을 누르면 섬이 화면 가득 커지고 한 분기 장사를 보여 줍니다 (장면마다 5초, Space 로 건너뛰기).
const SCENE_T := 5.0
##  1 분기 소식과 날씨  2 홍보(열기구, 전단)  3 손님 줄(손님 그림 하나 = 500명, 빵이 모자라면 "다 팔림!")
##  4 빵집마다 들러 소식(새 메뉴, 새 가게, 위기, 파산, 1억 돌파)  5 결과 화면으로
## 숫자는 게임 매니저 화면 공개 범위(hid)를 따릅니다. 줄 길이는 누구나 볼 수 있는 모습이라 늘 보입니다.
const SHOW_PER := 500.0


func _show_wait(sec: float) -> void:
	var t := 0.0
	while t < sec and not show_skip:
		await get_tree().process_frame
		t += get_process_delta_time()


func _show_snap(fname: String) -> void:
	if show_shots != "" and not show_skip:
		await _shot(show_shots + fname)


## 이 빵집에 들를 때 보여 줄 큰 소식이 있나 (새 메뉴, 새 가게, 위기, 파산, 1억 돌파)
func _has_news(lg: Dictionary, i: int) -> bool:
	var G: Dictionary = Game.S.g
	if i >= G.teams:
		return false
	var x: Dictionary = G.shops[i].hist[-1].x
	return x.menu_result == 1 or x.branch > 0 or i in lg.get("bankrupt", []) or i in lg.get("crisis", []) or i in lg.get("goal", [])


func _show_name(i: int) -> String:
	return shop_name(i) if i < Game.S.g.shops.size() else "프랜차이즈"


func _show_caption(title: String, sub := "", c := INK) -> void:
	show_title.text = title
	show_sub.text = sub
	show_sub.visible = sub != ""
	show_top.add_theme_stylebox_override("panel", _sb(Color(c, 0.9), c, 0, 18, 34, 14))
	show_top.modulate.a = 0.0
	create_tween().tween_property(show_top, "modulate:a", 1.0, 0.3)


func _show_shop_card(i: int, lines: Array) -> void:
	for c in show_card.get_children():
		show_card.remove_child(c)
		c.queue_free()
	var items: Array = [row([swatch(shop_col(i), 30), L(_show_name(i), 42, INK, true)] + status_badges(i), 12)]
	for ln in lines:
		items.append(L(ln[0], 28, ln[1], ln[1] != INK and ln[1] != SOFT))
	show_card.add_child(col(items, 6))
	show_card.visible = true
	show_card.modulate.a = 0.0
	create_tween().tween_property(show_card, "modulate:a", 1.0, 0.25)


func _show_build() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	show_layer = Control.new()
	show_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	show_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	cl.add_child(show_layer)
	if island.get_parent():
		island.get_parent().remove_child(island)
	island.custom_minimum_size = Vector2.ZERO
	show_layer.add_child(island)
	island.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 위: 큰 제목
	var topbox := VBoxContainer.new()
	topbox.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	topbox.offset_top = 28
	topbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_layer.add_child(topbox)
	show_top = PanelContainer.new()
	show_top.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	topbox.add_child(show_top)
	show_title = L("", 54, Color.WHITE, true)
	show_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	show_sub = L("", 28, Color("fff3e0"))
	show_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	show_top.add_child(col([show_title, show_sub], 4))
	# 왼쪽 아래: 빵집 소식
	show_card = PanelContainer.new()
	show_card.add_theme_stylebox_override("panel", _sb(Color(1, 1, 1, 0.94), LINE, 2, 16, 26, 16))
	show_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	show_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	show_card.offset_left = 30
	show_card.offset_bottom = -30
	show_card.offset_top = -30
	show_card.visible = false
	show_layer.add_child(show_card)
	# 오른쪽 아래: 단추
	show_btns = HBoxContainer.new()
	show_btns.add_theme_constant_override("separation", 14)
	show_btns.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	show_btns.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	show_btns.grow_vertical = Control.GROW_DIRECTION_BEGIN
	show_btns.offset_right = -30
	show_btns.offset_left = -30
	show_btns.offset_bottom = -30
	show_btns.offset_top = -30
	show_btns.add_child(B("건너뛰기 (Space) ▶▶", func(): show_skip = true))
	show_layer.add_child(show_btns)
	show_fade = ColorRect.new()
	show_fade.color = Color("2b2420")
	show_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	show_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_layer.add_child(show_fade)
	create_tween().tween_property(show_fade, "color:a", 0.0, 0.7)


func _play_show() -> void:
	var G: Dictionary = Game.S.g
	var lg: Dictionary = G.log[G.log.size() - 1]
	var cond: Dictionary = lg.cond
	var q: int = lg.q
	showing = true
	show_skip = false
	show_done = false
	_show_build()
	island.sync(_island_infos(true))      # 매대에 이번 분기 빵을 모두 올려 두고, 팔리는 대로 줄인다
	island.town(_town_flags(cond))
	var prev: Dictionary = G.log[G.log.size() - 2].cond if G.log.size() >= 2 else {}
	var new_town := []                    # 이번 분기에 새로 생긴 아파트·공장·해변은 소식 장면에서 짠
	for k in ["housing", "factory", "tour"]:
		if cond.get(k, false) and not prev.get(k, false) and island.town_nodes.has(k):
			island.hide_new(island.town_nodes[k])
			new_town.append(island.town_nodes[k])
	island.clear_crowd()
	var econ: float = cond.econ
	island.mood("slump" if econ < 0.9 else ("boom" if econ > 1.12 else "normal"))
	var n_shops: int = mini(island.shop_pos.size(), lg.sold.size())
	var nt: int = G.shops.size()
	# 이번 분기에 새로 생긴 것은 숨겨 두었다가 차례가 오면 짠
	var new_fr: bool = cond.franchise and (G.log.size() < 2 or not G.log[G.log.size() - 2].cond.franchise)
	if new_fr and island.shop_nodes.size() > nt:
		island.hide_new(island.shop_nodes[nt])
	for i in nt:
		var st: Dictionary = G.shops[i]
		var x: Dictionary = st.hist[-1].x
		if x.branch > 0 and island.branch_nodes[i].size() > 0 and st.branch <= 3:
			island.hide_new(island.branch_nodes[i][-1])
		if x.menu_result == 1 and st.menus < island.STAND_MAX and island.menu_nodes[i].size() > 0:
			island.hide_new(island.menu_nodes[i][-1])
	island.leds_off()                  # 간판 LED 는 홍보 장면에서 켠다

	# 1. 분기 소식
	island.cam_cut(Vector3(0, 19, 17), Vector3(0, 0, -2))
	island.cam_goal(Vector3(0, 11, 12.5), Vector3(0, 1.5, -4), 0.9)
	var subs := []
	for e in cond.events:
		subs.append(EV[e].t)
	if econ > 1.12:
		subs.append("경기가 좋아 손님이 많습니다")
	elif econ < 0.9:
		subs.append("경기가 나빠 손님이 줄었습니다")
	_show_caption(q_long(q) + " 영업 시작!", " · ".join([turn_text(q)] + subs))
	if new_fr:
		island.pop(island.shop_nodes[nt], 0.9, 1.2)
	for k in new_town.size():
		island.pop(new_town[k], 0.9, 1.0 + 0.6 * k)
	await _show_wait(SCENE_T)
	await _show_snap("a_start")

	var want: Array = lg.get("want", lg.sold)
	var soldout := []
	var sum_sold := 0
	var best := 0
	var sends := []
	for i in n_shops:
		var s: int = lg.sold[i]
		sum_sold += s
		if s > lg.sold[best]:
			best = i
		var n := clampi(roundi(s / SHOW_PER), 1 if s > 0 else 0, 24)
		var lost_c: float = maxf(0.0, float(want[i]) - s)
		var out := s > 0 and lost_c > maxf(150.0, s * 0.03)
		sends.append([i, n, clampi(roundi(lost_c / SHOW_PER), 1, 8) if out else 0])
		if out:
			soldout.append(i)

	# 2. 홍보
	var promo_names := []
	for i in nt:
		if G.shops[i].hist[-1].x.promo > 0:
			promo_names.append(shop_name(i))
	if new_fr:
		promo_names.append("프랜차이즈")
	if promo_names.size() > 0:
		island.cam_goal(Vector3(0, 7.5, 9.0), Vector3(0, 3.6, -7), 1.1)
		_show_caption("홍보 시작!", "%s이(가) 홍보를 합니다" % ", ".join(promo_names), ACCENT)
		var delay := 0.3
		for i in nt:
			var lv := Model.promo_level(G.shops[i].hist[-1].x.promo)
			if lv > 0:
				if not show_skip:
					island.flyers(i, clampi(int(lv * 10), 6, 60), shop_col(i))
				island.leds_on(i, delay)
				delay += 0.35
		if new_fr and not show_skip and island.shop_pos.size() > nt:
			island.flyers(nt, 30, FR_COL)
		await _show_wait(SCENE_T)
		await _show_snap("b_promo")
	island.leds_on_all()

	# 3. 손님 줄
	for sd in sends:
		island.send_customers(sd[0], sd[1], sd[2], 1.5, 2.4)
	for i in nt:
		island.bread_to(i, _bread_left(G.shops[i]), SCENE_T * 0.6, SCENE_T * 0.3)   # 손님이 줄을 서면 빵이 줄어든다
	island.cam_goal(Vector3(0, 6.0, 10.5), Vector3(0, 1.0, -4.5), 0.8)
	_show_caption("손님이 몰려옵니다", "섬 전체 손님 %s명 · 사람 하나가 손님 %d명" % [fmt(lg.total), int(SHOW_PER)], Color("2f6f9f"))
	await _show_wait(SCENE_T * 0.32)
	await _show_snap("c_walk")
	island.cam_goal(Vector3(0, 9.5, 6.0), Vector3(0, 0.8, -6.2), 0.9)
	await _show_wait(SCENE_T * 0.28)
	if soldout.size() > 0:
		var ns := []
		for i in soldout:
			island.sign(i, "다 팔림!", BAD, 4.3)
			ns.append(_show_name(i))
		_show_caption("빵이 다 팔렸어요!", "늦게 온 손님은 그냥 돌아갑니다: " + ", ".join(ns), BAD)
	await _show_wait(SCENE_T * 0.4)
	await _show_snap("d_queue")
	show_top.visible = false

	# 4. 빵집마다 들르기
	var avg: float = float(sum_sold) / maxi(1, n_shops)
	# 팀 빵집은 모두, 컴퓨터·프랜차이즈는 줄이 가장 길거나 빵이 다 팔렸을 때만 들른다. 모두 합쳐 5초, 소식이 있는 곳은 1.5배
	var visit := []
	var weight := 0.0
	for i in n_shops:
		if i < G.teams or i == best or i in soldout:
			visit.append(i)
			weight += 1.5 if _has_news(lg, i) else 1.0
	for i in visit:
		if show_skip:
			break
		var s: int = lg.sold[i]
		var v: Array = island.shop_view(i, 10.5, 0.5, 4.6)
		island.cam_goal(v[0], v[1], 2.6)
		var lines := []
		if i == best and n_shops > 1:
			lines.append(["섬에서 가장 긴 줄!", ACCENT])
		elif s >= avg * 1.15:
			lines.append(["줄이 길어요", INK])
		elif s <= avg * 0.7:
			lines.append(["한산했어요", SOFT])
		else:
			lines.append(["손님이 꾸준히 왔어요", INK])
		if i in soldout:
			lines.append(["빵이 다 팔렸습니다. 빵이 더 있었다면 더 팔았을 거예요", BAD])
		elif i < nt and _bread_on_sale(G.shops[i]) > 0 and _bread_left(G.shops[i]) > _bread_on_sale(G.shops[i]) * 0.2:
			lines.append(["매대에 빵이 잔뜩 남았어요. 만든 만큼 돈이 들었는데…", BAD])
		var special := false
		if i < nt:
			var st: Dictionary = G.shops[i]
			var r: Dictionary = st.hist[-1]
			if not hid("sales"):
				lines.append(["판 빵 %s개 · 가격 %s" % [fmt(s), won(r.price)], INK])
			elif not hid("price"):
				lines.append(["가격 %s" % won(r.price), INK])
			if not hid("money"):
				lines.append(["이번 분기 순이익 %s" % man(r.income.net), GOOD if r.income.net >= 0 else BAD])
				if r.x.emg > 0:
					lines.append(["현금이 모자라 긴급 대출 %s" % man(r.x.emg), BAD])
			if r.x.menu_result == 1:
				lines.append(["%d번째 새 메뉴 개발 성공!" % st.menus, ACCENT])
				island.confetti(i)
				if st.menus < island.STAND_MAX and island.menu_nodes[i].size() > 0:
					island.pop(island.menu_nodes[i][-1], 0.6, 0.3)
				special = true
			elif r.x.menu_result == 2:
				lines.append(["새 메뉴 개발은 아쉽게 실패", SOFT])
			if r.x.branch > 0:
				lines.append(["%d호점 문을 열었습니다!" % (r.x.get("branches", 1) + 1), ACCENT])
				if island.branch_nodes[i].size() > 0:
					island.pop(island.branch_nodes[i][-1], 0.9, 0.4)
				island.confetti(i, 40)
				special = true
			if i in lg.get("bankrupt", []):
				lines.append(["파산했습니다. 이제 은행이 가게를 맡습니다", BAD])
				island.sign(i, "파산", BAD, 5.1)
				special = true
			elif i in lg.get("crisis", []):
				lines.append(["경영 위기 %d분기째: 긴급 대출을 갚아야 합니다" % st.crisis, BAD])
				island.sign(i, "경영 위기", Color("d68910"), 5.1, 70)
				special = true
			if i in lg.get("goal", []):
				lines.append(["자본(회사 가치) 1억 원 돌파!", GOOD])
				island.confetti(i, 90, true)
				special = true
		else:
			lines.append(["1,900원에 홍보까지 하는 큰 빵집", SOFT])
		_show_shop_card(i, lines)
		await _show_wait(SCENE_T * (1.5 if _has_news(lg, i) else 1.0) / maxf(1.0, weight))
		if special or i == 0:
			await _show_snap("e_shop%d" % i)

	# 5. 끝
	show_card.visible = false
	island.cam_goal(Vector3(0, 8.5, 9.5), Vector3(0, 2.0, -6), 1.0)
	show_top.visible = true
	_show_caption(q_long(q) + " 영업 끝", ("마지막 턴이 끝났습니다. 결과를 볼까요?" if q >= G.length else "앞으로 %d턴 남았습니다. 결과를 볼까요?" % (G.length - q)))
	for c in show_btns.get_children():
		show_btns.remove_child(c)
		c.queue_free()
	show_btns.add_child(L("Space 키로도 넘어갑니다", 20, Color.WHITE))
	show_btns.add_child(B("결과 보기 ▶", func(): show_done = true, "primary"))
	if not show_skip:
		await _show_wait(1.2)
		await _show_snap("f_end")
		while not show_done and not show_skip and show_shots == "":
			await get_tree().process_frame
	_end_show()


func _end_show() -> void:
	if show_skip:
		island.finish_crowd()
	showing = false
	var cl := show_layer.get_parent()
	render()
	cl.queue_free()

# =================================================================== 화면 찍기 (확인용)
## Godot --path . -- --shots=폴더 : 정해진 결정으로 한 판을 진행하며 화면을 PNG 로 저장하고 끝냅니다.
func _shot(fname: String) -> void:
	island.snap()
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(shots_dir.path_join(fname + ".png"))
	if ("--stop=" + fname) in OS.get_cmdline_user_args():
		get_tree().quit()
		await get_tree().create_timer(10).timeout


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	get_window().size = Vector2i(1600, 900)
	await get_tree().process_frame
	render()
	await _shot("00_title")
	setup = {"gid": 9, "length": 8, "teams": 4, "computer": 1, "fs": 1, "board": 1, "mask": Model.ALL_EVENTS | Model.POP_MASK | Model.INVEST_MASK,
		"names": Game.TEAM_NAMES.duplicate(), "opts": {"wom": true, "crisis": true, "sharp": true, "cycle": true, "owner_pay": 1000000}}
	go("setup")
	await _shot("01_setup")
	Game.new_game(9, 8, 4, 1, Model.ALL_EVENTS | Model.POP_MASK | Model.INVEST_MASK, 1, ["바다빵집", "햇살빵집", "등대빵집", "갈매기빵집"], 1, {"wom": true, "crisis": true, "sharp": true, "cycle": true, "owner_pay": 1000000})
	go("game")
	await _shot("02_brief")
	var plans := [[2000, 0, 0], [2100, 1, 0], [1800, 0, 0], [2300, 1, 1]]   # 가격, 홍보, 재료
	var shot_q := {1: true, 2: true, 5: true}
	while Game.S.phase != "final":
		var q := Game.q_next()
		Game.begin_turns()
		render()
		if q == 1:
			await _shot("03_handoff")
		for t in Game.S.order.size():
			var i := Game.team_of_turn()
			Game.start_team()
			if Game.S.phase == "review":
				var P_ := Game.practice(i)
				var rec: Dictionary = Game.S.g.shops[i].hist[-1]
				for k in Game.blanks():
					P_.vals[k] = str(Game.rec_val(rec, k)) if (t % 2 == 0 or k != "i.net") else "123"
				if t == 0 and q == 2:
					render()
					await _shot("06_review")
					P_.tries = 1
					P_.right = Game.blanks().size()
					render()
				Game.to_decide()
			var d: Dictionary = Game.S.drafts[i]
			var cond := Game.cond_next()
			d.price = plans[i][0]
			d.promo = [0, 800000, 1800000][plans[i][1]]
			d.mat = [600, 800][plans[i][2]]
			d.make = Model.rint(Model.BASE * cond.season * cond.econ * 1.1) / 100 * 100
			if i == 0:
				d.ot = 15          # 바다빵집: 연장근로로 더 만든다
			if d.choice < 0:
				d.choice = 1 if i % 2 == 0 else 2
			if i == 2 and q >= 2:
				d.rd = 1500000
				d.promo = 3500000
			if q == 2 and i == 3:
				d.buy = 1
				d.workers = 3
				d.loan = 10
			if Model.year_end(q) and i == 0:
				d.div = 2
				d.invest = 1       # 바다빵집: 배당을 하고 투자자 제안을 받는다
			if Model.year_end(q) and i == 1:
				d.branch = 1
				d.workers = 3
				d.make = mini(13500, d.make + 5000)
			if t == 0 and shot_q.has(q):
				render()
				await _shot("04_decide_q%d" % q)
				scroll.scroll_vertical = 640
				await _shot("04_decide_q%d_m" % q)
				if Model.year_end(q):
					scroll.scroll_vertical = 1150
					await _shot("04_decide_q%d_y" % q)
				scroll.scroll_vertical = 100000
				await _shot("04_decide_q%d_b" % q)
			Game.finish_team()
		render()
		if q == 1:
			await _shot("05_ready")
		Game.play()
		reveal = q == 2
		if q == 1 or q == 5:
			show_shots = "10_show_q%d_" % q
			Engine.time_scale = 3.0
			await _play_show()
			Engine.time_scale = 1.0
			show_shots = ""
		else:
			render()
		if shot_q.has(q):
			await _shot("07_results_q%d" % q)
		Game.next_quarter()
		if q == 4:
			render()
			await _shot("08_brief_q5")
	render()
	await _shot("09_final")
	await get_tree().process_frame
	scroll.scroll_vertical = 100000
	await _shot("09_final_b")
	# 1년 연장: 브리핑을 찍고, 연장한 4분기를 모형으로 끝까지 돌려 본다. 그 뒤 원래 상태로 되돌린다
	var keep: Dictionary = Game.S.duplicate(true)
	Game.extend_year()
	render()
	await _shot("13_extend_brief")
	for k in 4:
		var ds := []
		for i in Game.S.g.teams:
			ds.append(Model.default_decision())
		Model.play_quarter(Game.S.g, ds)
	print("연장 끝: %d분기, 사건 일정 길이 %d" % [Game.S.g.q, Model.ev_len(Game.S.g)])
	Game.S = keep
	render()	# 가까이: 메뉴 진열대와 간판 LED (등대빵집은 연구개발과 홍보를 많이 했다)
	Game.S.g.shops[2].menus = 7
	Game.S.g.shops[2].hist[-1].x.promo = 6000000
	go("title")
	screen = "game"
	island.sync(_island_infos())
	var v: Array = island.shop_view(2, 6.0, 0.25, 2.2)
	island.cam_goal(v[0], v[1])
	await _shot("11_closeup")
	# 인구 사건 세 개가 모두 일어난 섬 (해변 관광객, 언덕 위 아파트와 공장)
	island.town({"tour": true, "factory": true, "housing": true})
	island.cam_cut(Vector3(2, 7, 4), Vector3(9, 0, 11.5))
	await _shot("12_town")
	screen = "title"
	reveal = true
	go("title")
	await get_tree().process_frame
	get_tree().quit()
