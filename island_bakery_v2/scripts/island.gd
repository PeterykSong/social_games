## 섬마을 빵집 2: 3D 섬 (2단계).
## 그림 파일 없이 코드로 만든 캐주얼한 섬입니다. main.gd 가 하나를 만들어 두고, 화면마다 붙였다 뗐다 합니다.
## sync(infos): 빵집마다 상태를 모습에 반영합니다.
##   오븐 수 = 굴뚝 수 (빵을 만들었으면 연기), 2·3·4호점 = 뒤에 작은 가게 (이름 옆에 가게 수),
##   메뉴 = 가게 앞 매대 수 (메뉴 하나에 매대 하나), 매대 위 빵 = 남은 빵 (연출 중에는 만든 빵이 팔리며 줄어듦), 홍보 = 간판 테두리 LED (돈을 많이 쓸수록 빠르고 화려하게, 지붕까지),
##   좋은 재료 = 문 옆 밀 다발, 친환경 = 화분.
## focus(i): 그 빵집 쪽으로 카메라가 다가갑니다. -1 이면 섬 전체.
## 분기 진행 연출(3단계): cam_goal 로 카메라를 움직이고, send_customers 로 손님 줄, sign 으로 팻말,
##   confetti·flyers 로 색종이와 전단, hide_new·pop 으로 새로 생긴 것을 짠 하고 보여 줍니다.
extends SubViewportContainer

const G := 0.65                  # 풀밭 높이
const ARC_R := 8.5               # 빵집이 늘어선 반지름
const ARC_STEP := deg_to_rad(20.0)

var vp: SubViewport
var world: Node3D
var cam: Camera3D
var shops_root: Node3D
var font: Font
var t := 0.0
var focus_i := -1
var shop_pos := []               # 빵집 자리
var smoke := []                  # [연기 공, 굴뚝 위 자리, 위상]
var bobs := []                   # [노드, 기준 높이, 위상, 폭]
var clouds := []
var boat: Node3D
var cam_pos := Vector3(0, 5.5, 5)
var cam_look := Vector3(0, 1.4, -6)
var sig := ""
var mats := {}
# 연출용
var env: Environment
var sun: DirectionalLight3D
var cam_manual := false
var cam_speed := 2.2
var shop_nodes := []             # 빵집 노드 (sync 순서)
var branch_nodes := []           # 빵집마다 새 가게 노드들
var menu_nodes := []             # 빵집마다 매대 (메뉴 하나에 하나, 0번은 기본 빵)
var bread_nodes := []            # 빵집마다 매대 위 빵 (위에서부터 사라지도록 쌓은 순서)
var bread_anim := []             # 빵집마다 [보이는 개수, 목표 개수, 초당 줄어드는 개수, 기다림]
var leds := []                   # 빵집마다 LED {mats, tier, on_t, cols}
var crowd_root: Node3D
var walkers := []                # 손님 {n, body, path, speed, delay, wait, pause_left, leave, face}
var bits := []                   # 색종이·전단 [노드, 속도, 남은 시간, 공기 저항, 회전]
var pops := []                   # 짠 나타나기 [노드, 기다림, 걸리는 시간, 지난 시간, 목표 크기]
var _body_mesh: CapsuleMesh
var _head_mesh: SphereMesh
var _bit_mesh: BoxMesh



func setup(f: Font) -> void:
	font = f
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vp)
	world = Node3D.new()
	vp.add_child(world)
	_environment()
	_island()
	shops_root = Node3D.new()
	world.add_child(shops_root)
	crowd_root = Node3D.new()
	world.add_child(crowd_root)
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 72
	world.add_child(cam)
	cam.position = cam_pos
	cam.look_at_from_position(cam_pos, cam_look)


# ------------------------------------------------------------------ 도우미
func mat(c: Color, rough := 0.9, emit := 0.0) -> StandardMaterial3D:
	var key := "%s/%s/%s" % [c.to_html(), rough, emit]
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emit > 0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	mats[key] = m
	return m


func mesh(parent: Node3D, m: Mesh, c: Color, pos: Vector3, rot := Vector3.ZERO, rough := 0.9, emit := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(c, rough, emit)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func box(parent: Node3D, size: Vector3, c: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return mesh(parent, b, c, pos, rot)


func cyl(parent: Node3D, r_top: float, r_bot: float, h: float, c: Color, pos: Vector3, rot := Vector3.ZERO, seg := 24) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return mesh(parent, m, c, pos, rot)


func ball(parent: Node3D, r: float, c: Color, pos: Vector3, scale_v := Vector3.ONE, emit := 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	m.radial_segments = 20
	m.rings = 10
	var mi := mesh(parent, m, c, pos, Vector3.ZERO, 0.9, emit)
	mi.scale = scale_v
	return mi


var _blob_mat: StandardMaterial3D


## 물체 밑의 옅은 그림자. 해가 비치는 반대쪽으로 조금 밀어 둔다
func blob(parent: Node3D, r: float, pos: Vector3, stretch_v := Vector3(1, 1, 1)) -> void:
	if _blob_mat == null:
		_blob_mat = StandardMaterial3D.new()
		_blob_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blob_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blob_mat.albedo_color = Color(0.15, 0.2, 0.1, 0.28)
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 0.01
	m.radial_segments = 24
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _blob_mat
	mi.position = pos + Vector3(0.35, 0.015, 0.35)
	mi.scale = stretch_v
	parent.add_child(mi)


func label(parent: Node3D, text: String, size: int, c: Color, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = size
	l.pixel_size = 0.0065
	l.modulate = c
	l.outline_size = 16
	l.outline_modulate = Color.WHITE
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	l.position = pos
	parent.add_child(l)
	return l


# ------------------------------------------------------------------ 하늘, 바다, 섬
func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("bfe6f5")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff3e0")
	env.ambient_light_energy = 0.5
	env.fog_enabled = true
	env.fog_light_color = Color("cfeaf5")
	env.fog_density = 0.006
	# LED 가 은은하게 번지도록 (밝은 것만)
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	self.env = env
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-52), deg_to_rad(-35), 0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 0.95
	# 호환 렌더러(4.8)에서 해 그림자를 켜면 주변광이 몇 배로 더해져 하얗게 뜬다.
	# 그래서 실시간 그림자 대신 물체 밑에 옅은 둥근 그림자(blob)를 깐다
	sun.shadow_enabled = false
	world.add_child(sun)
	self.sun = sun


const SEA_SHADER := """
shader_type spatial;
uniform vec3 deep : source_color = vec3(0.12, 0.50, 0.72);
uniform vec3 shallow : source_color = vec3(0.36, 0.80, 0.84);
varying vec3 wp;
void vertex() {
	float w = sin(VERTEX.x * 0.35 + TIME * 1.1) * 0.10 + cos(VERTEX.z * 0.28 + TIME * 0.8) * 0.10;
	VERTEX.y += w;
	wp = VERTEX;
}
void fragment() {
	float d = length(wp.xz);
	vec3 c = mix(shallow, deep, smoothstep(15.0, 32.0, d));
	float foam = 1.0 - smoothstep(0.0, 0.9, abs(d - 15.6 - 0.25 * sin(TIME * 1.5 + wp.x)));
	ALBEDO = mix(c, vec3(1.0), foam * 0.75);
	ROUGHNESS = 0.25;
	SPECULAR = 0.6;
}
"""


func _island() -> void:
	var sea := PlaneMesh.new()
	sea.size = Vector2(220, 220)
	sea.subdivide_width = 110
	sea.subdivide_depth = 110
	var sh := Shader.new()
	sh.code = SEA_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var sea_i := MeshInstance3D.new()
	sea_i.mesh = sea
	sea_i.material_override = sm
	world.add_child(sea_i)
	# 모래와 풀밭
	cyl(world, 15.2, 16.4, 1.2, Color("f1d9a5"), Vector3(0, -0.3, 0), Vector3.ZERO, 48)
	cyl(world, 13.2, 13.7, 0.6, Color("8cc26b"), Vector3(0, G - 0.3, 0), Vector3.ZERO, 48)
	# 광장
	cyl(world, 5.2, 5.2, 0.06, Color("e9dcc6"), Vector3(0, G + 0.02, 0), Vector3.ZERO, 40)
	cyl(world, 1.0, 1.1, 0.5, Color("d8c7aa"), Vector3(0, G + 0.25, 0))
	cyl(world, 0.8, 0.8, 0.1, Color("7cc4e4"), Vector3(0, G + 0.5, 0))   # 분수
	# 광장에서 부두로 가는 길
	box(world, Vector3(2.0, 0.05, 9), Color("e9dcc6"), Vector3(0, G + 0.02, 9.5))
	# 언덕
	ball(world, 4.0, Color("7fb862"), Vector3(-9.5, G - 1.2, -8.5), Vector3(1.0, 0.55, 0.8))
	ball(world, 3.2, Color("86bf68"), Vector3(9.0, G - 1.0, -9.5), Vector3(1.0, 0.6, 0.9))
	_lighthouse(Vector3(11.6, G, 1.5))
	for p in [Vector3(-12, 0, 4), Vector3(-11, 0, 8), Vector3(-6.5, 0, 12), Vector3(6.8, 0, 11.6), Vector3(10.2, 0, 7.5),
			Vector3(-12.3, 0, -3), Vector3(4.5, 0, -12.5), Vector3(-4, 0, -12.6)]:
		_palm(p + Vector3(0, G, 0), p.x * 0.7 + p.z)
	for h in [[Vector3(-8.2, G, 5.2), Color("f4a6a6")], [Vector3(-5.2, G, 7.8), Color("9fc9f0")],
			[Vector3(6.5, G, 6.2), Color("f6d27a")], [Vector3(4.2, G, 8.6), Color("c3a6f0")]]:
		_house(h[0], h[1])
	_harbor()
	for k in 6:
		var cl := Node3D.new()
		cl.position = Vector3(-40 + k * 16, 11 + (k % 3) * 1.5, -30 + (k % 2) * 8)
		for j in 3:
			ball(cl, 1.6 - j * 0.3, Color.WHITE, Vector3(j * 1.6 - 1.6, 0.2 * (j % 2), 0), Vector3(1.2, 0.7, 1.0), 0.5)
		world.add_child(cl)
		clouds.append(cl)


func _lighthouse(p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	world.add_child(n)
	blob(n, 1.1, Vector3.ZERO)
	for k in 5:
		cyl(n, 0.8 - (k + 1) * 0.07, 0.8 - k * 0.07, 1.0, Color.WHITE if k % 2 == 0 else Color("d9483b"), Vector3(0, 0.5 + k, 0))
	cyl(n, 0.62, 0.62, 0.15, Color("3d3d3d"), Vector3(0, 5.05, 0))
	ball(n, 0.38, Color("ffd85a"), Vector3(0, 5.45, 0), Vector3.ONE, 2.0)
	cyl(n, 0.0, 0.6, 0.6, Color("d9483b"), Vector3(0, 6.0, 0))


func _palm(p: Vector3, seed_v: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = seed_v
	world.add_child(n)
	blob(n, 0.9, Vector3(0.4, 0, 0))
	var lean := 0.18
	cyl(n, 0.12, 0.18, 2.6, Color("9b7653"), Vector3(0.22, 1.3, 0), Vector3(0, 0, -lean))
	var top := Vector3(0.45, 2.6, 0)
	for k in 6:
		var a := k * TAU / 6
		var leaf := box(n, Vector3(1.7, 0.06, 0.45), Color("4f9f45"), top + Vector3(cos(a) * 0.7, -0.15, sin(a) * 0.7),
			Vector3(0, -a, -0.35))
		leaf.rotation_order = EULER_ORDER_YXZ
	ball(n, 0.22, Color("6b4f2f"), top + Vector3(0, -0.15, 0))


func _house(p: Vector3, roof: Color) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = atan2(-p.x, -p.z)
	world.add_child(n)
	blob(n, 1.0, Vector3.ZERO)
	box(n, Vector3(1.4, 1.1, 1.2), Color("fbf5ea"), Vector3(0, 0.55, 0))
	var pm := PrismMesh.new()
	pm.size = Vector3(1.4, 0.7, 1.7)
	mesh(n, pm, roof, Vector3(0, 1.45, 0), Vector3(0, PI / 2, 0))
	box(n, Vector3(0.35, 0.6, 0.05), Color("8a6a4c"), Vector3(0, 0.3, 0.62))


func _harbor() -> void:
	box(world, Vector3(1.6, 0.2, 7), Color("b08a63"), Vector3(-4.5, 0.55, 17.0))
	for z in [14.0, 16.5, 19.0]:
		for x in [-5.2, -3.8]:
			cyl(world, 0.12, 0.12, 1.4, Color("8a6a4c"), Vector3(x, 0.0, z))
	boat = Node3D.new()
	boat.position = Vector3(-2.2, 0.25, 18.5)
	boat.rotation.y = 0.3
	world.add_child(boat)
	box(boat, Vector3(1.4, 0.5, 3.2), Color("e2574c"), Vector3(0, 0, 0))
	box(boat, Vector3(1.2, 0.1, 3.0), Color("f3e3c3"), Vector3(0, 0.26, 0))
	box(boat, Vector3(0.9, 0.7, 1.0), Color.WHITE, Vector3(0, 0.65, -0.4))
	cyl(boat, 0.05, 0.05, 2.4, Color("8a6a4c"), Vector3(0, 1.4, 0.6))
	bobs.append([boat, boat.position.y, 0.0, 0.12])


# ------------------------------------------------------------------ 인구 사건: 아파트, 공장, 해변 관광객
var town_root: Node3D
var town_sig := ""
var town_nodes := {}
var town_smoke := []      # 공장 굴뚝 연기 (빵집을 다시 지어도 남는다)

## f: {tour, factory, housing}. 바뀐 것만 다시 짓는다
func town(f: Dictionary) -> void:
	var s := JSON.stringify(f, "", true)
	if s == town_sig:
		return
	town_sig = s
	if town_root == null:
		town_root = Node3D.new()
		world.add_child(town_root)
	for c in town_root.get_children():
		town_root.remove_child(c)
		c.queue_free()
	town_nodes.clear()
	smoke = smoke.filter(func(e): return not (e in town_smoke))
	town_smoke.clear()
	if f.get("housing", false):
		town_nodes["housing"] = _apartments()
	if f.get("factory", false):
		town_nodes["factory"] = _factory()
	if f.get("tour", false):
		town_nodes["tour"] = _beach()


func _apartments() -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(-9.6, 1.45, -8.6)          # 왼쪽 뒤 언덕 위
	n.rotation.y = atan2(-n.position.x, -n.position.z)
	town_root.add_child(n)
	blob(n, 2.2, Vector3.ZERO, Vector3(1.4, 1, 1))
	var cols := [Color("f3efe6"), Color("e8eef5")]
	for k in 2:
		var x := -1.0 + k * 2.0
		var hgt := 3.6 + k * 0.8
		box(n, Vector3(1.5, hgt, 1.3), cols[k], Vector3(x, hgt / 2, 0))
		box(n, Vector3(1.6, 0.12, 1.4), Color("8aa2b8"), Vector3(x, hgt + 0.06, 0))
		for fl in int(hgt / 0.7):
			for w in 3:
				box(n, Vector3(0.28, 0.3, 0.04), Color("ffe9a8") if (fl + w + k) % 3 == 0 else Color("7fa3c4"),
					Vector3(x - 0.45 + w * 0.45, 0.5 + fl * 0.7, 0.66))
	label(n, "새 아파트", 56, Color("33566f"), Vector3(0, 5.4, 0))
	return n


func _factory() -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(9.0, 1.4, -9.6)            # 오른쪽 뒤 언덕 위
	n.rotation.y = atan2(-n.position.x, -n.position.z)
	town_root.add_child(n)
	blob(n, 2.0, Vector3.ZERO, Vector3(1.3, 1, 1))
	box(n, Vector3(2.8, 1.4, 1.8), Color("c9ccd1"), Vector3(0, 0.7, 0))
	for k in 3:      # 톱니 지붕
		var pm := PrismMesh.new()
		pm.size = Vector3(0.93, 0.5, 1.8)
		mesh(n, pm, Color("6f8fa8"), Vector3(-0.93 + k * 0.93, 1.65, 0))
	box(n, Vector3(0.7, 0.8, 0.05), Color("5b6470"), Vector3(0.6, 0.4, 0.92))
	cyl(n, 0.2, 0.26, 3.0, Color("b0553f"), Vector3(-1.0, 1.5 + 0.9, -0.5))
	var top := Vector3(-1.0, 4.0, -0.5)
	for j in 3:
		var puff := ball(n, 0.22, Color("e6e6e6"), top)
		town_smoke.append([puff, top, j / 3.0])
		smoke.append(town_smoke[-1])
	label(n, "공장", 56, Color("3d4752"), Vector3(0.6, 2.6, 0))
	return n


func _beach() -> Node3D:
	var n := Node3D.new()
	town_root.add_child(n)
	var stripes := [Color("e2574c"), Color("3a9bd9"), Color("f2c14e"), Color("5cb85c"), Color("c86fd6")]
	for k in 7:
		var a := deg_to_rad(18.0 + k * 9.0)
		var p := Vector3(14.3 * sin(a), 0.3, 14.3 * cos(a))
		var u := Node3D.new()
		u.position = p
		n.add_child(u)
		cyl(u, 0.04, 0.04, 1.5, Color("f5f5f5"), Vector3(0, 0.75, 0))
		cyl(u, 0.02, 0.75, 0.35, stripes[k % stripes.size()], Vector3(0, 1.55, 0), Vector3(0.12, 0, 0.08), 10)
		box(u, Vector3(0.5, 0.03, 1.0), stripes[(k + 2) % stripes.size()], Vector3(0.5, 0.02, 0.2), Vector3(0, a, 0))
		var who: Node3D = _person().n
		crowd_root.remove_child(who)       # 줄 서는 손님이 아니라 해변 관광객
		who.position = p + Vector3(-0.5, 0, 0.3)
		who.rotation.y = randf() * TAU
		n.add_child(who)
	var sg := label(n, "관광객 환영!", 64, Color("c0392b"), Vector3(9.6, 2.6, 10.4))
	sg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return n


# ------------------------------------------------------------------ 빵집
## infos: [{name, col, kind: team/comp/fr, ovens, branch, menus, promo(단계), good, eco, smoke}]
func sync(infos: Array) -> void:
	var s := JSON.stringify(infos, "", true, true)
	if s == sig:
		return
	sig = s
	for c in shops_root.get_children():
		shops_root.remove_child(c)
		c.queue_free()
	smoke = town_smoke.duplicate()
	bobs = bobs.filter(func(b): return b[0] == boat)
	shop_pos.clear()
	shop_nodes.clear()
	branch_nodes.clear()
	menu_nodes.clear()
	bread_nodes.clear()
	bread_anim.clear()
	leds.clear()
	var n := infos.size()
	for k in n:
		var a := (k - (n - 1) / 2.0) * ARC_STEP
		var p := Vector3(ARC_R * sin(a), G, -ARC_R * cos(a))
		shop_pos.append(p)
		var b := Node3D.new()
		b.position = p
		b.rotation.y = atan2(-p.x, -p.z)
		shops_root.add_child(b)
		shop_nodes.append(b)
		branch_nodes.append([])
		menu_nodes.append([])
		bread_nodes.append([])
		bread_anim.append([0, 0, 0.0, 0.0])
		leds.append(null)
		if infos[k].kind == "fr":
			_franchise(b, infos[k])
		else:
			_bakery(b, infos[k])


func _bakery(n: Node3D, f: Dictionary) -> void:
	var c: Color = f.col
	if f.get("broke", false):
		c = Color("9a9a9a")           # 파산: 은행이 맡은 가게는 회색 지붕
	_shop_body(n, c, 1.0)
	# 굴뚝 = 오븐
	var ov: int = clampi(f.ovens, 1, 6)
	for k in ov:
		var x := 0.0 if ov == 1 else -0.8 + k * 1.6 / (ov - 1)
		var top := Vector3(x, 2.55, -0.45)
		box(n, Vector3(0.24, 0.7, 0.24), Color("a0553c"), top - Vector3(0, 0.35, 0))
		if f.smoke:
			for j in 3:
				var puff := ball(n, 0.16, Color("f2f2f2"), top)
				smoke.append([puff, top, j / 3.0 + k * 0.13])
	# 투자자 깃발 (투자를 받은 빵집): 가게 옆 파란 깃발
	if f.get("inv", false):
		cyl(n, 0.04, 0.04, 2.6, Color("dcdcdc"), Vector3(1.55, 1.3, 0.6))
		box(n, Vector3(0.7, 0.42, 0.03), Color("2e86c1"), Vector3(1.92, 2.35, 0.6))
		label(n, "투자", 40, Color("2e86c1"), Vector3(1.9, 2.85, 0.6))
	# 2호점
	# 새 가게(2·3·4호점) = 뒤에 작은 가게
	var spots := [Vector3(0.95, 0, -2.8), Vector3(-0.95, 0, -2.8), Vector3(0.0, 0, -4.1)]
	for k in mini(int(f.branch), spots.size()):
		var b2 := Node3D.new()
		b2.position = spots[k]
		b2.scale = Vector3.ONE * 0.6
		n.add_child(b2)
		branch_nodes[-1].append(b2)
		_shop_body(b2, c, 0.6)
		box(b2, Vector3(0.24, 0.7, 0.24), Color("a0553c"), Vector3(0, 2.2, -0.45))
	# 간판과 홍보 = 간판 테두리 LED (홍보비를 많이 쓸수록 화려하게)
	_signboard(n, c, f.promo)
	# 메뉴 = 문 양옆 진열대의 빵 (기본 빵 + 새 메뉴마다 한 가지)
	_stands(n, f.menus, f.get("bread_max", 0), f.get("bread", 0))
	# 좋은 재료 = 문 옆 밀 다발
	if f.good:
		for k in 5:
			cyl(n, 0.025, 0.025, 0.8, Color("e8b84a"), Vector3(-0.42 + (k - 2) * 0.05, 0.55, 1.0), Vector3(0, 0, (k - 2) * 0.12))
		ball(n, 0.12, Color("e8b84a"), Vector3(-0.42, 0.95, 1.0), Vector3(1.6, 1.0, 1.0))
	# 친환경 = 가게 앞 모서리 화분
	if f.eco:
		for x in [-1.32, 1.32]:
			cyl(n, 0.16, 0.12, 0.25, Color("c0703f"), Vector3(x, 0.28, 0.98))
			ball(n, 0.26, Color("3f9b4a"), Vector3(x, 0.58, 0.98))
	# 자본 1억 돌파 = 지붕 위 금빛 왕관
	if f.get("goal", false):
		var cr := Node3D.new()
		cr.position = Vector3(0, 2.75, 0)
		n.add_child(cr)
		cyl(cr, 0.32, 0.28, 0.22, Color("f2c230"), Vector3.ZERO).material_override = mat(Color("f2c230"), 0.3, 0.3)
		for k in 5:
			var a := k * TAU / 5
			ball(cr, 0.07, Color("ffe066"), Vector3(cos(a) * 0.3, 0.17, sin(a) * 0.3), Vector3.ONE, 0.4)
		bobs.append([cr, cr.position.y, 0.0, 0.06])
	label(n, f.name + ("" if int(f.branch) == 0 else " (%d곳)" % (int(f.branch) + 1)), 64, c, Vector3(0, 3.1, 0.4))


func _shop_body(n: Node3D, c: Color, _s: float) -> void:
	blob(n, 1.6, Vector3.ZERO, Vector3(1.0, 1, 0.9))
	box(n, Vector3(2.5, 0.15, 2.1), Color("cbbda5"), Vector3(0, 0.075, 0))
	box(n, Vector3(2.2, 1.5, 1.8), Color("fdf6e8"), Vector3(0, 0.9, 0))
	var pm := PrismMesh.new()
	pm.size = Vector3(2.15, 0.85, 2.55)
	mesh(n, pm, c, Vector3(0, 2.07, 0), Vector3(0, PI / 2, 0))
	box(n, Vector3(0.6, 1.0, 0.06), Color("7a5236"), Vector3(0, 0.65, 0.92))
	for x in [-0.68, 0.68]:
		var w := box(n, Vector3(0.5, 0.45, 0.05), Color("ffe9a8"), Vector3(x, 0.95, 0.92))
		w.material_override = mat(Color("ffe9a8"), 0.4, 0.35)
	box(n, Vector3(2.3, 0.07, 0.55), c.lightened(0.15), Vector3(0, 1.42, 1.12), Vector3(deg_to_rad(18), 0, 0))


func _franchise(n: Node3D, f: Dictionary) -> void:
	var c: Color = f.col
	blob(n, 1.9, Vector3.ZERO, Vector3(1.0, 1, 0.9))
	box(n, Vector3(3.0, 0.15, 2.4), Color("b5b5b5"), Vector3(0, 0.075, 0))
	box(n, Vector3(2.8, 2.1, 2.1), c, Vector3(0, 1.2, 0))
	box(n, Vector3(2.95, 0.12, 2.25), Color("3b434b"), Vector3(0, 2.3, 0))
	box(n, Vector3(2.4, 1.1, 0.05), Color("cde8f5"), Vector3(0, 0.85, 1.06)).material_override = mat(Color("cde8f5"), 0.2, 0.25)
	box(n, Vector3(2.2, 0.45, 0.08), Color.WHITE, Vector3(0, 1.85, 1.08))
	box(n, Vector3(0.9, 0.3, 0.09), Color("e24d3b"), Vector3(0, 1.85, 1.1))
	label(n, f.name, 64, c, Vector3(0, 3.0, 0.4))


# ------------------------------------------------------------------ 카메라와 움직임
func focus(i: int) -> void:
	focus_i = i
	cam_manual = false
	cam_speed = 2.2


## 카메라를 목표 자리로 바로 옮깁니다 (화면을 찍을 때)
func snap() -> void:
	_cam_target()
	cam_pos = _goal_pos
	cam_look = _goal_look
	cam.look_at_from_position(cam_pos, cam_look)


var _goal_pos := Vector3(0, 5.5, 5)
var _goal_look := Vector3(0, 1.4, -6)


func _cam_target() -> void:
	if cam_manual:
		return
	if focus_i >= 0 and focus_i < shop_pos.size():
		var p: Vector3 = shop_pos[focus_i]
		var d := Vector3(-p.x, 0, -p.z).normalized()
		_goal_pos = p + d * 11.0 + Vector3(0, 3.6, 0)
		_goal_look = p + Vector3(0, 1.7, 0)
	else:
		var a := sin(t * 0.12) * 0.12
		_goal_pos = Vector3(10 * sin(a), 8.0, 10 * cos(a) - 1)
		_goal_look = Vector3(0, 2.3, -6.5)


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	t += dt
	_cam_target()
	var k := 1.0 - exp(-dt * cam_speed)
	cam_pos = cam_pos.lerp(_goal_pos, k)
	cam_look = cam_look.lerp(_goal_look, k)
	cam.look_at_from_position(cam_pos, cam_look)
	for s in smoke:
		var ph: float = fmod(t * 0.35 + s[2], 1.0)
		var puff: MeshInstance3D = s[0]
		puff.position = s[1] + Vector3(sin(ph * 6 + s[2] * 9) * 0.15, 0.3 + ph * 1.6, ph * 0.3)
		puff.scale = Vector3.ONE * (0.6 + ph * 1.6) * (1.0 - ph * 0.6)
	for b in bobs:
		var nd: Node3D = b[0]
		nd.position.y = b[1] + sin(t * 1.3 + b[2]) * b[3]
	if boat:
		boat.rotation.z = sin(t * 1.1) * 0.05
	_animate(dt)
	_blink()
	_sell(dt)
	for cl in clouds:
		cl.position.x += dt * 0.6
		if cl.position.x > 50:
			cl.position.x = -50


# ------------------------------------------------------------------ 분기 진행 연출 (3단계)
## 카메라를 이 자리로 천천히 옮긴다 (speed 가 클수록 빨리)
func cam_goal(pos: Vector3, look: Vector3, speed := 1.4) -> void:
	cam_manual = true
	cam_speed = speed
	_goal_pos = pos
	_goal_look = look


func cam_cut(pos: Vector3, look: Vector3) -> void:
	cam_goal(pos, look, cam_speed)
	cam_pos = pos
	cam_look = look
	cam.look_at_from_position(cam_pos, cam_look)


## 빵집 i 를 비스듬히 앞에서 보는 카메라 자리 [자리, 보는 곳]
func shop_view(i: int, dist := 7.5, side := 0.45, h := 3.0) -> Array:
	var p: Vector3 = shop_pos[i]
	var d := Vector3(-p.x, 0, -p.z).normalized().rotated(Vector3.UP, side)
	return [p + d * dist + Vector3(0, h, 0), p + Vector3(0, 1.2, 0) + Vector3(-p.x, 0, -p.z).normalized() * 1.5]


## 날씨와 분위기: normal, boom(맑고 환함), slump(흐림)
func mood(m: String) -> void:
	var bg := Color("bfe6f5")
	var amb := 0.5
	var se := 0.95
	var fog := 0.006
	var sc := Color("fff1d6")
	if m == "boom":
		bg = Color("c9ecfb")
		amb = 0.56
		se = 1.08
		sc = Color("fff0c4")
	elif m == "slump":
		bg = Color("a9b6bf")
		amb = 0.36
		se = 0.6
		fog = 0.018
		sc = Color("e3e8ec")
	env.background_color = bg
	env.fog_light_color = bg.lightened(0.1)
	env.ambient_light_energy = amb
	env.fog_density = fog
	sun.light_energy = se
	sun.light_color = sc


func clear_crowd() -> void:
	for c in crowd_root.get_children():
		crowd_root.remove_child(c)
		c.queue_free()
	walkers.clear()
	bits.clear()
	pops.clear()


const CLOTHES := ["e86a5c", "f2b134", "5aa9e6", "7bc67b", "b48ee0", "f08cb4", "5c6f82", "ffffff", "e9864a"]
const SKIN := ["f6d5b8", "e8b994", "c98e66", "8d5a3b"]


func _person() -> Dictionary:
	if _body_mesh == null:
		_body_mesh = CapsuleMesh.new()
		_body_mesh.radius = 0.16
		_body_mesh.height = 0.62
		_body_mesh.radial_segments = 10
		_body_mesh.rings = 3
		_head_mesh = SphereMesh.new()
		_head_mesh.radius = 0.13
		_head_mesh.height = 0.26
		_head_mesh.radial_segments = 10
		_head_mesh.rings = 6
	var n := Node3D.new()
	var body := Node3D.new()
	n.add_child(body)
	mesh(body, _body_mesh, Color(CLOTHES[randi() % CLOTHES.size()]), Vector3(0, 0.31, 0))
	mesh(body, _head_mesh, Color(SKIN[randi() % SKIN.size()]), Vector3(0, 0.74, 0))
	crowd_root.add_child(n)
	return {"n": n, "body": body}


## 빵집 i 앞의 줄 k 번째 자리 (줄은 광장 쪽으로 6명씩, 길면 옆으로 한 줄 더)
func queue_slot(i: int, k: int, total: int) -> Vector3:
	var p: Vector3 = shop_pos[i]
	var inward := Vector3(-p.x, 0, -p.z).normalized()
	var side := inward.cross(Vector3.UP).normalized()
	var cols := maxi(1, ceili(total / 6.0))
	var r := k % 6
	var c := k / 6
	return p + inward * (1.95 + r * 0.5) + side * ((c - (cols - 1) / 2.0) * 0.5) + Vector3(randf_range(-0.06, 0.06), 0, randf_range(-0.06, 0.06))


## 손님 n 명이 부두 쪽에서 걸어와 줄을 서고, lost 명은 늦게 와서 빵이 없어 돌아간다. span 초 동안 나눠 출발
func send_customers(i: int, n: int, lost: int, span := 3.0, lost_delay := 4.0) -> void:
	var p: Vector3 = shop_pos[i]
	var inward := Vector3(-p.x, 0, -p.z).normalized()
	for k in n + lost:
		var w := _person()
		var start := Vector3(randf_range(-0.8, 0.8), G, randf_range(7.5, 12.0))
		var sx: float = signf(p.x) if absf(p.x) > 0.6 else (1.0 if k % 2 == 0 else -1.0)
		var w1 := Vector3(sx * 2.6 + randf_range(-0.3, 0.3), G, 2.6 + randf_range(-0.3, 0.3))
		var w2 := p + inward * (ARC_R - 3.0) + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		w.n.position = start
		w.n.visible = false
		w.speed = randf_range(3.4, 4.2)
		w.wait = 0.0
		w.ph = randf() * TAU
		w.face = -inward
		if k < n:
			w.path = [w1, w2, queue_slot(i, k, n)]
			w.delay = randf() * span
			w.leave = false
			w.pause_left = -1
		else:
			var tail := p + inward * (1.95 + mini(n, 6) * 0.5 + 0.7) + inward.cross(Vector3.UP) * randf_range(-0.6, 0.6)
			w.path = [w1, w2, tail, w2, w1, start + Vector3(0, 0, 3)]
			w.delay = lost_delay + randf() * span * 0.6
			w.leave = true
			w.pause_left = 3               # 줄 끝에서 멈칫했다가 돌아간다
		walkers.append(w)


## 연출을 건너뛰면: 줄 선 손님은 제자리에, 돌아간 손님은 없앤다
func finish_crowd() -> void:
	for w in walkers:
		if w.leave:
			w.n.queue_free()
			w.dead = true
			continue
		w.delay = 0.0
		w.wait = 0.0
		if w.path.size() > 0:
			w.n.position = w.path[-1]
			w.path.clear()
		w.n.visible = true
	walkers = walkers.filter(func(w): return not w.get("dead", false))
	for b in bits:
		b[0].queue_free()
	bits.clear()
	for p in pops:
		p[0].scale = p[4]
	pops.clear()
	for L in leds:
		if L != null:
			L.on_t = minf(L.on_t, t)
	bread_finish()


## 빵집 위 팻말 (다 팔림!, 경영 위기 등)
func sign(i: int, text: String, c: Color, h := 3.85, size := 84) -> Label3D:
	var p: Vector3 = shop_pos[i]
	var inward := Vector3(-p.x, 0, -p.z).normalized()
	var l := label(crowd_root, text, size, c, p + Vector3(0, h, 0) + inward * 0.9)
	l.outline_size = 22
	l.scale = Vector3.ONE * 0.01
	pops.append([l, 0.0, 0.45, 0.0, Vector3.ONE])
	return l


## 새로 생긴 것을 잠깐 숨겨 두었다가 pop 으로 짠
func hide_new(n: Node3D) -> void:
	if n == null:
		return
	n.set_meta("full", n.scale)
	n.scale = Vector3.ONE * 0.001


func pop(n: Node3D, dur := 0.7, delay := 0.0) -> void:
	if n == null:
		return
	var full: Vector3 = n.get_meta("full", Vector3.ONE)
	pops.append([n, delay, dur, 0.0, full])


func _bit(pos: Vector3, c: Color, vel: Vector3, life: float, drag: float, size := Vector3(0.12, 0.02, 0.08)) -> void:
	if _bit_mesh == null:
		_bit_mesh = BoxMesh.new()
		_bit_mesh.size = Vector3.ONE
	var m := mesh(crowd_root, _bit_mesh, c, pos, Vector3(randf() * TAU, randf() * TAU, 0), 0.6, 0.2)
	m.scale = size
	bits.append([m, vel, life, drag, Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))])


## 색종이 (새 메뉴 성공, 새 가게, 1억 돌파). gold 면 금빛
func confetti(i: int, n := 70, gold := false) -> void:
	var p: Vector3 = shop_pos[i] + Vector3(0, 3.0, 0)
	var cols := ["ffd85a", "f2c230", "fff1a8"] if gold else ["e86a5c", "f2b134", "5aa9e6", "7bc67b", "b48ee0", "f08cb4"]
	for k in n:
		var a := randf() * TAU
		var v := Vector3(cos(a) * randf_range(1, 3.5), randf_range(4, 8), sin(a) * randf_range(1, 3.5))
		_bit(p, Color(cols[k % cols.size()]), v, randf_range(2.2, 3.2), 0.9)


## 홍보 전단: 빵집에서 광장 쪽으로 펄럭이며 날아간다
func flyers(i: int, n: int, c: Color) -> void:
	var p: Vector3 = shop_pos[i]
	var inward := Vector3(-p.x, 0, -p.z).normalized()
	for k in n:
		var v := inward * randf_range(2, 5) + Vector3(randf_range(-1.5, 1.5), randf_range(3, 6), randf_range(-1.5, 1.5))
		_bit(p + Vector3(0, 2.4, 0), c.lightened(randf() * 0.5) if k % 3 else Color.WHITE, v, randf_range(2.5, 3.6), 1.4,
			Vector3(0.26, 0.02, 0.18))


func _animate(dt: float) -> void:
	# 손님
	var gone := false
	for w in walkers:
		var n: Node3D = w.n
		if w.delay > 0:
			w.delay -= dt
			continue
		n.visible = true
		var body: Node3D = w.body
		if w.wait > 0:
			w.wait -= dt
			body.position.y = 0
			n.rotation.y += sin(t * 9.0 + w.ph) * dt * 3.0      # 두리번두리번
			continue
		if w.path.is_empty():
			if w.leave:
				n.queue_free()
				w.dead = true
				gone = true
				continue
			# 줄 서서 가게 쪽을 보며 살짝 들썩
			n.rotation.y = lerp_angle(n.rotation.y, atan2(w.face.x, w.face.z), dt * 5.0)
			body.position.y = maxf(0.0, sin(t * 3.0 + w.ph)) * 0.025
			continue
		var tgt: Vector3 = w.path[0]
		var to := tgt - n.position
		to.y = 0
		var d := to.length()
		var step: float = w.speed * dt
		if d <= step:
			n.position = Vector3(tgt.x, G, tgt.z)
			w.path.pop_front()
			if w.path.size() == w.pause_left:
				w.wait = 1.1
		else:
			n.position += to / d * step
			n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), dt * 10.0)
		body.position.y = absf(sin(t * 11.0 + w.ph)) * 0.07
	if gone:
		walkers = walkers.filter(func(w): return not w.get("dead", false))
	# 색종이·전단
	var keep := []
	for b in bits:
		var m: MeshInstance3D = b[0]
		b[2] -= dt
		if b[2] <= 0 or m.position.y < G:
			m.queue_free()
			continue
		b[1].y -= 6.0 * dt
		b[1] *= 1.0 - minf(0.9, b[3] * dt)
		m.position += b[1] * dt
		m.rotation += b[4] * dt
		keep.append(b)
	bits = keep
	# 짠 나타나기 (살짝 튀어나왔다 자리 잡기)
	var left := []
	for p in pops:
		var nd: Node3D = p[0]
		if not is_instance_valid(nd):
			continue
		if p[1] > 0:
			p[1] -= dt
			left.append(p)
			continue
		p[3] += dt
		var k: float = clampf(p[3] / p[2], 0.0, 1.0)
		var e := 1.0 + 2.7 * pow(k - 1.0, 3) + 1.7 * pow(k - 1.0, 2)   # ease out back
		nd.scale = p[4] * maxf(0.001, e)
		if k < 1.0:
			left.append(p)
	pops = left

# ------------------------------------------------------------------ 간판과 LED (홍보)
const RAINBOW := ["ff4d4d", "ffb02e", "fff04d", "5be35b", "4dc3ff", "b86bff"]


## 지붕 앞에 선 간판. 홍보 단계 lv 에 따라 테두리 LED:
##  0.5 미만 없음 / 1단(0.5~) 따뜻한 흰 불빛이 천천히 숨 쉬듯 / 2단(1.5~) 가게 색과 흰색이 돌아가며 깜빡
##  3단(3~) 무지개색이 빠르게 돌고 지붕 처마에도 / 4단(5~) 지붕 테두리 전체까지
func _signboard(n: Node3D, c: Color, lv: float) -> void:
	var sb := Vector3(1.6, 0.5, 0.07)
	var at := Vector3(0, 1.98, 1.32)
	box(n, Vector3(0.06, 0.55, 0.06), Color("7a5236"), Vector3(-0.6, 1.62, 1.28))
	box(n, Vector3(0.06, 0.55, 0.06), Color("7a5236"), Vector3(0.6, 1.62, 1.28))
	box(n, sb, Color("fffaf0"), at)
	box(n, sb + Vector3(0.08, 0.08, -0.02), c.darkened(0.15), at - Vector3(0, 0, 0.02))
	var tx := Label3D.new()
	tx.text = "BAKERY"
	tx.font = font
	tx.font_size = 64
	tx.pixel_size = 0.0042
	tx.modulate = c.darkened(0.2)
	tx.outline_size = 0
	tx.position = at + Vector3(0, 0, 0.045)
	n.add_child(tx)
	var tier := 0
	if lv >= 5.0:
		tier = 4
	elif lv >= 3.0:
		tier = 3
	elif lv >= 1.5:
		tier = 2
	elif lv >= 0.5:
		tier = 1
	if tier == 0:
		return
	var groups := 1 if tier == 1 else 3
	var mats := []
	for g in groups:
		var m := StandardMaterial3D.new()
		m.emission_enabled = true
		m.roughness = 0.3
		mats.append(m)
	var cols := []
	if tier == 1:
		cols = [Color("ffe7b0")]
	elif tier == 2:
		cols = [c.lightened(0.35), Color("fff6dc"), c.lightened(0.35)]
	else:
		for h in RAINBOW:
			cols.append(Color(h))
	var pts := []
	# 간판 테두리
	var hw := sb.x / 2 + 0.06
	var hh := sb.y / 2 + 0.06
	var z := at.z + 0.05
	for k in 11:
		var x := -hw + k * 2 * hw / 10
		pts.append(Vector3(x, at.y + hh, z))
		pts.append(Vector3(x, at.y - hh, z))
	for k in range(1, 3):
		var y := at.y - hh + k * 2 * hh / 3
		pts.append(Vector3(-hw, y, z))
		pts.append(Vector3(hw, y, z))
	# 처마 (지붕 앞 끝)
	if tier >= 3:
		for k in 15:
			pts.append(Vector3(-1.06 + k * 2.12 / 14, 1.66, 1.3))
	# 지붕 옆 비탈과 용마루
	if tier >= 4:
		for k in range(1, 9):
			var u := k / 9.0
			for sx in [-1.09, 1.09]:
				pts.append(Vector3(sx, 1.66 + u * 0.85, 1.3 * (1.0 - u)))
		for k in 9:
			pts.append(Vector3(-1.0 + k * 0.25, 2.52, 0.0))
	if _bulb_mesh == null:
		_bulb_mesh = SphereMesh.new()
		_bulb_mesh.radius = 0.052
		_bulb_mesh.height = 0.104
		_bulb_mesh.radial_segments = 8
		_bulb_mesh.rings = 4
	for k in pts.size():
		var mi := MeshInstance3D.new()
		mi.mesh = _bulb_mesh
		mi.material_override = mats[k % groups]
		mi.position = pts[k]
		n.add_child(mi)
	leds[-1] = {"mats": mats, "tier": tier, "on_t": 0.0, "cols": cols}


var _bulb_mesh: SphereMesh


func _blink() -> void:
	for L in leds:
		if L == null:
			continue
		var on: bool = t >= L.on_t
		var mats: Array = L.mats
		var cols: Array = L.cols
		for g in mats.size():
			var m: StandardMaterial3D = mats[g]
			var c: Color = cols[g % cols.size()]
			var e := 0.0
			if on:
				match L.tier:
					1:
						e = 0.9 + 0.5 * sin(t * 2.4)
					2:
						e = 1.7 if int(t * 4.0) % 3 == g else 0.15
					_:
						var step := int(t * (7.0 if L.tier == 3 else 9.0))
						c = cols[(g + step) % cols.size()]
						e = 0.15 if (step + g) % 3 == 0 else 1.8
			m.albedo_color = c if e > 0.5 else c.darkened(0.6)
			m.emission = c
			m.emission_energy_multiplier = e


## 연출: 모든 LED 를 끄고, 홍보 장면에서 하나씩 켠다
func leds_off() -> void:
	for L in leds:
		if L != null:
			L.on_t = 1e9


func leds_on(i: int, delay := 0.0) -> void:
	if i < leds.size() and leds[i] != null:
		leds[i].on_t = t + delay


func leds_on_all() -> void:
	for L in leds:
		if L != null:
			L.on_t = minf(L.on_t, t)


# ------------------------------------------------------------------ 매대와 빵 (메뉴, 남은 빵)
const STAND_MAX := 8             # 매대 자리 (앞 4 + 옆 4). 메뉴가 더 많으면 "+N"
const BREAD_UNIT := 500.0        # 빵 모형 하나 = 빵 500개
const PILE_MAX := 48             # 매대 하나에 쌓는 최대 (6개씩 8층)
## 매대 자리 [위치, 돌림]: 문 양옆 → 바깥쪽 → 가게 옆
const STAND_AT := [[Vector3(-0.62, 0, 1.32), 0.0], [Vector3(0.62, 0, 1.32), 0.0], [Vector3(-1.13, 0, 1.32), 0.0],
	[Vector3(1.13, 0, 1.32), 0.0], [Vector3(-1.48, 0, 0.45), PI / 2], [Vector3(1.48, 0, 0.45), -PI / 2],
	[Vector3(-1.48, 0, -0.2), PI / 2], [Vector3(1.48, 0, -0.2), -PI / 2]]


static func bread_items(qty: float) -> int:
	return 0 if qty <= 0 else maxi(1, roundi(qty / BREAD_UNIT))


## 매대 = 메뉴 수 (기본 빵 + 새 메뉴). 빵 qty_max 개어치 모형을 매대마다 1/n 씩 쌓고, qty 개어치만 보인다
func _stands(n: Node3D, menus: int, qty_max: float, qty: float) -> void:
	var ns := mini(menus + 1, STAND_MAX)
	var stands := []
	for k in ns:
		var s := Node3D.new()
		s.position = STAND_AT[k][0]
		s.rotation.y = STAND_AT[k][1]
		n.add_child(s)
		box(s, Vector3(0.46, 0.42, 0.3), Color("b9875a"), Vector3(0, 0.21, 0))
		box(s, Vector3(0.5, 0.03, 0.34), Color("e9d3b0"), Vector3(0, 0.435, 0))
		# 매대 앞 작은 이름표 (빵 그림 색)
		box(s, Vector3(0.18, 0.08, 0.02), Color(BREAD_COL[k % BREAD_COL.size()]), Vector3(0, 0.3, 0.16))
		stands.append(s)
		menu_nodes[-1].append(s)
	if menus + 1 > STAND_MAX:
		var l := label(n, "메뉴 +%d" % (menus + 1 - STAND_MAX), 44, Color("8a5a2c"), Vector3(1.5, 1.0, 1.0))
		l.pixel_size = 0.005
	var total := mini(bread_items(qty_max), PILE_MAX * ns)
	var cells := [Vector2(-0.14, -0.07), Vector2(0.0, -0.07), Vector2(0.14, -0.07), Vector2(-0.14, 0.07),
		Vector2(0.0, 0.07), Vector2(0.14, 0.07)]
	for j in total:
		var k := j % ns
		var idx := j / ns
		var layer := idx / 6
		var c: Vector2 = cells[idx % 6]
		var shrink := 1.0 - layer * 0.06
		var it := Node3D.new()
		it.position = Vector3(c.x * shrink + randf_range(-0.012, 0.012), 0.45 + layer * 0.07, c.y * shrink)
		it.rotation.y = randf_range(-0.3, 0.3)
		stands[k].add_child(it)
		_bread(it, k)
		bread_nodes[-1].append(it)
	var shown := mini(bread_items(qty), total)
	for j in total:
		bread_nodes[-1][j].visible = j < shown
	bread_anim[-1] = [shown, shown, 0.0, 0.0]


## 연출: 빵집 i 의 빵을 qty 개어치까지 dur 초 동안 줄인다 (delay 초 뒤 시작)
func bread_to(i: int, qty: float, dur := 4.0, delay := 0.0) -> void:
	if i >= bread_anim.size():
		return
	var a: Array = bread_anim[i]
	a[1] = mini(bread_items(qty), bread_nodes[i].size())
	a[2] = maxf(1.0, (a[0] - a[1]) / maxf(0.1, dur))
	a[3] = delay


func bread_finish() -> void:
	for i in bread_anim.size():
		var a: Array = bread_anim[i]
		a[0] = a[1]
		_show_bread(i, a[1])


func _show_bread(i: int, shown: float) -> void:
	var arr: Array = bread_nodes[i]
	for j in arr.size():
		arr[j].visible = j < int(ceil(shown))


func _sell(dt: float) -> void:
	for i in bread_anim.size():
		var a: Array = bread_anim[i]
		if a[0] <= a[1]:
			continue
		if a[3] > 0:
			a[3] -= dt
			continue
		var before := int(ceil(a[0]))
		a[0] = maxf(a[1], a[0] - a[2] * dt)
		if int(ceil(a[0])) != before:
			_show_bread(i, a[0])


const BREAD_COL := ["c98a4b", "d9a25a", "f08cb4", "e0a040", "fff3f6", "f7d6e0", "8a4e22", "a6e3c4", "c8e07a",
	"6cbf5a", "d98b3a", "9a5d36"]
var _mesh_cache := {}


func _cm(key: String, make: Callable) -> Mesh:
	if not _mesh_cache.has(key):
		_mesh_cache[key] = make.call()
	return _mesh_cache[key]


## 빵 모형 하나. kind 0 기본 식빵, 1 바게트, 2 도넛, 3 크루아상, 4 컵케이크, 5 조각 케이크, 6 프레첼, 7 마카롱,
## 8 멜론빵, 9 샌드위치, 10 꽈배기, 11 머핀
func _bread(g: Node3D, kind: int) -> void:
	var sph := _cm("sph", func():
		var m := SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		m.radial_segments = 10
		m.rings = 5
		return m)
	var cy := _cm("cyl", func():
		var m := CylinderMesh.new()
		m.top_radius = 0.5
		m.bottom_radius = 0.5
		m.height = 1.0
		m.radial_segments = 10
		m.rings = 1
		return m)
	var tor := _cm("tor", func():
		var m := TorusMesh.new()
		m.inner_radius = 0.28
		m.outer_radius = 0.5
		m.rings = 12
		m.ring_segments = 6
		return m)
	var bx := _cm("box", func():
		var m := BoxMesh.new()
		m.size = Vector3.ONE
		return m)
	var c := Color(BREAD_COL[kind % 12])
	var part := func(m: Mesh, col: Color, pos: Vector3, sc: Vector3, rot := Vector3.ZERO):
		var mi := mesh(g, m, col, pos, rot)
		mi.scale = sc
	match kind % 12:
		0:
			part.call(sph, c, Vector3(0, 0.03, 0), Vector3(0.13, 0.08, 0.11))
		1:
			part.call(cy, c, Vector3(0, 0.025, 0), Vector3(0.055, 0.15, 0.055), Vector3(0, 0, PI / 2))
		2:
			part.call(tor, c, Vector3(0, 0.02, 0), Vector3(0.12, 0.12, 0.12))
		3:
			for k in 3:
				part.call(sph, c, Vector3((k - 1) * 0.04, 0.025, absf(k - 1) * 0.02), Vector3.ONE * (0.065 - absf(k - 1) * 0.015))
		4:
			part.call(cy, Color("c58a5c"), Vector3(0, 0.025, 0), Vector3(0.08, 0.05, 0.08))
			part.call(sph, c, Vector3(0, 0.06, 0), Vector3(0.09, 0.06, 0.09))
		5:
			part.call(bx, c, Vector3(0, 0.03, 0), Vector3(0.11, 0.06, 0.09))
			part.call(bx, Color.WHITE, Vector3(0, 0.065, 0), Vector3(0.11, 0.012, 0.09))
		6:
			part.call(tor, c, Vector3(0, 0.03, 0), Vector3(0.12, 0.12, 0.12), Vector3(PI / 2.4, 0, 0))
		7:
			part.call(cy, c, Vector3(0, 0.02, 0), Vector3(0.08, 0.035, 0.08))
			part.call(cy, Color("fff6e0"), Vector3(0, 0.042, 0), Vector3(0.07, 0.012, 0.07))
		8:
			part.call(sph, c, Vector3(0, 0.035, 0), Vector3(0.11, 0.08, 0.11))
		9:
			part.call(bx, Color("f0d9a8"), Vector3(0, 0.02, 0), Vector3(0.1, 0.025, 0.1))
			part.call(bx, c, Vector3(0, 0.04, 0), Vector3(0.105, 0.015, 0.105))
			part.call(bx, Color("f0d9a8"), Vector3(0, 0.058, 0), Vector3(0.1, 0.025, 0.1))
		10:
			part.call(cy, c, Vector3(0, 0.025, 0), Vector3(0.045, 0.15, 0.045), Vector3(0.4, 0, PI / 2))
			part.call(cy, c.lightened(0.2), Vector3(0, 0.025, 0), Vector3(0.045, 0.15, 0.045), Vector3(-0.4, 0, PI / 2))
		11:
			part.call(cy, Color("7a4a2a"), Vector3(0, 0.025, 0), Vector3(0.08, 0.05, 0.08))
			part.call(sph, c, Vector3(0, 0.06, 0), Vector3(0.1, 0.06, 0.1))