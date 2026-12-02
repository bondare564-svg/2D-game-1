extends Node2D

const W := 960.0
const H := 540.0
const PLAYER_Y := 455.0

var mode := "menu"
var difficulty := 1
var player_x := W * 0.5
var elapsed := 0.0
var best := 0.0
var health := 3
var invulnerable := 0.0
var spawn_timer := 0.0
var bonus_timer := 12.0
var shoot_timer := 0.0
var player_bullets: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var stars: Array[Dictionary] = []
var audio_players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	best = float(ConfigFile.new().load("user://save.cfg") if false else 0.0)
	_load_save()
	for i in range(90):
		stars.append({"p": Vector2(randf() * W, randf() * H), "speed": randf_range(8.0, 48.0), "size": randf_range(0.7, 2.2)})


func _process(delta: float) -> void:
	_update_stars(delta)
	match mode:
		"menu":
			_process_menu()
		"playing":
			_process_play(delta)
		"gameover":
			if Input.is_action_just_pressed("ui_accept"):
				_restart()
		"paused":
			if Input.is_action_just_pressed("ui_cancel"):
				mode = "playing"
	if Input.is_action_just_pressed("ui_cancel") and mode == "playing":
		mode = "paused"
	queue_redraw()


func _process_menu() -> void:
	if Input.is_action_just_pressed("ui_accept"):
		restart()
	if Input.is_action_just_pressed("ui_left"):
		difficulty = maxi(0, difficulty - 1)
	if Input.is_action_just_pressed("ui_right"):
		difficulty = mini(2, difficulty + 1)


func restart() -> void:
	player_x = W * 0.5
	elapsed = 0.0
	health = 3
	invulnerable = 0.0
	spawn_timer = 0.2
	bonus_timer = 10.0
	shoot_timer = 0.0
	player_bullets.clear()
	enemies.clear()
	particles.clear()
	mode = "playing"


func _process_play(delta: float) -> void:
	elapsed += delta
	invulnerable = maxf(invulnerable - delta, 0.0)
	shoot_timer -= delta
	spawn_timer -= delta
	bonus_timer -= delta

	var direction := 0.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A): direction -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D): direction += 1.0
	if Input.is_action_pressed("ui_left"): direction -= 1.0
	if Input.is_action_pressed("ui_right"): direction += 1.0
	player_x = clampf(player_x + direction * (400.0 + difficulty * 20.0) * delta, 25.0, W - 25.0)

	if Input.is_physical_key_pressed(KEY_SPACE) and shoot_timer <= 0.0:
		player_bullets.append({"p": Vector2(player_x, PLAYER_Y - 25), "v": 560.0})
		shoot_timer = 0.22
		_tone(620.0, 0.045)

	if spawn_timer <= 0.0:
		_spawn_enemy()
		var base := [0.78, 0.58, 0.38][difficulty]
		spawn_timer = maxf(base - elapsed * 0.004, 0.16)

	if bonus_timer <= 0.0:
		enemies.append({"p": Vector2(randf_range(40.0, W - 40.0), -30.0), "r": 18.0, "speed": 115.0, "type": 3, "hp": 1, "phase": 0.0})
		bonus_timer = randf_range(12.0, 18.0)

	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		e["phase"] = float(e["phase"]) + delta * 3.0
		if int(e["type"]) == 2:
			e["p"] = e["p"] + Vector2(sin(e["phase"]) * 95.0 * delta, e["speed"] * delta)
		else:
			e["p"] = e["p"] + Vector2(0.0, e["speed"] * delta)
		enemies[i] = e

		if e["p"].y > H + 40:
			enemies.remove_at(i)
			continue

		if invulnerable <= 0.0 and Vector2(player_x, PLAYER_Y).distance_to(e["p"] ) < 24.0 + e["r"]:
			if e["type"] == 3:
				health = mini(3, health + 1)
				_tone(880.0, 0.12)
			else:
				health -= 1
				invulnerable = 1.5
				_shock(e["p"])
				_tone(130.0, 0.18)
			enemies.remove_at(i)
			if health <= 0:
				_end_game()

	for i in range(player_bullets.size() - 1, -1, -1):
		var b: Dictionary = player_bullets[i]
		b["p"] = b["p"] + Vector2(0.0, -b["v"] * delta)
		player_bullets[i] = b
		var removed := false
		if b["p"].y < -20:
			player_bullets.remove_at(i)
			continue
		for j in range(enemies.size() - 1, -1, -1):
			if b["p"].distance_to(enemies[j]["p"]) < enemies[j]["r"]:
				_shock(enemies[j]["p"])
				_tone(260.0, 0.035)
				enemies.remove_at(j)
				player_bullets.remove_at(i)
				removed = true
				break

	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p["p"] = p["p"] + p["v"] * delta
		p["life"] = p["life"] - delta
		particles[i] = p
		if p["life"] <= 0:
			particles.remove_at(i)


func _spawn_enemy() -> void:
	var roll := randf()
	var kind := 0
	var speed := randf_range(150.0, 225.0) + elapsed * (2.2 + difficulty * 0.8)
	var radius := randf_range(16.0, 29.0)
	if roll > 0.72:
		kind = 2
		speed *= 0.9
	elif roll > 0.48:
		kind = 1
		speed *= 1.25
	elif roll > 0.05:
		kind = 0
	enemies.append({"p": Vector2(randf_range(35.0, W - 35.0), -radius), "r": radius, "speed": speed, "type": kind, "phase": randf() * TAU})


func _end_game() -> void:
	mode = "gameover"
	if elapsed > best:
		best = elapsed
		_save_save()


func _save_save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "best", best)
	cfg.set_value("game", "difficulty", difficulty)
	cfg.save("user://save.cfg")


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://save.cfg") == OK:
		best = float(cfg.get_value("game", "best", 0.0))
		difficulty = int(cfg.get_value("game", "difficulty", 1))


func _shock(pos: Vector2) -> void:
	for i in range(18):
		var angle := TAU * i / 18.0
		particles.append({"p": pos, "v": Vector2(cos(angle), sin(angle)) * randf_range(70.0, 210.0), "life": randf_range(0.25, 0.65), "size": randf_range(2.0, 5.0)})


func _update_stars(delta: float) -> void:
	for s in stars:
		s["p"] = s["p"] + Vector2(0.0, s["speed"] * delta)
		if s["p"].y > H:
			s["p"] = Vector2(randf() * W, -5.0)


func _tone(frequency: float, duration: float) -> void:
	var sample_hz := 22050
	var frames := int(duration * sample_hz)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in range(frames):
		var value := sin(TAU * frequency * i / sample_hz) * 0.16 * (1.0 - float(i) / frames)
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_hz
	stream.data = data
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.015, 0.025, 0.075))
	for s in stars:
		draw_circle(s["p"], s["size"], Color(0.55, 0.75, 1.0, 0.75))

	if mode == "menu":
		_draw_menu()
		return

	for b in player_bullets:
		draw_line(b["p"] + Vector2(0, 10), b["p"] - Vector2(0, 9), Color(0.2, 0.95, 1.0), 4.0)

	for e in enemies:
		var p: Vector2 = e["p"]
		var r: float = e["r"]
		match int(e["type"]):
			0:
				draw_circle(p, r, Color(0.7, 0.25, 0.18))
				draw_circle(p - Vector2(r * 0.25, r * 0.2), r * 0.38, Color(1.0, 0.55, 0.25))
			1:
				draw_circle(p, r, Color(0.55, 0.18, 0.75))
				draw_circle(p, r * 0.55, Color(0.95, 0.35, 1.0))
			2:
				draw_rect(Rect2(p - Vector2(r, r), Vector2(r * 2, r * 2)), Color(0.25, 0.75, 0.35))
				draw_circle(p, r * 0.45, Color(0.9, 1.0, 0.4))
			3:
				draw_circle(p, r + 4 + sin(elapsed * 5.0) * 3.0, Color(0.2, 1.0, 0.55, 0.45))
				draw_circle(p, r, Color(0.25, 1.0, 0.65))

	for p in particles:
		draw_circle(p["p"], p["size"], Color(1.0, 0.55, 0.15, clampf(p["life"] * 2.0, 0.0, 1.0)))

	if invulnerable <= 0.0 or int(invulnerable * 10.0) % 2 == 0:
		var poly := PackedVector2Array([
			Vector2(player_x, PLAYER_Y - 24),
			Vector2(player_x - 19, PLAYER_Y + 17),
			Vector2(player_x, PLAYER_Y + 10),
			Vector2(player_x + 19, PLAYER_Y + 17)
		])
		draw_colored_polygon(poly, Color(0.16, 0.75, 1.0))
		draw_circle(Vector2(player_x, PLAYER_Y + 1), 5.0, Color(1.0, 1.0, 1.0))

	_draw_hud()
	if mode == "gameover":
		_draw_panel("КОНЕЦ ИГРЫ", "Счёт: %d сек  |  Рекорд: %d сек\nНажмите Enter для перезапуска" % [int(elapsed), int(best)])
	elif mode == "paused":
		_draw_panel("ПАУЗА", "Нажмите ESC для продолжения")


func _draw_menu() -> void:
	_draw_panel("КОСМИЧЕСКИЙ УКЛонист", "Рекорд: %d сек\n\nСложность: %s\n← / → — выбрать  |  Enter — начать" % [int(best), ["Лёгкая", "Средняя", "Сложная"][difficulty]])


func _draw_hud() -> void:
	draw_rect(Rect2(16, 12, 260, 58), Color(0.02, 0.08, 0.16, 0.75))
	_draw_text(Vector2(28, 24), "ВРЕМЯ: %d" % int(elapsed), 24, Color(0.75, 0.92, 1.0))
	_draw_text(Vector2(28, 54), "ЖИЗНИ:", 18, Color(0.75, 0.92, 1.0))
	for i in range(health):
		draw_circle(Vector2(104 + i * 22, 49), 7.0, Color(0.25, 1.0, 0.55))


func _draw_panel(title: String, body: String) -> void:
	draw_rect(Rect2(170, 150, 620, 240), Color(0.025, 0.06, 0.13, 0.94))
	draw_rect(Rect2(170, 150, 620, 240), Color(0.25, 0.75, 1.0, 0.7))
	_draw_text(Vector2(W * 0.5, 205), title, 42, Color(1.0, 0.82, 0.35), true)
	_draw_text(Vector2(W * 0.5, 275), body, 22, Color(0.82, 0.94, 1.0), true)


func _draw_text(pos: Vector2, text: String, size: int, color: Color, centered := false) -> void:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if centered:
		label.position = pos - Vector2(270, 0)
		label.size = Vector2(540, 90)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	await get_tree().process_frame
	label.queue_free()
