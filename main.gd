extends Node3D

const COSTS = {"Wall": [0, 5], "Tower": [20, 15], "Wood": [15, 0], "Stone": [20, 0]}
var wood = 60
var stone = 40
var keep_hp = 100.0
var wave = 0
var next_wave = 20.0
var tick = 0.0
var selected = "Wall"
var buildings = {}
var enemies = []
var cam: Camera3D
var info: Label
var drag = 0.0
var pivot: Node3D
var touches = {}
const OASIS = Vector3(-14, 0, -12)

func shape(mesh, pos, color, scl = Vector3.ONE):
	var m = MeshInstance3D.new()
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	m.mesh = mesh
	m.position = pos
	m.scale = scl
	add_child(m)
	return m

func part(parent, mesh, pos, color):
	var m = shape(mesh, pos, color)
	remove_child(m)
	parent.add_child(m)
	return m

func cube(x, y, z):
	var m = BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

func cyl(top, bottom, h):
	var m = CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	return m

func tower(n, x, z, h):
	var stone_col = Color("a89c86")
	part(n, cyl(0.75, 0.9, h), Vector3(x, h / 2.0, z), stone_col)
	part(n, cyl(1.0, 1.0, 0.4), Vector3(x, h + 0.2, z), stone_col.darkened(0.15))
	for i in 6:
		var p = Vector3(0.8, h + 0.65, 0).rotated(Vector3.UP, i * TAU / 6)
		part(n, cube(0.35, 0.5, 0.35), p + Vector3(x, 0, z), stone_col)

func model(type):
	var n = Node3D.new()
	add_child(n)
	var wall_col = Color("b5a993")
	match type:
		"Wall":
			part(n, cube(2, 1.8, 2), Vector3(0, 0.9, 0), wall_col)
			for x in [-0.7, 0.7]:
				for z in [-0.7, 0.7]:
					part(n, cube(0.55, 0.5, 0.55), Vector3(x, 2.05, z), wall_col.lightened(0.1))
		"Tower":
			tower(n, 0, 0, 3.6)
			part(n, cyl(0.0, 0.8, 1.2), Vector3(0, 4.9, 0), Color("2f5d8a"))
		"Keep":
			part(n, cube(3.6, 4, 3.6), Vector3(0, 2, 0), wall_col)
			for x in [-1.9, 1.9]:
				for z in [-1.9, 1.9]:
					tower(n, x, z, 4.6)
			part(n, cube(1.1, 1.6, 0.2), Vector3(0, 0.8, 1.85), Color("4a2f1b"))
			part(n, cube(0.1, 2.5, 0.1), Vector3(0, 5.2, 0), Color("4a2f1b"))
			part(n, cube(1.2, 0.7, 0.05), Vector3(0.65, 6.1, 0), Color("2f5d8a"))
		"Wood":
			part(n, cube(1.6, 1.0, 1.4), Vector3(0, 0.5, 0), Color("9a6b3f"))
			var roof = PrismMesh.new()
			roof.size = Vector3(1.9, 0.9, 1.7)
			part(n, roof, Vector3(0, 1.45, 0), Color("7a2e1f"))
			part(n, cube(0.4, 0.7, 0.1), Vector3(0, 0.35, 0.72), Color("3b2414"))
		"Stone":
			for i in 5:
				var p = Vector3(randf_range(-0.5, 0.5), 0.3, randf_range(-0.5, 0.5))
				part(n, cube(0.7, 0.6, 0.7), p, Color("c9c5bb")).rotation.y = randf() * TAU
			part(n, cube(0.15, 2.0, 0.15), Vector3(0.8, 1.0, 0.8), Color("7a5230"))
			part(n, cube(1.2, 0.12, 0.12), Vector3(0.3, 2.0, 0.8), Color("7a5230"))
		"Enemy":
			part(n, cyl(0.2, 0.4, 0.9), Vector3(0, 0.45, 0), Color("8b1e1e"))
			var head = SphereMesh.new()
			head.radius = 0.25
			head.height = 0.5
			part(n, head, Vector3(0, 1.1, 0), Color("d9a67a"))
			part(n, cyl(0.0, 0.3, 0.3), Vector3(0, 1.4, 0), Color("555b61"))
			part(n, cube(0.06, 1.5, 0.06), Vector3(0.4, 0.8, 0), Color("4a2f1b"))
	return n

func desert():
	var water = CylinderMesh.new()
	water.top_radius = 5.0
	water.bottom_radius = 5.0
	water.height = 0.1
	shape(water, OASIS, Color("2f8fa8"))
	for i in 9:
		var p = OASIS + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 9) * 6
		var trunk = CylinderMesh.new()
		trunk.top_radius = 0.15
		trunk.bottom_radius = 0.3
		trunk.height = 3.0
		shape(trunk, p + Vector3(0, 1.5, 0), Color("7a5230"))
		shape(SphereMesh.new(), p + Vector3(0, 3.2, 0), Color("3f7d34"), Vector3(2.4, 0.7, 2.4))
	for i in 40:
		var p = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(30, 55)
		var s = randf_range(4, 10)
		shape(SphereMesh.new(), p, Color("cca566"), Vector3(s, s * 0.12, s * 0.5))

func move_camera(rel):
	var k = cam.size / get_viewport().get_visible_rect().size.y
	pivot.position -= Vector3(rel.x, 0, rel.y * 1.4).rotated(Vector3.UP, pivot.rotation.y) * k
	pivot.position = pivot.position.clamp(Vector3(-25, 0, -25), Vector3(25, 0, 25))

func zoom(factor):
	cam.size = clamp(cam.size * factor, 15.0, 60.0)

func box(size, pos, color):
	var m = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = size
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	m.mesh = mesh
	m.position = pos
	add_child(m)
	return m

func _ready():
	box(Vector3(140, 1, 140), Vector3(0, -0.5, 0), Color("d6b071"))
	desert()
	model("Keep")
	cam = Camera3D.new()
	pivot = Node3D.new()
	pivot.rotation_degrees.y = 45
	add_child(pivot)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 30.0
	cam.position = Vector3(0, 40, 40)
	cam.rotation_degrees.x = -45
	pivot.add_child(cam)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ui = CanvasLayer.new()
	add_child(ui)
	info = Label.new()
	info.position = Vector2(20, 20)
	info.add_theme_font_size_override("font_size", 30)
	ui.add_child(info)
	var bar = HBoxContainer.new()
	ui.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for n in COSTS:
		var b = Button.new()
		b.text = "%s\nW%d S%d" % [n, COSTS[n][0], COSTS[n][1]]
		b.custom_minimum_size = Vector2(220, 130)
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(func(): selected = n)
		bar.add_child(b)
	for turn in [["<<", -45.0], [">>", 45.0]]:
		var r = Button.new()
		r.text = turn[0]
		r.custom_minimum_size = Vector2(100, 100)
		r.pressed.connect(func(): pivot.rotation_degrees.y += turn[1])
		bar.add_child(r)

func _unhandled_input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
		else:
			touches.erase(e.index)
	elif e is InputEventScreenDrag and touches.size() == 2 and touches.has(e.index):
		var keys = touches.keys()
		var before = touches[keys[0]].distance_to(touches[keys[1]])
		touches[e.index] = e.position
		var after = touches[keys[0]].distance_to(touches[keys[1]])
		if after > 1:
			zoom(before / after)
		drag = 100.0
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			drag = 0.0
		elif keep_hp <= 0:
			get_tree().reload_current_scene()
		elif drag < 20:
			place(e.position)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		drag += e.relative.length()
		if touches.size() < 2:
			move_camera(e.relative)

func place(screen):
	var hit = Plane(Vector3.UP, 0).intersects_ray(cam.project_ray_origin(screen), cam.project_ray_normal(screen))
	if hit == null:
		return
	var cell = Vector2i(roundi(hit.x / 2), roundi(hit.z / 2))
	var c = COSTS[selected]
	if buildings.has(cell) or Vector2(cell).length() < 2 or Vector2(cell.x * 2 - OASIS.x, cell.y * 2 - OASIS.z).length() < 7 or wood < c[0] or stone < c[1]:
		return
	wood -= c[0]
	stone -= c[1]
	var node = model(selected)
	node.position = Vector3(cell.x * 2, 0, cell.y * 2)
	buildings[cell] = {"type": selected, "node": node, "hp": 30.0, "cool": 0.0}

func _process(delta):
	if keep_hp <= 0:
		info.text = "Game Over - waves: %d (tap to restart)" % wave
		return
	tick += delta
	if tick >= 3:
		tick = 0.0
		for b in buildings.values():
			if b.type == "Wood":
				wood += 4
			elif b.type == "Stone":
				stone += 3
	next_wave -= delta
	if next_wave <= 0:
		wave += 1
		next_wave = 25.0
		for i in 2 + wave * 2:
			var p = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(26, 29)
			p.y = 0.0
			var soldier = model("Enemy")
			soldier.position = p
			enemies.append({"node": soldier, "hp": 10.0})
	for en in enemies:
		var pos = en.node.position
		var dir = Vector3(-pos.x, 0, -pos.z).normalized()
		var ahead = pos + dir
		var cell = Vector2i(roundi(ahead.x / 2), roundi(ahead.z / 2))
		if buildings.has(cell):
			buildings[cell].hp -= 3 * delta
			if buildings[cell].hp <= 0:
				buildings[cell].node.queue_free()
				buildings.erase(cell)
		elif Vector2(pos.x, pos.z).length() < 3:
			keep_hp -= 4 * delta
		else:
			en.node.position += dir * 2 * delta
	for b in buildings.values():
		b.cool -= delta
		if b.type != "Tower" or b.cool > 0:
			continue
		for en in enemies:
			if en.hp > 0 and en.node.position.distance_to(b.node.position) < 9:
				en.hp -= 5
				b.cool = 0.8
				break
	for en in enemies.duplicate():
		if en.hp <= 0:
			en.node.queue_free()
			enemies.erase(en)
	info.text = "Wood %d   Stone %d   Keep %d   Wave %d   Next %ds" % [wood, stone, ceili(keep_hp), wave, ceili(next_wave)]
