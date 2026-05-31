extends Control

const DuelLayout := preload("res://scripts/game/DuelLayout.gd")

var platform_service: PlatformService = PlatformService.new()
var state: Dictionary = {"phase": "menu"}
var selected_character_id: String = "ada-graves"
var local_vote_target_id: String = ""
var pending_vote_target_id: String = ""
var local_vote_submitted: bool = false
var local_duel_action: String = ""
var tiebreaker_mode: String = "random"
var phase_time_remaining: float = 0.0
var timer_label: Label
var saloon_seat_assignments: Dictionary = {}
var saloon_seat_signatures: Dictionary = {}
var saloon_chat_messages: Dictionary = {}
var chat_input: LineEdit
var music_player: AudioStreamPlayer
var current_music_path: String = ""
const PAPER_SELECT_SOUND := "res://assets/audio/ui/paper_select.wav"
const INTRO_SILENCE_IMAGE := "res://assets/images/ui/intro/intro_silence.png"
const ROLE_BADGE_PATHS := {
	"Sherif": "res://assets/images/ui/roles/role_sheriff_badge_v2.png",
	"Hors-la-loi": "res://assets/images/ui/roles/role_outlaw_badge_v2.png",
	"Citoyen": "res://assets/images/ui/roles/role_citizen_badge_v2.png",
	"Mort": "res://assets/images/ui/roles/role_dead_badge_v2.png"
}
const ACTION_ICON_PATHS := {
	"shoot": "res://assets/images/ui/actions/action_shoot_v2.png",
	"ask": "res://assets/images/ui/actions/action_ask_role_v2.png",
	"spare": "res://assets/images/ui/actions/action_spare_v2.png"
}
const HEAD_PORTRAIT_PATHS := {
	"ada-graves": "res://assets/images/characters/heads/head_adele_moreau.png",
	"elias-reed": "res://assets/images/characters/heads/head_emile_renard.png",
	"silas-crow": "res://assets/images/characters/heads/head_bastien_corbeau.png",
	"victor-knox": "res://assets/images/characters/heads/head_victor_knox.png",
	"noah-bell": "res://assets/images/characters/heads/head_noe_bellamy.png",
	"milo-vance": "res://assets/images/characters/heads/head_malo_vance.png",
	"iris-vale": "res://assets/images/characters/heads/head_iris_valois.png",
	"tom-hale": "res://assets/images/characters/heads/head_thomas_hale.png",
	"livia-hart": "res://assets/images/characters/heads/head_livia_hart.png",
	"sam-flint": "res://assets/images/characters/heads/head_samuel_flint.png"
}
const IDENTITY_BADGE_SLUGS := {
	"ada-graves": "adele_moreau",
	"elias-reed": "emile_renard",
	"silas-crow": "bastien_corbeau",
	"victor-knox": "victor_knox",
	"noah-bell": "noe_bellamy",
	"milo-vance": "malo_vance",
	"iris-vale": "iris_valois",
	"tom-hale": "thomas_hale",
	"livia-hart": "livia_hart",
	"sam-flint": "samuel_flint"
}
const IDENTITY_BADGE_BASE_PATH := "res://assets/images/ui/identities"
const CARTOON_IDENTITY_BADGE_IDS := {
	"ada-graves": true,
	"elias-reed": true,
	"silas-crow": true,
	"victor-knox": true,
	"noah-bell": true,
	"milo-vance": true,
	"iris-vale": true,
	"tom-hale": true,
	"livia-hart": true,
	"sam-flint": true
}
const SALOON_MUSIC_PATHS := {
	"The Silver Coyote": "res://assets/audio/music/music_silver_coyote.wav",
	"The Silver Coyote A": "res://assets/audio/music/music_silver_coyote.wav",
	"The Silver Coyote B": "res://assets/audio/music/music_silver_coyote.wav",
	"The Golden Spur": "res://assets/audio/music/music_golden_spur.wav",
	"The Black Lantern": "res://assets/audio/music/music_black_lantern.wav",
	"The Dust Rose": "res://assets/audio/music/music_dust_rose.wav"
}

func _ready() -> void:
	theme = SaloonThemeFactory.create_theme()
	randomize()
	_ensure_music_player()
	render()

func _unhandled_input(event: InputEvent) -> void:
	if state.get("phase", "") != "saloon":
		return
	if event.is_action_pressed("ui_accept") and chat_input and not chat_input.has_focus():
		chat_input.grab_focus()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if state.get("phase", "") in ["game_intro", "role_reveal", "saloon", "exile_countdown", "duel"]:
		phase_time_remaining = maxf(phase_time_remaining - delta, 0.0)
		if timer_label:
			timer_label.text = _format_time(int(ceil(phase_time_remaining)))
		if state.get("phase", "") == "game_intro" and phase_time_remaining <= 0.0:
			state.phase = "role_reveal"
			phase_time_remaining = 5.0
			render()
		elif state.get("phase", "") == "role_reveal" and phase_time_remaining <= 0.0:
			state.phase = "saloon"
			phase_time_remaining = 90.0
			render()
		elif state.get("phase", "") == "saloon" and phase_time_remaining <= 0.0:
			_begin_exile_countdown(false)
		elif state.get("phase", "") == "exile_countdown" and phase_time_remaining <= 0.0:
			state = GameRules.send_exiles_outside(state)
			local_vote_submitted = false
			pending_vote_target_id = ""
			local_duel_action = ""
			phase_time_remaining = 30.0
			render()

func render() -> void:
	_clear()
	match state.get("phase", "menu"):
		"menu":
			_render_menu()
		"character_select":
			_render_character_select()
		"join":
			_render_join_game()
		"options":
			_render_options()
		"lobby":
			_render_lobby()
		"game_intro":
			_render_game_intro()
		"role_reveal":
			_render_role_reveal()
		"saloon":
			_render_saloon()
		"exile_countdown":
			_render_exile_countdown()
		"duel":
			_render_duel()
		"summary":
			_render_summary()
		"victory":
			_render_victory()
	_sync_music_for_phase()

func _render_menu() -> void:
	var root: VBoxContainer = _make_screen("Saloon Shadows", "", AssetPaths.MAIN_MENU_BACKGROUND, 0.18)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(_make_spacer(24))

	var menu_box: VBoxContainer = VBoxContainer.new()
	menu_box.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_box.add_theme_constant_override("separation", 16)
	menu_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(menu_box)

	menu_box.add_child(_make_sized_western_button("Nouvelle partie", Vector2(420, 78), func():
		state = {"phase": "character_select"}
		render()
	))
	menu_box.add_child(_make_sized_western_button("Rejoindre une partie", Vector2(420, 78), func():
		state = {"phase": "join"}
		render()
	))
	menu_box.add_child(_make_sized_western_button("Parametres", Vector2(420, 78), func():
		state = {"phase": "options"}
		render()
	))

	root.add_child(_make_spacer(24))
	root.add_child(_make_text("Prototype local Steam-ready", 16, Color("#f6dfb1"), HORIZONTAL_ALIGNMENT_CENTER))

func _render_character_select() -> void:
	var root: VBoxContainer = _make_screen("Choix du personnage", "Selectionne ton portrait avant de creer la partie", AssetPaths.MAIN_MENU_BACKGROUND, 0.44)
	root.add_theme_constant_override("separation", 8)
	_reset_chat_messages()

	var grid: GridContainer = GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	root.add_child(grid)

	for character in GameData.characters():
		grid.add_child(_make_character_select_card(character))

	var tiebreaker_toggle: CheckBox = CheckBox.new()
	tiebreaker_toggle.text = "Departage par mini-jeu plus tard"
	tiebreaker_toggle.button_pressed = tiebreaker_mode == "minigame"
	tiebreaker_toggle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tiebreaker_toggle.add_theme_font_override("font", SaloonThemeFactory.ui_font())
	tiebreaker_toggle.add_theme_font_size_override("font_size", 16)
	tiebreaker_toggle.add_theme_color_override("font_color", Color("#f6dfb1"))
	tiebreaker_toggle.toggled.connect(func(enabled: bool):
		tiebreaker_mode = "minigame" if enabled else "random"
	)
	root.add_child(tiebreaker_toggle)

	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	actions.add_child(_make_sized_western_button("Retour", Vector2(250, 60), func():
		state = {"phase": "menu"}
		render()
	))
	actions.add_child(_make_sized_western_button("Commencer", Vector2(300, 60), func():
		state = GameRules.create_initial_state(selected_character_id)
		platform_service.create_lobby()
		state.phase = "game_intro"
		phase_time_remaining = 3.0
		local_vote_target_id = ""
		pending_vote_target_id = ""
		local_vote_submitted = false
		local_duel_action = ""
		_reset_seat_assignments()
		_reset_chat_messages()
		render()
	))
	root.add_child(actions)

func _render_join_game() -> void:
	var root: VBoxContainer = _make_screen("Rejoindre une partie", "Multijoueur en preparation", AssetPaths.MAIN_MENU_BACKGROUND, 0.42)
	var panel: PanelContainer = _make_card(Color(0.10, 0.07, 0.05, 0.84), Color("#c89442"))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(620, 180)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_make_text("Les lobbies Steam seront branches ici plus tard.", 21, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_text("Pour l'instant, le prototype utilise un lobby local simule afin de tester la boucle de jeu.", 16, Color("#f6dfb1"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_sized_western_button("Retour", Vector2(260, 58), func():
		state = {"phase": "menu"}
		render()
	))

func _render_options() -> void:
	var root: VBoxContainer = _make_screen("Parametres", "Options PC prevues pour la version desktop", AssetPaths.MAIN_MENU_BACKGROUND, 0.46)
	var settings: Array = [
		"Plein ecran / fenetre : prevu pour export desktop",
		"Volume musique : 80%",
		"Volume effets : 85%",
		"Resolution : adaptable 16:9, portable et ecran large",
		"Langue : Francais",
		"Commandes : souris et clavier"
	]
	var panel: PanelContainer = _make_card(Color(0.10, 0.07, 0.05, 0.84), Color("#6f91a6"))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(680, 220)
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	for setting in settings:
		box.add_child(_make_text(setting, 18, Color("#f6dfb1")))
	root.add_child(_make_sized_western_button("Retour", Vector2(260, 58), func():
		state = {"phase": "menu"}
		render()
	))

func _render_lobby() -> void:
	var root: VBoxContainer = _make_screen("Lobby local simule", "Six joueurs prets pour tester la boucle de partie", AssetPaths.MAIN_MENU_BACKGROUND, 0.44)
	root.add_theme_constant_override("separation", 10)
	var players: Array = state.players
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	root.add_child(grid)

	for index in range(players.size()):
		var player: Dictionary = players[index]
		var ready_label: String = "Pret"
		if index == 4:
			ready_label = "Pas pret"
		grid.add_child(_make_player_card(player, true, ready_label, Vector2(210, 210)))

	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	actions.add_child(_make_sized_western_button("Inviter", Vector2(240, 58), func():
		platform_service.open_invite_overlay()
		render()
	))
	actions.add_child(_make_sized_western_button("Commencer", Vector2(280, 58), func():
		state.phase = "game_intro"
		phase_time_remaining = 3.0
		local_vote_target_id = ""
		pending_vote_target_id = ""
		local_vote_submitted = false
		local_duel_action = ""
		_reset_seat_assignments()
		_reset_chat_messages()
		render()
	))
	root.add_child(actions)

func _render_game_intro() -> void:
	var root: VBoxContainer = _make_screen("Silence...", "La partie va commencer", AssetPaths.MAIN_MENU_BACKGROUND, 0.66)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 8)
	timer_label = _make_text(_format_time(int(ceil(phase_time_remaining))), 30, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER)
	root.add_child(timer_label)

	var intro_holder: Control = Control.new()
	intro_holder.custom_minimum_size = Vector2(430, 380)
	intro_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(intro_holder)

	var intro_image: TextureRect = _make_character_texture(INTRO_SILENCE_IMAGE, Vector2(390, 390))
	intro_image.set_anchors_preset(Control.PRESET_CENTER)
	intro_image.set_offset(SIDE_LEFT, -195)
	intro_image.set_offset(SIDE_RIGHT, 195)
	intro_image.set_offset(SIDE_TOP, -188)
	intro_image.set_offset(SIDE_BOTTOM, 202)
	intro_image.pivot_offset = Vector2(195, 195)
	intro_image.modulate = Color(1, 1, 1, 0.0)
	intro_holder.add_child(intro_image)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(intro_image, "modulate", Color(1, 1, 1, 1), 0.35)
	tween.tween_property(intro_image, "scale", Vector2(1.035, 1.035), 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	root.add_child(_make_text("Garde ton role secret.", 18, Color("#f6dfb1"), HORIZONTAL_ALIGNMENT_CENTER))

func _render_role_reveal() -> void:
	var local: Dictionary = GameRules.get_local_player(state)
	var root: VBoxContainer = _make_screen("Ton role", "La partie commence dans quelques secondes", AssetPaths.MAIN_MENU_BACKGROUND, 0.58)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	timer_label = _make_text(_format_time(int(ceil(phase_time_remaining))), 34, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER)
	root.add_child(timer_label)

	var panel: PanelContainer = _make_card(Color(0.09, 0.06, 0.045, 0.90), local.character.color)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 440)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(_make_identity_badge(local, Vector2(360, 260)))
	box.add_child(_make_plate_text(str(local.name), 25, Color("#fff7d1")))
	box.add_child(_make_text("Garde cette information secrete.", 17, Color("#f6dfb1"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_sized_western_button("Entrer dans le saloon", Vector2(300, 58), func():
		state.phase = "saloon"
		phase_time_remaining = 90.0
		render()
	))

func _render_saloon() -> void:
	var local: Dictionary = GameRules.get_local_player(state)
	var saloon: String = _primary_saloon()
	if _active_saloons().has(local.location):
		saloon = str(local.location)

	var background_path: String = AssetPaths.saloon_background(saloon)
	var present: Array = GameRules.players_in_location(state.players, saloon)

	_make_background(background_path, 0.18)
	var scene: Control = Control.new()
	scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scene)

	var title: Label = _make_title_text(saloon, 44)
	_add_anchored_control(scene, title, Vector2(0.50, 0.07), Vector2(520, 60))

	var subtitle: Label = _make_text("Discussion privee - roles adverses masques", 13, Color("#e3c58d"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_anchored_control(scene, subtitle, Vector2(0.50, 0.125), Vector2(520, 26))

	timer_label = _make_text(_format_time(int(ceil(phase_time_remaining))), 32, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_anchored_control(scene, timer_label, Vector2(0.50, 0.18), Vector2(180, 44))

	scene.add_child(_make_saloon_stage(saloon, present, true))
	_add_local_status_badge(scene)
	if pending_vote_target_id != "":
		scene.add_child(_make_vote_confirmation_overlay(pending_vote_target_id))

func _begin_exile_countdown(local_voted: bool) -> void:
	if state.get("phase", "") != "saloon":
		return
	state = GameRules.prepare_exile_vote_results(state, local_vote_target_id, local_voted, tiebreaker_mode)
	phase_time_remaining = 3.0
	render()

func _submit_vote_for_player(player_id: String) -> void:
	if state.get("phase", "") != "saloon":
		return
	var local: Dictionary = GameRules.get_local_player(state)
	if not local.get("alive", false):
		return
	pending_vote_target_id = player_id
	render()

func _confirm_vote_for_player(player_id: String) -> void:
	if state.get("phase", "") != "saloon":
		return
	var local: Dictionary = GameRules.get_local_player(state)
	if not local.get("alive", false):
		return
	local_vote_target_id = player_id
	pending_vote_target_id = ""
	local_vote_submitted = true
	_begin_exile_countdown(true)

func _cancel_pending_vote() -> void:
	pending_vote_target_id = ""
	render()

func _make_vote_confirmation_overlay(player_id: String) -> Control:
	var player: Dictionary = GameRules.get_player(state, player_id)
	if player.is_empty():
		pending_vote_target_id = ""
		return Control.new()

	var overlay: Control = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 220

	var veil: ColorRect = ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.02, 0.012, 0.006, 0.44)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(veil)

	var panel: PanelContainer = _make_card(Color(0.12, 0.07, 0.035, 0.96), _character_accent(player.character))
	panel.z_index = 225
	_add_anchored_control(overlay, panel, Vector2(0.50, 0.62), Vector2(540, 174))

	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_make_text("Confirmer le vote", 18, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_text("Es-tu sur de vouloir voter pour %s ?" % str(player.name), 16, Color("#f6dfb1"), HORIZONTAL_ALIGNMENT_CENTER))

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	row.add_child(_make_compact_western_button("Annuler", Vector2(180, 44), func():
		_cancel_pending_vote()
	))
	row.add_child(_make_compact_western_button("Confirmer", Vector2(190, 44), func(id: String = player_id):
		_confirm_vote_for_player(id)
	))
	return overlay

func _render_exile_countdown() -> void:
	var local: Dictionary = GameRules.get_local_player(state)
	var saloon: String = str(local.location)
	if not _active_saloons().has(saloon):
		saloon = _primary_saloon()

	var background_path: String = AssetPaths.saloon_background(saloon)

	var present: Array = GameRules.players_in_location(state.players, saloon)
	_make_background(background_path, 0.20)
	var scene: Control = Control.new()
	scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scene)

	var title: Label = _make_title_text(saloon, 44)
	_add_anchored_control(scene, title, Vector2(0.50, 0.07), Vector2(520, 60))
	timer_label = _make_text(_format_time(int(ceil(phase_time_remaining))), 34, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_anchored_control(scene, timer_label, Vector2(0.50, 0.16), Vector2(180, 46))

	scene.add_child(_make_saloon_stage(saloon, present, false))
	_add_local_status_badge(scene)

	var exiled_name: String = _exiled_name_for_saloon(saloon)
	var message: String = "%s sort dehors." % exiled_name
	if exiled_name == "":
		message = "Un joueur sort dehors."
	var detail: String = "L'autre saloon envoie aussi quelqu'un."
	var exile_vote: Dictionary = state.get("exile_vote", {})
	if exile_vote.get("tied_saloons", []).has(saloon):
		detail = "Egalite detectee : departage aleatoire pour ce prototype."
	if exile_vote.get("random_saloons", []).has(saloon):
		detail = "Aucun vote decisif : tirage aleatoire."
	if str(exile_vote.get("tiebreaker_mode", "random")) == "minigame" and exile_vote.get("tied_saloons", []).has(saloon):
		detail = "Mini-jeu de departage prevu plus tard. Tirage aleatoire pour l'instant."

	var panel: PanelContainer = _make_card(Color(0.07, 0.045, 0.035, 0.86), Color("#c89442"))
	_add_anchored_control(scene, panel, Vector2(0.50, 0.90), Vector2(520, 98))
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(_make_text(message, 22, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_text(detail, 14, Color("#f6dfb1"), HORIZONTAL_ALIGNMENT_CENTER))

func _exiled_name_for_saloon(saloon: String) -> String:
	var exile_vote: Dictionary = state.get("exile_vote", {})
	var origins: Dictionary = exile_vote.get("origins", {})
	for player_id in exile_vote.get("participants", []):
		if origins.get(player_id, "") == saloon:
			var player: Dictionary = GameRules.get_player(state, str(player_id))
			return str(player.get("name", ""))
	return ""

func _render_duel() -> void:
	var participants: Array = state.duel.participants
	var local_id: String = str(state.local_player_id)
	var local_in_duel: bool = participants.has(local_id)
	if not local_in_duel:
		_render_hidden_duel_waiting()
		return

	_make_background(AssetPaths.OUTSIDE_DUEL_BACKGROUND, 0.18)
	var scene: Control = Control.new()
	scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	scene.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(scene)
	_add_local_status_badge(scene)

	var title: Label = _make_title_text("Dehors", 50)
	_add_anchored_control(scene, title, Vector2(0.50, 0.075), Vector2(520, 66))
	var subtitle: Label = _make_text("Duel 1v1 entre les deux saloons", 15, Color("#e3c58d"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_anchored_control(scene, subtitle, Vector2(0.50, 0.135), Vector2(520, 26))
	timer_label = _make_text(_format_time(int(ceil(phase_time_remaining))), 36, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_anchored_control(scene, timer_label, Vector2(0.50, 0.195), Vector2(190, 50))

	var ordered_participants: Array = _ordered_duel_participants(participants)
	for index in range(ordered_participants.size()):
		var player_id: String = str(ordered_participants[index])
		var player: Dictionary = GameRules.get_player(state, str(player_id))
		var side := "left" if index == 0 else "right"
		var duel_actor: Control = _make_duel_scene_actor(player, side)
		duel_actor.z_index = DuelLayout.slot_z(side)
		_add_anchored_control(scene, duel_actor, DuelLayout.slot_anchor(side), DuelLayout.slot_size(side))

	var action_panel: PanelContainer = _make_card(Color(0.09, 0.06, 0.05, 0.82), Color("#c89442"))
	var actions: VBoxContainer = VBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	action_panel.add_child(actions)

	if GameRules.get_player(state, local_id).alive:
		var local: Dictionary = GameRules.get_player(state, local_id)
		actions.add_child(_make_text("Choisis ton action.", 18, Color("#f6dfb1"), HORIZONTAL_ALIGNMENT_CENTER))
		if local.role == "Sherif":
			var star_text: String = "Etoile active"
			if not local.sheriff_star_active:
				star_text = "Etoile perdue"
			actions.add_child(_make_text(star_text, 18, Color("#ffe08a"), HORIZONTAL_ALIGNMENT_CENTER))

		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		for action_name in ["shoot", "ask", "spare"]:
			var action: String = str(action_name)
			row.add_child(_make_action_icon_button(action, local_duel_action == action, func(choice: String = action):
				local_duel_action = choice
				state = GameRules.set_duel_action(state, local_id, choice)
				render()
			))
		actions.add_child(row)
	actions.add_child(_make_sized_western_button("Resoudre le duel", Vector2(280, 48), func():
		var previous_winner: String = str(state.get("winner", ""))
		state = GameRules.resolve_duel(state)
		_grant_summary_achievements(previous_winner)
		phase_time_remaining = 90.0
		render()
	))
	action_panel.z_index = 120
	_add_anchored_control(scene, action_panel, Vector2(0.50, 0.835), Vector2(520, 174))

func _render_hidden_duel_waiting() -> void:
	var local: Dictionary = GameRules.get_local_player(state)
	var saloon: String = str(local.location)
	if not _active_saloons().has(saloon):
		saloon = _primary_saloon()

	var background_path: String = AssetPaths.saloon_background(saloon)

	_make_background(background_path, 0.26)
	var scene: Control = Control.new()
	scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scene)

	var title: Label = _make_title_text(saloon, 44)
	_add_anchored_control(scene, title, Vector2(0.50, 0.07), Vector2(520, 60))
	var subtitle: Label = _make_text("Quelqu'un est dehors. Tu ne vois pas ce qui s'y passe.", 13, Color("#e3c58d"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_anchored_control(scene, subtitle, Vector2(0.50, 0.125), Vector2(620, 26))
	timer_label = _make_text(_format_time(int(ceil(phase_time_remaining))), 34, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_anchored_control(scene, timer_label, Vector2(0.50, 0.18), Vector2(180, 46))

	var present: Array = GameRules.players_in_location(state.players, saloon)
	scene.add_child(_make_saloon_stage(saloon, present, false))
	_add_local_status_badge(scene)

	var panel: PanelContainer = _make_card(Color(0.06, 0.04, 0.03, 0.82), Color("#c89442"))
	_add_anchored_control(scene, panel, Vector2(0.50, 0.90), Vector2(620, 128))

	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(_make_text("Tu restes dans le saloon.", 20, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_text("Les duellistes pourront mentir sur ce qu'il s'est passe.", 14, Color("#f6dfb1"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_compact_western_button("Attendre le retour", Vector2(260, 38), func():
		var previous_winner: String = str(state.get("winner", ""))
		state = GameRules.resolve_duel(state)
		_grant_summary_achievements(previous_winner)
		if state.get("phase", "") == "summary":
			state = GameRules.continue_after_summary(state)
		phase_time_remaining = 90.0
		local_vote_target_id = ""
		pending_vote_target_id = ""
		local_vote_submitted = false
		render()
	))

func _render_summary() -> void:
	var summary: Dictionary = state.get("summary", {})
	var root: VBoxContainer = _make_screen(str(summary.get("title", "Resume de manche")), "La manche est resolue", AssetPaths.OUTSIDE_DUEL_BACKGROUND, 0.54)
	_add_local_status_badge(self)
	root.add_theme_constant_override("separation", 10)
	for line in summary.get("lines", []):
		root.add_child(_make_text(str(line), 18, Color("#f6dfb1"), HORIZONTAL_ALIGNMENT_CENTER))

	var deaths: Array = summary.get("deaths", [])
	var swaps: Array = summary.get("swaps", [])
	var revealed: Array = summary.get("revealed", [])
	if not deaths.is_empty():
		root.add_child(_make_text("Morts : %s" % ", ".join(deaths), 19, Color("#ffb8a8"), HORIZONTAL_ALIGNMENT_CENTER))
	if not swaps.is_empty():
		root.add_child(_make_text("Echanges : %s" % " ".join(swaps), 18, Color("#bfe7dc"), HORIZONTAL_ALIGNMENT_CENTER))
	if not revealed.is_empty():
		root.add_child(_make_text("Roles reveles entre duellistes : %s" % ", ".join(revealed), 18, Color("#ffe08a"), HORIZONTAL_ALIGNMENT_CENTER))

	root.add_child(_make_sized_western_button("Continuer", Vector2(270, 58), func():
		state = GameRules.continue_after_summary(state)
		local_vote_target_id = ""
		pending_vote_target_id = ""
		local_vote_submitted = false
		phase_time_remaining = 90.0
		render()
	))

func _render_victory() -> void:
	var winner: String = str(state.get("winner", ""))
	var root: VBoxContainer = _make_screen("Victoire", "%s gagnent" % winner, AssetPaths.MAIN_MENU_BACKGROUND, 0.48)
	_add_local_status_badge(self)
	for player in state.players:
		root.add_child(_make_text("%s - %s - %s" % [player.name, player.role, "vivant" if player.alive else "mort"], 17, Color("#f6dfb1"), HORIZONTAL_ALIGNMENT_CENTER))

	var unlocked: Array = platform_service.list_achievements()
	if not unlocked.is_empty():
		root.add_child(_make_text("Succes simules : %s" % ", ".join(unlocked), 16, Color("#ffe08a"), HORIZONTAL_ALIGNMENT_CENTER))

	root.add_child(_make_sized_western_button("Rejouer", Vector2(270, 58), func():
		state = {"phase": "menu"}
		local_vote_target_id = ""
		pending_vote_target_id = ""
		local_vote_submitted = false
		local_duel_action = ""
		phase_time_remaining = 0.0
		render()
	))

func _make_screen(title: String, subtitle: String, background_path: String = "", overlay_alpha: float = 0.36) -> VBoxContainer:
	_make_background(background_path, overlay_alpha)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)
	root.add_child(_make_title_text(title, 50))
	if subtitle != "":
		root.add_child(_make_text(subtitle, 15, Color("#e3c58d"), HORIZONTAL_ALIGNMENT_CENTER))
	return root

func _make_background(path: String, overlay_alpha: float) -> void:
	if path != "":
		var background: TextureRect = TextureRect.new()
		background.set_anchors_preset(Control.PRESET_FULL_RECT)
		background.texture = load(path)
		background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(background)
	else:
		var fallback: ColorRect = ColorRect.new()
		fallback.set_anchors_preset(Control.PRESET_FULL_RECT)
		fallback.color = Color("#15100d")
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fallback)

	var overlay: ColorRect = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.03, 0.02, 0.015, overlay_alpha)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

func _make_character_select_card(character: Dictionary) -> PanelContainer:
	var selected: bool = selected_character_id == character.id
	var border: Color = Color("#ffe08a") if selected else Color("#c89442")
	var fill: Color = Color(0.09, 0.06, 0.045, 0.82)
	if selected:
		fill = Color(0.18, 0.115, 0.045, 0.92)
	var card: PanelContainer = _make_card(fill, border)
	card.custom_minimum_size = Vector2(190, 235)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(_make_character_texture(str(character.image_path), Vector2(160, 120)))
	box.add_child(_make_text(str(character.name), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_text(str(character.archetype), 10, Color("#d8c299"), HORIZONTAL_ALIGNMENT_CENTER))

	var select_label: String = "Choisir"
	if selected:
		select_label = "Selectionne"
	var select_button: Button = _make_character_choice_button(select_label, selected, Vector2(150, 38), func():
		if selected_character_id != str(character.id):
			_play_ui_sound(PAPER_SELECT_SOUND)
		selected_character_id = str(character.id)
		render()
	)
	box.add_child(select_button)
	return card

func _make_player_card(player: Dictionary, reveal_role: bool, status: String, size: Vector2) -> PanelContainer:
	var card: PanelContainer = _make_card(Color(0.08, 0.05, 0.04, 0.86), player.character.color)
	card.custom_minimum_size = size
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(_make_character_texture(str(player.character.image_path), Vector2(size.x - 32, size.y * 0.48)))
	box.add_child(_make_text(str(player.name), 17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_text(str(player.character.archetype), 12, Color("#d7bf8c"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_text("Role : %s" % (player.role if reveal_role else status), 14, Color("#ffe08a"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_text("Vivant" if player.alive else "Mort", 12, Color("#bfe7dc") if player.alive else Color("#ffb8a8"), HORIZONTAL_ALIGNMENT_CENTER))
	return card

func _make_duelist_card(player: Dictionary) -> PanelContainer:
	var card: PanelContainer = _make_card(Color(0.08, 0.05, 0.04, 0.76), player.character.color)
	card.custom_minimum_size = Vector2(340, 430)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	box.add_child(_make_character_texture(str(player.character.image_path), Vector2(300, 270)))
	box.add_child(_make_text(str(player.name), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_text(str(player.character.archetype), 14, Color("#d7bf8c"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_text("Role : %s" % _visible_role(player), 17, Color("#ffe08a"), HORIZONTAL_ALIGNMENT_CENTER))
	if player.role == "Sherif" and (player.id == state.local_player_id or player.revealed_to_local):
		var star_text: String = "Etoile active"
		if not player.sheriff_star_active:
			star_text = "Etoile perdue"
		box.add_child(_make_text(star_text, 15, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER))
	return card

func _make_saloon_stage(saloon: String, present: Array, show_chat: bool) -> Control:
	_ensure_saloon_seats(saloon, present)
	var stage: Control = Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = false
	stage.mouse_filter = Control.MOUSE_FILTER_PASS

	var seat_map: Dictionary = saloon_seat_assignments.get(saloon, {})
	var players_by_seat: Dictionary = {}
	for player in present:
		var seat_id: int = int(seat_map.get(str(player.id), 1))
		players_by_seat[seat_id] = player

	var local: Dictionary = GameRules.get_local_player(state)
	for seat_id in SaloonSeatLayout.seat_order(saloon):
		if not players_by_seat.has(seat_id):
			continue
		var player: Dictionary = players_by_seat[seat_id]
		var actor_size: Vector2 = SaloonSeatLayout.seat_size(saloon, seat_id)
		var actor: Control = _make_scene_actor(player, actor_size, false, _visible_role(player), "seat_%d" % seat_id, show_chat and local.get("alive", false), SaloonSeatLayout.seat_label_y(saloon, seat_id))
		actor.z_index = SaloonSeatLayout.seat_z(saloon, seat_id)
		_add_anchored_control(stage, actor, SaloonSeatLayout.seat_anchor(saloon, seat_id), actor_size)

	_add_table_foreground(stage, saloon)

	if show_chat:
		var chat: Control = _make_saloon_chat(saloon)
		chat.z_index = 120
		_add_top_right_control(stage, chat, SaloonSeatLayout.chat_size(saloon), Vector2(18, 18))

	return stage

func _add_table_foreground(stage: Control, saloon: String) -> void:
	var foreground_path: String = SaloonSeatLayout.foreground_path(saloon)
	if foreground_path == "":
		return
	var foreground: TextureRect = TextureRect.new()
	foreground.set_anchors_preset(Control.PRESET_FULL_RECT)
	foreground.texture = load(foreground_path)
	foreground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foreground.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foreground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foreground.z_index = SaloonSeatLayout.foreground_z(saloon)
	stage.add_child(foreground)

func _add_anchored_control(parent: Control, child: Control, anchor_position: Vector2, size: Vector2) -> void:
	var holder: Control = Control.new()
	holder.z_index = child.z_index
	holder.set_anchor(SIDE_LEFT, anchor_position.x)
	holder.set_anchor(SIDE_RIGHT, anchor_position.x)
	holder.set_anchor(SIDE_TOP, anchor_position.y)
	holder.set_anchor(SIDE_BOTTOM, anchor_position.y)
	holder.set_offset(SIDE_LEFT, -size.x * 0.5)
	holder.set_offset(SIDE_RIGHT, size.x * 0.5)
	holder.set_offset(SIDE_TOP, -size.y * 0.5)
	holder.set_offset(SIDE_BOTTOM, size.y * 0.5)
	parent.add_child(holder)
	child.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(child)

func _add_top_right_control(parent: Control, child: Control, size: Vector2, padding: Vector2) -> void:
	var holder: Control = Control.new()
	holder.z_index = child.z_index
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	holder.set_anchor(SIDE_LEFT, 1.0)
	holder.set_anchor(SIDE_RIGHT, 1.0)
	holder.set_anchor(SIDE_TOP, 0.0)
	holder.set_anchor(SIDE_BOTTOM, 0.0)
	holder.set_offset(SIDE_LEFT, -padding.x - size.x)
	holder.set_offset(SIDE_RIGHT, -padding.x)
	holder.set_offset(SIDE_TOP, padding.y)
	holder.set_offset(SIDE_BOTTOM, padding.y + size.y)
	parent.add_child(holder)
	child.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(child)

func _add_local_status_badge(parent: Control) -> void:
	_make_local_identity_panel(parent)

func _make_local_identity_panel(parent: Control) -> void:
	if not state.has("players"):
		return
	var local: Dictionary = GameRules.get_local_player(state)
	if local.is_empty():
		return

	var identity := _make_identity_badge(local, Vector2(165, 120))
	identity.z_index = 180
	if not local.get("alive", true):
		identity.modulate = Color(1, 1, 1, 0.58)
	parent.add_child(identity)
	identity.set_anchor(SIDE_LEFT, 0.0)
	identity.set_anchor(SIDE_RIGHT, 0.0)
	identity.set_anchor(SIDE_TOP, 0.0)
	identity.set_anchor(SIDE_BOTTOM, 0.0)
	identity.set_offset(SIDE_LEFT, 18.0)
	identity.set_offset(SIDE_TOP, 14.0)
	identity.set_offset(SIDE_RIGHT, 183.0)
	identity.set_offset(SIDE_BOTTOM, 134.0)

func _make_identity_badge(player: Dictionary, size: Vector2) -> TextureRect:
	var badge := TextureRect.new()
	badge.custom_minimum_size = size
	badge.texture = load(_identity_badge_path(player))
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return badge

func _identity_badge_path(player: Dictionary) -> String:
	var character: Dictionary = player.get("character", {})
	var character_id := str(character.get("id", ""))
	var slug := str(IDENTITY_BADGE_SLUGS.get(character_id, character.get("pose_slug", "adele_moreau")))
	if slug == "":
		slug = "adele_moreau"
	var role_suffix := _identity_role_suffix(str(player.get("role", "Citoyen")))
	var variant_suffix := "_cartoon" if CARTOON_IDENTITY_BADGE_IDS.has(character_id) else ""
	var path := "%s/identity_%s_%s%s.png" % [IDENTITY_BADGE_BASE_PATH, slug, role_suffix, variant_suffix]
	if ResourceLoader.exists(path):
		return path
	return "%s/identity_%s_%s.png" % [IDENTITY_BADGE_BASE_PATH, slug, role_suffix]

func _identity_role_suffix(role: String) -> String:
	match role:
		"Sherif":
			return "sheriff"
		"Hors-la-loi":
			return "outlaw"
		_:
			return "citizen"

func _make_head_portrait(player: Dictionary, size: Vector2) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = size
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.texture = load(_head_portrait_path(player))
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return portrait

func _head_portrait_path(player: Dictionary) -> String:
	var character: Dictionary = player.get("character", {})
	var character_id := str(character.get("id", ""))
	if HEAD_PORTRAIT_PATHS.has(character_id):
		return str(HEAD_PORTRAIT_PATHS[character_id])
	var slug := str(character.get("pose_slug", ""))
	if slug != "":
		return "res://assets/images/characters/heads/head_%s.png" % slug
	return str(HEAD_PORTRAIT_PATHS["ada-graves"])

func _make_role_badge(role: String, size: Vector2) -> TextureRect:
	var badge: TextureRect = TextureRect.new()
	badge.custom_minimum_size = size
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.texture = load(_role_badge_path(role))
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return badge

func _role_badge_path(role: String) -> String:
	return str(ROLE_BADGE_PATHS.get(role, ROLE_BADGE_PATHS["Citoyen"]))

func _make_action_icon_button(action: String, selected: bool, callback: Callable) -> Button:
	var button := _make_icon_button(_action_icon_path(action), Vector2(108, 108), callback, selected, _action_accent(action))
	button.tooltip_text = _action_tooltip(action)
	return button

func _make_icon_button(icon_path: String, size: Vector2, callback: Callable, selected: bool = false, accent: Color = Color("#d6a24a")) -> Button:
	var button := Button.new()
	button.text = ""
	button.icon = load(icon_path)
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	button.custom_minimum_size = size
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pivot_offset = size * 0.5
	button.add_theme_constant_override("h_separation", 0)
	button.add_theme_constant_override("icon_max_width", int(size.x - 14))

	var normal_border := accent
	var normal_fill := Color(0.075, 0.047, 0.035, 0.88)
	if selected:
		normal_border = Color("#fff0b8")
		normal_fill = Color(accent.r * 0.32, accent.g * 0.25, accent.b * 0.20, 0.96)
		button.modulate = Color(1.08, 1.08, 1.03, 1.0)

	button.add_theme_stylebox_override("normal", _make_icon_button_style(normal_fill, normal_border, 2))
	button.add_theme_stylebox_override("hover", _make_icon_button_style(Color(accent.r * 0.22, accent.g * 0.18, accent.b * 0.15, 0.96), Color("#fff0b8"), 3))
	button.add_theme_stylebox_override("pressed", _make_icon_button_style(Color(0.035, 0.025, 0.02, 0.98), Color("#ffffff"), 3))
	button.add_theme_stylebox_override("focus", _make_icon_button_style(Color(0, 0, 0, 0), Color("#fff0b8"), 2))
	button.mouse_entered.connect(func():
		_tween_button_scale(button, Vector2(1.045, 1.045))
	)
	button.mouse_exited.connect(func():
		_tween_button_scale(button, Vector2.ONE)
	)
	button.button_down.connect(func():
		_tween_button_scale(button, Vector2(0.965, 0.965))
	)
	button.button_up.connect(func():
		_tween_button_scale(button, Vector2.ONE)
	)
	button.pressed.connect(func():
		callback.call()
	)
	return button

func _make_icon_button_style(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 6
	style.content_margin_top = 6
	style.content_margin_right = 6
	style.content_margin_bottom = 6
	style.shadow_color = Color(0, 0, 0, 0.44)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 4)
	return style

func _action_icon_path(action: String) -> String:
	return str(ACTION_ICON_PATHS.get(action, ACTION_ICON_PATHS["spare"]))

func _action_accent(action: String) -> Color:
	match action:
		"shoot":
			return Color("#d34a35")
		"ask":
			return Color("#6fa3cf")
		"spare":
			return Color("#86b85a")
		_:
			return Color("#d6a24a")

func _action_tooltip(action: String) -> String:
	match action:
		"shoot":
			return "Tirer"
		"ask":
			return "Demander role"
		"spare":
			return "Ne pas tirer"
		_:
			return ""

func _make_saloon_chat(saloon: String) -> Control:
	var chat: PanelContainer = _make_card(Color(0.055, 0.036, 0.025, 0.94), Color("#f0c46a"))
	var chat_box: VBoxContainer = VBoxContainer.new()
	chat_box.add_theme_constant_override("separation", 5)
	chat.add_child(chat_box)

	var messages: Array = saloon_chat_messages.get(saloon, [])
	if messages.is_empty():
		for line in _chat_lines(saloon):
			chat_box.add_child(_make_chat_text(line, Color("#fff3c4")))
	else:
		var start_index: int = maxi(0, messages.size() - 4)
		for index in range(start_index, messages.size()):
			var message: Dictionary = messages[index]
			chat_box.add_child(_make_chat_text("%s : %s" % [message.get("author", ""), message.get("text", "")], Color("#fff8dd")))

	chat_input = LineEdit.new()
	chat_input.placeholder_text = "Clique ici ou Entree pour ecrire..."
	chat_input.custom_minimum_size = Vector2(1, 32)
	chat_input.clear_button_enabled = false
	chat_input.add_theme_font_override("font", SaloonThemeFactory.ui_bold_font())
	chat_input.add_theme_font_size_override("font_size", 15)
	chat_input.add_theme_color_override("font_color", Color("#201007"))
	chat_input.add_theme_color_override("font_placeholder_color", Color("#70451f"))
	chat_input.add_theme_color_override("caret_color", Color("#201007"))
	chat_input.add_theme_color_override("selection_color", Color(0.78, 0.48, 0.14, 0.42))
	chat_input.add_theme_stylebox_override("normal", _make_input_style(Color("#f6e2ad"), Color("#d6a24a")))
	chat_input.add_theme_stylebox_override("focus", _make_input_style(Color("#fff4c7"), Color("#fff0b8"), 3))
	chat_input.focus_entered.connect(func():
		chat_input.placeholder_text = "Ecris ton message..."
	)
	chat_input.focus_exited.connect(func():
		chat_input.placeholder_text = "Clique ici ou Entree pour ecrire..."
	)
	chat_input.text_submitted.connect(func(text: String):
		_submit_chat_message(saloon, text)
	)
	chat_box.add_child(chat_input)
	return chat

func _submit_chat_message(saloon: String, text: String) -> void:
	var clean_text: String = text.strip_edges()
	if clean_text == "":
		if chat_input:
			chat_input.release_focus()
		return
	var local: Dictionary = GameRules.get_local_player(state)
	var messages: Array = saloon_chat_messages.get(saloon, [])
	messages.append({
		"author": str(local.get("name", "Joueur")),
		"text": clean_text
	})
	if messages.size() > 20:
		messages = messages.slice(messages.size() - 20, messages.size())
	saloon_chat_messages[saloon] = messages
	render()

func _make_input_style(fill: Color = Color("#f0d99d"), border: Color = Color("#d6a24a"), border_width: int = 2) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(fill.r, fill.g, fill.b, 0.94)
	style.border_color = border
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	style.content_margin_left = 9
	style.content_margin_top = 4
	style.content_margin_right = 9
	style.content_margin_bottom = 4
	return style

func _ensure_saloon_seats(saloon: String, present: Array) -> void:
	var signature: String = _saloon_presence_signature(present)
	if str(saloon_seat_signatures.get(saloon, "")) == signature:
		return

	var available_seats: Array = SaloonSeatLayout.assignment_order(saloon)
	var assignments: Dictionary = {}
	for index in range(present.size()):
		if index >= available_seats.size():
			break
		var player: Dictionary = present[index]
		assignments[str(player.id)] = int(available_seats[index])

	saloon_seat_assignments[saloon] = assignments
	saloon_seat_signatures[saloon] = signature

func _saloon_presence_signature(present: Array) -> String:
	var ids: Array = []
	for player in present:
		ids.append(str(player.id))
	ids.sort()
	var signature: String = ""
	for id in ids:
		signature += "|%s" % id
	return signature

func _reset_seat_assignments() -> void:
	saloon_seat_assignments.clear()
	saloon_seat_signatures.clear()

func _reset_chat_messages() -> void:
	saloon_chat_messages.clear()
	for saloon in _active_saloons():
		saloon_chat_messages[str(saloon)] = []

func _active_saloons() -> Array:
	return GameRules.active_saloons(state)

func _primary_saloon() -> String:
	return str(_active_saloons()[0])

func _secondary_saloon() -> String:
	return str(_active_saloons()[1])

func _make_scene_actor(player: Dictionary, size: Vector2, reveal_role: bool, role_text: String, pose_name: String = "", vote_enabled: bool = false, label_y: float = -0.04) -> Control:
	var character_path: String = str(player.character.image_path)
	if pose_name != "":
		character_path = AssetPaths.character_pose(player.character, pose_name)
	if pose_name.begins_with("seat_"):
		return _make_saloon_scene_actor(player, size, role_text, character_path, vote_enabled, label_y)

	var actor: VBoxContainer = VBoxContainer.new()
	actor.custom_minimum_size = size
	actor.alignment = BoxContainer.ALIGNMENT_END
	actor.add_theme_constant_override("separation", 2)
	var character_texture: TextureRect = _make_character_texture(character_path, Vector2(size.x, size.y * 0.78))
	character_texture.z_index = 0
	actor.add_child(character_texture)

	var name_size: int = 19
	var role_size: int = 15
	if pose_name.begins_with("seat_"):
		name_size = 14
		role_size = 12
	if vote_enabled:
		var player_id: String = str(player.id)
		var vote_label: String = str(player.name)
		if local_vote_target_id == player_id:
			vote_label = "* %s" % vote_label
		var name_button: Button = _make_name_vote_button(vote_label, player.character, Vector2(size.x, 34), func(id: String = player_id):
			_submit_vote_for_player(id)
		)
		name_button.z_index = 80
		actor.add_child(name_button)
	else:
		var name_label: Label = _make_plate_text(str(player.name), name_size, Color("#fff7d1"))
		var name_plate: PanelContainer = _make_label_plate(name_label, _character_plate_fill(player.character), _character_accent(player.character), 2)
		name_plate.z_index = 80
		actor.add_child(name_plate)

	var role_label: Label = _make_plate_text("Role : %s" % role_text, role_size, Color("#fff0b8"))
	var role_plate: PanelContainer = _make_label_plate(role_label, Color(0.08, 0.045, 0.025, 0.88), _character_accent(player.character), 1)
	role_plate.z_index = 80
	actor.add_child(role_plate)
	return actor

func _make_saloon_scene_actor(player: Dictionary, size: Vector2, role_text: String, character_path: String, vote_enabled: bool, label_y: float) -> Control:
	var actor: Control = Control.new()
	actor.custom_minimum_size = size
	actor.clip_contents = false
	actor.mouse_filter = Control.MOUSE_FILTER_PASS

	var character_texture: TextureRect = _make_character_texture(character_path, size)
	character_texture.set_anchors_preset(Control.PRESET_FULL_RECT)
	character_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actor.add_child(character_texture)

	var info_stack: VBoxContainer = VBoxContainer.new()
	info_stack.add_theme_constant_override("separation", 3)
	info_stack.mouse_filter = Control.MOUSE_FILTER_PASS
	var stack_size: Vector2 = Vector2(maxf(size.x, 220.0), 82)
	if vote_enabled:
		var player_id: String = str(player.id)
		var vote_label: String = str(player.name)
		if local_vote_target_id == player_id:
			vote_label = "* %s" % vote_label
		var name_button: Button = _make_name_vote_button(vote_label, player.character, Vector2(stack_size.x, 38), func(id: String = player_id):
			_submit_vote_for_player(id)
		)
		info_stack.add_child(name_button)
	else:
		var name_label: Label = _make_plate_text(str(player.name), 18, Color("#fff9df"))
		var name_plate: PanelContainer = _make_label_plate(name_label, _character_plate_fill(player.character), _character_accent(player.character), 2)
		name_plate.custom_minimum_size = Vector2(stack_size.x, 38)
		info_stack.add_child(name_plate)

	var role_label: Label = _make_plate_text("Role : %s" % role_text, 16, Color("#fff4c7"))
	var role_plate: PanelContainer = _make_label_plate(role_label, Color(0.065, 0.038, 0.022, 0.96), _character_accent(player.character), 1)
	role_plate.custom_minimum_size = Vector2(stack_size.x, 34)
	info_stack.add_child(role_plate)
	info_stack.z_index = 80
	_add_anchored_control(actor, info_stack, Vector2(0.50, label_y), stack_size)
	return actor

func _make_duel_scene_actor(player: Dictionary, side: String) -> Control:
	var size: Vector2 = DuelLayout.slot_size(side)
	var actor: Control = Control.new()
	actor.custom_minimum_size = size
	actor.clip_contents = false
	actor.mouse_filter = Control.MOUSE_FILTER_PASS

	var pose_name: String = DuelLayout.slot_pose(side)
	var character_path: String = AssetPaths.duel_pose(player.character, pose_name)
	var character_texture: TextureRect = _make_character_texture(character_path, size)
	character_texture.set_anchors_preset(Control.PRESET_FULL_RECT)
	character_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actor.add_child(character_texture)

	var info_stack: VBoxContainer = VBoxContainer.new()
	info_stack.add_theme_constant_override("separation", 3)
	info_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stack_size: Vector2 = Vector2(maxf(size.x * 0.88, 270.0), 78)

	var name_label: Label = _make_plate_text(str(player.name), 18, Color("#fff9df"))
	var name_plate: PanelContainer = _make_label_plate(name_label, _character_plate_fill(player.character), _character_accent(player.character), 2)
	name_plate.custom_minimum_size = Vector2(stack_size.x, 36)
	info_stack.add_child(name_plate)

	var role_label: Label = _make_plate_text("Role : %s" % _visible_role(player), 16, Color("#fff4c7"))
	var role_plate: PanelContainer = _make_label_plate(role_label, Color(0.065, 0.038, 0.022, 0.94), _character_accent(player.character), 1)
	role_plate.custom_minimum_size = Vector2(stack_size.x, 32)
	info_stack.add_child(role_plate)
	info_stack.z_index = 80
	_add_anchored_control(actor, info_stack, Vector2(0.50, DuelLayout.slot_label_y(side)), stack_size)
	return actor

func _make_label_plate(label: Label, fill: Color, border: Color, border_width: int = 1) -> PanelContainer:
	var plate: PanelContainer = PanelContainer.new()
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 8
	style.content_margin_top = 4
	style.content_margin_right = 8
	style.content_margin_bottom = 4
	style.shadow_color = Color(0, 0, 0, 0.38)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 2)
	plate.add_theme_stylebox_override("panel", style)
	plate.add_child(label)
	return plate

func _make_name_vote_button(text: String, character: Dictionary, size: Vector2, callback: Callable) -> Button:
	var accent: Color = _character_accent(character)
	var fill: Color = _character_plate_fill(character)
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = size
	button.pivot_offset = size * 0.5
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_override("font", SaloonThemeFactory.ui_bold_font())
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color("#fff9df"))
	button.add_theme_color_override("font_hover_color", Color("#fff8c7"))
	button.add_theme_color_override("font_pressed_color", Color("#ffe08a"))
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.90))
	button.add_theme_constant_override("outline_size", 2)
	button.add_theme_stylebox_override("normal", _make_button_plate_style(fill, accent, 2))
	button.add_theme_stylebox_override("hover", _make_button_plate_style(_character_hover_fill(character), Color("#fff0b8"), 3))
	button.add_theme_stylebox_override("pressed", _make_button_plate_style(Color(0.20, 0.12, 0.055, 0.98), Color("#fff7d1"), 3))
	button.mouse_entered.connect(func():
		_tween_button_scale(button, Vector2(1.025, 1.025))
	)
	button.mouse_exited.connect(func():
		_tween_button_scale(button, Vector2.ONE)
	)
	button.pressed.connect(callback)
	return button

func _make_button_plate_style(fill: Color, border: Color, border_width: int = 1) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 5
	style.content_margin_top = 4
	style.content_margin_right = 5
	style.content_margin_bottom = 4
	style.shadow_color = Color(0, 0, 0, 0.40)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 3)
	return style

func _make_character_texture(path: String, size: Vector2) -> TextureRect:
	var portrait: TextureRect = TextureRect.new()
	portrait.custom_minimum_size = size
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.texture = load(path)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return portrait

func _make_card(fill: Color, border: Color) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 10
	style.content_margin_top = 10
	style.content_margin_right = 10
	style.content_margin_bottom = 10
	style.shadow_color = Color(0, 0, 0, 0.26)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 4)
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _make_sized_western_button(text: String, size: Vector2, callback: Callable) -> Button:
	var button: Button = _make_western_button(text, callback)
	button.custom_minimum_size = size
	button.pivot_offset = size * 0.5
	return button

func _make_compact_western_button(text: String, size: Vector2, callback: Callable) -> Button:
	var button: Button = _make_sized_western_button(text, size, callback)
	button.add_theme_font_size_override("font_size", 13)
	return button

func _make_character_choice_button(text: String, selected: bool, size: Vector2, callback: Callable) -> Button:
	var button: Button = _make_sized_western_button(text, size, callback)
	button.add_theme_font_size_override("font_size", 14)
	if selected:
		var selected_style: StyleBoxFlat = _make_torn_selected_button_style()
		button.add_theme_stylebox_override("normal", selected_style)
		button.add_theme_stylebox_override("hover", selected_style)
		button.add_theme_stylebox_override("pressed", SaloonThemeFactory.button_style("pressed"))
		button.add_theme_color_override("font_color", Color("#130b07"))
		button.add_theme_color_override("font_hover_color", Color("#130b07"))
		button.add_theme_color_override("font_pressed_color", Color("#130b07"))
	return button

func _make_torn_selected_button_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("#f6d88f")
	style.border_color = Color("#fff0b8")
	style.border_width_left = 4
	style.border_width_top = 2
	style.border_width_right = 3
	style.border_width_bottom = 5
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 3
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 18
	style.content_margin_top = 7
	style.content_margin_right = 18
	style.content_margin_bottom = 8
	style.shadow_color = Color(0, 0, 0, 0.40)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 4)
	return style

func _make_western_button(text: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300, 58)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.disabled = false
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.focus_mode = Control.FOCUS_ALL
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.add_theme_stylebox_override("normal", SaloonThemeFactory.button_style("normal"))
	button.add_theme_stylebox_override("hover", SaloonThemeFactory.button_style("hover"))
	button.add_theme_stylebox_override("pressed", SaloonThemeFactory.button_style("pressed"))
	button.add_theme_stylebox_override("disabled", SaloonThemeFactory.button_style("disabled"))
	button.add_theme_font_override("font", SaloonThemeFactory.button_font())
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", Color("#2a170e"))
	button.add_theme_color_override("font_hover_color", Color("#130b07"))
	button.add_theme_color_override("font_pressed_color", Color("#140b07"))
	button.add_theme_color_override("font_disabled_color", Color("#70685c"))
	button.add_theme_color_override("font_outline_color", Color(1, 0.92, 0.70, 0.28))
	button.add_theme_constant_override("outline_size", 1)
	button.mouse_entered.connect(func():
		_tween_button_scale(button, Vector2(1.035, 1.035))
	)
	button.mouse_exited.connect(func():
		_tween_button_scale(button, Vector2.ONE)
	)
	button.button_down.connect(func():
		_tween_button_scale(button, Vector2(0.985, 0.985))
	)
	button.button_up.connect(func():
		_tween_button_scale(button, Vector2.ONE)
	)
	button.pressed.connect(func():
		callback.call()
	)
	return button

func _tween_button_scale(button: Button, target_scale: Vector2) -> void:
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", target_scale, 0.10)

func _play_ui_sound(path: String) -> void:
	var stream: AudioStream = load(path)
	if stream == null:
		return
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -7.0
	add_child(player)
	player.finished.connect(func():
		player.queue_free()
	)
	player.play()

func _ensure_music_player() -> void:
	if music_player and is_instance_valid(music_player):
		return
	music_player = AudioStreamPlayer.new()
	music_player.name = "SaloonMusicPlayer"
	music_player.volume_db = -30.0
	add_child(music_player)
	music_player.finished.connect(_on_music_finished)

func _sync_music_for_phase() -> void:
	if not state.has("players"):
		_stop_music()
		return

	var phase := str(state.get("phase", ""))
	if phase == "saloon" or phase == "exile_countdown":
		var local: Dictionary = GameRules.get_local_player(state)
		if not local.is_empty():
			_play_saloon_music(str(local.get("location", _primary_saloon())))
		return

	if phase == "duel" and state.has("duel"):
		var local_id := str(state.get("local_player_id", ""))
		var participants: Array = state.get("duel", {}).get("participants", [])
		if not participants.has(local_id):
			var local: Dictionary = GameRules.get_local_player(state)
			if not local.is_empty():
				_play_saloon_music(str(local.get("location", _primary_saloon())))
				return

	_stop_music()

func _play_saloon_music(saloon_name: String) -> void:
	var path := _music_path_for_saloon(saloon_name)
	if path == "" or not FileAccess.file_exists(path):
		_stop_music()
		return
	_ensure_music_player()
	if current_music_path == path and music_player.playing:
		return
	current_music_path = path
	var stream: AudioStream = load(path)
	if stream == null:
		_stop_music()
		return
	music_player.stream = stream
	music_player.volume_db = -30.0
	music_player.play()

func _stop_music() -> void:
	if music_player and is_instance_valid(music_player):
		music_player.stop()
	current_music_path = ""

func _on_music_finished() -> void:
	if current_music_path == "":
		return
	if music_player and is_instance_valid(music_player):
		music_player.play()

func _music_path_for_saloon(saloon_name: String) -> String:
	if SALOON_MUSIC_PATHS.has(saloon_name):
		return str(SALOON_MUSIC_PATHS[saloon_name])
	if saloon_name.begins_with("The Silver Coyote"):
		return str(SALOON_MUSIC_PATHS["The Silver Coyote"])
	return ""

func _make_flat_button_style(fill: Color, border: Color, press_offset: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4 + press_offset)
	style.content_margin_left = 24
	style.content_margin_top = 8 + press_offset
	style.content_margin_right = 24
	style.content_margin_bottom = 8
	return style

func _make_title_text(text: String, size: int) -> Label:
	var label: Label = _make_text(text, size, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_font_override("font", SaloonThemeFactory.title_font())
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.78))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 4)
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_color_override("font_outline_color", Color("#4d2610"))
	return label

func _make_plate_text(text: String, size: int, color: Color) -> Label:
	var label: Label = _make_text(text, size, color, HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_font_override("font", SaloonThemeFactory.ui_bold_font())
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

func _make_chat_text(text: String, color: Color) -> Label:
	var label: Label = _make_text(text, 15, color)
	label.add_theme_font_override("font", SaloonThemeFactory.ui_bold_font())
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_constant_override("outline_size", 1)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.82))
	return label

func _make_text(text: String, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = align
	label.add_theme_font_override("font", SaloonThemeFactory.ui_font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

func _character_accent(character: Dictionary) -> Color:
	var color: Color = character.get("color", Color("#c89442"))
	return color.lightened(0.30)

func _character_plate_fill(character: Dictionary) -> Color:
	var color: Color = character.get("color", Color("#c89442"))
	return Color(color.r * 0.34, color.g * 0.25, color.b * 0.22, 0.94)

func _character_hover_fill(character: Dictionary) -> Color:
	var color: Color = character.get("color", Color("#c89442"))
	return Color(minf(color.r * 0.52 + 0.06, 1.0), minf(color.g * 0.40 + 0.04, 1.0), minf(color.b * 0.34 + 0.03, 1.0), 0.98)

func _make_spacer(height: int) -> Control:
	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(1, height)
	return spacer

func _clear() -> void:
	timer_label = null
	chat_input = null
	for child in get_children():
		if music_player and is_instance_valid(music_player) and child == music_player:
			continue
		remove_child(child)
		child.queue_free()

func _visible_role(player: Dictionary) -> String:
	if player.id == state.get("local_player_id", "") or player.revealed_to_local:
		return str(player.role)
	return "?"

func _format_time(total_seconds: int) -> String:
	var minutes: int = total_seconds / 60
	var seconds: int = total_seconds % 60
	return "%02d:%02d" % [minutes, seconds]

func _ordered_duel_participants(participants: Array) -> Array:
	var origins: Dictionary = state.duel.get("origins", {})
	var active_saloons: Array = _active_saloons()
	var left_saloon: String = str(active_saloons[0])
	var right_saloon: String = str(active_saloons[1])
	var ordered: Array = participants.duplicate()
	for player_id in participants:
		if origins.get(player_id, "") == left_saloon:
			ordered.erase(player_id)
			ordered.insert(0, player_id)
		if origins.get(player_id, "") == right_saloon:
			ordered.erase(player_id)
			ordered.append(player_id)
	return ordered

func _chat_lines(saloon: String) -> Array:
	if saloon.begins_with("The Silver Coyote"):
		return [
			"Samuel : Les pepites ne mentent pas, les gens si.",
			"Bastien : Quelqu'un joue la prudence.",
			"Thomas : On observe avant d'accuser."
		]
	if saloon == "The Golden Spur":
		return [
			"Thomas : Quelqu'un ment sur son vote.",
			"Adele : Le sherif doit rester discret.",
			"Emile : Envoyons celui qui parle trop peu."
		]
	if saloon == "The Black Lantern":
		return [
			"Malo : On garde nos cartes cachees.",
			"Iris : Si personne ne tire, on echange.",
			"Livia : Je veux entendre Iris avant le vote."
		]
	if saloon == "The Dust Rose":
		return [
			"Adele : Trop de spectacle, pas assez de verite.",
			"Victor : Les silences parlent aussi.",
			"Noe : Je vote celui qui esquive."
		]
	return []

func _grant_summary_achievements(previous_winner: String) -> void:
	var summary: Dictionary = state.get("summary", {})
	var winner: String = str(state.get("winner", ""))
	if summary.has("deaths") and summary.deaths.size() > 0:
		platform_service.unlock_achievement("first_duel_win")
	if summary.has("deaths") and summary.deaths.size() >= 2:
		platform_service.unlock_achievement("double_elimination")
	if previous_winner == "" and winner == "Hors-la-loi":
		platform_service.unlock_achievement("outlaws_win")
	if previous_winner == "" and winner == "Citoyens/Sherif":
		platform_service.unlock_achievement("citizens_win")
