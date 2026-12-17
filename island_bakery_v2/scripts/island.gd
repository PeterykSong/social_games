## 섬마을 빵집 2: 3D 섬 (2단계).
## 그림 파일 없이 코드로 만든 캐주얼한 섬입니다. main.gd 가 하나를 만들어 두고, 화면마다 붙였다 뗐다 합니다.
## sync(infos): 빵집마다 상태를 모습에 반영합니다.
##   오븐 수 = 굴뚝 수 (빵을 만들었으면 연기), 2·3·4호점 = 뒤에 작은 가게 (이름 옆에 가게 수), 새 메뉴 = 깃발,
##   홍보 = 깃발 현수막, 많이 하면 열기구 (돈을 많이 쓸수록 커짐), 좋은 재료 = 문 옆 밀 다발, 친환경 = 화분.
## focus(i): 그 빵집 쪽으로 카메라가 다가갑니다. -1 이면 섬 전체.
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
	smoke.clear()
	bobs = bobs.filter(func(b): return b[0] == boat)
	shop_pos.clear()
	var n := infos.size()
	for k in n:
		var a := (k - (n - 1) / 2.0) * ARC_STEP
		var p := Vector3(ARC_R * sin(a), G, -ARC_R * cos(a))
		shop_pos.append(p)
		var b := Node3D.new()
		b.position = p
		b.rotation.y = atan2(-p.x, -p.z)
		shops_root.add_child(b)
		if infos[k].kind == "fr":
			_franchise(b, infos[k])
		else:
			_bakery(b, infos[k])


func _bakery(n: Node3D, f: Dictionary) -> void:
	var c: Color = f.col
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
	# 2호점
	# 새 가게(2·3·4호점) = 뒤에 작은 가게
	var spots := [Vector3(0.95, 0, -2.8), Vector3(-0.95, 0, -2.8), Vector3(0.0, 0, -4.1)]
	for k in mini(int(f.branch), spots.size()):
		var b2 := Node3D.new()
		b2.position = spots[k]
		b2.scale = Vector3.ONE * 0.6
		n.add_child(b2)
		_shop_body(b2, c, 0.6)
		box(b2, Vector3(0.24, 0.7, 0.24), Color("a0553c"), Vector3(0, 2.2, -0.45))
	# 새 메뉴 = 깃발
	for k in mini(f.menus, 2):
		var x: float = -1.3 if k == 0 else 1.3
		cyl(n, 0.035, 0.035, 2.0, Color("8a6a4c"), Vector3(x, 1.0, 1.15))
		box(n, Vector3(0.5, 0.32, 0.03), c.lightened(0.25), Vector3(x + 0.27 * signf(x), 1.82, 1.15))
		box(n, Vector3(0.2, 0.12, 0.035), Color("ffd85a"), Vector3(x + 0.27 * signf(x), 1.82, 1.15))
	# 홍보
	var lv: float = f.promo
	if lv >= 0.5:
		cyl(n, 0.04, 0.04, 2.2, Color("dcdcdc"), Vector3(1.55, 1.1, 1.6))
		box(n, Vector3(0.45, 1.3, 0.03), c, Vector3(1.8, 1.45, 1.6))
		box(n, Vector3(0.45, 0.15, 0.035), Color.WHITE, Vector3(1.8, 1.55, 1.6))
	if lv >= 1.5:
		var sc := 0.75 + 0.25 * minf(lv, 6.0)
		var bl := Node3D.new()
		bl.position = Vector3(-1.75, 2.3 + sc * 0.45, -1.0)
		n.add_child(bl)
		ball(bl, 0.55 * sc, c, Vector3(0, 0.55 * sc, 0), Vector3(1, 1.15, 1))
		ball(bl, 0.56 * sc, Color.WHITE, Vector3(0, 0.55 * sc, 0), Vector3(1, 0.25, 1))
		box(bl, Vector3(0.3, 0.25, 0.3) * sc, Color("9b7653"), Vector3(0, -0.35 * sc, 0))
		bobs.append([bl, bl.position.y, randf() * TAU, 0.15])
	# 좋은 재료 = 밀 다발
	if f.good:
		for k in 5:
			cyl(n, 0.025, 0.025, 0.8, Color("e8b84a"), Vector3(-0.75 + (k - 2) * 0.05, 0.55, 1.05), Vector3(0, 0, (k - 2) * 0.12))
		ball(n, 0.12, Color("e8b84a"), Vector3(-0.75, 0.95, 1.05), Vector3(1.6, 1.0, 1.0))
	# 친환경 = 화분
	if f.eco:
		for x in [-1.25, 1.25]:
			cyl(n, 0.16, 0.12, 0.25, Color("c0703f"), Vector3(x * 0.82, 0.28, 1.05))
			ball(n, 0.26, Color("3f9b4a"), Vector3(x * 0.82, 0.58, 1.05))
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


## 카메라를 목표 자리로 바로 옮깁니다 (화면을 찍을 때)
func snap() -> void:
	_cam_target()
	cam_pos = _goal_pos
	cam_look = _goal_look
	cam.look_at_from_position(cam_pos, cam_look)


var _goal_pos := Vector3(0, 5.5, 5)
var _goal_look := Vector3(0, 1.4, -6)


func _cam_target() -> void:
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
	var k := 1.0 - exp(-dt * 2.2)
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
	for cl in clouds:
		cl.position.x += dt * 0.6
		if cl.position.x > 50:
			cl.position.x = -50
