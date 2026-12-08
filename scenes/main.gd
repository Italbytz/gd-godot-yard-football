class_name MainCageFootball
extends Node3D

const CageConfig = preload("res://scripts/config.gd")
const CageStateManager = preload("res://scripts/state_manager.gd")
const CagePlayer = preload("res://scripts/player.gd")
const SoccerBall = preload("res://scripts/ball.gd")
const CageCamera = preload("res://scripts/cage_camera.gd")
const CageSoundManager = preload("res://scripts/cage_sound_manager.gd")
const CageJuiceManager = preload("res://scripts/cage_juice_manager.gd")
const CagePowerUp = preload("res://scripts/power_up.gd")
const CageThemeManager = preload("res://scripts/cage_theme_manager.gd")
const CageMatchStats = preload("res://scripts/match_stats.gd")
const CageTouchOverlay = preload("res://scripts/cage_touch_overlay.gd")
const ArcadeNav = preload("res://addons/arcade_ui/arcade_nav.gd")
const ArcadeTheme = preload("res://addons/arcade_ui/arcade_theme.gd")
const ArcadePlayerCard = preload("res://addons/arcade_ui/arcade_player_card.gd")
const ArcadeMenuShell = preload("res://addons/arcade_ui/arcade_menu_shell.gd")
const ArcadeLogoIntro = preload("res://addons/arcade_ui/arcade_logo_intro.gd")
const ArcadePauseOverlay = preload("res://addons/arcade_ui/arcade_pause_overlay.gd")
const ArcadeDefaults = preload("res://addons/arcade_ui/arcade_defaults.gd")
const ArcadeLeaderboard = preload("res://addons/arcade_ui/arcade_leaderboard.gd")
const ArcadeRankings = preload("res://addons/arcade_ui/arcade_rankings.gd")
const ArcadeLeaderboardView = preload("res://addons/arcade_ui/arcade_leaderboard_view.gd")
const ArcadeNameModal = preload("res://addons/arcade_ui/arcade_name_modal.gd")

var theme_manager: CageThemeManager
var match_stats: CageMatchStats
var touch_overlay: CageTouchOverlay
var is_game_paused: bool = false
var world_env: WorldEnvironment
var stadium_light: DirectionalLight3D
var floor_inst: MeshInstance3D
var board_instances: Array[MeshInstance3D] = []
var fence_instances: Array[MeshInstance3D] = []
var goal_post_instances: Array[MeshInstance3D] = []
var goal_glow_lights: Array[OmniLight3D] = []
var corner_floodlights: Array[OmniLight3D] = []
var corner_floodlight_fixtures: Array[MeshInstance3D] = []

var state_manager: CageStateManager
var player1: CagePlayer
var player2: CagePlayer
var player3: CagePlayer
var player4: CagePlayer
var players: Array[CagePlayer] = []
var ball: SoccerBall
var camera: CageCamera
var whistle_player: AudioStreamPlayer
var sound_manager: CageSoundManager
var juice_manager: CageJuiceManager

var active_power_ups: Array[CagePowerUp] = []
var _power_up_spawn_timer: float = 0.0
var ui_theme_toggle_label: Label
var ui_powerup_toggle_label: Label

const BOARD_SPAWN_POINTS: Array[Vector3] = [
	Vector3(-7.5, 0.55, -5.8),
	Vector3(0.0, 0.55, -5.8),
	Vector3(7.5, 0.55, -5.8),
	Vector3(-7.5, 0.55, 5.8),
	Vector3(0.0, 0.55, 5.8),
	Vector3(7.5, 0.55, 5.8)
]

var ui_lobby_panel: Control
var ui_slot_labels: Array[Label] = []
var ui_team_labels: Array[Label] = []
var ui_score_label: Label
var ui_timer_label: Label
var ui_banner_label: Label
var ui_hud_container: Control
var ui_hud_bar: ArcadeHudBar
var ui_powerup_banner: Panel
var ui_powerup_title: Label
var ui_powerup_desc: Label
var ui_title_label: Label
var ui_subtitle_label: Label
var ui_hint_label: Label
var ui_hud_pause_btn: Button
var ui_card_slot_titles: Array[Label] = []
var ui_key_hint_labels: Array[Label] = []
var ui_lobby_slot_ctrl_btns: Array[Button] = []
var ui_lobby_slot_team_btns: Array[Button] = []
var ui_lobby_theme_btn: Button
var ui_lobby_powerup_btn: Button
var ui_lobby_focus_btn: Button
var ui_lobby_mode_btn: Button
var ui_lobby_time_btn: Button
var ui_lobby_start_btn: Button
var player_names: Array[String] = ["P1", "P2", "P3", "P4"]
var ui_slot_cards: Array[ArcadePlayerCard] = []
var couch_lb: ArcadeLeaderboard
var rankings: ArcadeRankings
var ui_lb_view: ArcadeLeaderboardView
var rankings_eternal := false
var ranking_recorded := false
var player_match_stats := {}

const CROWD_SHADER := preload("res://assets/shaders/stadium_crowd.gdshader")
const GOAL_SHOCKWAVE_SHADER := preload("res://assets/shaders/goal_shockwave.gdshader")
var _crowd_mat: ShaderMaterial
var _crowd_cheer: float = 0.0
var ui_name_modal: ArcadeNameModal
var ui_lb_label: Label
var ui_lobby_gp_hint_lbl: Label

# Pause & Options Menu
var pause_overlay: ArcadePauseOverlay
var _syncing_pause_close := false
var ui_pause_container: Control
var ui_pause_title_lbl: Label
var ui_pause_options_title_lbl: Label
var ui_master_lbl: Label
var ui_bgm_lbl: Label
var ui_sfx_lbl: Label
var ui_master_slider: HSlider
var ui_bgm_slider: HSlider
var ui_sfx_slider: HSlider
var ui_pause_resume_btn: Button
var ui_pause_restart_btn: Button
var ui_pause_focus_btn: Button
var ui_pause_theme_btn: Button
var ui_pause_lang_btn: Button
var ui_pause_fs_btn: Button
var ui_pause_powerup_btn: Button
var ui_pause_lobby_btn: Button
var ui_pause_ctrl_title_lbl: Label
var ui_pause_ctrl_p1_lbl: Label
var ui_pause_ctrl_p2_lbl: Label
var ui_pause_ctrl_gp_lbl: Label
var ui_pause_ctrl_focus_lbl: Label

# Match End Stats Menu
var ui_stats_container: Control
var ui_stats_title_lbl: Label
var ui_stats_winner_lbl: Label
var ui_stats_score_lbl: Label
var ui_stats_rematch_btn: Button
var ui_stats_lobby_btn: Button
var ui_stats_row_labels: Dictionary = {}

const SLOT_CONTROL_OPTIONS = [
	CagePlayer.ControlType.HUMAN_KB1,
	CagePlayer.ControlType.HUMAN_KB2,
	CagePlayer.ControlType.GAMEPAD_0,
	CagePlayer.ControlType.GAMEPAD_1,
	CagePlayer.ControlType.GAMEPAD_2,
	CagePlayer.ControlType.GAMEPAD_3,
	CagePlayer.ControlType.AI_BOT,
	CagePlayer.ControlType.OFF
]

func _ready() -> void:
	var has_qa_shot := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			has_qa_shot = true
			break
	if not has_qa_shot:
		add_child(ArcadeLogoIntro.new())
	match_stats = CageMatchStats.new()
	_init_translations()
	state_manager = CageStateManager.new()
	state_manager.state_changed.connect(_on_state_changed)
	state_manager.score_updated.connect(_on_score_updated)
	state_manager.timer_updated.connect(_on_timer_updated)
	
	_build_audio()
	_build_scene()
	_build_ui()
	
	state_manager.enter_lobby()
	if ui_lobby_panel is ArcadeMenuShell:
		(ui_lobby_panel as ArcadeMenuShell).show_page(ArcadeMenuShell.Page.MAIN)
	_update_crazy_cage_summary()
	if sound_manager:
		sound_manager.play_menu_bgm()
	if is_instance_valid(ui_lobby_start_btn) and ui_lobby_start_btn.is_inside_tree():
		ui_lobby_start_btn.grab_focus()
	_setup_gpu_crowd()
	_handle_qa_cli_args()


func _setup_gpu_crowd() -> void:
	var crowd := MultiMeshInstance3D.new()
	crowd.name = "GpuStadiumCrowd"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var count := 160
	mm.instance_count = count

	var cap := CapsuleMesh.new()
	cap.radius = 0.22
	cap.height = 0.72
	_crowd_mat = ShaderMaterial.new()
	_crowd_mat.shader = CROWD_SHADER
	cap.material = _crowd_mat
	mm.mesh = cap
	crowd.multimesh = mm

	var rng := RandomNumberGenerator.new()
	rng.seed = 20260409
	var half_x := CageConfig.CAGE_WIDTH_X * 0.5 - 0.8
	var idx := 0
	for side_z: float in [-1.0, 1.0]:
		for row in range(2):
			var per_row := 40
			for i in range(per_row):
				if idx >= count:
					break
				var x: float = lerpf(-half_x, half_x, float(i) / float(per_row - 1)) + rng.randf_range(-0.14, 0.14)
				var z: float = side_z * (CageConfig.CAGE_DEPTH_Z * 0.5 + 1.35 + float(row) * 1.15)
				var y: float = 0.55 + float(row) * 0.65
				mm.set_instance_transform(idx, Transform3D(Basis(), Vector3(x, y, z)))
				var team_val := 0.1 if x < -2.0 else (0.9 if x > 2.0 else 0.5)
				mm.set_instance_custom_data(idx, Color(rng.randf_range(0.0, TAU), rng.randf_range(0.85, 1.2), team_val, 0.0))
				idx += 1
	add_child(crowd)


func _spawn_goal_shockwave(pos: Vector3, scoring_team: int) -> void:
	_crowd_cheer = 1.0
	if not is_inside_tree():
		return
	var wave := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(7.5, 7.5)
	wave.mesh = plane
	wave.position = Vector3(pos.x, 0.14, pos.z)
	var mat := ShaderMaterial.new()
	mat.shader = GOAL_SHOCKWAVE_SHADER
	mat.set_shader_parameter("u_progress", 0.0)
	mat.set_shader_parameter("u_color", Color(0.15, 0.85, 1.0) if scoring_team == 1 else Color(1.0, 0.25, 0.65))
	wave.material_override = mat
	add_child(wave)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(mat):
			mat.set_shader_parameter("u_progress", v)
	, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(wave.queue_free)


func _handle_qa_cli_args() -> void:
	var shot_path := ""
	var wait_sec := 1.2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_path = arg.substr(7)
		elif arg.begins_with("--wait="):
			wait_sec = maxf(0.1, float(arg.substr(7)))
	if shot_path.is_empty():
		return
	for p in players:
		if is_instance_valid(p):
			p.control_type = CagePlayer.ControlType.AI_BOT
	start_match_from_lobby()
	await get_tree().create_timer(wait_sec).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		var err := img.save_png(shot_path)
		print("[QA] Saved screenshot to %s (err=%d)" % [shot_path, err])
	get_tree().quit(0)

func _init_translations() -> void:
	for lang in ["de", "en"]:
		var path = "res://i18n/translations.%s.translation" % lang
		if ResourceLoader.exists(path):
			var t = load(path)
			if t is Translation:
				TranslationServer.add_translation(t)

func _is_touch_or_mobile() -> bool:
	if touch_overlay and touch_overlay.is_touch_active:
		return true
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return true
	if OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	return false

func _build_audio() -> void:
	sound_manager = CageSoundManager.new()
	sound_manager.name = "CageSoundManager"
	add_child(sound_manager)
	
	whistle_player = AudioStreamPlayer.new()
	whistle_player.name = "WhistleAudio"
	if ResourceLoader.exists("res://audio/duduk.wav"):
		whistle_player.stream = load("res://audio/duduk.wav")
	add_child(whistle_player)

func _build_scene() -> void:
	# 1. Umwelt, Skybox & Flutlicht
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	var skybox_path = "res://assets/textures/cage_skybox.jpg"
	if ResourceLoader.exists(skybox_path):
		var pano = PanoramaSkyMaterial.new()
		pano.panorama = load(skybox_path)
		sky.sky_material = pano
	else:
		var proc_sky = ProceduralSkyMaterial.new()
		sky.sky_material = proc_sky
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.15
	
	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)
	
	stadium_light = DirectionalLight3D.new()
	stadium_light.name = "StadiumLight"
	stadium_light.position = Vector3(15, 25, 15)
	stadium_light.rotation_degrees = Vector3(-55, 40, 0)
	stadium_light.light_energy = 1.25
	stadium_light.shadow_enabled = true
	stadium_light.shadow_opacity = 0.28
	stadium_light.shadow_blur = 3.5
	stadium_light.directional_shadow_max_distance = 45.0
	stadium_light.shadow_bias = 0.08
	stadium_light.shadow_normal_bias = 2.0
	add_child(stadium_light)
	
	# 4 Eck-Flutlichter an den Käfig-Pfosten (Multi-Winkel-Ausleuchtung gegen Schlagschatten)
	_build_corner_floodlights()
	
	# 2. Boden (Authentischer Street-Soccer Cage-Kunstrasen)
	var floor_body = StaticBody3D.new()
	floor_body.name = "CageFloor"
	floor_body.position = Vector3(0, -0.2, 0)
	
	var floor_phys = PhysicsMaterial.new()
	floor_phys.friction = 0.5
	floor_phys.bounce = 0.6
	floor_body.physics_material_override = floor_phys
	
	var floor_col = CollisionShape3D.new()
	var floor_box = BoxMesh.new()
	floor_box.size = Vector3(CageConfig.CAGE_WIDTH_X + CageConfig.GOAL_DEPTH * 2.0 + 4.0, 0.4, CageConfig.CAGE_DEPTH_Z + 4.0)
	floor_col.shape = BoxShape3D.new()
	floor_col.shape.size = floor_box.size
	floor_body.add_child(floor_col)
	
	floor_inst = MeshInstance3D.new()
	floor_inst.mesh = floor_box
	var floor_mat = StandardMaterial3D.new()
	var turf_path = "res://assets/textures/pitch_turf.png"
	if ResourceLoader.exists(turf_path):
		floor_mat.albedo_texture = load(turf_path)
		floor_mat.uv1_scale = Vector3(6.0, 4.0, 1.0)
		floor_mat.roughness = 0.75
		floor_mat.metallic = 0.05
	else:
		floor_mat.albedo_color = Color(0.28, 0.32, 0.36)
		floor_mat.metallic = 0.6
		floor_mat.roughness = 0.4
	floor_inst.material_override = floor_mat
	floor_body.add_child(floor_inst)
	add_child(floor_body)
	
	# 3. Käfig-Wände & Decke
	_build_wall(Vector3(0, CageConfig.CAGE_HEIGHT_Y * 0.5, -CageConfig.CAGE_DEPTH_Z * 0.5), Vector3(CageConfig.CAGE_WIDTH_X, CageConfig.CAGE_HEIGHT_Y, CageConfig.WALL_THICKNESS), "BackWall")
	_build_wall(Vector3(0, CageConfig.CAGE_HEIGHT_Y * 0.5, CageConfig.CAGE_DEPTH_Z * 0.5), Vector3(CageConfig.CAGE_WIDTH_X, CageConfig.CAGE_HEIGHT_Y, CageConfig.WALL_THICKNESS), "FrontWall")
	_build_wall(Vector3(0, CageConfig.CAGE_HEIGHT_Y, 0), Vector3(CageConfig.CAGE_WIDTH_X, CageConfig.WALL_THICKNESS, CageConfig.CAGE_DEPTH_Z), "Ceiling")
	
	_build_side_wall(-1, "LeftWall")
	_build_side_wall(1, "RightWall")
	
	# 45-Grad abgewinkelte Eck-Banden (verhindern Verklemmen in 90-Grad Ecken)
	_build_corner_bumpers()
	
	# 4. Tore mit Area3D
	_build_goal(-1, 2) # Tor links (Team 2 verteidigt, Team 1 punktet)
	_build_goal(1, 1)  # Tor rechts (Team 1 verteidigt, Team 2 punktet)
	
	# 5. Fußball
	ball = SoccerBall.new()
	ball.name = "SoccerBall"
	ball.position = Vector3(0.0, CageConfig.BALL_RADIUS + 0.1, 0.0)
	ball.post_hit.connect(_on_ball_post_hit)
	add_child(ball)
	
	# 6. Spieler 1 bis 4 (2v2 Team Setup mit smarten Gamepad-Auto-Defaults)
	var slot_defaults := ArcadeDefaults.detect_slot_modes(4)
	var p_ctrls: Array[CagePlayer.ControlType] = []
	for i in range(4):
		if slot_defaults[i]["kind"] == "gamepad":
			p_ctrls.append((CagePlayer.ControlType.GAMEPAD_0 + slot_defaults[i]["device"]) as CagePlayer.ControlType)
		elif slot_defaults[i]["kind"] == "keyboard":
			p_ctrls.append(CagePlayer.ControlType.HUMAN_KB1)
		else:
			p_ctrls.append(CagePlayer.ControlType.AI_BOT)
	var p_configs = [
		{"id": 1, "team": 1, "name": "Player1_Red", "color": Color(0.95, 0.2, 0.2), "pos": Vector3(-6.0, CageConfig.PLAYER_RADIUS, -2.2), "ctrl": p_ctrls[0]},
		{"id": 2, "team": 2, "name": "Player2_Blue", "color": Color(0.2, 0.55, 0.95), "pos": Vector3(6.0, CageConfig.PLAYER_RADIUS, 2.2), "ctrl": p_ctrls[1]},
		{"id": 3, "team": 1, "name": "Player3_Red", "color": Color(1.0, 0.5, 0.15), "pos": Vector3(-6.0, CageConfig.PLAYER_RADIUS, 2.2), "ctrl": p_ctrls[2]},
		{"id": 4, "team": 2, "name": "Player4_Blue", "color": Color(0.2, 0.85, 0.95), "pos": Vector3(6.0, CageConfig.PLAYER_RADIUS, -2.2), "ctrl": p_ctrls[3]}
	]
	
	players.clear()
	for cfg in p_configs:
		var p = CagePlayer.new()
		p.name = cfg["name"]
		p.player_id = cfg["id"]
		p.team_id = cfg["team"]
		p.ball_color = cfg["color"]
		p.position = cfg["pos"]
		p.target_ball = ball
		p.set_control_type(cfg["ctrl"])
		p.jumped.connect(_on_player_jumped)
		p.tackled.connect(_on_player_tackled)
		p.ball_hit.connect(_on_player_ball_hit)
		add_child(p)
		players.append(p)
	
	player1 = players[0]
	player2 = players[1]
	player3 = players[2]
	player4 = players[3]
	
	# 7. Cage Camera
	camera = CageCamera.new()
	camera.name = "CageCamera"
	camera.position = Vector3(0, CageConfig.CAMERA_HEIGHT, CageConfig.CAMERA_OFFSET_Z)
	camera.ball_node = ball
	camera.player1_node = player1
	camera.player2_node = player2
	camera.tracked_players.assign(players)
	camera.current = true
	add_child(camera)
	
	# 8. Cage Juice Manager (Partikel, Flash & Shake)
	juice_manager = CageJuiceManager.new()
	juice_manager.name = "CageJuiceManager"
	juice_manager.camera = camera
	add_child(juice_manager)
	
	# 9. Theme Manager & Initiale Theme-Anwendung
	theme_manager = CageThemeManager.get_instance()
	apply_theme(theme_manager.get_current_theme(), false)
	
	# 10. Touch Overlay für Tablets & Web
	touch_overlay = CageTouchOverlay.new()
	touch_overlay.name = "CageTouchOverlay"
	touch_overlay.pause_requested.connect(toggle_pause)
	touch_overlay.camera_focus_requested.connect(cycle_gameplay_focus)
	add_child(touch_overlay)

func _build_wall(pos: Vector3, size: Vector3, wall_name: String, custom_color: Color = Color(0.75, 0.8, 0.85, 0.75)) -> void:
	var body = StaticBody3D.new()
	body.name = wall_name
	body.position = pos
	
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	# Kollisionsbox nach außen hin auf 2.2m verstärken gegen Tunneling bei Super-Shots
	var col_size = size
	var col_offset = Vector3.ZERO
	if size.z < 1.0:
		col_size.z = 2.2
		col_offset.z = signf(pos.z) * (col_size.z - size.z) * 0.5
	if size.x < 1.0:
		col_size.x = 2.2
		col_offset.x = signf(pos.x) * (col_size.x - size.x) * 0.5
	if size.y < 1.0:
		col_size.y = 2.2
		col_offset.y = (col_size.y - size.y) * 0.5 # Decke nach oben verstärken
	shape.size = col_size
	col.shape = shape
	col.position = col_offset
	body.add_child(col)
	
	var is_ground_wall = (pos.y - size.y * 0.5 < 0.05) and (size.y > 1.0)
	var board_height = 0.35 if is_ground_wall else 0.0
	
	# 1. Solide Prallwand / Kickboard (Bande) - reicht 30cm in den Boden um Z-Fighting an der Kante vollständig zu unterbinden
	if is_ground_wall:
		var extra_depth = 0.3
		var board_inst = MeshInstance3D.new()
		var board_box = BoxMesh.new()
		board_box.size = Vector3(size.x, board_height + extra_depth, size.z + 0.04)
		board_inst.mesh = board_box
		board_inst.position = Vector3(0, -size.y * 0.5 + (board_height - extra_depth) * 0.5, 0)
		
		var board_mat = StandardMaterial3D.new()
		board_mat.albedo_color = Color(0.18, 0.20, 0.24) # Solide dunkle Industrie-Bande
		board_mat.metallic = 0.6
		board_mat.roughness = 0.3
		board_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		board_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		board_inst.material_override = board_mat
		board_instances.append(board_inst)
		body.add_child(board_inst)
	
	# 2. Drahtgitter-Käfigwand oberhalb der Bande (Einzelfläche / QuadMesh statt 40cm dicker Hohlkasten!)
	var fence_height = size.y - board_height
	var fence_inst = MeshInstance3D.new()
	var qm = QuadMesh.new()
	var max_span = maxf(size.x, size.z)
	var uv_scale = Vector3(max_span * 0.45, fence_height * 0.45, 1.0)
	
	if size.y <= CageConfig.WALL_THICKNESS + 0.05:
		# Horizontale Deckenfläche (Ceiling / Tordach)
		qm.size = Vector2(size.x, size.z)
		fence_inst.mesh = qm
		fence_inst.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		fence_inst.position = Vector3(0.0, 0.0, 0.0)
		uv_scale = Vector3(size.x * 0.45, size.z * 0.45, 1.0)
	elif size.x <= CageConfig.WALL_THICKNESS + 0.05:
		# Seitenwand entlang Z (LeftWall, RightWall, Flügelwände)
		qm.size = Vector2(size.z, fence_height)
		fence_inst.mesh = qm
		fence_inst.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		fence_inst.position = Vector3(0.0, -size.y * 0.5 + board_height + fence_height * 0.5, 0.0)
		uv_scale = Vector3(size.z * 0.45, fence_height * 0.45, 1.0)
	else:
		# Vorder-/Rückwand entlang X (BackWall, FrontWall, Seitennetze des Tors)
		qm.size = Vector2(size.x, fence_height)
		fence_inst.mesh = qm
		fence_inst.rotation_degrees = Vector3.ZERO
		fence_inst.position = Vector3(0.0, -size.y * 0.5 + board_height + fence_height * 0.5, 0.0)
		uv_scale = Vector3(size.x * 0.45, fence_height * 0.45, 1.0)
		
	fence_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	
	var mat = StandardMaterial3D.new()
	var fence_path = "res://assets/textures/chainlink_fence.png"
	if ResourceLoader.exists(fence_path):
		mat.albedo_texture = load(fence_path)
		mat.uv1_scale = uv_scale
		mat.albedo_color = custom_color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.metallic = 0.85
		mat.roughness = 0.25
	else:
		mat.albedo_color = custom_color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.25
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		mat.roughness = 0.3
	fence_inst.material_override = mat
	fence_instances.append(fence_inst)
	body.add_child(fence_inst)
	add_child(body)

func _build_side_wall(side: int, wall_name: String) -> void:
	var x_pos = side * CageConfig.CAGE_WIDTH_X * 0.5
	var top_h = CageConfig.CAGE_HEIGHT_Y - CageConfig.GOAL_HEIGHT
	_build_wall(Vector3(x_pos, CageConfig.GOAL_HEIGHT + top_h * 0.5, 0), Vector3(CageConfig.WALL_THICKNESS, top_h, CageConfig.CAGE_DEPTH_Z), wall_name + "_Top")
	
	var wing_z = (CageConfig.CAGE_DEPTH_Z - CageConfig.GOAL_WIDTH) * 0.5
	var z_offset = (CageConfig.GOAL_WIDTH + wing_z) * 0.5
	_build_wall(Vector3(x_pos, CageConfig.GOAL_HEIGHT * 0.5, -z_offset), Vector3(CageConfig.WALL_THICKNESS, CageConfig.GOAL_HEIGHT, wing_z), wall_name + "_WingNorth")
	_build_wall(Vector3(x_pos, CageConfig.GOAL_HEIGHT * 0.5, z_offset), Vector3(CageConfig.WALL_THICKNESS, CageConfig.GOAL_HEIGHT, wing_z), wall_name + "_WingSouth")

func _build_goal(side: int, scoring_team: int) -> void:
	var goal_center_x = side * (CageConfig.CAGE_WIDTH_X * 0.5 + CageConfig.GOAL_DEPTH * 0.5)
	var goal_back_x = side * (CageConfig.CAGE_WIDTH_X * 0.5 + CageConfig.GOAL_DEPTH + CageConfig.WALL_THICKNESS * 0.5)
	var prefix = "LeftGoal" if side < 0 else "RightGoal"
	var net_color = Color(0.2, 0.45, 0.85, 0.5) if side < 0 else Color(0.85, 0.25, 0.2, 0.5)
	
	# 1. Solide Rückwand des Tors (StaticBody3D verhindert Herausfallen!)
	_build_wall(Vector3(goal_back_x, CageConfig.GOAL_HEIGHT * 0.5, 0), Vector3(CageConfig.WALL_THICKNESS, CageConfig.GOAL_HEIGHT, CageConfig.GOAL_WIDTH + CageConfig.WALL_THICKNESS * 2.0), prefix + "_BackNet", net_color)
	
	# 2. Solide Seitenwände des Tors (Nord & Süd)
	var z_offset = (CageConfig.GOAL_WIDTH + CageConfig.WALL_THICKNESS) * 0.5
	_build_wall(Vector3(goal_center_x, CageConfig.GOAL_HEIGHT * 0.5, -z_offset), Vector3(CageConfig.GOAL_DEPTH, CageConfig.GOAL_HEIGHT, CageConfig.WALL_THICKNESS), prefix + "_SideNetNorth", net_color)
	_build_wall(Vector3(goal_center_x, CageConfig.GOAL_HEIGHT * 0.5, z_offset), Vector3(CageConfig.GOAL_DEPTH, CageConfig.GOAL_HEIGHT, CageConfig.WALL_THICKNESS), prefix + "_SideNetSouth", net_color)
	
	# 3. Solides Tordach
	_build_wall(Vector3(goal_center_x, CageConfig.GOAL_HEIGHT + CageConfig.WALL_THICKNESS * 0.5, 0), Vector3(CageConfig.GOAL_DEPTH, CageConfig.WALL_THICKNESS, CageConfig.GOAL_WIDTH + CageConfig.WALL_THICKNESS * 2.0), prefix + "_RoofNet", net_color)
	
	# 4. Optische Torpfosten & Querlatte
	_build_goal_posts(side)
	
	# 5. Torbereich Trigger Area
	var area = Area3D.new()
	area.name = "GoalArea_Team%d" % scoring_team
	area.position = Vector3(goal_center_x, CageConfig.GOAL_HEIGHT * 0.5, 0)
	
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(CageConfig.GOAL_DEPTH * 0.9, CageConfig.GOAL_HEIGHT * 0.9, CageConfig.GOAL_WIDTH * 0.9)
	col.shape = shape
	area.add_child(col)
	
	area.body_entered.connect(func(body: Node3D):
		if body is SoccerBall and state_manager.current_state == CageStateManager.MatchState.PLAYING:
			if sound_manager:
				sound_manager.play_whistle()
				sound_manager.play_goal()
			elif whistle_player and whistle_player.stream:
				whistle_player.play()
			if juice_manager:
				juice_manager.spawn_goal_confetti(Vector3(goal_center_x, CageConfig.GOAL_HEIGHT * 0.5, 0))
				juice_manager.trigger_goal_flash(Vector3(goal_center_x, CageConfig.GOAL_HEIGHT * 0.6, 0), scoring_team)
				juice_manager.trigger_shake(0.8)
			_spawn_goal_shockwave(Vector3(goal_center_x, 0.14, 0), scoring_team)
			state_manager.trigger_goal(scoring_team)
	)
	add_child(area)
	
	# 6. Tor-Beleuchtung (Neon Glow Light im Cyber-Modus)
	var glow_light = OmniLight3D.new()
	glow_light.name = "%s_GlowLight" % prefix
	glow_light.position = Vector3(goal_center_x, CageConfig.GOAL_HEIGHT * 0.75, 0)
	glow_light.light_color = Color(0.15, 0.75, 1.0) if side < 0 else Color(1.0, 0.15, 0.65)
	glow_light.light_energy = 3.5
	glow_light.omni_range = 8.0
	glow_light.visible = false
	add_child(glow_light)
	goal_glow_lights.append(glow_light)

func _build_goal_posts(side: int) -> void:
	var post_mat = StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.95, 0.95, 0.95)
	post_mat.roughness = 0.2
	post_mat.metallic = 0.8
	
	var phys_mat = PhysicsMaterial.new()
	phys_mat.bounce = 0.95
	phys_mat.friction = 0.1
	
	var x_pos = side * CageConfig.CAGE_WIDTH_X * 0.5
	var post_radius = 0.08
	var prefix = "LeftGoal" if side < 0 else "RightGoal"
	
	# Nord-Pfosten
	var post_n_body = StaticBody3D.new()
	post_n_body.name = "GoalPost_%s_North" % prefix
	post_n_body.position = Vector3(x_pos, CageConfig.GOAL_HEIGHT * 0.5, -CageConfig.GOAL_WIDTH * 0.5)
	post_n_body.physics_material_override = phys_mat
	
	var col_n = CollisionShape3D.new()
	var cyl_shape_n = CylinderShape3D.new()
	cyl_shape_n.radius = post_radius
	cyl_shape_n.height = CageConfig.GOAL_HEIGHT
	col_n.shape = cyl_shape_n
	post_n_body.add_child(col_n)
	
	var post_n_mesh = MeshInstance3D.new()
	var cyl_n = CylinderMesh.new()
	cyl_n.top_radius = post_radius
	cyl_n.bottom_radius = post_radius
	cyl_n.height = CageConfig.GOAL_HEIGHT
	post_n_mesh.mesh = cyl_n
	post_n_mesh.material_override = post_mat
	goal_post_instances.append(post_n_mesh)
	post_n_body.add_child(post_n_mesh)
	add_child(post_n_body)
	
	# Süd-Pfosten
	var post_s_body = StaticBody3D.new()
	post_s_body.name = "GoalPost_%s_South" % prefix
	post_s_body.position = Vector3(x_pos, CageConfig.GOAL_HEIGHT * 0.5, CageConfig.GOAL_WIDTH * 0.5)
	post_s_body.physics_material_override = phys_mat
	
	var col_s = CollisionShape3D.new()
	var cyl_shape_s = CylinderShape3D.new()
	cyl_shape_s.radius = post_radius
	cyl_shape_s.height = CageConfig.GOAL_HEIGHT
	col_s.shape = cyl_shape_s
	post_s_body.add_child(col_s)
	
	var post_s_mesh = MeshInstance3D.new()
	var cyl_s = CylinderMesh.new()
	cyl_s.top_radius = post_radius
	cyl_s.bottom_radius = post_radius
	cyl_s.height = CageConfig.GOAL_HEIGHT
	post_s_mesh.mesh = cyl_s
	post_s_mesh.material_override = post_mat
	goal_post_instances.append(post_s_mesh)
	post_s_body.add_child(post_s_mesh)
	add_child(post_s_body)
	
	# Querlatte
	var bar_body = StaticBody3D.new()
	bar_body.name = "GoalCrossbar_%s" % prefix
	bar_body.position = Vector3(x_pos, CageConfig.GOAL_HEIGHT, 0)
	bar_body.rotation_degrees = Vector3(90, 0, 0)
	bar_body.physics_material_override = phys_mat
	
	var col_bar = CollisionShape3D.new()
	var cyl_shape_bar = CylinderShape3D.new()
	cyl_shape_bar.radius = post_radius
	cyl_shape_bar.height = CageConfig.GOAL_WIDTH
	col_bar.shape = cyl_shape_bar
	bar_body.add_child(col_bar)
	
	var crossbar_mesh = MeshInstance3D.new()
	var cyl_bar = CylinderMesh.new()
	cyl_bar.top_radius = post_radius
	cyl_bar.bottom_radius = post_radius
	cyl_bar.height = CageConfig.GOAL_WIDTH
	crossbar_mesh.mesh = cyl_bar
	crossbar_mesh.material_override = post_mat
	goal_post_instances.append(crossbar_mesh)
	bar_body.add_child(crossbar_mesh)
	add_child(bar_body)

func _build_corner_bumpers() -> void:
	var chamfer_len = 2.6
	var box_size = Vector3(chamfer_len, CageConfig.CAGE_HEIGHT_Y, CageConfig.WALL_THICKNESS * 1.5)
	var bumper_color = Color(0.85, 0.72, 0.15) # Solide Industrie-Warnbande
	
	var corner_configs = [
		{"name": "CornerBumper_NE", "pos": Vector3(11.1, CageConfig.CAGE_HEIGHT_Y * 0.5, -6.1), "rot": -45.0},
		{"name": "CornerBumper_SE", "pos": Vector3(11.1, CageConfig.CAGE_HEIGHT_Y * 0.5, 6.1), "rot": 45.0},
		{"name": "CornerBumper_NW", "pos": Vector3(-11.1, CageConfig.CAGE_HEIGHT_Y * 0.5, -6.1), "rot": 45.0},
		{"name": "CornerBumper_SW", "pos": Vector3(-11.1, CageConfig.CAGE_HEIGHT_Y * 0.5, 6.1), "rot": -45.0}
	]
	
	for cfg in corner_configs:
		var body = StaticBody3D.new()
		body.name = cfg["name"]
		body.position = cfg["pos"]
		body.rotation_degrees = Vector3(0, cfg["rot"], 0)
		
		var phys_mat = PhysicsMaterial.new()
		phys_mat.bounce = 0.85 # Hohe Federwirkung für dynamisches Herausprallen
		phys_mat.friction = 0.2
		body.physics_material_override = phys_mat
		
		var col = CollisionShape3D.new()
		var shape = BoxShape3D.new()
		shape.size = box_size
		col.shape = shape
		body.add_child(col)
		
		var extra_depth = 0.3
		var bumper_h = 0.35 + extra_depth
		var mesh_inst = MeshInstance3D.new()
		var box = BoxMesh.new()
		box.size = Vector3(chamfer_len, bumper_h, CageConfig.WALL_THICKNESS * 1.5)
		mesh_inst.mesh = box
		mesh_inst.position = Vector3(0, -CageConfig.CAGE_HEIGHT_Y * 0.5 + (0.35 - extra_depth) * 0.5, 0)
		var mat = StandardMaterial3D.new()
		mat.albedo_color = bumper_color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		mat.metallic = 0.4
		mat.roughness = 0.35
		mesh_inst.material_override = mat
		board_instances.append(mesh_inst)
		body.add_child(mesh_inst)
		
		add_child(body)
		
		# Blender-Flutlichtmast an den 4 Arenaecken aufstellen
		if ResourceLoader.exists("res://assets/models/floodlight_tower.glb"):
			var tower_scene: PackedScene = load("res://assets/models/floodlight_tower.glb")
			if tower_scene:
				var tower := tower_scene.instantiate()
				tower.position = Vector3(cfg["pos"].x * 1.05, 0.0, cfg["pos"].z * 1.05)
				tower.look_at_from_position(tower.position, Vector3(0.0, 0.0, 0.0), Vector3.UP)
				add_child(tower)

func _build_corner_floodlights() -> void:
	corner_floodlights.clear()
	corner_floodlight_fixtures.clear()
	
	var corner_configs = [
		{"name": "CornerFloodlight_NE", "pos": Vector3(11.2, CageConfig.CAGE_HEIGHT_Y * 0.95, -6.2)},
		{"name": "CornerFloodlight_SE", "pos": Vector3(11.2, CageConfig.CAGE_HEIGHT_Y * 0.95, 6.2)},
		{"name": "CornerFloodlight_NW", "pos": Vector3(-11.2, CageConfig.CAGE_HEIGHT_Y * 0.95, -6.2)},
		{"name": "CornerFloodlight_SW", "pos": Vector3(-11.2, CageConfig.CAGE_HEIGHT_Y * 0.95, 6.2)}
	]
	
	for cfg in corner_configs:
		var cpos: Vector3 = cfg["pos"]
		
		# Leuchten-Gehäuse (Flutlichtstrahler-Mesh an den oberen Käfigholmen)
		var fix = MeshInstance3D.new()
		fix.name = "Fixture_" + cfg["name"]
		var box = BoxMesh.new()
		box.size = Vector3(0.65, 0.4, 0.5)
		fix.mesh = box
		add_child(fix)
		fix.look_at_from_position(cpos, Vector3(0.0, 1.0, 0.0), Vector3.UP)
		
		var fix_mat = StandardMaterial3D.new()
		fix_mat.albedo_color = Color(0.2, 0.22, 0.26)
		fix_mat.metallic = 0.8
		fix_mat.roughness = 0.25
		fix_mat.emission_enabled = true
		fix_mat.emission = Color(0.95, 0.96, 1.0)
		fix_mat.emission_energy_multiplier = 3.0
		fix.material_override = fix_mat
		corner_floodlight_fixtures.append(fix)
		
		# OmniLight3D für gleichmäßige 4-Eck-Ausleuchtung ohne Schlagschatten
		var fl = OmniLight3D.new()
		fl.name = cfg["name"]
		var inward_dir = (Vector3(0.0, 1.0, 0.0) - cpos).normalized()
		fl.position = cpos + inward_dir * 0.5
		fl.omni_range = 30.0
		fl.omni_attenuation = 1.15
		fl.light_energy = 0.95
		fl.light_color = Color(0.92, 0.95, 1.0)
		fl.shadow_enabled = false
		add_child(fl)
		corner_floodlights.append(fl)

func _build_ui() -> void:
	var canvas = CanvasLayer.new()
	canvas.name = "UI"
	
	# In-Game HUD
	ui_hud_container = Control.new()
	ui_hud_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_hud_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(ui_hud_container)

	ui_hud_bar = ArcadeHudBar.new()
	ui_hud_container.add_child(ui_hud_bar)
	ui_hud_bar.setup_slots(["RED", "BLUE"], [Color(0.95, 0.25, 0.25), Color(0.25, 0.55, 1.0)], 2)
	ui_hud_bar.set_compact(true)
	ui_hud_bar.offset_left = 76
	ui_hud_bar.offset_right = -76
	if theme_manager:
		ui_hud_bar.set_center_subtitle(theme_manager.get_theme_display_name(theme_manager.get_current_theme()).to_upper())
	
	# Score Center (legacy hidden, kept for compatibility)
	ui_score_label = Label.new()
	ui_score_label.text = "RED  0 : 0  BLUE"
	ui_score_label.visible = false
	ui_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_score_label.position = Vector2(440, 20)
	ui_score_label.size = Vector2(400, 50)
	ui_score_label.add_theme_font_size_override("font_size", 38)
	ui_hud_container.add_child(ui_score_label)
	
	# Timer (legacy hidden, kept for compatibility)
	ui_timer_label = Label.new()
	ui_timer_label.text = "03:00"
	ui_timer_label.visible = false
	ui_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_timer_label.position = Vector2(540, 75)
	ui_timer_label.size = Vector2(200, 35)
	ui_timer_label.add_theme_font_size_override("font_size", 24)
	ui_hud_container.add_child(ui_timer_label)
	
	# Banner
	ui_banner_label = Label.new()
	ui_banner_label.text = "KICK OFF!"
	ui_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_banner_label.position = Vector2(340, 290)
	ui_banner_label.size = Vector2(600, 90)
	ui_banner_label.add_theme_font_size_override("font_size", 44)
	ui_hud_container.add_child(ui_banner_label)
	
	# Power-Up Notification Banner (Stylishes Popup unterhalb des Timers)
	ui_powerup_banner = Panel.new()
	ui_powerup_banner.position = Vector2(340, 115)
	ui_powerup_banner.size = Vector2(600, 68)
	ui_powerup_banner.visible = false
	
	var pub_style = StyleBoxFlat.new()
	pub_style.bg_color = Color(0.06, 0.10, 0.16, 0.94)
	pub_style.border_width_left = 3
	pub_style.border_width_top = 3
	pub_style.border_width_right = 3
	pub_style.border_width_bottom = 3
	pub_style.border_color = Color(1.0, 0.85, 0.2)
	pub_style.corner_radius_top_left = 8
	pub_style.corner_radius_top_right = 8
	pub_style.corner_radius_bottom_left = 8
	pub_style.corner_radius_bottom_right = 8
	ui_powerup_banner.add_theme_stylebox_override("panel", pub_style)
	
	ui_powerup_title = Label.new()
	ui_powerup_title.position = Vector2(10, 6)
	ui_powerup_title.size = Vector2(580, 30)
	ui_powerup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_powerup_title.add_theme_font_size_override("font_size", 20)
	ui_powerup_banner.add_child(ui_powerup_title)
	
	ui_powerup_desc = Label.new()
	ui_powerup_desc.position = Vector2(10, 36)
	ui_powerup_desc.size = Vector2(580, 24)
	ui_powerup_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_powerup_desc.add_theme_font_size_override("font_size", 14)
	ui_powerup_desc.add_theme_color_override("font_color", Color(0.85, 0.90, 0.98))
	ui_powerup_banner.add_child(ui_powerup_desc)
	
	ui_hud_container.add_child(ui_powerup_banner)
	
	ui_hint_label = Label.new()
	ui_hint_label.text = tr("UI_HINTS_BAR")
	ui_hint_label.position = Vector2(40, 670)
	ui_hint_label.add_theme_font_size_override("font_size", 16)
	ui_hint_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 0.8))
	ui_hint_label.visible = !_is_touch_or_mobile()
	ui_hud_container.add_child(ui_hint_label)
	
	ui_hud_pause_btn = _create_styled_button("⏸", 18, Color(0.12, 0.18, 0.28, 0.85))
	ui_hud_pause_btn.name = "HudPauseBtn"
	ui_hud_pause_btn.position = Vector2(1208, 16)
	ui_hud_pause_btn.size = Vector2(52, 42)
	ui_hud_pause_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_hud_pause_btn.pressed.connect(toggle_pause)
	ui_hud_pause_btn.visible = false
	ui_hud_container.add_child(ui_hud_pause_btn)
	
	# --- Pre-Match Hauptmenü (ClanBomber-Stil via ArcadeMenuShell) ---
	var shell := ArcadeMenuShell.new(tr("LOBBY_TITLE"))
	shell.auto_lobby_music = false  # Spiel spielt eigene Menümusik (sonst laufen zwei Tracks gleichzeitig)
	shell.apply_theme_preset(ArcadeTheme.Preset.SPORTS_BLUE)
	shell.start_requested.connect(start_match_from_lobby)
	shell.master_volume_changed.connect(func(v: float) -> void:
		AudioServer.set_bus_volume_db(0, -80.0 if v <= 0.001 else linear_to_db(v))
	)
	shell.touch_toggled.connect(func() -> void:
		if touch_overlay:
			touch_overlay.toggle_touch_overlay()
	)
	ui_lobby_panel = shell
	ui_title_label = shell._title_lbl
	ui_subtitle_label = shell._subtitle_lbl

	ui_slot_labels.clear()
	ui_team_labels.clear()
	ui_card_slot_titles.clear()
	ui_key_hint_labels.clear()
	ui_lobby_slot_ctrl_btns.clear()
	ui_lobby_slot_team_btns.clear()

	var cards_row := HBoxContainer.new()
	cards_row.add_theme_constant_override("separation", 14)
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.players_box.add_child(cards_row)

	var slot_colors := [Color(0.95, 0.25, 0.25), Color(0.25, 0.6, 1.0), Color(1.0, 0.55, 0.2), Color(0.25, 0.85, 0.95)]
	couch_lb = ArcadeLeaderboard.new("crazy_cage")
	rankings = ArcadeRankings.new("crazy_cage")
	ui_slot_cards.clear()
	for i in range(4):
		var card := ArcadePlayerCard.new(i, slot_colors[i], true)
		card.custom_minimum_size = Vector2(205, 320)
		card.team_toggled.connect(toggle_player_team)
		card.control_cycled.connect(cycle_player_slot)
		card.name_clicked.connect(func(idx: int) -> void:
			if ui_name_modal:
				ui_name_modal.open(idx, player_names[idx], couch_lb.data.get("recent_names", []))
		)
		cards_row.add_child(card)
		var slot_fmt = tr("SLOT_TITLE")
		if not ("%d" in slot_fmt):
			slot_fmt = "SLOT %d"
		card.set_title(slot_fmt % (i + 1), slot_colors[i])
		card.set_player_name(player_names[i])
		ui_slot_cards.append(card)
		ui_card_slot_titles.append(card.title_label)
		ui_lobby_slot_team_btns.append(card.team_btn)
		ui_slot_labels.append(card.status_label)
		ui_lobby_slot_ctrl_btns.append(card.ctrl_btn)
		var team_lbl := Label.new()
		team_lbl.visible = false
		card.add_child(team_lbl)
		ui_team_labels.append(team_lbl)

	ui_theme_toggle_label = Label.new()
	ui_theme_toggle_label.visible = false
	ui_lobby_panel.add_child(ui_theme_toggle_label)

	ui_powerup_toggle_label = Label.new()
	ui_powerup_toggle_label.visible = false
	ui_lobby_panel.add_child(ui_powerup_toggle_label)

	# Subpage: ARENA
	ui_lobby_theme_btn = _create_styled_button("ARENA", 16, Color(0.15, 0.20, 0.28, 0.95))
	ui_lobby_theme_btn.name = "LobbyThemeBtn"
	ui_lobby_theme_btn.custom_minimum_size = Vector2(380, 48)
	ui_lobby_theme_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui_lobby_theme_btn.pressed.connect(func(): cycle_arena_theme())
	shell.arena_box.add_child(ui_lobby_theme_btn)

	ui_lobby_focus_btn = _create_styled_button("KAMERA", 16, Color(0.15, 0.20, 0.28, 0.95))
	ui_lobby_focus_btn.name = "LobbyFocusBtn"
	ui_lobby_focus_btn.custom_minimum_size = Vector2(380, 48)
	ui_lobby_focus_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui_lobby_focus_btn.pressed.connect(func(): cycle_gameplay_focus())
	shell.arena_box.add_child(ui_lobby_focus_btn)
	shell.wire_subpage_focus(ArcadeMenuShell.Page.ARENA, [ui_lobby_theme_btn, ui_lobby_focus_btn])

	# Subpage: MATCH & REGELN
	const ArcadeTournament = preload("res://addons/arcade_ui/arcade_tournament.gd")
	var series_ctrls := ArcadeTournament.build_match_controls(shell.match_box, ArcadeTournament.Mode.SINGLE, 3, 2, 10, func(m: int, tgt: int):
		if state_manager:
			state_manager.custom_target_wins = 0
			state_manager.custom_fixed_rounds = 0
			match m:
				ArcadeTournament.Mode.SINGLE:
					state_manager.current_match_mode = CageStateManager.MatchMode.SINGLE_MATCH
				ArcadeTournament.Mode.FIRST_TO:
					state_manager.current_match_mode = CageStateManager.MatchMode.BEST_OF_3
					state_manager.custom_target_wins = tgt
				ArcadeTournament.Mode.FIXED_ROUNDS:
					state_manager.current_match_mode = CageStateManager.MatchMode.BEST_OF_5
					state_manager.custom_fixed_rounds = tgt
		_update_crazy_cage_summary()
	)
	ui_lobby_mode_btn = series_ctrls["mode_btn"]
	var ui_lobby_target_btn: Button = series_ctrls["target_btn"]
	ui_lobby_mode_btn.name = "LobbyModeBtn"
	ui_lobby_target_btn.name = "LobbyTargetBtn"

	ui_lobby_time_btn = _create_styled_button("◀ SPIELZEIT: %s ▶" % CageConfig.match_duration_label(), 16, Color(0.18, 0.22, 0.34, 0.95))
	ui_lobby_time_btn.name = "LobbyTimeBtn"
	ui_lobby_time_btn.custom_minimum_size = Vector2(380, 48)
	ui_lobby_time_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui_lobby_time_btn.pressed.connect(func():
		CageConfig.cycle_match_duration(1, true)
		_update_lobby_ui()
		_update_crazy_cage_summary()
	)
	shell.match_box.add_child(ui_lobby_time_btn)

	ui_lobby_powerup_btn = _create_styled_button("POWER-UPS", 16, Color(0.15, 0.20, 0.28, 0.95))
	ui_lobby_powerup_btn.name = "LobbyPowerupBtn"
	ui_lobby_powerup_btn.custom_minimum_size = Vector2(380, 48)
	ui_lobby_powerup_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui_lobby_powerup_btn.pressed.connect(func(): toggle_powerups())
	shell.match_box.add_child(ui_lobby_powerup_btn)
	shell.wire_subpage_focus(ArcadeMenuShell.Page.MATCH, [ui_lobby_mode_btn, ui_lobby_target_btn, ui_lobby_time_btn, ui_lobby_powerup_btn])

	ui_lobby_start_btn = shell._start_btn
	ui_lobby_gp_hint_lbl = Label.new()
	ui_lobby_gp_hint_lbl.visible = false
	ui_lobby_panel.add_child(ui_lobby_gp_hint_lbl)

	# Subpage: BESTENLISTE
	shell.enable_extra_page("BESTENLISTE")
	ui_lb_view = ArcadeLeaderboardView.new()
	ui_lb_view.setup(rankings, {}, "goal_diff", "team_goals", null, true, {
		"highscores": {
			"metric": "goal_diff",
			"tie_breaker": "team_goals",
			"columns": {"goal_diff": "TOR-DIFF", "team_goals": "TEAMTORE", "shots": "SCHÜSSE", "tackles": "TACKLES"},
			"options": {"min_wins": 1},
		},
		"eternal": {
			"metric": "damped_win_rate",
			"tie_breaker": "wins",
			"columns": {"win_rate": "SIEG-%", "wins": "SIEGE", "team_goals": "TEAMTORE", "shots": "SCHÜSSE"},
		},
	})
	shell.extra_box.add_child(ui_lb_view)
	shell.wire_subpage_focus(ArcadeMenuShell.Page.EXTRA, [ui_lb_view.toggle_btn, ui_lb_view.reset_btn])

	shell.enable_help_page("HILFE")
	var help_lbl := RichTextLabel.new()
	help_lbl.bbcode_enabled = true
	help_lbl.scroll_active = true
	help_lbl.custom_minimum_size = Vector2(740, 320)
	help_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	help_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pu_lines: Array[String] = [
		"[color=#66aaff][b]STEUERUNG:[/b][/color]",
		"  • [b]Spieler 1:[/b] WASD + Leertaste (Schuss / Tackle) + E (Sprung)",
		"  • [b]Spieler 2:[/b] Pfeiltasten + Enter (Schuss / Tackle) + Shift (Sprung)",
		"  • [b]Gamepad:[/b] Linker Stick + A (Schuss / Tackle) + B / X (Sprung)",
		"",
		"[color=#ffaa44][b]ZIEL:[/b][/color]",
		"  1v1 oder 2v2 Käfig-Fußball (RED vs BLUE) — der Ball prallt von allen Banden ab.",
		"",
		"[color=#66ff66][b]POWER-UPS:[/b][/color]",
	]
	for pu_t in [
		CageConfig.PowerUpType.SUPER_SHOT,
		CageConfig.PowerUpType.SPEED_BOOTS,
		CageConfig.PowerUpType.MAGNET_FOOT,
		CageConfig.PowerUpType.FREEZE_TACKLE,
		CageConfig.PowerUpType.CAGE_SHAKER,
	]:
		pu_lines.append("  • [b]%s:[/b] %s" % [CagePowerUp.get_type_name(pu_t), CagePowerUp.get_explanation(pu_t)])
	help_lbl.text = "\n".join(pu_lines)
	shell.help_box.add_child(help_lbl)

	ui_name_modal = ArcadeNameModal.new()
	ui_name_modal.name_confirmed.connect(func(idx: int, new_name: String) -> void:
		player_names[idx] = new_name
		if idx < ui_slot_cards.size():
			ui_slot_cards[idx].set_player_name(new_name)
		couch_lb.add_recent_name(new_name)
	)
	canvas.add_child(ui_name_modal)

	_update_lobby_ui()
	_update_crazy_cage_summary()
	canvas.add_child(ui_lobby_panel)
	add_child(canvas)
	_build_pause_menu(canvas)
	_build_stats_menu(canvas)
	_setup_focus_routing()

func _create_styled_button(text: String, font_size: int = 18, bg_col: Color = Color(0.14, 0.20, 0.32, 0.95)) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", font_size)
	var normal_sb = StyleBoxFlat.new()
	normal_sb.bg_color = bg_col
	normal_sb.corner_radius_top_left = 6
	normal_sb.corner_radius_top_right = 6
	normal_sb.corner_radius_bottom_left = 6
	normal_sb.corner_radius_bottom_right = 6
	normal_sb.border_width_left = 2
	normal_sb.border_width_top = 2
	normal_sb.border_width_right = 2
	normal_sb.border_width_bottom = 2
	normal_sb.border_color = Color(0.3, 0.6, 0.9, 0.7)
	btn.add_theme_stylebox_override("normal", normal_sb)
	
	var hover_sb = normal_sb.duplicate() as StyleBoxFlat
	hover_sb.bg_color = bg_col.lightened(0.25)
	hover_sb.border_color = Color(0.5, 0.85, 1.0, 1.0)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)
	
	var focus_sb = normal_sb.duplicate() as StyleBoxFlat
	focus_sb.bg_color = bg_col.lightened(0.20)
	focus_sb.border_color = Color(1.0, 0.88, 0.25, 1.0)
	focus_sb.border_width_left = 3
	focus_sb.border_width_top = 3
	focus_sb.border_width_right = 3
	focus_sb.border_width_bottom = 3
	btn.add_theme_stylebox_override("focus", focus_sb)
	
	btn.focus_entered.connect(func():
		if sound_manager:
			sound_manager.play_ui_click()
	)
	return btn

func _build_pause_menu(canvas: CanvasLayer) -> void:
	pause_overlay = ArcadePauseOverlay.new()
	pause_overlay.set_arcade_accent(Color(0.28, 0.72, 1.0))
	pause_overlay.resumed.connect(_on_pause_overlay_resumed)
	pause_overlay.restarted.connect(restart_game)
	pause_overlay.returned_to_lobby.connect(return_to_lobby)
	pause_overlay.master_volume_changed.connect(func(val: float):
		if sound_manager:
			sound_manager.set_master_volume(val)
	)
	pause_overlay.music_volume_changed.connect(func(val: float):
		if sound_manager:
			sound_manager.set_bgm_volume(val)
	)
	pause_overlay.sfx_volume_changed.connect(func(val: float):
		if sound_manager:
			sound_manager.set_sfx_volume(val)
	)
	canvas.add_child(pause_overlay)
	if not pause_overlay._built:
		pause_overlay._ready()

	ui_pause_container = pause_overlay
	ui_master_slider = pause_overlay._master_slider
	ui_bgm_slider = pause_overlay._music_slider
	ui_sfx_slider = pause_overlay._sfx_slider
	ui_pause_resume_btn = pause_overlay._resume_btn
	ui_pause_restart_btn = pause_overlay._restart_btn
	ui_pause_fs_btn = pause_overlay._fs_btn
	ui_pause_lobby_btn = pause_overlay._lobby_btn

	ui_pause_powerup_btn = pause_overlay.add_custom_button("⚡ POWER-UPS", func():
		toggle_powerups()
		_update_pause_buttons_text()
	)
	ui_pause_focus_btn = pause_overlay.add_custom_button("📷 FOKUS", func():
		cycle_gameplay_focus()
		_update_pause_buttons_text()
	)
	ui_pause_theme_btn = pause_overlay.add_custom_button("🏟️ ARENA", func():
		cycle_arena_theme()
		_update_pause_buttons_text()
	)
	ui_pause_lang_btn = pause_overlay.add_custom_button("🌐 DE / EN", func():
		toggle_language()
		_update_pause_buttons_text()
	)
	_update_pause_buttons_text()

func _build_stats_menu(canvas: CanvasLayer) -> void:
	ui_stats_container = Control.new()
	ui_stats_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_stats_container.visible = false
	ui_stats_container.mouse_filter = Control.MOUSE_FILTER_STOP
	
	var backdrop = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.05, 0.08, 0.92)
	ui_stats_container.add_child(backdrop)
	
	var panel = Panel.new()
	panel.position = Vector2(240, 50)
	panel.size = Vector2(800, 620)
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.15, 0.98)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(1.0, 0.82, 0.22, 0.95)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	panel.add_theme_stylebox_override("panel", sb)
	ui_stats_container.add_child(panel)
	
	ui_stats_title_lbl = Label.new()
	ui_stats_title_lbl.text = tr("STATS_TITLE")
	ui_stats_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_stats_title_lbl.position = Vector2(20, 14)
	ui_stats_title_lbl.size = Vector2(760, 36)
	ui_stats_title_lbl.add_theme_font_size_override("font_size", 26)
	ui_stats_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	panel.add_child(ui_stats_title_lbl)
	
	ui_stats_winner_lbl = Label.new()
	ui_stats_winner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_stats_winner_lbl.position = Vector2(20, 52)
	ui_stats_winner_lbl.size = Vector2(760, 38)
	ui_stats_winner_lbl.add_theme_font_size_override("font_size", 28)
	panel.add_child(ui_stats_winner_lbl)
	
	ui_stats_score_lbl = Label.new()
	ui_stats_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_stats_score_lbl.position = Vector2(20, 92)
	ui_stats_score_lbl.size = Vector2(760, 42)
	ui_stats_score_lbl.add_theme_font_size_override("font_size", 34)
	panel.add_child(ui_stats_score_lbl)
	
	var th_y = 145
	var th_red = Label.new()
	th_red.text = "[ROT] " + tr("TEAM_RED_LBL")
	th_red.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	th_red.position = Vector2(30, th_y)
	th_red.size = Vector2(200, 28)
	th_red.add_theme_font_size_override("font_size", 18)
	th_red.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	panel.add_child(th_red)
	
	var th_mid = Label.new()
	th_mid.text = "KATEGORIE"
	th_mid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	th_mid.position = Vector2(250, th_y)
	th_mid.size = Vector2(300, 28)
	th_mid.add_theme_font_size_override("font_size", 16)
	th_mid.add_theme_color_override("font_color", Color(0.7, 0.75, 0.85))
	panel.add_child(th_mid)
	
	var th_blue = Label.new()
	th_blue.text = "[BLAU] " + tr("TEAM_BLUE_LBL")
	th_blue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	th_blue.position = Vector2(570, th_y)
	th_blue.size = Vector2(200, 28)
	th_blue.add_theme_font_size_override("font_size", 18)
	th_blue.add_theme_color_override("font_color", Color(0.35, 0.65, 1.0))
	panel.add_child(th_blue)
	
	var rows = [
		{"key": "goals", "tr_key": "STATS_GOALS"},
		{"key": "shots", "tr_key": "STATS_SHOTS"},
		{"key": "posts", "tr_key": "STATS_POST_HITS"},
		{"key": "powerups", "tr_key": "STATS_POWERUPS"},
		{"key": "jumps", "tr_key": "STATS_JUMPS"},
		{"key": "tackles", "tr_key": "STATS_TACKLES"},
		{"key": "possession", "tr_key": "STATS_POSSESSION"},
		{"key": "speed", "tr_key": "STATS_TOP_SPEED"}
	]
	
	ui_stats_row_labels.clear()
	var row_y = 178
	for r in rows:
		var r_bg = ColorRect.new()
		r_bg.position = Vector2(30, row_y)
		r_bg.size = Vector2(740, 32)
		r_bg.color = Color(0.12, 0.16, 0.24, 0.45) if (ui_stats_row_labels.size() % 2 == 0) else Color(0.08, 0.11, 0.18, 0.25)
		panel.add_child(r_bg)
		
		var l_red = Label.new()
		l_red.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_red.position = Vector2(30, row_y)
		l_red.size = Vector2(200, 32)
		l_red.add_theme_font_size_override("font_size", 18)
		panel.add_child(l_red)
		
		var l_title = Label.new()
		l_title.text = tr(r["tr_key"])
		l_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_title.position = Vector2(250, row_y)
		l_title.size = Vector2(300, 32)
		l_title.add_theme_font_size_override("font_size", 16)
		l_title.add_theme_color_override("font_color", Color(0.85, 0.90, 0.95))
		panel.add_child(l_title)
		
		var l_blue = Label.new()
		l_blue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_blue.position = Vector2(570, row_y)
		l_blue.size = Vector2(200, 32)
		l_blue.add_theme_font_size_override("font_size", 18)
		panel.add_child(l_blue)
		
		ui_stats_row_labels[r["key"]] = {
			"red": l_red,
			"title": l_title,
			"blue": l_blue,
			"tr_key": r["tr_key"]
		}
		row_y += 36
	
	var btn_y2 = 545
	ui_stats_rematch_btn = _create_styled_button(tr("BTN_REMATCH"), 18, Color(0.14, 0.32, 0.18, 0.95))
	ui_stats_rematch_btn.position = Vector2(100, btn_y2)
	ui_stats_rematch_btn.size = Vector2(270, 48)
	ui_stats_rematch_btn.pressed.connect(func():
		if sound_manager:
			sound_manager.play_ui_click()
		ui_stats_container.visible = false
		if state_manager and state_manager.current_match_mode != CageStateManager.MatchMode.SINGLE_MATCH and not state_manager.is_cup_over():
			state_manager.start_next_cup_match(CageConfig.match_duration_seconds)
			if camera:
				camera.target_nodes = [ball] + players
		else:
			if state_manager:
				state_manager.start_series(CageConfig.match_duration_seconds)
			if camera:
				camera.target_nodes = [ball] + players
	)
	panel.add_child(ui_stats_rematch_btn)
	
	ui_stats_lobby_btn = _create_styled_button(tr("BTN_LOBBY"), 18, Color(0.28, 0.15, 0.15, 0.95))
	ui_stats_lobby_btn.position = Vector2(430, btn_y2)
	ui_stats_lobby_btn.size = Vector2(270, 48)
	ui_stats_lobby_btn.pressed.connect(func():
		if sound_manager:
			sound_manager.play_ui_click()
		ui_stats_container.visible = false
		return_to_lobby()
	)
	panel.add_child(ui_stats_lobby_btn)
	canvas.add_child(ui_stats_container)

func _setup_focus_routing() -> void:
	if is_instance_valid(ui_master_slider):
		ui_master_slider.name = "MasterSlider"
	if is_instance_valid(ui_bgm_slider):
		ui_bgm_slider.name = "BgmSlider"
	if is_instance_valid(ui_sfx_slider):
		ui_sfx_slider.name = "SfxSlider"
	if is_instance_valid(ui_pause_resume_btn):
		ui_pause_resume_btn.name = "ResumeBtn"
	if is_instance_valid(ui_pause_restart_btn):
		ui_pause_restart_btn.name = "RestartBtn"
	if is_instance_valid(ui_pause_focus_btn):
		ui_pause_focus_btn.name = "FocusBtn"
	if is_instance_valid(ui_pause_theme_btn):
		ui_pause_theme_btn.name = "ThemeBtn"
	if is_instance_valid(ui_pause_lang_btn):
		ui_pause_lang_btn.name = "LangBtn"
	if is_instance_valid(ui_pause_fs_btn):
		ui_pause_fs_btn.name = "FsBtn"
	if is_instance_valid(ui_pause_powerup_btn):
		ui_pause_powerup_btn.name = "PowerupBtn"
	if is_instance_valid(ui_pause_lobby_btn):
		ui_pause_lobby_btn.name = "LobbyBtn"

	if not pause_overlay and is_instance_valid(ui_master_slider) and is_instance_valid(ui_pause_lobby_btn):
		ui_master_slider.focus_neighbor_top = NodePath("../LobbyBtn")
		ui_master_slider.focus_neighbor_bottom = NodePath("../BgmSlider")
		
		ui_bgm_slider.focus_neighbor_top = NodePath("../MasterSlider")
		ui_bgm_slider.focus_neighbor_bottom = NodePath("../SfxSlider")
		
		ui_sfx_slider.focus_neighbor_top = NodePath("../BgmSlider")
		ui_sfx_slider.focus_neighbor_bottom = NodePath("../ResumeBtn")
		
		ui_pause_resume_btn.focus_neighbor_top = NodePath("../SfxSlider")
		ui_pause_resume_btn.focus_neighbor_bottom = NodePath("../FocusBtn")
		ui_pause_resume_btn.focus_neighbor_right = NodePath("../RestartBtn")
		ui_pause_resume_btn.focus_neighbor_left = NodePath("../RestartBtn")
		
		ui_pause_restart_btn.focus_neighbor_top = NodePath("../SfxSlider")
		ui_pause_restart_btn.focus_neighbor_bottom = NodePath("../ThemeBtn")
		ui_pause_restart_btn.focus_neighbor_left = NodePath("../ResumeBtn")
		ui_pause_restart_btn.focus_neighbor_right = NodePath("../ResumeBtn")
		
		ui_pause_focus_btn.focus_neighbor_top = NodePath("../ResumeBtn")
		ui_pause_focus_btn.focus_neighbor_bottom = NodePath("../LangBtn")
		ui_pause_focus_btn.focus_neighbor_right = NodePath("../ThemeBtn")
		ui_pause_focus_btn.focus_neighbor_left = NodePath("../ThemeBtn")
		
		ui_pause_theme_btn.focus_neighbor_top = NodePath("../RestartBtn")
		ui_pause_theme_btn.focus_neighbor_bottom = NodePath("../FsBtn")
		ui_pause_theme_btn.focus_neighbor_left = NodePath("../FocusBtn")
		ui_pause_theme_btn.focus_neighbor_right = NodePath("../FocusBtn")
		
		ui_pause_lang_btn.focus_neighbor_top = NodePath("../FocusBtn")
		ui_pause_lang_btn.focus_neighbor_bottom = NodePath("../PowerupBtn")
		ui_pause_lang_btn.focus_neighbor_right = NodePath("../FsBtn")
		ui_pause_lang_btn.focus_neighbor_left = NodePath("../FsBtn")
		
		ui_pause_fs_btn.focus_neighbor_top = NodePath("../ThemeBtn")
		ui_pause_fs_btn.focus_neighbor_bottom = NodePath("../LobbyBtn")
		ui_pause_fs_btn.focus_neighbor_left = NodePath("../LangBtn")
		ui_pause_fs_btn.focus_neighbor_right = NodePath("../LangBtn")
		
		if is_instance_valid(ui_pause_powerup_btn):
			ui_pause_powerup_btn.focus_neighbor_top = NodePath("../LangBtn")
			ui_pause_powerup_btn.focus_neighbor_bottom = NodePath("../MasterSlider")
			ui_pause_powerup_btn.focus_neighbor_left = NodePath("../LobbyBtn")
			ui_pause_powerup_btn.focus_neighbor_right = NodePath("../LobbyBtn")

		ui_pause_lobby_btn.focus_neighbor_top = NodePath("../FsBtn")
		ui_pause_lobby_btn.focus_neighbor_bottom = NodePath("../MasterSlider")
		ui_pause_lobby_btn.focus_neighbor_left = NodePath("../PowerupBtn")
		ui_pause_lobby_btn.focus_neighbor_right = NodePath("../PowerupBtn")

	if is_instance_valid(ui_stats_rematch_btn) and is_instance_valid(ui_stats_lobby_btn):
		ui_stats_rematch_btn.name = "RematchBtn"
		ui_stats_lobby_btn.name = "StatsLobbyBtn"
		ui_stats_rematch_btn.focus_neighbor_right = NodePath("../StatsLobbyBtn")
		ui_stats_rematch_btn.focus_neighbor_left = NodePath("../StatsLobbyBtn")
		ui_stats_lobby_btn.focus_neighbor_left = NodePath("../RematchBtn")
		ui_stats_lobby_btn.focus_neighbor_right = NodePath("../RematchBtn")

	if ui_lobby_panel is ArcadeMenuShell:
		var shell := ui_lobby_panel as ArcadeMenuShell
		var back_p := shell.get_back_button(ArcadeMenuShell.Page.PLAYERS)
		var name_btns: Array = []
		for c in ui_slot_cards:
			name_btns.append(c.name_btn)
		ArcadeNav.wire_row_focus(name_btns, true)
		for i in range(ui_slot_cards.size()):
			var prev_i := (i + 3) % 4
			var next_i := (i + 1) % 4
			var n_btn := ui_slot_cards[i].name_btn
			var t_btn := ui_lobby_slot_team_btns[i]
			var c_btn := ui_lobby_slot_ctrl_btns[i]
			n_btn.focus_neighbor_bottom = n_btn.get_path_to(t_btn)
			t_btn.focus_neighbor_left = t_btn.get_path_to(ui_lobby_slot_team_btns[prev_i])
			t_btn.focus_neighbor_right = t_btn.get_path_to(ui_lobby_slot_team_btns[next_i])
			t_btn.focus_neighbor_top = t_btn.get_path_to(n_btn)
			t_btn.focus_neighbor_bottom = t_btn.get_path_to(c_btn)
			c_btn.focus_neighbor_left = c_btn.get_path_to(ui_lobby_slot_ctrl_btns[prev_i])
			c_btn.focus_neighbor_right = c_btn.get_path_to(ui_lobby_slot_ctrl_btns[next_i])
			c_btn.focus_neighbor_top = c_btn.get_path_to(t_btn)
			if is_instance_valid(back_p):
				n_btn.focus_neighbor_top = n_btn.get_path_to(back_p)
				c_btn.focus_neighbor_bottom = c_btn.get_path_to(back_p)
		if is_instance_valid(back_p) and not ui_slot_cards.is_empty():
			back_p.focus_neighbor_top = back_p.get_path_to(ui_lobby_slot_ctrl_btns[0])
			back_p.focus_neighbor_bottom = back_p.get_path_to(ui_slot_cards[0].name_btn)
			shell._page_first_focus[ArcadeMenuShell.Page.PLAYERS] = ui_slot_cards[0].name_btn

func _update_crazy_cage_summary() -> void:
	if not (ui_lobby_panel is ArcadeMenuShell):
		return
	var humans := 0
	var bots := 0
	for p in players:
		if p.control_type == CagePlayer.ControlType.AI_BOT:
			bots += 1
		elif p.control_type != CagePlayer.ControlType.OFF:
			humans += 1
	var mode_txt := state_manager.get_mode_name() if state_manager else "EINZELMATCH"
	(ui_lobby_panel as ArcadeMenuShell).set_summary("%d Mensch(en) + %d KI-Bot(s)   •   2v2   •   %s   •   %s" % [humans, bots, mode_txt, CageConfig.match_duration_label()])

func _update_volume_labels() -> void:
	if ui_master_lbl and ui_master_slider:
		ui_master_lbl.text = tr("VOL_MASTER") + ": %d%%" % int(ui_master_slider.value * 100)
	if ui_bgm_lbl and ui_bgm_slider:
		ui_bgm_lbl.text = tr("VOL_BGM") + ": %d%%" % int(ui_bgm_slider.value * 100)
	if ui_sfx_lbl and ui_sfx_slider:
		ui_sfx_lbl.text = tr("VOL_SFX") + ": %d%%" % int(ui_sfx_slider.value * 100)

func _update_pause_buttons_text() -> void:
	if ui_pause_resume_btn:
		ui_pause_resume_btn.text = "▶️ " + tr("PAUSE_RESUME")
	if ui_pause_restart_btn:
		ui_pause_restart_btn.text = "🔄 " + tr("PAUSE_RESTART")
	if ui_pause_lobby_btn:
		ui_pause_lobby_btn.text = "🏠 " + tr("PAUSE_LOBBY")
	if ui_pause_powerup_btn:
		var p_status = tr("STATUS_ENABLED") if CageConfig.powerups_enabled else tr("STATUS_DISABLED")
		ui_pause_powerup_btn.text = "⚡ POWER-UPS: " + p_status
	if ui_pause_theme_btn and theme_manager:
		var cur = theme_manager.get_current_theme()
		var dname = theme_manager.get_theme_display_name(cur)
		ui_pause_theme_btn.text = "🏟️ ARENA: " + dname
	if ui_pause_lang_btn:
		var cur_loc = TranslationServer.get_locale().to_upper()
		ui_pause_lang_btn.text = "🌐 SPRACHE: " + cur_loc
	if ui_pause_fs_btn:
		var mode = DisplayServer.window_get_mode()
		var is_fs = (mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		ui_pause_fs_btn.text = "🖥️ VOLLBILD: " + (tr("STATUS_ENABLED") if is_fs else tr("STATUS_DISABLED"))
	if ui_pause_focus_btn and is_instance_valid(camera):
		var fname = ""
		match camera.focus_mode:
			CageCamera.FocusMode.DYNAMIC_ARENA:
				fname = tr("FOCUS_MODE_DYNAMIC")
			CageCamera.FocusMode.BALL_CAM:
				fname = tr("FOCUS_MODE_BALL")
			CageCamera.FocusMode.BROADCAST:
				fname = tr("FOCUS_MODE_BROADCAST")
		var fmt = tr("FOCUS_BTN")
		if "%s" in fmt:
			ui_pause_focus_btn.text = fmt % fname
		else:
			ui_pause_focus_btn.text = "📷 " + fname
	if ui_pause_ctrl_title_lbl:
		ui_pause_ctrl_title_lbl.text = tr("CONTROLS_TITLE")
	if _is_touch_or_mobile():
		if ui_pause_ctrl_p1_lbl:
			ui_pause_ctrl_p1_lbl.text = tr("CONTROLS_TOUCH")
		if ui_pause_ctrl_p2_lbl:
			ui_pause_ctrl_p2_lbl.visible = false
		if ui_pause_ctrl_gp_lbl:
			ui_pause_ctrl_gp_lbl.text = tr("CONTROLS_GAMEPAD")
		if ui_pause_ctrl_focus_lbl:
			ui_pause_ctrl_focus_lbl.visible = false
	else:
		if ui_pause_ctrl_p1_lbl:
			ui_pause_ctrl_p1_lbl.text = tr("CONTROLS_P1")
			ui_pause_ctrl_p1_lbl.visible = true
		if ui_pause_ctrl_p2_lbl:
			ui_pause_ctrl_p2_lbl.text = tr("CONTROLS_P2")
			ui_pause_ctrl_p2_lbl.visible = true
		if ui_pause_ctrl_gp_lbl:
			ui_pause_ctrl_gp_lbl.text = tr("CONTROLS_GAMEPAD")
			ui_pause_ctrl_gp_lbl.visible = true
		if ui_pause_ctrl_focus_lbl:
			ui_pause_ctrl_focus_lbl.visible = false
	if ui_pause_title_lbl:
		ui_pause_title_lbl.text = tr("PAUSE_TITLE")
	if ui_pause_options_title_lbl:
		ui_pause_options_title_lbl.text = tr("OPTIONS_TITLE")

func cycle_gameplay_focus() -> void:
	if not is_instance_valid(camera):
		return
	var new_mode = camera.cycle_focus_mode()
	var mode_name = ""
	match new_mode:
		CageCamera.FocusMode.DYNAMIC_ARENA:
			mode_name = tr("FOCUS_MODE_DYNAMIC")
		CageCamera.FocusMode.BALL_CAM:
			mode_name = tr("FOCUS_MODE_BALL")
		CageCamera.FocusMode.BROADCAST:
			mode_name = tr("FOCUS_MODE_BROADCAST")
	if sound_manager:
		sound_manager.play_ui_click()
	_update_pause_buttons_text()
	_update_lobby_ui()
	if ui_banner_label:
		ui_banner_label.visible = true
		ui_banner_label.text = mode_name
		var tween = create_tween()
		tween.tween_interval(1.2)
		tween.tween_callback(func():
			if is_instance_valid(ui_banner_label) and (state_manager.current_state == CageStateManager.MatchState.PLAYING or state_manager.current_state == CageStateManager.MatchState.LOBBY):
				ui_banner_label.visible = false
		)

func toggle_pause() -> void:
	if state_manager.current_state == CageStateManager.MatchState.LOBBY or state_manager.current_state == CageStateManager.MatchState.MATCH_OVER:
		return
	if is_game_paused:
		if pause_overlay:
			pause_overlay.close()
		else:
			_on_pause_overlay_resumed()
	else:
		is_game_paused = true
		if pause_overlay:
			_update_pause_buttons_text()
			pause_overlay.open()
		if is_instance_valid(ui_hud_pause_btn):
			ui_hud_pause_btn.visible = false
		for p in players:
			p.freeze = true
		if ball:
			ball.freeze = true
		if sound_manager:
			sound_manager.play_ui_click()
		if touch_overlay:
			touch_overlay.set_gameplay_active(false)


func _on_pause_overlay_resumed() -> void:
	if _syncing_pause_close:
		return
	_syncing_pause_close = true
	is_game_paused = false
	if is_inside_tree() and get_tree().paused:
		get_tree().paused = false
	if is_instance_valid(ui_hud_pause_btn):
		ui_hud_pause_btn.visible = !(touch_overlay and touch_overlay.is_touch_active)
	for p in players:
		p.freeze = false
	if ball:
		ball.freeze = false
	if sound_manager:
		sound_manager.play_ui_click()
	if touch_overlay:
		touch_overlay.set_gameplay_active(true)
	_syncing_pause_close = false

func _populate_rankings(_box: VBoxContainer = null) -> void:
	if ui_lb_view:
		ui_lb_view.refresh()

func show_match_stats() -> void:
	if not ui_stats_container:
		return
	if is_instance_valid(ui_hud_pause_btn):
		ui_hud_pause_btn.visible = false
	if is_instance_valid(ui_hint_label):
		ui_hint_label.visible = false
	if touch_overlay:
		touch_overlay.set_gameplay_active(false)
	
	if ui_banner_label:
		ui_banner_label.visible = false
	
	var w = state_manager.get_winner()
	if rankings and not ranking_recorded:
		ranking_recorded = true
		for i in range(players.size()):
			var p := players[i]
			if p.control_type != CagePlayer.ControlType.OFF and p.control_type != CagePlayer.ControlType.AI_BOT:
				var stats: Dictionary = player_match_stats.get(p, {}).duplicate()
				var opp_team := 2 if p.team_id == 1 else 1
				stats["wins"] = int(w != 0 and p.team_id == w)
				stats["team_goals"] = int(match_stats.goals.get(p.team_id, 0))
				stats["opp_goals"] = int(match_stats.goals.get(opp_team, 0))
				rankings.record_result(player_names[i], stats)
		if ui_lb_view:
			ui_lb_view.refresh()
	if ui_stats_winner_lbl:
		if w == 1:
			ui_stats_winner_lbl.text = "🏆 " + tr("WIN_RED") + " 🏆"
			ui_stats_winner_lbl.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
		elif w == 2:
			ui_stats_winner_lbl.text = "🏆 " + tr("WIN_BLUE") + " 🏆"
			ui_stats_winner_lbl.add_theme_color_override("font_color", Color(0.35, 0.65, 1.0))
		else:
			ui_stats_winner_lbl.text = "🤝 " + tr("MATCH_DRAW") + " 🤝"
			ui_stats_winner_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.35))
	
	if ui_stats_score_lbl:
		var cup_info := ""
		if state_manager.current_match_mode != CageStateManager.MatchMode.SINGLE_MATCH:
			cup_info = "   |   CUP %d : %d" % [state_manager.series_wins[1], state_manager.series_wins[2]]
		ui_stats_score_lbl.text = "RED  %d : %d  BLUE%s" % [state_manager.scores[1], state_manager.scores[2], cup_info]
		ui_stats_score_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	
	if match_stats and not ui_stats_row_labels.is_empty():
		ui_stats_row_labels["goals"]["red"].text = str(match_stats.goals[1])
		ui_stats_row_labels["goals"]["blue"].text = str(match_stats.goals[2])
		ui_stats_row_labels["shots"]["red"].text = str(match_stats.shots[1])
		ui_stats_row_labels["shots"]["blue"].text = str(match_stats.shots[2])
		ui_stats_row_labels["posts"]["red"].text = str(match_stats.post_hits[1])
		ui_stats_row_labels["posts"]["blue"].text = str(match_stats.post_hits[2])
		ui_stats_row_labels["powerups"]["red"].text = str(match_stats.powerups[1])
		ui_stats_row_labels["powerups"]["blue"].text = str(match_stats.powerups[2])
		ui_stats_row_labels["jumps"]["red"].text = str(match_stats.jumps[1])
		ui_stats_row_labels["jumps"]["blue"].text = str(match_stats.jumps[2])
		ui_stats_row_labels["tackles"]["red"].text = str(match_stats.tackles[1])
		ui_stats_row_labels["tackles"]["blue"].text = str(match_stats.tackles[2])
		var p1 = match_stats.get_possession_percent(1)
		var p2 = match_stats.get_possession_percent(2)
		ui_stats_row_labels["possession"]["red"].text = "%0.0f%%" % p1
		ui_stats_row_labels["possession"]["blue"].text = "%0.0f%%" % p2
		ui_stats_row_labels["speed"]["red"].text = "-"
		ui_stats_row_labels["speed"]["blue"].text = "%0.1f km/h" % match_stats.get_max_speed_kmh()
		
		for key in ui_stats_row_labels:
			var info = ui_stats_row_labels[key]
			info["title"].text = tr(info["tr_key"])
	
	if ui_stats_rematch_btn:
		if state_manager.current_match_mode != CageStateManager.MatchMode.SINGLE_MATCH and not state_manager.is_cup_over():
			ui_stats_rematch_btn.text = "▶ NÄCHSTES CUP-SPIEL"
		else:
			ui_stats_rematch_btn.text = tr("BTN_REMATCH")
	if ui_stats_lobby_btn:
		ui_stats_lobby_btn.text = tr("BTN_LOBBY")
	if ui_stats_title_lbl:
		ui_stats_title_lbl.text = tr("STATS_TITLE")
	
	ui_stats_container.visible = true
	ui_stats_container.modulate.a = 0.0
	if is_instance_valid(ui_stats_rematch_btn) and ui_stats_rematch_btn.is_inside_tree():
		ui_stats_rematch_btn.grab_focus()
	var tween = create_tween()
	tween.tween_property(ui_stats_container, "modulate:a", 1.0, 0.3)

func _on_ball_post_hit() -> void:
	if match_stats and is_instance_valid(ball):
		match_stats.record_post_hit(ball.last_touched_team)

func _on_player_jumped(p: CagePlayer) -> void:
	if match_stats and is_instance_valid(p) and p.control_type != CagePlayer.ControlType.OFF:
		match_stats.record_jump(p.team_id)
		_count_player_stat(p, "jumps")

func _on_player_tackled(p: CagePlayer) -> void:
	if match_stats and is_instance_valid(p) and p.control_type != CagePlayer.ControlType.OFF:
		match_stats.record_tackle(p.team_id)
		_count_player_stat(p, "tackles")

func _on_player_ball_hit(p: CagePlayer) -> void:
	if match_stats and is_instance_valid(p) and p.control_type != CagePlayer.ControlType.OFF:
		match_stats.record_shot(p.team_id)
		_count_player_stat(p, "shots")

func _count_player_stat(p: CagePlayer, stat: String) -> void:
	if not player_match_stats.has(p):
		player_match_stats[p] = {}
	var stats: Dictionary = player_match_stats[p]
	stats[stat] = stats.get(stat, 0) + 1

func _refresh_all_localized_text() -> void:
	if ui_title_label:
		ui_title_label.text = tr("LOBBY_TITLE")
	if ui_subtitle_label:
		ui_subtitle_label.text = tr("LOBBY_SUBTITLE_TOUCH") if _is_touch_or_mobile() else tr("LOBBY_SUBTITLE")
	if ui_hint_label:
		ui_hint_label.visible = !_is_touch_or_mobile()
		ui_hint_label.text = tr("UI_HINTS_BAR")
	if is_instance_valid(ui_hud_pause_btn):
		ui_hud_pause_btn.visible = (state_manager.current_state != CageStateManager.MatchState.LOBBY) and !is_game_paused and !(touch_overlay and touch_overlay.is_touch_active)
	var slot_fmt = tr("SLOT_TITLE")
	if not ("%d" in slot_fmt):
		slot_fmt = "SLOT %d"
	for i in range(ui_card_slot_titles.size()):
		ui_card_slot_titles[i].text = slot_fmt % (i + 1)
	var team_keys = ["Q", "W", "E", "R"]
	var hint_fmt = tr("KEY_HINT")
	if not ("%d" in hint_fmt and "%s" in hint_fmt):
		hint_fmt = "Taste [%d]: Modus\nTaste [%s]: Team wechseln"
	for i in range(ui_key_hint_labels.size()):
		ui_key_hint_labels[i].visible = !_is_touch_or_mobile()
		ui_key_hint_labels[i].text = hint_fmt % [i + 1, team_keys[i]]
	_update_lobby_ui()
	_update_pause_buttons_text()
	_update_volume_labels()
	if ui_stats_container and ui_stats_container.visible:
		show_match_stats()

func _update_lobby_ui() -> void:
	for i in range(players.size()):
		var p = players[i]
		if i < ui_slot_labels.size():
			ui_slot_labels[i].text = _get_control_type_name(p.control_type)
		if i < ui_team_labels.size():
			if p.team_id == 1:
				ui_team_labels[i].text = tr("TEAM_RED_LBL")
				ui_team_labels[i].add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
			else:
				ui_team_labels[i].text = tr("TEAM_BLUE_LBL")
				ui_team_labels[i].add_theme_color_override("font_color", Color(0.3, 0.6, 1.0))
		if i < ui_lobby_slot_team_btns.size():
			var btn = ui_lobby_slot_team_btns[i]
			var team_name = tr("TEAM_RED_LBL") if p.team_id == 1 else tr("TEAM_BLUE_LBL")
			btn.text = ("🔴 " if p.team_id == 1 else "🔵 ") + team_name
		if i < ui_lobby_slot_ctrl_btns.size():
			var c_btn = ui_lobby_slot_ctrl_btns[i]
			c_btn.text = "🔄 " + tr("BTN_CHANGE_MODE").split(":")[0].strip_edges()
	
	if ui_lobby_theme_btn and theme_manager:
		var cur_theme = theme_manager.get_current_theme()
		var dname = theme_manager.get_theme_display_name(cur_theme)
		var btn_fmt = tr("LOBBY_THEME_BTN")
		if not ("%s" in btn_fmt):
			btn_fmt = "🏟️ ARENA: %s"
		ui_lobby_theme_btn.text = btn_fmt % dname
	
	if ui_lobby_time_btn:
		ui_lobby_time_btn.text = "◀ SPIELZEIT: %s ▶" % CageConfig.match_duration_label()

	if ui_lobby_powerup_btn:
		var p_status = tr("STATUS_ENABLED") if CageConfig.powerups_enabled else tr("STATUS_DISABLED")
		ui_lobby_powerup_btn.text = "⚡ POWER-UPS: " + p_status
		
	if ui_lobby_focus_btn and is_instance_valid(camera):
		var fname = ""
		match camera.focus_mode:
			CageCamera.FocusMode.DYNAMIC_ARENA:
				fname = tr("FOCUS_MODE_DYNAMIC")
			CageCamera.FocusMode.BALL_CAM:
				fname = tr("FOCUS_MODE_BALL")
			CageCamera.FocusMode.BROADCAST:
				fname = tr("FOCUS_MODE_BROADCAST")
		var fmt = tr("FOCUS_BTN")
		if "%s" in fmt:
			ui_lobby_focus_btn.text = fmt % fname
		else:
			ui_lobby_focus_btn.text = "📷 " + fname
			
	if ui_lobby_start_btn:
		ui_lobby_start_btn.text = tr("LOBBY_START_BTN")
		
	if ui_lobby_gp_hint_lbl:
		if _is_touch_or_mobile():
			ui_lobby_gp_hint_lbl.text = tr("LOBBY_HINT_TOUCH")
		else:
			ui_lobby_gp_hint_lbl.text = tr("LOBBY_HINT_GAMEPAD")

	if ui_theme_toggle_label and theme_manager:
		var cur_theme = theme_manager.get_current_theme()
		var dname = theme_manager.get_theme_display_name(cur_theme)
		var btn_fmt = tr("LOBBY_THEME_BTN")
		if not ("%s" in btn_fmt):
			btn_fmt = "🏟️ ARENA: %s"
		ui_theme_toggle_label.text = btn_fmt % dname
	
	if ui_powerup_toggle_label:
		if CageConfig.powerups_enabled:
			ui_powerup_toggle_label.text = tr("POWERUPS_ENABLED_LOBBY")
		else:
			ui_powerup_toggle_label.text = tr("POWERUPS_DISABLED_LOBBY")

func _get_control_type_name(ct: CagePlayer.ControlType) -> String:
	match ct:
		CagePlayer.ControlType.OFF:
			return tr("CTRL_OFF")
		CagePlayer.ControlType.HUMAN_KB1:
			return tr("CTRL_KB1")
		CagePlayer.ControlType.HUMAN_KB2:
			return tr("CTRL_KB2")
		CagePlayer.ControlType.GAMEPAD_0:
			return tr("CTRL_GAMEPAD_0")
		CagePlayer.ControlType.GAMEPAD_1:
			return tr("CTRL_GAMEPAD_1")
		CagePlayer.ControlType.GAMEPAD_2:
			return tr("CTRL_GAMEPAD_2")
		CagePlayer.ControlType.GAMEPAD_3:
			return tr("CTRL_GAMEPAD_3")
		CagePlayer.ControlType.AI_BOT:
			return tr("CTRL_AI_BOT")
	return "UNKNOWN"

func cycle_player_slot(index: int) -> void:
	if index < 0 or index >= players.size():
		return
	var p = players[index]
	var cur_idx = SLOT_CONTROL_OPTIONS.find(p.control_type)
	var next_idx = (cur_idx + 1) % SLOT_CONTROL_OPTIONS.size()
	p.set_control_type(SLOT_CONTROL_OPTIONS[next_idx])
	_update_lobby_ui()

func toggle_player_team(index: int) -> void:
	if index < 0 or index >= players.size():
		return
	var p = players[index]
	p.team_id = 2 if p.team_id == 1 else 1
	_update_lobby_ui()

func toggle_p2_bot() -> void:
	if player2:
		if player2.control_type == CagePlayer.ControlType.AI_BOT:
			player2.set_control_type(CagePlayer.ControlType.HUMAN_KB2)
		else:
			player2.set_control_type(CagePlayer.ControlType.AI_BOT)
		_update_lobby_ui()
		_update_score_label()

func _update_score_label() -> void:
	if ui_score_label and state_manager:
		ui_score_label.text = "RED  %d : %d  BLUE" % [state_manager.scores[1], state_manager.scores[2]]
	if ui_hud_bar and state_manager:
		ui_hud_bar.set_score(0, int(state_manager.scores.get(1, 0)))
		ui_hud_bar.set_score(1, int(state_manager.scores.get(2, 0)))

func _unhandled_input(event: InputEvent) -> void:
	if ui_name_modal and ui_name_modal.visible:
		return
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A:
				if is_game_paused or state_manager.current_state == CageStateManager.MatchState.LOBBY or (ui_stats_container and ui_stats_container.visible):
					if ArcadeNav.activate_focused(get_viewport()):
						return
			JOY_BUTTON_START:
				if ui_stats_container and ui_stats_container.visible:
					if sound_manager:
						sound_manager.play_ui_click()
					ui_stats_container.visible = false
					restart_game()
					return
				elif state_manager.current_state == CageStateManager.MatchState.LOBBY:
					start_match_from_lobby()
					return
				else:
					toggle_pause()
					return
			JOY_BUTTON_B:
				if ui_stats_container and ui_stats_container.visible:
					if sound_manager:
						sound_manager.play_ui_click()
					ui_stats_container.visible = false
					return_to_lobby()
					return
				elif is_game_paused:
					toggle_pause()
					return
			JOY_BUTTON_Y:
				cycle_gameplay_focus()
				return
			JOY_BUTTON_X:
				if state_manager.current_state == CageStateManager.MatchState.LOBBY:
					toggle_powerups()
				elif not is_game_paused and state_manager.current_state == CageStateManager.MatchState.PLAYING:
					toggle_powerups()
				return
			JOY_BUTTON_BACK:
				toggle_pause()
				return
			JOY_BUTTON_LEFT_SHOULDER:
				cycle_gameplay_focus()
				return
			JOY_BUTTON_RIGHT_SHOULDER:
				cycle_arena_theme()
				return

	if event is InputEventKey and event.pressed and not event.echo:
		if ui_stats_container and ui_stats_container.visible:
			if event.keycode == KEY_R:
				if sound_manager:
					sound_manager.play_ui_click()
				ui_stats_container.visible = false
				restart_game()
				return
			elif event.keycode == KEY_L or event.keycode == KEY_ESCAPE:
				if sound_manager:
					sound_manager.play_ui_click()
				ui_stats_container.visible = false
				return_to_lobby()
				return

		if is_game_paused:
			if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
				toggle_pause()
				return
			elif event.keycode == KEY_R:
				toggle_pause()
				restart_game()
				return
			elif event.keycode == KEY_L:
				toggle_pause()
				return_to_lobby()
				return
			elif event.keycode == KEY_F:
				cycle_gameplay_focus()
				return
			elif event.keycode == KEY_T:
				cycle_arena_theme()
				_update_pause_buttons_text()
				return
			elif event.keycode == KEY_M:
				toggle_bgm_music()
				return
			elif event.keycode == KEY_F11:
				toggle_fullscreen()
				_update_pause_buttons_text()
				return

		if state_manager.current_state == CageStateManager.MatchState.LOBBY:
			if ui_lobby_panel is ArcadeMenuShell and (ui_lobby_panel as ArcadeMenuShell).visible and (ui_lobby_panel as ArcadeMenuShell).current_page == ArcadeMenuShell.Page.MATCH:
				var match_step := -1 if event.is_action_pressed("ui_left") else (1 if event.is_action_pressed("ui_right") else 0)
				if match_step != 0:
					var focused := get_viewport().gui_get_focus_owner()
					if focused == ui_lobby_time_btn:
						CageConfig.cycle_match_duration(match_step, false)
						_update_lobby_ui()
						_update_crazy_cage_summary()
						get_viewport().set_input_as_handled()
						return
					elif focused == ui_lobby_mode_btn and state_manager:
						state_manager.cycle_match_mode()
						ui_lobby_mode_btn.text = state_manager.get_mode_name()
						_update_crazy_cage_summary()
						get_viewport().set_input_as_handled()
						return
					elif focused == ui_lobby_powerup_btn:
						toggle_powerups()
						get_viewport().set_input_as_handled()
						return
			if event.keycode == KEY_1:
				cycle_player_slot(0)
			elif event.keycode == KEY_2:
				cycle_player_slot(1)
			elif event.keycode == KEY_3:
				cycle_player_slot(2)
			elif event.keycode == KEY_4:
				cycle_player_slot(3)
			elif event.keycode == KEY_Q:
				toggle_player_team(0)
			elif event.keycode == KEY_W:
				toggle_player_team(1)
			elif event.keycode == KEY_E:
				toggle_player_team(2)
			elif event.keycode == KEY_R:
				toggle_player_team(3)
			elif event.keycode == KEY_P:
				toggle_powerups()
			elif event.keycode == KEY_T:
				cycle_arena_theme()
			elif event.keycode == KEY_F:
				cycle_gameplay_focus()
			elif event.keycode == KEY_M:
				toggle_bgm_music()
			elif event.keycode == KEY_L:
				toggle_language()
			elif event.keycode == KEY_F11:
				toggle_fullscreen()
			elif event.keycode == KEY_O:
				if touch_overlay:
					var active = touch_overlay.toggle_touch_overlay()
					if ui_banner_label:
						ui_banner_label.visible = true
						ui_banner_label.text = "TOUCH CONTROLS: ON" if active else "TOUCH CONTROLS: OFF"
					_update_lobby_ui()
		else:
			if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
				toggle_pause()
			elif event.keycode == KEY_F11:
				toggle_fullscreen()
			elif event.keycode == KEY_O:
				if touch_overlay:
					var active = touch_overlay.toggle_touch_overlay()
					if ui_banner_label:
						ui_banner_label.visible = true
						ui_banner_label.text = "TOUCH CONTROLS: ON" if active else "TOUCH CONTROLS: OFF"
					if is_instance_valid(ui_hud_pause_btn):
						ui_hud_pause_btn.visible = !active

func toggle_bgm_music() -> void:
	if sound_manager:
		var active = sound_manager.toggle_bgm()
		if ui_banner_label:
			ui_banner_label.visible = true
			ui_banner_label.text = tr("MUSIC_STATUS_ON") if active else tr("MUSIC_STATUS_OFF")
			var tween = create_tween()
			tween.tween_interval(1.2)
			tween.tween_callback(func():
				if is_instance_valid(ui_banner_label) and (state_manager.current_state == CageStateManager.MatchState.PLAYING or state_manager.current_state == CageStateManager.MatchState.LOBBY):
					ui_banner_label.visible = false
			)

func toggle_language() -> void:
	var cur = TranslationServer.get_locale()
	var new_locale = "en" if cur.begins_with("de") else "de"
	TranslationServer.set_locale(new_locale)
	_refresh_all_localized_text()
	if ui_banner_label:
		ui_banner_label.visible = true
		ui_banner_label.text = tr("LANG_STATUS_EN") if new_locale == "en" else tr("LANG_STATUS_DE")
		var tween = create_tween()
		tween.tween_interval(1.2)
		tween.tween_callback(func():
			if is_instance_valid(ui_banner_label) and (state_manager.current_state == CageStateManager.MatchState.PLAYING or state_manager.current_state == CageStateManager.MatchState.LOBBY):
				ui_banner_label.visible = false
		)

func toggle_fullscreen() -> void:
	var mode = DisplayServer.window_get_mode()
	var is_fs = (mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	if is_fs:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if ui_banner_label:
		ui_banner_label.visible = true
		ui_banner_label.text = tr("FULLSCREEN_OFF") if is_fs else tr("FULLSCREEN_ON")
		var tween = create_tween()
		tween.tween_interval(1.2)
		tween.tween_callback(func():
			if is_instance_valid(ui_banner_label) and (state_manager.current_state == CageStateManager.MatchState.PLAYING or state_manager.current_state == CageStateManager.MatchState.LOBBY):
				ui_banner_label.visible = false
		)

func cycle_arena_theme() -> void:
	if not theme_manager:
		theme_manager = CageThemeManager.get_instance()
	var next_theme = theme_manager.cycle_theme()
	apply_theme(next_theme, true)

func apply_theme(t: Dictionary, is_live_switch: bool = false) -> void:
	if t.is_empty():
		return
	if ui_hud_bar and theme_manager:
		ui_hud_bar.set_center_subtitle(theme_manager.get_theme_display_name(t).to_upper())
		
	# 1. World Environment & Sky
	if world_env and world_env.environment:
		var env = world_env.environment
		var sky_type = str(t.get("sky_type", "procedural"))
		if sky_type == "panorama":
			var skybox_path = str(t.get("skybox_path", ""))
			if ResourceLoader.exists(skybox_path):
				var pano = PanoramaSkyMaterial.new()
				pano.panorama = load(skybox_path)
				var sky = Sky.new()
				sky.sky_material = pano
				env.sky = sky
				env.background_mode = Environment.BG_SKY
		else:
			var proc = ProceduralSkyMaterial.new()
			proc.sky_top_color = t.get("sky_top_color", Color(0.35, 0.65, 0.95))
			proc.sky_horizon_color = t.get("sky_horizon_color", Color(0.75, 0.88, 1.0))
			proc.ground_bottom_color = t.get("ground_bottom_color", Color(0.4, 0.35, 0.3))
			proc.ground_horizon_color = t.get("ground_horizon_color", Color(0.7, 0.8, 0.9))
			var sky = Sky.new()
			sky.sky_material = proc
			env.sky = sky
			env.background_mode = Environment.BG_SKY
			
		env.glow_bloom = float(t.get("glow_bloom", 0.15))
		env.glow_intensity = float(t.get("glow_intensity", 0.4))
		env.ambient_light_color = t.get("ambient_color", Color(0.2, 0.22, 0.28))
		env.ambient_light_energy = float(t.get("ambient_energy", 0.5))

	# 2. Stadium Light & Corner Floodlights
	if stadium_light:
		stadium_light.light_color = t.get("sun_color", Color.WHITE)
		stadium_light.light_energy = float(t.get("sun_energy", 1.25))
		stadium_light.rotation_degrees = t.get("sun_rotation", Vector3(-55, 40, 0))
		stadium_light.shadow_opacity = float(t.get("sun_shadow_opacity", 0.28))
		stadium_light.shadow_blur = float(t.get("sun_shadow_blur", 3.5))
		
	var fl_color = t.get("floodlight_color", Color(0.95, 0.96, 1.0))
	var fl_energy = float(t.get("floodlight_energy", 0.95))
	for fl in corner_floodlights:
		if is_instance_valid(fl):
			fl.light_color = fl_color
			fl.light_energy = fl_energy
	for fix in corner_floodlight_fixtures:
		if is_instance_valid(fix) and fix.material_override is StandardMaterial3D:
			var fix_mat = fix.material_override as StandardMaterial3D
			fix_mat.emission = fl_color
			fix_mat.emission_energy_multiplier = 2.0 + fl_energy

	# 3. Floor
	if sound_manager:
		sound_manager.set_arena_theme(str(t.get("id", "industrial")))
	if floor_inst:
		var floor_mat = StandardMaterial3D.new()
		var tex_path = str(t.get("floor_texture", ""))
		if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
			var tex = load(tex_path)
			floor_mat.albedo_texture = tex
			floor_mat.uv1_scale = t.get("floor_uv_scale", Vector3(10.0, 6.0, 1.0))
			var nrm_path = tex_path.replace(".png", "_normal.png")
			if ResourceLoader.exists(nrm_path):
				floor_mat.normal_enabled = true
				floor_mat.normal_texture = load(nrm_path)
				floor_mat.normal_scale = 1.2
		else:
			floor_mat.albedo_color = t.get("floor_color", Color(0.28, 0.32, 0.36))
		floor_mat.roughness = float(t.get("floor_roughness", 0.75))
		floor_mat.metallic = float(t.get("floor_metallic", 0.05))
		floor_inst.material_override = floor_mat

	# 4. Boards
	for b in board_instances:
		if is_instance_valid(b):
			var b_mat = StandardMaterial3D.new()
			b_mat.albedo_color = t.get("board_color", Color(0.18, 0.2, 0.24))
			b_mat.roughness = float(t.get("board_roughness", 0.3))
			b_mat.metallic = float(t.get("board_metallic", 0.6))
			b_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			b_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
			b.material_override = b_mat

	# 5. Fences
	for f in fence_instances:
		if is_instance_valid(f):
			var f_mat = StandardMaterial3D.new()
			var fence_path = str(t.get("fence_texture", ""))
			if not fence_path.is_empty() and ResourceLoader.exists(fence_path):
				f_mat.albedo_texture = load(fence_path)
				f_mat.uv1_scale = f.material_override.uv1_scale if f.material_override else Vector3(4.0, 2.0, 1.0)
			f_mat.albedo_color = t.get("fence_color", Color(0.75, 0.8, 0.85, 0.75))
			f_mat.roughness = float(t.get("fence_roughness", 0.25))
			f_mat.metallic = float(t.get("fence_metallic", 0.85))
			f_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			f_mat.alpha_scissor_threshold = 0.5
			f_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
			f_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			f.material_override = f_mat
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 6. Goal Posts & Neon Glow
	var goal_emission = bool(t.get("goal_emission_enabled", false))
	for p in goal_post_instances:
		if is_instance_valid(p):
			var p_mat = StandardMaterial3D.new()
			p_mat.albedo_color = t.get("goal_post_color", Color(0.95, 0.95, 0.95))
			p_mat.roughness = 0.2
			p_mat.metallic = 0.8
			if goal_emission:
				p_mat.emission_enabled = true
				p_mat.emission = t.get("goal_post_color", Color(1.0, 0.15, 0.65))
				p_mat.emission_energy_multiplier = 3.0
			p.material_override = p_mat

	for gl in goal_glow_lights:
		if is_instance_valid(gl):
			gl.visible = goal_emission

	# 7. Ball
	if ball and ball.has_method("set_theme_colors"):
		ball.set_theme_colors(
			t.get("ball_pent_color", Color(0.12, 0.12, 0.14)),
			t.get("ball_hex_color", Color(0.96, 0.96, 0.97)),
			t.get("ball_seam_color", Color(0.06, 0.06, 0.08)),
			t.get("ball_emission_color", Color.BLACK),
			float(t.get("ball_emission_energy", 0.0))
		)

	# 8. Players Underglow & Light
	var player_glow = bool(t.get("player_glow_enabled", false))
	for p in players:
		if is_instance_valid(p) and p.has_method("set_cyber_glow"):
			p.set_cyber_glow(player_glow)

	# 9. Juice Manager
	if juice_manager and juice_manager.has_method("set_turf_color"):
		juice_manager.set_turf_color(t.get("turf_puff_color", Color(0.2, 0.75, 0.25)))

	_update_lobby_ui()

	if is_live_switch and ui_banner_label:
		var dname = CageThemeManager.get_instance().get_theme_display_name(t)
		ui_banner_label.visible = true
		var banner_fmt = tr("THEME_STATUS_BANNER")
		if not ("%s" in banner_fmt):
			banner_fmt = "ARENA: %s"
		ui_banner_label.text = banner_fmt % dname
		var tween = create_tween()
		tween.tween_interval(1.4)
		tween.tween_callback(func():
			if is_instance_valid(ui_banner_label) and (state_manager.current_state == CageStateManager.MatchState.PLAYING or state_manager.current_state == CageStateManager.MatchState.LOBBY):
				ui_banner_label.visible = false
		)

func toggle_powerups() -> void:
	CageConfig.powerups_enabled = not CageConfig.powerups_enabled
	if not CageConfig.powerups_enabled:
		clear_power_ups()
	_update_lobby_ui()
	if ui_banner_label and state_manager.current_state != CageStateManager.MatchState.LOBBY:
		ui_banner_label.text = tr("POWERUPS_NOW_ON") if CageConfig.powerups_enabled else tr("POWERUPS_NOW_OFF")

func clear_power_ups() -> void:
	for p in active_power_ups:
		if is_instance_valid(p):
			p.queue_free()
	active_power_ups.clear()

func spawn_power_up(chosen_type: CageConfig.PowerUpType = CageConfig.PowerUpType.NONE, spawn_pos: Vector3 = Vector3.ZERO) -> CagePowerUp:
	if not CageConfig.powerups_enabled:
		return null
	
	if spawn_pos == Vector3.ZERO:
		var free_spots: Array[Vector3] = []
		for spot in BOARD_SPAWN_POINTS:
			var occupied = false
			for pup in active_power_ups:
				if is_instance_valid(pup) and pup.position.distance_to(spot) < 2.2:
					occupied = true
					break
			if not occupied:
				free_spots.append(spot)
		if free_spots.is_empty():
			return null
		spawn_pos = free_spots[randi() % free_spots.size()]
	
	if chosen_type == CageConfig.PowerUpType.NONE:
		chosen_type = randi_range(1, 5) as CageConfig.PowerUpType
	
	var pup = CagePowerUp.new()
	pup.type = chosen_type
	pup.position = spawn_pos
	pup.power_up_collected.connect(_on_power_up_collected)
	active_power_ups.append(pup)
	add_child(pup)
	return pup

func _on_power_up_collected(player: CagePlayer, type: CageConfig.PowerUpType) -> void:
	for i in range(active_power_ups.size() - 1, -1, -1):
		if not is_instance_valid(active_power_ups[i]) or active_power_ups[i].is_queued_for_deletion():
			active_power_ups.remove_at(i)
	if match_stats and is_instance_valid(player):
		match_stats.record_powerup(player.team_id)
	player.apply_power_up(type)
	show_powerup_banner(player, type)

func show_powerup_banner(player: CagePlayer, type: CageConfig.PowerUpType) -> void:
	if not ui_powerup_banner or not is_inside_tree():
		return
	var col = CagePowerUp.get_type_color(type)
	if ui_powerup_title:
		ui_powerup_title.text = tr("PUP_COLLECTED_TITLE") % [player.player_id, CagePowerUp.get_short_title(type)]
		ui_powerup_title.add_theme_color_override("font_color", col)
	if ui_powerup_desc:
		ui_powerup_desc.text = CagePowerUp.get_explanation(type)
	
	var sb = ui_powerup_banner.get_theme_stylebox("panel") as StyleBoxFlat
	if sb:
		sb.border_color = col
	
	ui_powerup_banner.visible = true
	ui_powerup_banner.modulate.a = 1.0
	ui_powerup_banner.pivot_offset = ui_powerup_banner.size * 0.5
	ui_powerup_banner.scale = Vector2(1.15, 1.15)
	
	var tween = create_tween()
	tween.tween_property(ui_powerup_banner, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(2.2)
	tween.tween_property(ui_powerup_banner, "modulate:a", 0.0, 0.35)
	tween.chain().tween_callback(func():
		if is_instance_valid(ui_powerup_banner):
			ui_powerup_banner.visible = false
	)

func start_match_from_lobby() -> void:
	var team1_count = 0
	var team2_count = 0
	for p in players:
		if p.control_type != CagePlayer.ControlType.OFF:
			if p.team_id == 1:
				team1_count += 1
			else:
				team2_count += 1
	
	if team1_count < 1 or team2_count < 1:
		ui_banner_label.text = tr("MIN_PLAYERS_WARN")
		return
	
	is_game_paused = false
	if ui_pause_container:
		ui_pause_container.visible = false
	if ui_stats_container:
		ui_stats_container.visible = false
	if match_stats:
		match_stats.reset()
	player_match_stats.clear()
	ranking_recorded = false
	
	ui_lobby_panel.visible = false
	ui_hud_container.visible = true
	if is_instance_valid(ui_hud_pause_btn):
		ui_hud_pause_btn.visible = !(touch_overlay and touch_overlay.is_touch_active)
	if is_instance_valid(ui_hint_label):
		ui_hint_label.visible = !_is_touch_or_mobile()
	if touch_overlay:
		touch_overlay.set_gameplay_active(true)
	_power_up_spawn_timer = 0.0
	clear_power_ups()
	reset_positions()
	state_manager.start_series()
	if sound_manager:
		sound_manager.play_match_bgm()
	
	if CageConfig.powerups_enabled:
		spawn_power_up()
		spawn_power_up()

func return_to_lobby() -> void:
	is_game_paused = false
	if is_instance_valid(ui_hud_pause_btn):
		ui_hud_pause_btn.visible = false
	if is_instance_valid(ui_hint_label):
		ui_hint_label.visible = false
	if touch_overlay:
		touch_overlay.set_gameplay_active(false)
	if ui_pause_container:
		ui_pause_container.visible = false
	if ui_stats_container:
		ui_stats_container.visible = false
	clear_power_ups()
	for p in players:
		p.freeze = true
	if ball:
		ball.freeze = true
	state_manager.enter_lobby()
	if ui_lobby_panel is ArcadeMenuShell:
		(ui_lobby_panel as ArcadeMenuShell).show_page(ArcadeMenuShell.Page.MAIN)
	_update_crazy_cage_summary()
	if sound_manager:
		sound_manager.play_menu_bgm()
	ui_lobby_panel.visible = true
	_update_lobby_ui()
	if is_instance_valid(ui_lobby_start_btn) and ui_lobby_start_btn.is_inside_tree():
		ui_lobby_start_btn.grab_focus()

func _process(delta: float) -> void:
	if _crowd_cheer > 0.0:
		_crowd_cheer = maxf(0.0, _crowd_cheer - delta * 0.35)
		if _crowd_mat:
			_crowd_mat.set_shader_parameter("u_cheer_intensity", _crowd_cheer)
	if is_game_paused:
		return
		
	if state_manager:
		state_manager.update_logic(delta)
	
	if state_manager.current_state == CageStateManager.MatchState.WARMUP:
		var sec = int(ceil(state_manager.warmup_timer))
		if sec > 0:
			ui_banner_label.text = str(sec)
		else:
			ui_banner_label.text = tr("BANNER_KICKOFF")
	
	if state_manager.current_state == CageStateManager.MatchState.PLAYING:
		if match_stats and is_instance_valid(ball):
			match_stats.record_speed(ball.linear_velocity.length())
			var closest_team = 1
			var min_dist = 9999.0
			for p in players:
				if p.control_type != CagePlayer.ControlType.OFF:
					var d = p.global_position.distance_to(ball.global_position) if (p.is_inside_tree() and ball.is_inside_tree()) else p.position.distance_to(ball.position)
					if d < min_dist:
						min_dist = d
						closest_team = p.team_id
			if min_dist < 4.5:
				match_stats.update_possession(delta, closest_team)
				
		if CageConfig.powerups_enabled:
			_power_up_spawn_timer += delta
			if _power_up_spawn_timer >= CageConfig.POWERUP_SPAWN_INTERVAL:
				_power_up_spawn_timer = 0.0
				for i in range(active_power_ups.size() - 1, -1, -1):
					if not is_instance_valid(active_power_ups[i]):
						active_power_ups.remove_at(i)
				if active_power_ups.size() < CageConfig.POWERUP_MAX_ACTIVE:
					spawn_power_up()
	
	if Input.is_action_just_pressed("restart") and state_manager.current_state != CageStateManager.MatchState.LOBBY:
		restart_game()

func restart_game() -> void:
	is_game_paused = false
	if touch_overlay:
		touch_overlay.set_gameplay_active(true)
	if ui_pause_container:
		ui_pause_container.visible = false
	if ui_stats_container:
		ui_stats_container.visible = false
	if match_stats:
		match_stats.reset()
	player_match_stats.clear()
	ranking_recorded = false
	clear_power_ups()
	reset_positions()
	state_manager.reset_match()
	if CageConfig.powerups_enabled:
		spawn_power_up()
		spawn_power_up()

func reset_positions() -> void:
	var spawn_spots_team1 = [
		Vector3(-6.0, CageConfig.PLAYER_RADIUS, -2.2),
		Vector3(-6.0, CageConfig.PLAYER_RADIUS, 2.2)
	]
	var spawn_spots_team2 = [
		Vector3(6.0, CageConfig.PLAYER_RADIUS, 2.2),
		Vector3(6.0, CageConfig.PLAYER_RADIUS, -2.2)
	]
	
	var idx1 = 0
	var idx2 = 0
	for p in players:
		if p.control_type != CagePlayer.ControlType.OFF:
			if p.team_id == 1:
				p.reset_to(spawn_spots_team1[idx1 % spawn_spots_team1.size()])
				idx1 += 1
			else:
				p.reset_to(spawn_spots_team2[idx2 % spawn_spots_team2.size()])
				idx2 += 1
			p.freeze = true
	
	if ball:
		ball.reset_to_center()
		ball.freeze = true

func _on_state_changed(new_state: CageStateManager.MatchState) -> void:
	if not ui_banner_label:
		return
	match new_state:
		CageStateManager.MatchState.LOBBY:
			ui_banner_label.visible = false
			for p in players:
				p.freeze = true
			if ball:
				ball.freeze = true
		CageStateManager.MatchState.WARMUP:
			ui_banner_label.visible = true
			ui_banner_label.text = "3"
			for p in players:
				if p.control_type != CagePlayer.ControlType.OFF:
					p.freeze = true
			if ball:
				ball.freeze = true
		CageStateManager.MatchState.PLAYING:
			ui_banner_label.visible = false
			if sound_manager:
				sound_manager.play_whistle()
			for p in players:
				if p.control_type != CagePlayer.ControlType.OFF:
					p.freeze = false
			if ball:
				ball.freeze = false
		CageStateManager.MatchState.GOAL_SCORED, CageStateManager.MatchState.CELEBRATION:
			ui_banner_label.visible = true
			if match_stats and state_manager.last_scoring_team in [1, 2]:
				match_stats.record_goal(state_manager.last_scoring_team)
			if sound_manager:
				sound_manager.play_goal()
				sound_manager.duck_bgm(2.5)
			if is_inside_tree():
				ui_banner_label.pivot_offset = ui_banner_label.size * 0.5
				ui_banner_label.scale = Vector2(1.4, 1.4)
				var tween = create_tween()
				tween.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				tween.tween_property(ui_banner_label, "scale", Vector2.ONE, 0.45)
			if state_manager.last_scoring_team == 1:
				ui_banner_label.text = tr("GOAL_RED")
			elif state_manager.last_scoring_team == 2:
				ui_banner_label.text = tr("GOAL_BLUE")
			else:
				ui_banner_label.text = tr("GOAL_GENERIC")
			if ball:
				ball.linear_velocity *= 0.2
		CageStateManager.MatchState.RESET:
			reset_positions()
		CageStateManager.MatchState.MATCH_OVER:
			ui_banner_label.visible = false
			if sound_manager:
				sound_manager.play_final_whistle()
			show_match_stats()

func _on_score_updated(_team_id: int, _new_score: int) -> void:
	_update_score_label()

func _on_timer_updated(time_remaining: float) -> void:
	if ui_timer_label:
		var mins = int(time_remaining) / 60
		var secs = int(time_remaining) % 60
		ui_timer_label.text = "%02d:%02d" % [mins, secs]
	if ui_hud_bar:
		ui_hud_bar.set_timer(time_remaining)

