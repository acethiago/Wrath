extends RefCounted

static var bumps: NoiseTexture2D

static func bump():
	if bumps == null:
		var noise = FastNoiseLite.new()
		noise.frequency = 0.03
		noise.fractal_octaves = 5
		bumps = NoiseTexture2D.new()
		bumps.seamless = true
		bumps.as_normal_map = true
		bumps.bump_strength = 6.0
		bumps.noise = noise
	return bumps

static func mat(c, glow = 0.0):
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.75
	if c.is_equal_approx(Color("d4a437")) or c.is_equal_approx(Color("b8c0c8")):
		m.metallic = 0.9
		m.roughness = 0.28
	if glow == 0:
		m.normal_enabled = true
		m.normal_texture = bump()
		m.normal_scale = 0.8
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.8
	if glow > 0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

static func part(p, mesh, c, pos, rot = Vector3.ZERO, glow = 0.0):
	var n = MeshInstance3D.new()
	mesh.material = mat(c, glow)
	n.mesh = mesh
	n.position = pos
	n.rotation_degrees = rot
	p.add_child(n)
	return n

static func box(x, y, z):
	var m = BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

static func cyl(top, bottom, h):
	var m = CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	return m

static func ball(r):
	var m = SphereMesh.new()
	m.radius = r
	m.height = r * 2
	return m

static func ring(a, b):
	var m = TorusMesh.new()
	m.inner_radius = a
	m.outer_radius = b
	return m

static func pivot(p, id, pos):
	var n = Node3D.new()
	n.name = id
	n.position = pos
	p.add_child(n)
	return n

# kind: -1 herói, -2 esqueleto, 0..6 chefes
static func character(kind):
	var f = Node3D.new()
	var skins = [Color("c98f65"), Color("d8d2bd"), Color("d9a47a"), Color("8e3b2e"), Color("7fa35a"), Color("5f9ea8"), Color("f0b84a"), Color("4b3a73"), Color("e0b193")]
	var cloths = [Color("7a1f1f"), Color("4a4038"), Color("2f8f9d"), Color("2b1714"), Color("2f4a2a"), Color("1f4e79"), Color("c8641e"), Color("1a1433"), Color("e9e4d4")]
	var i = kind + 2 if kind >= 0 else (0 if kind == -1 else 1)
	var skin = skins[i]
	var cloth = cloths[i]
	var gold = Color("d4a437")
	var steel = Color("b8c0c8")
	for s in [-1, 1]:
		var leg = pivot(f, "L" if s < 0 else "R", Vector3(s * 0.2, 0.9, 0))
		part(leg, cyl(0.15, 0.11, 0.9), skin, Vector3(0, -0.45, 0))
		part(leg, box(0.26, 0.18, 0.42), Color("3b2a1c"), Vector3(0, -0.85, -0.08))
		part(f, ball(0.19), gold if kind >= 0 else cloth, Vector3(s * 0.45, 1.75, 0))
		part(f, ball(0.045), Color("ff3b20") if kind != -1 else Color.BLACK, Vector3(s * 0.11, 2.14, -0.26), Vector3.ZERO, 0.0 if kind == -1 else 3.0)
	part(f, cyl(0.42, 0.28, 0.85), skin, Vector3(0, 1.4, 0))
	part(f, cyl(0.32, 0.45, 0.45), cloth, Vector3(0, 0.95, 0))
	part(f, ring(0.27, 0.36), gold, Vector3(0, 1.12, 0))
	part(f, ball(0.29), skin, Vector3(0, 2.1, 0))
	part(f, cyl(0.12, 0.15, 0.2), skin, Vector3(0, 1.88, 0))
	part(f, box(0.1, 0.12, 0.1), skin.darkened(0.1), Vector3(0, 2.08, -0.29))
	for s in [-1, 1]:
		part(f, ball(0.2), skin, Vector3(s * 0.17, 1.62, -0.22)).scale = Vector3(1.1, 0.8, 0.6)
		for y in [1.24, 1.39]:
			part(f, ball(0.09), skin, Vector3(s * 0.09, y, -0.29)).scale.z = 0.6
		var limb = f.get_node("L" if s < 0 else "R")
		part(limb, ball(0.14), skin, Vector3(0, -0.45, -0.02))
		part(limb, cyl(0.15, 0.12, 0.35), Color("5a3a20"), Vector3(0, -0.67, 0))
	part(f, cyl(0.1, 0.1, 0.7), skin, Vector3(-0.55, 1.4, 0), Vector3(0, 0, -15))
	var arm = pivot(f, "Arm", Vector3(0.5, 1.7, 0))
	part(arm, cyl(0.11, 0.09, 0.7), skin, Vector3(0.08, -0.35, 0))
	var w = pivot(arm, "W", Vector3(0.12, -0.7, 0))
	var glove = pivot(arm, "Hand", Vector3(0.11, -0.68, 0))
	part(glove, ball(0.13), skin, Vector3.ZERO)
	part(glove, cyl(0.13, 0.11, 0.25), Color("5a3a20"), Vector3(-0.02, 0.22, 0))
	part(w, box(0.07, 0.07, 0.35), Color("3b2a1c"), Vector3.ZERO)
	part(w, box(0.4, 0.09, 0.09), gold, Vector3(0, 0, -0.2))
	part(w, box(0.14, 0.04, 1.2), steel, Vector3(0, 0, -0.82))
	if kind == -1:
		part(f, box(0.75, 1.3, 0.07), cloth, Vector3(0, 1.15, 0.42), Vector3(14, 0, 0))
		part(f, ball(0.3), Color("2a1a10"), Vector3(0, 2.2, 0.08))
		part(f, box(0.12, 0.8, 0.05), Color("b01818"), Vector3(-0.12, 1.45, -0.4), Vector3(0, 0, 35))
	elif kind == -2:
		part(f, cyl(0.05, 0.33, 0.3), Color("6b5a3a"), Vector3(0, 2.38, 0))
		for y in [1.25, 1.45, 1.65]:
			part(f, box(0.6, 0.07, 0.1), skin, Vector3(0, y, -0.34))
		part(f, cyl(0.4, 0.4, 0.08), Color("6b4a2a"), Vector3(-0.7, 1.25, -0.2), Vector3(90, 0, 0))
	for s in [-1, 1]:
		if kind == 0:
			for k in 3:
				part(f, box(0.45 - k * 0.1, 0.07, 0.04), Color.WHITE, Vector3(s * (0.45 + k * 0.05), 2.2 + k * 0.1, 0), Vector3(0, 0, s * 30), 0.6)
		elif kind == 1:
			part(f, cyl(0.0, 0.11, 0.65), Color("eee3c4"), Vector3(s * 0.3, 2.42, 0), Vector3(0, 0, -s * 40))
		elif kind == 5:
			for k in 3:
				part(f, box(1.3 - k * 0.3, 0.3, 0.05), cloth.lightened(k * 0.15), Vector3(s * (0.9 - k * 0.1), 1.9 - k * 0.35, 0.4), Vector3(0, -s * 20, s * 25))
	if kind == 1:
		w.scale = Vector3(2.2, 2.2, 1.3)
		part(f, box(0.9, 1.4, 0.08), Color("8a0f0f"), Vector3(0, 1.2, 0.46), Vector3(12, 0, 0))
	elif kind == 2:
		for k in 10:
			var a = k * TAU / 10
			var p = Vector3(cos(a) * 0.3, 2.35, sin(a) * 0.3)
			part(f, cyl(0.04, 0.08, 0.5), Color("3f8f3a"), p, Vector3(sin(a) * 50, 0, -cos(a) * 50))
			part(f, ball(0.085), Color("8fd14f"), p + Vector3(cos(a) * 0.2, 0.16, sin(a) * 0.2))
		for k in 6:
			part(f, ball(0.34 - k * 0.04), skin.darkened(0.2), Vector3(sin(k) * 0.3, 0.3, 0.3 + k * 0.33))
	elif kind == 3 or kind == 6:
		part(f, cyl(0.0, 0.26, 0.7 if kind == 3 else 1.0), Color("eef2f5"), Vector3(0, 1.75, -0.25), Vector3(180, 0, 0))
		part(f, cyl(0.34, 0.27, 0.2), gold, Vector3(0, 2.42, 0), Vector3.ZERO, 0.5)
		for k in [-1, 0, 1]:
			if kind == 3:
				part(w, box(0.07, 0.07, 0.6), gold, Vector3(k * 0.25, 0, -1.6))
		if kind == 6:
			for k in 4:
				part(w, box(0.12, 0.12, 0.55), Color("fff27a"), Vector3((k % 2) * 0.22 - 0.1, 0, -0.5 - k * 0.42), Vector3(0, 35 if k % 2 == 0 else -35, 0), 4.0)
	elif kind == 4:
		part(f, ring(0.55, 0.65), Color("ffd54a"), Vector3(0, 2.15, 0.2), Vector3(90, 0, 0), 3.0)
		for k in 12:
			var a = k * TAU / 12
			part(f, cyl(0.0, 0.07, 0.4), Color("ffb000"), Vector3(cos(a) * 0.82, 2.15 + sin(a) * 0.82, 0.2), Vector3(0, 0, rad_to_deg(a) - 90), 3.0)
	return f

static func scenery(world, region):
	var floors = [Color("8a7758"), Color("6e3b30"), Color("4f5e46"), Color("3d5b6b"), Color("a8763e"), Color("2e2a45"), Color("b9b6c6")]
	var skies = [Color("8fb8d8"), Color("7a2e22"), Color("56705a"), Color("356a8c"), Color("e89a4a"), Color("120f2a"), Color("9aa8d0")]
	var c = floors[region]
	part(world, box(76, 1, 76), c.darkened(0.35), Vector3(0, -0.55, 0))
	for x in range(-9, 10):
		for z in range(-9, 10):
			part(world, box(3.95, 0.1, 3.95), c.darkened(randf() * 0.18), Vector3(x * 4, -0.05, z * 4))
	var stone = c.lightened(0.45)
	for s in [-1, 1]:
		for z in range(-32, 33, 8):
			var h = randf_range(3.0, 6.0)
			part(world, box(1.6, 0.4, 1.6), stone, Vector3(s * 37, 0.2, z))
			part(world, cyl(0.5, 0.6, h), stone, Vector3(s * 37, h / 2, z))
			part(world, box(1.5, 0.35, 1.5), stone, Vector3(s * 37, h, z))
		for z in [-18, -6, 6, 18]:
			var p = Vector3(s * 34, 0, z)
			part(world, cyl(0.45, 0.2, 1.2), Color("4a3524"), p + Vector3(0, 0.6, 0))
			part(world, cyl(0.0, 0.35, 0.9), Color("ff7a18"), p + Vector3(0, 1.6, 0), Vector3.ZERO, 3.0)
			var fire = CPUParticles3D.new()
			var spark = ball(0.12)
			spark.material = mat(Color("ff8a20"), 4.0)
			fire.mesh = spark
			fire.amount = 40
			fire.lifetime = 0.8
			fire.direction = Vector3.UP
			fire.spread = 15.0
			fire.gravity = Vector3(0, 2, 0)
			fire.initial_velocity_min = 0.4
			fire.initial_velocity_max = 1.4
			var fade = Curve.new()
			fade.add_point(Vector2(0, 1))
			fade.add_point(Vector2(1, 0))
			fire.scale_amount_curve = fade
			fire.position = p + Vector3(0, 1.4, 0)
			world.add_child(fire)
			var l = OmniLight3D.new()
			l.light_color = Color("ff9a3c")
			l.omni_range = 8
			l.light_energy = 2
			l.position = p + Vector3(0, 2, 0)
			world.add_child(l)
		part(world, box(2.4, 6, 2.4), stone.darkened(0.2), Vector3(s * 5, 3, -39))
	part(world, box(13, 1.4, 2.6), stone, Vector3(0, 6.5, -39))
	for k in 30:
		var h = randf_range(16, 34)
		part(world, cyl(0.0, h * 0.7, h), skies[region].darkened(0.45), Vector3(cos(k * TAU / 30) * 90, h / 2 - 3, sin(k * TAU / 30) * 90))
	clutter(world, c)
	clutter(world, c)
	# trilha de onde o Aren veio e ruínas da próxima região ao longe
	for k in 18:
		part(world, box(6.5, 0.6, 0.95), Color("8d8272").darkened(randf() * 0.2), Vector3(0, -0.3, 38.5 + k))
	temple(world, Vector3(0, 0, -75), stone)
	part(world, ball(3.5), Color("dfe6ff"), Vector3(-30, 38, -60), Vector3.ZERO, 1.6)
	for k in 120:
		var a = randf() * TAU
		part(world, ball(0.12), Color.WHITE, Vector3(cos(a) * 80, randf_range(18, 60), sin(a) * 80), Vector3.ZERO, 2.0)
	return skies[region].darkened(0.7)

static func path(world):
	for k in 17:
		part(world, box(6.5, 0.6, 0.95), Color("8d8272").darkened(randf() * 0.2), Vector3(0, -0.3, -38.5 - k))
	for s in [-1, 1]:
		for k in 4:
			part(world, cyl(0.2, 0.3, 1.4), Color("6d665c"), Vector3(s * 3.5, 0.7, -40 - k * 4))
			part(world, ball(0.22), Color("ffc860"), Vector3(s * 3.5, 1.6, -40 - k * 4), Vector3.ZERO, 3.0)
	part(world, cyl(1.5, 1.5, 6), Color("fff0b0"), Vector3(0, 3, -55), Vector3.ZERO, 1.5)

static func arena(world, region, c):
	for r in [4.0, 8.0, 12.0]:
		part(world, ring(r, r + 0.15), c, Vector3(0, 0.02, 0), Vector3.ZERO, 2.0)
	for k in 10:
		var t = k * TAU / 10 + 0.3
		var p = Vector3(cos(t) * 22.0, 0, sin(t) * 22.0)
		part(world, cyl(0.2, 1.1, 8 + (k % 3) * 2), Color("25202a"), p + Vector3(0, 4, 0))
		part(world, ball(0.5), c, p + Vector3(0, 9 + (k % 3), 0), Vector3.ZERO, 4.0)
	var rain = CPUParticles3D.new()
	var dot = ball(0.06)
	dot.material = mat(c, 3.0)
	rain.mesh = dot
	rain.amount = 150
	rain.lifetime = 4.0
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(24, 0.5, 24)
	rain.gravity = Vector3(0, -2 if region % 2 == 0 else -6, 0)
	rain.position.y = 9
	world.add_child(rain)

static func burst(world, pos, c):
	var b = CPUParticles3D.new()
	var dot = ball(0.07)
	dot.material = mat(c, 1.0)
	b.mesh = dot
	b.amount = 20
	b.lifetime = 0.5
	b.one_shot = true
	b.explosiveness = 1.0
	b.spread = 180.0
	b.initial_velocity_min = 2.0
	b.initial_velocity_max = 6.0
	b.position = pos
	world.add_child(b)
	b.emitting = true
	b.finished.connect(b.queue_free)

static func post(world, pos, shop):
	var n = pivot(world, "Post", pos)
	part(n, box(3, 0.2, 2), Color("5a3a20"), Vector3(0, 3, 0))
	for s in [-1, 1]:
		part(n, cyl(0.1, 0.1, 3), Color("5a3a20"), Vector3(s * 1.4, 1.5, -0.8))
	if shop:
		part(n, box(2.6, 1, 0.8), Color("6b4426"), Vector3(0, 0.5, 0))
		for k in 4:
			part(n, box(0.12, 1.5, 0.05), Color("b8c0c8"), Vector3(-0.9 + k * 0.6, 1.8, -0.5))
	else:
		part(n, box(0.6, 0.7, 0.6), Color("333338"), Vector3(0, 0.35, 0))
		part(n, box(1.4, 0.35, 0.6), Color("555560"), Vector3(0, 0.88, 0))
		part(n, ball(0.45), Color("ff6a10"), Vector3(1.1, 0.4, -0.3), Vector3.ZERO, 3.0)
	var l = Label3D.new()
	l.text = "ARMEIRO" if shop else "FERREIRO"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 80
	l.position.y = 3.6
	n.add_child(l)

static func weapon(hero, c, size, twin, fire):
	var arm = hero.get_node("Arm")
	var w = arm.get_node("W")
	w.scale = Vector3(size, size, size)
	for n in w.get_children() + arm.get_children():
		if n.name.begins_with("Twin"):
			n.free()
	var blade = w.get_child(2)
	blade.mesh.material = mat(c, 2.5 if fire else 0.0)
	if twin:
		var extra = part(arm, box(0.12, 0.04, 1.1), c, Vector3(-1.2, -0.7, -0.8))
		extra.name = "Twin"

static func spot():
	while true:
		var p = Vector3(randf_range(-35, 35), 0, randf_range(-35, 35))
		# deixa livres o centro dos postos e a saída
		if p.length() > 10 and not (abs(p.x) < 5 and p.z < -15):
			return p

static func clutter(world, c):
	var stone = c.lightened(0.25)
	for k in 90:
		var p = spot()
		part(world, ball(randf_range(0.15, 0.5)), stone.darkened(randf() * 0.4), p, Vector3(randf() * 180, randf() * 180, 0))
	for k in 70:
		var p = spot()
		for j in 3:
			part(world, cyl(0.0, 0.07, randf_range(0.4, 0.9)), Color("4d5230"), p + Vector3(j * 0.15, 0.3, randf() * 0.2), Vector3(randf_range(-20, 20), 0, randf_range(-20, 20)))
	for k in 14:
		var p = spot()
		var wood = Color("2e2018")
		part(world, cyl(0.15, 0.4, 4), wood, p + Vector3(0, 2, 0))
		for j in 4:
			var s = -1 if j % 2 == 0 else 1
			part(world, cyl(0.03, 0.12, 1.8), wood, p + Vector3(s * 0.6, 2.4 + j * 0.45, 0), Vector3(0, 0, -s * 50))
	for k in 10:
		var p = spot()
		var turn = randf() * 180
		var wall = pivot(world, "Ruin", p)
		wall.rotation_degrees.y = turn
		for j in 4:
			var h = randf_range(0.6, 3.0)
			part(wall, box(0.9, h, 0.6), stone.darkened(randf() * 0.3), Vector3(j * 0.95 - 1.4, h / 2, 0))
	for k in 8:
		var p = spot()
		part(world, cyl(0.5, 0.55, 3.5), stone, p + Vector3(0, 0.5, 0), Vector3(0, randf() * 180, 90))
	for k in 25:
		var p = spot()
		part(world, ball(0.22), Color("cfc8b0"), p + Vector3(0, 0.15, 0))
		part(world, cyl(0.05, 0.05, 0.8), Color("cfc8b0"), p + Vector3(0.45, 0.06, 0.2), Vector3(90, randf() * 180, 0))

static func slash(hero, c, step, size):
	var mesh = ImmediateMesh.new()
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c.lightened(0.4), 0.8)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, m)
	for k in 17:
		var a = -1.6 + k * 0.2
		var dir = Vector3(sin(a), 0, -cos(a))
		mesh.surface_add_vertex(dir * 1.2 * size)
		mesh.surface_add_vertex(dir * 2.6 * size)
	mesh.surface_end()
	var n = MeshInstance3D.new()
	n.mesh = mesh
	n.position.y = 1.3
	n.rotation.z = [0.25, -0.25, 1.35][step]
	hero.add_child(n)
	var t = n.create_tween()
	t.tween_property(m, "albedo_color:a", 0.0, 0.22)
	t.tween_callback(n.queue_free)

static func smith(world, pos):
	var f = character(-1)
	f.position = pos
	f.rotation_degrees.y = 100
	f.scale = Vector3.ONE * 1.35
	world.add_child(f)
	part(f, cyl(0.25, 0.02, 0.6), Color("bdb6ac"), Vector3(0, 1.8, -0.25))
	part(f, box(0.62, 1.0, 0.08), Color("4a2c16"), Vector3(0, 1.05, -0.43))
	var arm = f.get_node("Arm")
	arm.get_node("W").visible = false
	part(arm, cyl(0.05, 0.05, 0.8), Color("5a3a20"), Vector3(0.12, -0.7, -0.35), Vector3(90, 0, 0))
	part(arm, box(0.45, 0.28, 0.28), Color("555560"), Vector3(0.12, -0.7, -0.75))
	var t = arm.create_tween().set_loops()
	t.tween_property(arm, "rotation:x", 2.0, 0.5)
	t.tween_property(arm, "rotation:x", 0.4, 0.15)
	t.tween_interval(0.3)
	var l = Label3D.new()
	l.text = "Brontes"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 56
	l.position.y = 2.8
	f.add_child(l)

static func temple(world, pos, c):
	part(world, box(26, 3, 12), c.darkened(0.3), pos + Vector3(0, 1.5, 0))
	for k in 7:
		var h = 12.0 if k != 4 else 6.0
		part(world, cyl(0.8, 1.0, h), c, pos + Vector3(-12 + k * 4, 3 + h / 2, 4))
	part(world, box(16, 2, 4), c, pos + Vector3(-5, 16, 4))

static func house(world, pos, turn):
	var n = pivot(world, "House", pos)
	n.rotation_degrees.y = turn
	var wall = Color("8a7a66")
	for k in 5:
		var h = [3.0, 2.4, 0.6, 1.5, 2.8][k]
		part(n, box(1.2, h, 0.4), wall.darkened(randf() * 0.25), Vector3(k * 1.2 - 2.4, h / 2, -2))
	for s in [-1, 1]:
		part(n, box(0.4, 2.0, 3.6), wall.darkened(0.15), Vector3(s * 2.9, 1, -0.2))
	for k in 3:
		part(n, box(0.25, 0.25, 4.5), Color("24160e"), Vector3(k * 1.5 - 1.5, 1.2, 0), Vector3(28, k * 25, 0))
	part(n, ball(0.3), Color("ff5a10"), Vector3(1.6, 0.2, -1), Vector3.ZERO, 3.0)

static func person(world, pos, c):
	var n = pivot(world, "Person", pos)
	part(n, cyl(0.25, 0.5, 1.4), c, Vector3(0, 0.7, 0))
	part(n, ball(0.27), Color("c98f65"), Vector3(0, 1.65, 0))
	part(n, ball(0.29), c.darkened(0.3), Vector3(0, 1.75, -0.08))
	for s in [-1, 1]:
		part(n, cyl(0.08, 0.08, 0.7), c, Vector3(s * 0.38, 1.05, 0), Vector3(0, 0, s * 20))
		part(n, ball(0.035), Color("1a1008"), Vector3(s * 0.09, 1.68, 0.24))
	var t = n.create_tween().set_loops()
	t.tween_property(n, "rotation:y", 0.5, randf_range(1.5, 3.0))
	t.tween_property(n, "rotation:y", -0.5, randf_range(1.5, 3.0))

static func village(world):
	for p in [Vector3(-16, 0, -8), Vector3(16, 0, -10), Vector3(-18, 0, 12), Vector3(17, 0, 14), Vector3(-8, 0, -22), Vector3(10, 0, -23)]:
		house(world, p, rad_to_deg(atan2(-p.x, -p.z)))
	part(world, cyl(1.6, 1.8, 1), Color("6d665c"), Vector3(0, 0.5, -9))
	part(world, cyl(1.3, 1.3, 0.1), Color("2a5a70"), Vector3(0, 1.0, -9))

static func petrify(node):
	if node is MeshInstance3D:
		node.material_override = mat(Color("6a645e"))
	for child in node.get_children():
		petrify(child)

static func cover(world):
	for s in [-1, 1]:
		var statue = character(6 if s > 0 else 1)
		petrify(statue)
		statue.scale = Vector3.ONE * 6
		statue.position = Vector3(s * 14, 0, -12)
		statue.rotation_degrees.y = 180 + s * 25
		world.add_child(statue)
	temple(world, Vector3(0, 0, -28), Color("7a7066"))
