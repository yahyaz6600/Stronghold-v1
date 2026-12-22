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
	box(Vector3(60, 1, 60), Vector3(0, -0.5, 0), Color("5b8c3a"))
	box(Vector3(4, 4, 4), Vector3(0, 2, 0), Color("b8a98a"))
	cam = Camera3D.new()
	cam.position = Vector3(0, 22, 18)
	cam.rotation_degrees.x = -50
	add_child(cam)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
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
		b.custom_minimum_size = Vector2(180, 100)
		b.pressed.connect(func(): selected = n)
		bar.add_child(b)

func _unhandled_input(e):
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			drag = 0.0
		elif keep_hp <= 0:
			get_tree().reload_current_scene()
		elif drag < 20:
			place(e.position)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		drag += e.relative.length()
		cam.position.x = clamp(cam.position.x - e.relative.x * 0.04, -25.0, 25.0)
		cam.position.z = clamp(cam.position.z - e.relative.y * 0.04, -10.0, 45.0)

func place(screen):
	var hit = Plane(Vector3.UP, 0).intersects_ray(cam.project_ray_origin(screen), cam.project_ray_normal(screen))
	if hit == null:
		return
	var cell = Vector2i(roundi(hit.x / 2), roundi(hit.z / 2))
	var c = COSTS[selected]
	if buildings.has(cell) or Vector2(cell).length() < 2 or wood < c[0] or stone < c[1]:
		return
	wood -= c[0]
	stone -= c[1]
	var h = {"Wall": 2.0, "Tower": 4.0, "Wood": 1.0, "Stone": 1.0}[selected]
	var col = {"Wall": Color.GRAY, "Tower": Color.SLATE_GRAY, "Wood": Color.SADDLE_BROWN, "Stone": Color.LIGHT_GRAY}[selected]
	var node = box(Vector3(1.9, h, 1.9), Vector3(cell.x * 2, h / 2, cell.y * 2), col)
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
			p.y = 0.7
			enemies.append({"node": box(Vector3(0.8, 1.4, 0.8), p, Color.DARK_RED), "hp": 10.0})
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
