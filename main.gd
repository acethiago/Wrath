extends Node3D

const Art = preload("res://art.gd")
const SAVE = "user://save.json"
const BOSSES = [
	["Dromo, o Mensageiro", "Sandálias do Vento (mais velocidade)", Color.CYAN],
	["Vorax, Filho da Guerra", "Lâmina Rubra (mais dano)", Color.DARK_RED],
	["Esteno, a Górgona", "Égide de Pedra (menos dano recebido)", Color.DARK_GREEN],
	["Nereu, o Velho do Mar", "Lâminas das Marés (golpe em 360 graus)", Color.BLUE],
	["Hélio, o Sol", "Coração Solar (regenera vida)", Color.ORANGE],
	["Nix, a Noite", "Manto da Noite (esquiva mais longa)", Color.PURPLE],
	["Zeus, o Rei dos Deuses", "Raio Celeste (poder que atinge todos)", Color.GOLD]]

var env: Environment
var clock = 0.0
# nome, preço, dano, alcance, intervalo, cor
const WEAPONS = [
	["Velha Lâmina", 0, 18, 1.0, 0.35, Color("9a8f80")],
	["Gládio de Bronze", 25, 24, 1.0, 0.32, Color("c88a3a")],
	["Espada Espartana", 60, 32, 1.15, 0.34, Color("b8c0c8")],
	["Lâminas Gêmeas", 110, 28, 1.1, 0.2, Color("d0e8ff")],
	["Montante do Titã", 200, 60, 1.5, 0.55, Color("707888")],
	["Lâmina de Fogo", 320, 55, 1.35, 0.3, Color("ff6a10")]]
var yaw = 0.0
var tilt = 4.5
var cam_id = -1
var open = false
var near = ""
var barrier: Node3D
var zone: Node3D
var zone_time = 3.0
var shake = 0.0
var jump = 0.0
var combo = 0
var guard = 0.0
var folk = []
var talk = ""
var fade: ColorRect
var finishing = false
var music: AudioStreamPlayer
var tracks = []
const CONFIG = "user://config.json"
var cfg = {"vol": 1.0, "sens": 1.0, "shake": 1, "shadow": 1, "dif": 1}
var in_title = false
var sun: DirectionalLight3D
var logo: Label
var rage = 0.0
var fury = 0.0
var last_hp = 100.0
var arrows = []
var orbs = []
var sounds = {}
var bar_rage: ProgressBar
var data = {"stage": 1, "n": 0, "metal": 0, "arma": 0, "armadura": 0, "poder": 0, "refuge": 0, "own": 1, "eq": 0}
var hero: Node3D
var cam: Camera3D
var world: Node3D
var foes = []
var props = []
var hp = 100.0
var st = 100.0
var cool = 0.0
var dodge = 0.0
var power_cool = 0.0
var busy = true
var joy_id = -1
var joy_from = Vector2.ZERO
var joy = Vector2.ZERO
var ui: CanvasLayer
var hud: Label
var bar_hp: ProgressBar
var bar_st: ProgressBar
var panel: VBoxContainer
var buttons = {}

func mesh(parent, shape, color, pos):
	var m = MeshInstance3D.new()
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	shape.material = mat
	m.mesh = shape
	m.position = pos
	parent.add_child(m)
	return m

func box(size):
	var b = BoxMesh.new()
	b.size = size
	return b

func fighter(kind, size):
	var f = Art.character(kind)
	f.scale = Vector3.ONE * size
	add_child(f)
	return f

func swing(n, step = 0):
	var arm = n.get_node("Arm")
	var t = arm.create_tween()
	var from = [Vector3(1.7, 1.1, 0), Vector3(1.5, -1.3, 0), Vector3(3.0, 0, 0)][step]
	var to = [Vector3(1.3, -1.4, 0), Vector3(1.6, 1.2, 0), Vector3(0.3, 0, 0)][step]
	t.tween_property(arm, "rotation", from, 0.07)
	t.tween_property(arm, "rotation", to, 0.1).set_trans(Tween.TRANS_EXPO)
	t.tween_property(arm, "rotation", Vector3.ZERO, 0.14)

func walk(n, moving):
	var a = sin(clock * 10) * 0.6 if moving else 0.0
	n.get_node("L").rotation.x = a
	n.get_node("R").rotation.x = -a

func _ready():
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	sun.light_color = Color("c4d0ff")
	sun.light_energy = 0.9
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a8aa0")
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_density = 0.016
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam = Camera3D.new()
	add_child(cam)
	hero = fighter(-1, 1.0)
	ui = CanvasLayer.new()
	add_child(ui)
	bar_hp = bar(Color.FIREBRICK, 20)
	bar_st = bar(Color.SEA_GREEN, 55)
	bar_rage = bar(Color.ORANGE_RED, 90)
	sounds = {"swing": tone(500, 0.12, 0.9), "hit": tone(140, 0.15, 0.6), "hurt": tone(90, 0.3, 0.3), "heal": tone(880, 0.25, 0.0), "rage": tone(70, 0.9, 0.5)}
	hud = Label.new()
	hud.position = Vector2(20, 125)
	ui.add_child(hud)
	for k in ["ATACAR", "ESQUIVA", "PODER", "PULAR", "IRA", "PAUSA", "DEFESA", "FINALIZAR"]:
		var l = Button.new()
		l.text = k
		l.size = Vector2(160, 120)
		l.add_theme_font_size_override("font_size", 26)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(l)
		buttons[k] = l
	panel = VBoxContainer.new()
	ui.add_child(panel)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.size = Vector2(4000, 3000)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	logo = Label.new()
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.text = "THE WRATH OF A\nMORTAL"
	logo.add_theme_font_size_override("font_size", 76)
	logo.add_theme_color_override("font_color", Color("d8d2c8"))
	logo.add_theme_constant_override("outline_size", 18)
	logo.add_theme_color_override("font_outline_color", Color("8a0a0a"))
	ui.add_child(logo)
	load_config()
	music = AudioStreamPlayer.new()
	add_child(music)
	tracks = [song(false), song(true)]
	load_game()
	backdrop()
	title()

func bar(color, y):
	var b = ProgressBar.new()
	b.position = Vector2(20, y)
	b.size = Vector2(360, 26)
	b.show_percentage = false
	var s = StyleBoxFlat.new()
	s.bg_color = color
	b.add_theme_stylebox_override("fill", s)
	ui.add_child(b)
	return b

func menu(text, options):
	busy = true
	joy = Vector2.ZERO
	joy_id = -1
	for c in panel.get_children():
		c.queue_free()
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(l)
	for o in options:
		var b = Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(600, 58)
		b.pressed.connect(o[1])
		panel.add_child(b)
	panel.show()

func start_stage():
	panel.hide()
	busy = false
	in_title = false
	if world:
		world.queue_free()
	for f in foes:
		f.node.queue_free()
	foes.clear()
	props.clear()
	arrows.clear()
	orbs.clear()
	fury = 0.0
	world = Node3D.new()
	add_child(world)
	var stage = int(data.stage)
	var region = int((stage - 1) / 3)
	var sky = Art.scenery(world, region)
	env.sky.sky_material.sky_horizon_color = sky
	env.sky.sky_material.ground_horizon_color = sky
	env.sky.sky_material.sky_top_color = sky.darkened(0.85)
	env.fog_light_color = sky
	hero.position = Vector3(0, 0, 30)
	hero.rotation.y = 0
	jump = 0.0
	yaw = 0.0
	zone = null
	zone_time = 3.0
	near = ""
	talk = ""
	folk.clear()
	tilt = 4.5
	fade.color = Color(0, 0, 0, 1)
	fade.create_tween().tween_property(fade, "color:a", 0.0, 0.8)
	guard = 0.0
	var rest = int(data.refuge) == 1
	var boss = not rest and stage % 3 == 0
	open = rest
	equip_look()
	Art.path(world)
	barrier = Art.part(world, Art.box(7.6, 3, 0.2), Color(1, 0.2, 0.1), Vector3(0, 1.5, -37.6), Vector3.ZERO, 2.0)
	barrier.visible = not open
	set_music(1 if boss else 0)
	if boss:
		Art.arena(world, region, BOSSES[region][2])
	hp = max_hp()
	st = 100.0
	last_hp = hp
	for i in (0 if rest or boss else 5 + stage / 3):
		var type = 1 if i % 4 == 1 else (2 if i % 5 == 4 else 0)
		add_foe(-2, [0.95, 0.9, 1.4][type], (30 + stage * 5) * [1.0, 0.7, 2.5][type], (7 + stage * 0.6) * [1.0, 0.8, 1.8][type], false)
		foes.back().type = type
		if type > 0:
			label(foes.back().node, "Arqueiro" if type == 1 else "Bruto", 3.5)
	if boss:
		add_foe(region, 1.8, 220 + region * 130, 15 + region * 4, true)
	if rest:
		Art.post(world, Vector3(-6, 0, 0), false)
		Art.smith(world, Vector3(-4.6, 0, -0.3))
		Art.village(world)
		var lines = ["Curandeira: Deixe-me cuidar dessas feridas.", "Velho: Os deuses levaram nossas casas, não nossa coragem.", "Menina: Você vai mesmo enfrentar o Olimpo?", "Pescador: O caminho ao norte leva ao próximo reino.", "Viúva: Faça-os pagar, Aren.", "Guarda: Bloqueie no último instante e eles cambaleiam."]
		var spots = [Vector3(-10, 0, 6), Vector3(10, 0, 5), Vector3(3, 0, -10), Vector3(-12, 0, -14), Vector3(13, 0, -4), Vector3(-4, 0, 14)]
		for i in min(6, 2 + int(data.n)):
			Art.person(world, spots[i], Color.from_hsv(i * 0.17, 0.35, 0.45))
			folk.append({"pos": spots[i], "line": lines[i]})
		Art.post(world, Vector3(6, 0, 0), true)
	if not rest:
		var chest = Node3D.new()
		chest.position = Vector3(randf_range(-20, 20), 0, randf_range(-20, 10))
		world.add_child(chest)
		Art.part(chest, Art.box(1.5, 0.8, 1), Color("6b3f1c"), Vector3(0, 0.4, 0))
		Art.part(chest, Art.box(1.6, 0.3, 1.1), Color("d4a437"), Vector3(0, 0.9, 0))
		label(chest, "BAÚ", 1.8)
		props.append({"node": chest, "oil": false, "chest": true})
	for i in (0 if rest else 16):
		var kind = i % 3
		var n = Node3D.new()
		n.position = Vector3(randf_range(-32, 32), 0, randf_range(-32, 24))
		world.add_child(n)
		if kind == 0:
			Art.part(n, Art.cyl(0.55, 0.55, 1.4), Color("b3261e"), Vector3(0, 0.7, 0))
			for y in [0.3, 1.1]:
				Art.part(n, Art.ring(0.52, 0.62), Color("333333"), Vector3(0, y, 0))
			label(n, "ÓLEO", 1.8)
		elif kind == 1:
			Art.part(n, Art.ring(0.35, 0.7), Color("151515"), Vector3(0, 0.2, 0))
		else:
			Art.part(n, Art.box(1, 1, 1), Color("8a5a2b"), Vector3(0, 0.5, 0))
			for r in [45, -45]:
				Art.part(n, Art.box(1.3, 0.12, 0.05), Color("4a2f16"), Vector3(0, 0.5, 0.53), Vector3(0, 0, r))
		props.append({"node": n, "oil": kind == 0})

func label(n, text, y):
	var l = Label3D.new()
	l.text = text
	l.position.y = y
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 56
	l.outline_size = 14
	n.add_child(l)

func add_foe(look, size, life, dmg, boss):
	dmg *= [0.6, 1.0, 1.5][int(cfg.dif)]
	var f = fighter(look, size)
	label(f, BOSSES[look][0] if boss else "Soldado morto", 3.1)
	f.position = Vector3(randf_range(-28, 28), 0, randf_range(-30, 6))
	foes.append({"node": f, "hp": life, "dmg": dmg, "boss": boss, "wait": 1.0, "warn": false, "type": 0, "max": life})

func max_hp():
	return 100.0 + int(data.armadura) * 25

func has(i):
	return int(data.n) > i

func _input(e):
	if busy:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			for k in buttons:
				if buttons[k].visible and buttons[k].get_global_rect().has_point(e.position):
					action(k)
					return
			if e.position.x < get_viewport().get_visible_rect().size.x / 2:
				joy_id = e.index
				joy_from = e.position
			else:
				cam_id = e.index
		elif e.index == joy_id:
			joy_id = -1
			joy = Vector2.ZERO
		elif e.index == cam_id:
			cam_id = -1
	elif e is InputEventScreenDrag:
		if e.index == joy_id:
			joy = ((e.position - joy_from) / 80.0).limit_length(1)
		elif e.index == cam_id:
			yaw -= e.relative.x * 0.007 * cfg.sens
			tilt = clamp(tilt + e.relative.y * 0.02, 2.0, 10.0)

func action(k):
	if k == "ATACAR" and cool <= 0 and st >= 12:
		st -= 12
		cool = WEAPONS[int(data.eq)][4]
		play("swing")
		swing(hero, combo)
		Art.slash(hero, WEAPONS[int(data.eq)][5], combo, WEAPONS[int(data.eq)][3])
		combo = (combo + 1) % 3
		var dmg = WEAPONS[int(data.eq)][2] + int(data.arma) * 7 + (15 if has(1) else 0)
		if fury > 0:
			dmg *= 2
		var front = -hero.global_transform.basis.z
		for f in foes.duplicate():
			var to = f.node.position - hero.position
			if to.length() < 3.5 * WEAPONS[int(data.eq)][3] and (has(3) or front.dot(to.normalized()) > 0.3):
				hurt(f, dmg)
		for p in props.duplicate():
			if p.node.position.distance_to(hero.position) < 3:
				smash(p)
	elif k == "PULAR" and hero.position.y <= 0 and st >= 10:
		st -= 10
		jump = 9.0
	elif k == "ESQUIVA" and st >= 25 and dodge <= 0:
		st -= 25
		dodge = 0.55 if has(5) else 0.3
	elif k == "DEFESA" and guard <= -0.4 and st >= 8:
		st -= 8
		guard = 0.6
		Art.burst(world, hero.position + Vector3(0, 1.4, 0), Color("60c0ff"))
	elif k == "FINALIZAR":
		finish()
	elif k == "PAUSA":
		pause()
	elif k == "IRA" and rage >= 100:
		rage = 0.0
		fury = 8.0
		play("rage")
		Art.burst(world, hero.position + Vector3(0, 1, 0), Color("ff3000"))
	elif k == "PODER" and has(6) and power_cool <= 0:
		power_cool = 10.0
		for f in foes.duplicate():
			hurt(f, 80 + int(data.poder) * 30)

func hurt(f, dmg):
	f.hp -= dmg
	play("hit")
	if fury <= 0:
		rage = min(100.0, rage + 6)
	number(f.node.position, int(dmg))
	if f.boss and f.hp > 0 and f.hp < f.max * 0.5 and not f.has("angry"):
		f.angry = true
		f.dmg *= 1.3
		f.node.scale *= 1.2
		play("rage")
		number(f.node.position + Vector3(0, 2, 0), "FÚRIA!")
	Art.burst(world, f.node.position + Vector3(0, 1.4, 0), Color("a00808"))
	shake = 0.15
	if f.hp > 0:
		return
	foes.erase(f)
	if randf() < 0.35:
		orbs.append(Art.part(world, Art.ball(0.3), Color("30ff70"), f.node.position + Vector3(0, 0.8, 0), Vector3.ZERO, 3.0))
	f.node.queue_free()
	data.metal = int(data.metal) + (20 if f.boss else 3)
	if f.boss:
		var i = int((int(data.stage) - 1) / 3)
		data.n = max(int(data.n), i + 1)

func smash(p):
	props.erase(p)
	data.metal = int(data.metal) + (20 if p.has("chest") else 2)
	if p.oil:
		for f in foes.duplicate():
			if f.node.position.distance_to(p.node.position) < 5:
				hurt(f, 60)
	p.node.queue_free()

func _process(d):
	var view = get_viewport().get_visible_rect().size
	buttons.ATACAR.position = view - Vector2(180, 150)
	buttons.ESQUIVA.position = view - Vector2(350, 130)
	buttons.PODER.position = view - Vector2(180, 280)
	buttons.PODER.visible = has(6)
	buttons.PULAR.position = view - Vector2(350, 260)
	panel.position = (view - panel.size) / 2
	shake = max(0.0, shake - d)
	var jitter = Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * int(cfg.shake)
	cam.position = hero.position + Vector3(0, tilt, 7.5).rotated(Vector3.UP, yaw) + jitter
	cam.look_at(hero.position + Vector3(0, 1.6, 0) + jitter)
	bar_hp.max_value = max_hp()
	bar_hp.value = hp
	bar_st.value = st
	bar_rage.value = rage
	buttons.IRA.position = view - Vector2(520, 150)
	buttons.IRA.visible = rage >= 100
	hud.text = "Fase %d/21   Metal: %d   %s" % [int(data.stage), int(data.metal), WEAPONS[int(data.eq)][0]]
	if int(data.refuge) == 1:
		hud.text += "\nREFÚGIO: bigorna à esquerda, armas à direita. Siga ao norte."
		if talk != "":
			hud.text += "\n" + talk
	elif open:
		hud.text += "\nCaminho aberto! Siga a luz ao norte."
	for f in foes:
		if f.boss:
			hud.text += "\n%s: %d" % [BOSSES[int((int(data.stage) - 1) / 3)][0], f.hp]
	panel.reset_size()
	logo.visible = in_title
	logo.position = Vector2((view.x - logo.size.x) / 2, 15)
	if in_title:
		panel.position.y += 90
		yaw = sin(Time.get_ticks_msec() * 0.0002) * 0.15
		tilt = 2.5
	sun.light_energy = lerp(sun.light_energy, 0.9, min(1.0, d * 6))
	if randf() < d * 0.07:
		sun.light_energy = 4.0
	for node in [bar_hp, bar_st, bar_rage, hud]:
		node.visible = not in_title
	for k in buttons:
		if in_title:
			buttons[k].visible = false
		elif k in ["ATACAR", "ESQUIVA", "PULAR", "PAUSA"]:
			buttons[k].visible = true
	buttons.PAUSA.position = Vector2(view.x - 180, 20)
	buttons.DEFESA.position = view - Vector2(520, 290)
	buttons.DEFESA.visible = not in_title
	buttons.FINALIZAR.position = Vector2(view.x / 2 - 80, view.y - 150)
	buttons.FINALIZAR.visible = not in_title and not finishing and weak_boss() != null
	if busy:
		return
	clock += d
	jump -= 24.0 * d
	hero.position.y = max(0.0, hero.position.y + jump * d)
	if hero.position.y <= 0:
		jump = 0.0
	walk(hero, joy.length() > 0.1)
	if hero.position.y > 0:
		hero.get_node("L").rotation.x = 0.9
		hero.get_node("R").rotation.x = -0.4
	cool -= d
	guard -= d
	music.volume_db = linear_to_db(max(0.001, cfg.vol * 0.5))
	dodge -= d
	power_cool -= d
	st = min(100.0, st + 22 * d)
	if has(4):
		hp = min(max_hp(), hp + 2 * d)
	var dir = Vector3(joy.x, 0, joy.y).rotated(Vector3.UP, yaw)
	var speed = 9.0 if has(0) else 6.5
	if fury > 0:
		fury -= d
		speed *= 1.25
		if randf() < d * 8:
			Art.burst(world, hero.position + Vector3(0, 1, 0), Color("ff5000"))
	for o in orbs.duplicate():
		if Vector2(o.position.x - hero.position.x, o.position.z - hero.position.z).length() < 1.5:
			hp = min(max_hp(), hp + 25)
			play("heal")
			orbs.erase(o)
			o.queue_free()
	for a in arrows.duplicate():
		a.node.position += a.dir * 14.0 * d
		a.life -= d
		var hit = Vector2(a.node.position.x - hero.position.x, a.node.position.z - hero.position.z).length() < 0.8
		if hit and dodge <= 0 and hero.position.y < 0.8:
			if guard <= 0:
				hp -= a.dmg * (0.65 if has(2) else 1.0)
			a.life = 0
		if a.life <= 0:
			arrows.erase(a)
			a.node.queue_free()
	if dodge > 0:
		speed *= 2.2
	hero.position += dir * speed * d
	hero.position.x = clamp(hero.position.x, -36, 36)
	hero.position.z = clamp(hero.position.z, -53.0 if open and abs(hero.position.x) < 3 else -36.0, 36)
	if hero.position.z < -36:
		hero.position.x = clamp(hero.position.x, -3, 3)
	if dir.length() > 0.1:
		hero.rotation.y = atan2(-dir.x, -dir.z)
	for f in foes:
		var to = hero.position - f.node.position
		to.y = 0
		var reach = 3.2 if f.boss else 1.7
		f.wait -= d * (1.6 if f.has("angry") else 1.0)
		if f.type == 1 and to.length() < 16:
			f.node.rotation.y = atan2(-to.x, -to.z)
			walk(f.node, false)
			if f.wait <= 0:
				f.wait = 2.2
				swing(f.node)
				var n = Art.part(world, Art.box(0.08, 0.08, 1.1), Color("d8c090"), f.node.position + Vector3(0, 1.3, 0), Vector3.ZERO, 0.6)
				n.rotation.y = f.node.rotation.y
				arrows.append({"node": n, "dir": to.normalized(), "dmg": f.dmg, "life": 2.0})
			continue
		walk(f.node, not f.warn and to.length() > reach)
		f.node.rotation.y = atan2(-to.x, -to.z)
		if f.warn:
			if f.wait <= 0:
				f.warn = false
				f.node.scale /= 1.2
				f.wait = 1.0
				swing(f.node)
				if Vector2(to.x, to.z).length() < reach + 0.5 and dodge <= 0 and hero.position.y < 0.8:
					if guard > 0.3:
						parry(f)
					else:
						hp -= f.dmg * (0.65 if has(2) else 1.0) * (0.4 if guard > 0 else 1.0)
		elif to.length() > reach:
			f.node.position += to.normalized() * (4.0 if f.boss else 3.0) * d
		elif f.wait <= 0:
			f.warn = true
			f.node.scale *= 1.2
			f.wait = 0.6
	if hp < last_hp:
		play("hurt")
		shake = 0.3
	last_hp = hp
	if hp <= 0:
		load_game()
		menu("Você caiu.\nA ira continua desde o último refúgio.", [["Voltar", start_stage]])
		return
	if foes.is_empty() and not open:
		open = true
		barrier.visible = false
	if open and hero.position.z < -51:
		cleared()
		return
	if int(data.refuge) == 1:
		posts()
	elif int(data.stage) % 3 == 0 and not foes.is_empty():
		hazard(d)

func cleared():
	var stage = int(data.stage)
	if int(data.refuge) == 1:
		data.refuge = 0
		save_game()
		start_stage()
		return
	if stage == 21:
		menu("Zeus caiu. Um mortal venceu o Olimpo.\nFIM", [["Recomeçar", reset]])
		return
	data.stage = stage + 1
	if stage % 3 == 0:
		data.refuge = 1
		save_game()
		menu("Você obteve: " + BOSSES[stage / 3 - 1][1] + "\n(jogo salvo)", [["Entrar no refúgio", start_stage]])
	else:
		start_stage()

func hazard(d):
	var region = int((int(data.stage) - 1) / 3)
	zone_time -= d
	if zone == null and zone_time <= 0:
		zone = Art.part(world, Art.cyl(2.4, 2.4, 0.08), BOSSES[region][2], Vector3(hero.position.x, 0.1, hero.position.z), Vector3.ZERO, 1.5)
		zone_time = 1.1
	elif zone != null and zone_time <= 0:
		Art.burst(world, zone.position + Vector3(0, 1, 0), BOSSES[region][2])
		if Vector2(hero.position.x - zone.position.x, hero.position.z - zone.position.z).length() < 2.4 and dodge <= 0 and hero.position.y < 0.8:
			hp -= 14 + region * 3
		shake = 0.4
		zone.queue_free()
		zone = null
		zone_time = 2.5

func posts():
	talk = ""
	for p in folk:
		if hero.position.distance_to(p.pos) < 3:
			talk = p.line
			if talk.begins_with("Curandeira"):
				hp = max_hp()
	var here = ""
	if hero.position.distance_to(Vector3(-6, 0, 0)) < 2.8:
		here = "forja"
	elif hero.position.distance_to(Vector3(6, 0, 0)) < 2.8:
		here = "loja"
	if here != near:
		near = here
		if here == "forja":
			refuge("")
		elif here == "loja":
			shop("")

func close():
	panel.hide()
	busy = false

func shop(msg):
	var options = []
	for i in WEAPONS.size():
		var w = WEAPONS[i]
		var tag = "em uso" if i == int(data.eq) else ("equipar" if int(data.own) & (1 << i) else "%d metais" % w[1])
		options.append(["%s | dano %d | %s" % [w[0], w[2], tag], buy.bind(i)])
	options.append(["Fechar", close])
	menu("ARMEIRO   Metais: %d\n%s" % [int(data.metal), msg], options)

func buy(i):
	if not int(data.own) & (1 << i):
		if int(data.metal) < WEAPONS[i][1]:
			shop("Metal insuficiente.")
			return
		data.metal = int(data.metal) - WEAPONS[i][1]
		data.own = int(data.own) | (1 << i)
	data.eq = i
	equip_look()
	save_game()
	shop("Arma equipada!")

func equip_look():
	var i = int(data.eq)
	var w = WEAPONS[i]
	Art.weapon(hero, w[5], w[3], i == 3, i == 5)

func refuge(msg):
	var options = []
	for k in ["arma", "armadura", "poder"]:
		if k == "poder" and not has(6):
			continue
		options.append(["Forjar %s nv %d (%d metais)" % [k, int(data[k]) + 1, cost(k)], forge.bind(k)])
	options.append(["Fechar", close])
	menu("FORJA DE BRONTES\n%s\nMetais: %d" % [msg, int(data.metal)], options)

func cost(k):
	return 10 * (int(data[k]) + 1)

func forge(k):
	if int(data.metal) < cost(k):
		refuge("Metal insuficiente.")
		return
	data.metal = int(data.metal) - cost(k)
	data[k] = int(data[k]) + 1
	save_game()
	refuge("Item melhorado!")

func save_game():
	var file = FileAccess.open(SAVE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func load_game():
	data = {"stage": 1, "n": 0, "metal": 0, "arma": 0, "armadura": 0, "poder": 0, "refuge": 0, "own": 1, "eq": 0}
	if FileAccess.file_exists(SAVE):
		var read = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if read is Dictionary:
			data.merge(read, true)

func reset():
	DirAccess.remove_absolute(SAVE)
	load_game()
	start_stage()

func tone(freq, length, noise):
	var rate = 22050
	var total = int(rate * length)
	var bytes = PackedByteArray()
	bytes.resize(total * 2)
	for i in total:
		var v = lerp(sin(TAU * freq * i / rate), randf_range(-1.0, 1.0), noise)
		bytes.encode_s16(i * 2, int(v * 9000 * (1.0 - float(i) / total)))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = bytes
	return w

func play(id):
	if cfg.vol <= 0:
		return
	var p = AudioStreamPlayer.new()
	p.volume_db = linear_to_db(cfg.vol)
	p.stream = sounds[id]
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func number(pos, value):
	var l = Label3D.new()
	l.text = str(value)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 80
	l.outline_size = 16
	l.modulate = Color.GOLD
	l.position = pos + Vector3(randf() - 0.5, 2.6, 0)
	world.add_child(l)
	var t = l.create_tween()
	t.tween_property(l, "position:y", l.position.y + 1.2, 0.5)
	t.tween_callback(l.queue_free)

func backdrop():
	world = Node3D.new()
	add_child(world)
	var sky = Art.scenery(world, 1)
	env.sky.sky_material.sky_horizon_color = sky
	env.sky.sky_material.ground_horizon_color = sky
	env.sky.sky_material.sky_top_color = sky.darkened(0.85)
	env.fog_light_color = sky
	hero.position = Vector3(0, 0, 8)
	hero.rotation.y = 0
	Art.cover(world)

func title():
	in_title = true
	set_music(0)
	var options = []
	if FileAccess.file_exists(SAVE):
		options.append(["Continuar (fase %d)" % int(data.stage), continue_game])
	options.append(["Novo jogo", ask_new])
	options.append(["Configurações", settings.bind(title)])
	options.append(["Créditos", credits])
	menu("A ira de um homem contra os deuses", options)

func continue_game():
	load_game()
	start_stage()

func ask_new():
	if FileAccess.file_exists(SAVE):
		menu("Começar de novo apaga o jogo salvo.", [["Sim, apagar e começar", new_game], ["Voltar", title]])
	else:
		new_game()

func new_game():
	DirAccess.remove_absolute(SAVE)
	load_game()
	save_game()
	menu("Os deuses queimaram a aldeia de Aren.\nEle não tem sangue divino, só ódio e uma velha lâmina.\nBrontes, o ferreiro ciclope, será seu único aliado.", [["Começar", start_stage]])

func credits():
	menu("CRÉDITOS\n\nIdeia e direção: você\nProgramação: Claude, IA da Anthropic\nMotor: Godot 4", [["Voltar", title]])

func settings(back):
	menu("CONFIGURAÇÕES", [
		["Volume: %d%%" % int(cfg.vol * 100), change.bind("vol", [0.0, 0.5, 1.0], back)],
		["Sensibilidade da câmera: %.1f" % cfg.sens, change.bind("sens", [0.5, 1.0, 1.5, 2.0], back)],
		["Tremor da tela: " + ("sim" if int(cfg.shake) else "não"), change.bind("shake", [0, 1], back)],
		["Sombras: " + ("sim" if int(cfg.shadow) else "não"), change.bind("shadow", [0, 1], back)],
		["Dificuldade: " + ["Fácil", "Normal", "Difícil"][int(cfg.dif)], change.bind("dif", [0, 1, 2], back)],
		["Voltar", back]])

func change(key, values, back):
	var i = 0
	for k in values.size():
		if is_equal_approx(values[k], cfg[key]):
			i = k
	cfg[key] = values[(i + 1) % values.size()]
	sun.shadow_enabled = int(cfg.shadow) == 1
	var file = FileAccess.open(CONFIG, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(cfg))
	settings(back)

func load_config():
	if FileAccess.file_exists(CONFIG):
		var read = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
		if read is Dictionary:
			cfg.merge(read, true)
	sun.shadow_enabled = int(cfg.shadow) == 1

func pause():
	menu("PAUSA\nA dificuldade vale a partir da próxima fase.\nO jogo salva ao chegar nos refúgios.", [["Voltar ao jogo", close], ["Configurações", settings.bind(pause)], ["Menu principal", quit_to_title]])

func quit_to_title():
	for f in foes:
		f.node.queue_free()
	foes.clear()
	props.clear()
	arrows.clear()
	orbs.clear()
	world.queue_free()
	load_game()
	backdrop()
	title()

func parry(f):
	f.wait = 2.5
	rage = min(100.0, rage + 25)
	number(f.node.position + Vector3(0, 1, 0), "PERFEITO!")
	Art.burst(world, hero.position + Vector3(0, 1.5, 0), Color("ffe080"))
	hurt(f, 30 + int(data.arma) * 10)

func weak_boss():
	for f in foes:
		if f.boss and f.hp <= f.max * 0.2 and f.node.position.distance_to(hero.position) < 6:
			return f
	return null

func finish():
	var f = weak_boss()
	if f == null or finishing:
		return
	finishing = true
	Engine.time_scale = 0.25
	dodge = 0.5
	var to = f.node.position - hero.position
	hero.rotation.y = atan2(-to.x, -to.z)
	swing(hero, 2)
	Art.slash(hero, Color.RED, 2, 2.0)
	await get_tree().create_timer(0.8, true, false, true).timeout
	Engine.time_scale = 1.0
	finishing = false
	if f in foes:
		data.metal = int(data.metal) + 30
		for k in 5:
			Art.burst(world, f.node.position + Vector3(0, 0.5 + k * 0.6, 0), Color("c00000"))
		shake = 0.6
		hurt(f, 99999)

func set_music(i):
	if music.stream != tracks[i]:
		music.stream = tracks[i]
		music.play()

func song(battle):
	var rate = 22050
	var total = rate * 8
	var bytes = PackedByteArray()
	bytes.resize(total * 2)
	var notes = [110.0, 130.8, 98.0, 82.4]
	for i in total:
		var t = float(i) / rate
		var v = sin(TAU * notes[int(t / 2) % 4] * t) * 0.35 * sin(PI * fmod(t, 2.0) / 2.0)
		if battle:
			var beat = fmod(t, 0.5)
			v += sin(TAU * 60 * beat) * exp(-beat * 12)
		bytes.encode_s16(i * 2, int(clamp(v, -1.0, 1.0) * 9000))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = bytes
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = total
	return w
