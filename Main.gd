extends Node2D

const SCREEN_SIZE := Vector2(960.0, 540.0)
const PLAYER_Y := 465.0
const PLAYER_SPEED := 430.0
const PLAYER_RADIUS := 19.0

var player_x := SCREEN_SIZE.x * 0.5
var rocks: Array[Dictionary] = []
var spawn_timer := 0.0
var elapsed := 0.0
var game_over := false
var stars: Array[Vector2] = []

var score_label: Label
var message_label: Label
var help_label: Label


func _ready() -> void:
	for i in range(55):
		var x := fposmod(float(i * 173 + 41), SCREEN_SIZE.x)
		var y := fposmod(float(i * 97 + 23), SCREEN_SIZE.y)
		stars.append(Vector2(x, y))

	score_label = Label.new()
	score_label.position = Vector2(24, 18)
	score_label.add_theme_font_size_override("font_size", 26)
	score_label.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	add_child(score_label)

	message_label = Label.new()
	message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	message_label.position = Vector2(-270, -48)
	message_label.size = Vector2(540, 100)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 34)
	message_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
	add_child(message_label)

	help_label = Label.new()
	help_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	help_label.position = Vector2(-310, -52)
	help_label.size = Vector2(620, 32)
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_label.add_theme_font_size_override("font_size", 18)
	help_label.add_theme_color_override("font_color", Color(0.65, 0.75, 0.9))
	help_label.text = "Двигайтесь: A / D или ← / →"
	add_child(help_label)
	_update_hud()


func _process(delta: float) -> void:
	if game_over:
		if Input.is_key_pressed(KEY_R) or Input.is_key_pressed(KEY_ENTER):
			_restart()
			return
		queue_redraw()
		return

	var direction := 0.0
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		direction -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		direction += 1.0
	player_x = clampf(player_x + direction * PLAYER_SPEED * delta, 30.0, SCREEN_SIZE.x - 30.0)

	elapsed += delta
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_rock()
		spawn_timer = maxf(0.24, 0.72 - elapsed * 0.008)

	for i in range(rocks.size() - 1, -1, -1):
		var rock: Dictionary = rocks[i]
		rock["position"] = rock["position"] + Vector2(0, rock["speed"] * delta)
		rocks[i] = rock
		if rock["position"].y > SCREEN_SIZE.y + rock["radius"]:
			rocks.remove_at(i)
			continue
		if Vector2(player_x, PLAYER_Y).distance_to(rock["position"]) < PLAYER_RADIUS + rock["radius"] * 0.82:
			game_over = true
			break

	_update_hud()
	queue_redraw()


func _spawn_rock() -> void:
	var radius := randf_range(13.0, 27.0)
	var x := randf_range(35.0, SCREEN_SIZE.x - 35.0)
	var speed := randf_range(190.0, 280.0) + minf(elapsed * 5.0, 220.0)
	rocks.append({"position": Vector2(x, -radius), "radius": radius, "speed": speed, "spin": randf_range(-1.0, 1.0)})


func _update_hud() -> void:
	score_label.text = "Время: %d сек" % int(elapsed)
	if game_over:
		message_label.text = "СТОЛКНОВЕНИЕ!\nСчёт: %d сек" % int(elapsed)
		help_label.text = "Нажмите R или Enter, чтобы начать заново"
	else:
		message_label.text = ""
		help_label.text = "Двигайтесь: A / D или ← / →"


func _restart() -> void:
	player_x = SCREEN_SIZE.x * 0.5
	rocks.clear()
	elapsed = 0.0
	spawn_timer = 0.0
	game_over = false
	_update_hud()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), Color(0.025, 0.035, 0.09))
	for i in range(stars.size()):
		var size := 2.0 if i % 4 == 0 else 1.0
		draw_circle(stars[i], size, Color(0.55, 0.72, 1.0, 0.7))

	# The player's little ship.
	var ship := PackedVector2Array([
		Vector2(player_x, PLAYER_Y - 22),
		Vector2(player_x - 17, PLAYER_Y + 16),
		Vector2(player_x, PLAYER_Y + 9),
		Vector2(player_x + 17, PLAYER_Y + 16)
	])
	draw_colored_polygon(ship, Color(0.2, 0.88, 1.0))
	draw_circle(Vector2(player_x, PLAYER_Y + 1), 5.0, Color(0.95, 1.0, 1.0))
	if not game_over:
		draw_colored_polygon(PackedVector2Array([
			Vector2(player_x - 7, PLAYER_Y + 15),
			Vector2(player_x, PLAYER_Y + 29 + randf_range(0.0, 5.0)),
			Vector2(player_x + 7, PLAYER_Y + 15)
		]), Color(1.0, 0.48, 0.16, 0.85))

	for rock in rocks:
		var pos: Vector2 = rock["position"]
		var radius: float = rock["radius"]
		draw_circle(pos, radius, Color(0.72, 0.27, 0.19))
		draw_circle(pos + Vector2(-radius * 0.25, -radius * 0.2), radius * 0.38, Color(1.0, 0.57, 0.28))

	draw_line(Vector2(0, SCREEN_SIZE.y - 1), Vector2(SCREEN_SIZE.x, SCREEN_SIZE.y - 1), Color(0.18, 0.35, 0.55), 2.0)
