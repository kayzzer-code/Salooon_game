class_name GameRules
extends RefCounted

const OUTSIDE := "Dehors"
const DEAD := "Mort"
const AVAILABLE_SALOONS := [
	"The Silver Coyote A",
	"The Silver Coyote B"
]

static func create_initial_state(local_character_id: String) -> Dictionary:
	var roster: Array = _select_roster(local_character_id)
	var roles: Array = GameData.role_deck()
	roles.shuffle()
	var active_saloons: Array = AVAILABLE_SALOONS.duplicate()
	active_saloons.shuffle()
	active_saloons = active_saloons.slice(0, 2)
	var players: Array = []

	for index in range(roster.size()):
		var character: Dictionary = roster[index]
		var role: String = roles[index]
		players.append({
			"id": "player-%s" % character.id,
			"name": character.name,
			"character": character,
			"role": role,
			"alive": true,
			"location": active_saloons[0] if index < 3 else active_saloons[1],
			"sheriff_star_active": role == "Sherif",
			"revealed_to_local": index == 0
		})

	return {
		"phase": "lobby",
		"round": 1,
		"active_saloons": active_saloons,
		"local_player_id": players[0].id,
		"players": players,
		"duel": {},
		"summary": {},
		"winner": ""
	}

static func set_phase(state: Dictionary, phase: String) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	next.phase = phase
	return next

static func get_player(state: Dictionary, player_id: String) -> Dictionary:
	for player in state.players:
		if player.id == player_id:
			return player
	return {}

static func get_local_player(state: Dictionary) -> Dictionary:
	return get_player(state, state.local_player_id)

static func players_in_location(players: Array, location: String) -> Array:
	return players.filter(func(player): return player.location == location and (location == DEAD or player.alive))

static func active_saloons(state: Dictionary) -> Array:
	var saloons: Array = state.get("active_saloons", [])
	if saloons.size() >= 2:
		return saloons.slice(0, 2)
	return [AVAILABLE_SALOONS[0], AVAILABLE_SALOONS[1]]

static func resolve_saloon_votes(state: Dictionary, local_vote_target_id: String) -> Dictionary:
	return send_exiles_outside(prepare_exile_vote_results(state, local_vote_target_id, true, "random"))

static func prepare_exile_vote_results(state: Dictionary, local_vote_target_id: String, local_vote_submitted: bool, tiebreaker_mode: String) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	var participants: Array = []
	var origins: Dictionary = {}
	var vote_counts: Dictionary = {}
	var tied_saloons: Array = []
	var random_saloons: Array = []
	var local: Dictionary = get_local_player(next)

	var saloons: Array = active_saloons(next)
	for saloon_index in range(saloons.size()):
		var saloon: String = saloons[saloon_index]
		var present: Array = players_in_location(next.players, saloon)
		if present.is_empty():
			continue

		var saloon_counts: Dictionary = {}
		for voter_index in range(present.size()):
			var voter: Dictionary = present[voter_index]
			var voted_id: String = ""
			if voter.id == local.id:
				if local_vote_submitted and _contains_player_id(present, local_vote_target_id):
					voted_id = local_vote_target_id
			elif local_vote_submitted:
				voted_id = _simulate_vote_target(present, int(next.round) + voter_index + saloon_index * 7)

			if voted_id != "":
				saloon_counts[voted_id] = int(saloon_counts.get(voted_id, 0)) + 1

		var choice: Dictionary = _choose_vote_winner(present, saloon_counts, int(next.round) + saloon_index * 13)
		var chosen_id: String = str(choice["id"])
		if bool(choice["tied"]):
			tied_saloons.append(saloon)
		if bool(choice["random"]):
			random_saloons.append(saloon)

		participants.append(chosen_id)
		origins[chosen_id] = saloon
		vote_counts[saloon] = saloon_counts

	next.phase = "exile_countdown"
	next.exile_vote = {
		"participants": participants,
		"origins": origins,
		"vote_counts": vote_counts,
		"tied_saloons": tied_saloons,
		"random_saloons": random_saloons,
		"tiebreaker_mode": tiebreaker_mode
	}
	return next

static func send_exiles_outside(state: Dictionary) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	var exile_vote: Dictionary = next.get("exile_vote", {})
	var participants: Array = exile_vote.get("participants", [])
	var origins: Dictionary = exile_vote.get("origins", {})

	for index in range(next.players.size()):
		if participants.has(next.players[index].id):
			next.players[index].location = OUTSIDE

	next.phase = "duel"
	next.duel = {
		"participants": participants,
		"origins": origins,
		"actions": {},
		"early_shot_by": "",
		"role_reveals": []
	}
	next.erase("exile_vote")
	return next

static func set_duel_action(state: Dictionary, player_id: String, action: String) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	next.duel.actions[player_id] = action
	var player: Dictionary = get_player(next, player_id)
	if action == "shoot" and player.role == "Sherif" and player.sheriff_star_active:
		next.duel.early_shot_by = player_id
	return next

static func resolve_duel(state: Dictionary) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	var participant_ids: Array = next.duel.participants
	if participant_ids.size() < 2:
		next.phase = "summary"
		next.summary = _make_summary("Aucun duel", ["Pas assez de joueurs dehors."], [], [], [])
		return next

	var first_id: String = participant_ids[0]
	var second_id: String = participant_ids[1]
	var first: Dictionary = get_player(next, first_id)
	var second: Dictionary = get_player(next, second_id)
	var first_action: String = next.duel.actions.get(first_id, _simulate_duel_action(first, int(next.round)))
	var second_action: String = next.duel.actions.get(second_id, _simulate_duel_action(second, int(next.round) + 1))
	var deaths: Array = []
	var swaps: Array = []
	var revealed_between_duelists: Array = []
	var revealed_to_local: Array = []
	var sheriff_loses_star: Array = []
	var lines: Array = [
		"%s choisit %s." % [first.name, _action_label(first_action)],
		"%s choisit %s." % [second.name, _action_label(second_action)]
	]

	if first_action == "shoot":
		deaths.append(second_id)
		lines.append("%s tire sur %s." % [first.name, second.name])
	if second_action == "shoot":
		deaths.append(first_id)
		lines.append("%s tire sur %s." % [second.name, first.name])

	if first.role == "Sherif" and first_action == "shoot" and second.role == "Citoyen":
		sheriff_loses_star.append(first_id)
		lines.append("%s perd son etoile de sherif." % first.name)
	if second.role == "Sherif" and second_action == "shoot" and first.role == "Citoyen":
		sheriff_loses_star.append(second_id)
		lines.append("%s perd son etoile de sherif." % second.name)

	if first_action == "ask" and second_action == "ask":
		revealed_between_duelists.append(first_id)
		revealed_between_duelists.append(second_id)
		lines.append("Les deux duellistes echangent leurs roles.")
	elif first_action == "ask":
		revealed_between_duelists.append(first_id)
		lines.append("%s demande le role et revele le sien." % first.name)
	elif second_action == "ask":
		revealed_between_duelists.append(second_id)
		lines.append("%s demande le role et revele le sien." % second.name)

	if participant_ids.has(next.local_player_id):
		revealed_to_local = revealed_between_duelists.duplicate()

	var no_shot: bool = first_action != "shoot" and second_action != "shoot"
	var first_origin: String = next.duel.origins[first_id]
	var second_origin: String = next.duel.origins[second_id]

	for index in range(next.players.size()):
		var player: Dictionary = next.players[index]
		if deaths.has(player.id):
			player.alive = false
			player.location = DEAD
			player.revealed_to_local = true
		else:
			if revealed_to_local.has(player.id):
				player.revealed_to_local = true
			if no_shot and player.id == first_id:
				player.location = second_origin
				swaps.append("%s rejoint %s." % [player.name, second_origin])
			elif no_shot and player.id == second_id:
				player.location = first_origin
				swaps.append("%s rejoint %s." % [player.name, first_origin])
			elif player.id == first_id:
				player.location = first_origin
			elif player.id == second_id:
				player.location = second_origin
		if sheriff_loses_star.has(player.id):
			player.sheriff_star_active = false
		next.players[index] = player

	next.summary = _make_summary(
		"Resume de manche",
		lines,
		_names_for_ids(next.players, deaths),
		swaps,
		_names_for_ids(next.players, revealed_between_duelists)
	)
	next.duel = {}
	next.round += 1
	next.winner = check_victory(next.players)
	next.phase = "victory" if next.winner != "" else "summary"
	return next

static func continue_after_summary(state: Dictionary) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	next.summary = {}
	next.phase = "saloon"
	return next

static func check_victory(players: Array) -> String:
	var outlaws_alive: bool = false
	var citizens_alive: bool = false

	for player in players:
		if not player.alive:
			continue
		if player.role == "Hors-la-loi":
			outlaws_alive = true
		if player.role == "Citoyen" or player.role == "Sherif":
			citizens_alive = true

	if not outlaws_alive:
		return "Citoyens/Sherif"
	if not citizens_alive:
		return "Hors-la-loi"
	return ""

static func can_continue_round(state: Dictionary) -> bool:
	var saloons: Array = active_saloons(state)
	return not players_in_location(state.players, str(saloons[0])).is_empty() and not players_in_location(state.players, str(saloons[1])).is_empty()

static func _select_roster(local_character_id: String) -> Array:
	var all_characters: Array = GameData.characters()
	var selected: Array = []
	for character in all_characters:
		if character.id == local_character_id:
			selected.append(character)
			break
	for character in all_characters:
		if character.id != local_character_id and selected.size() < 6:
			selected.append(character)
	return selected

static func _contains_player_id(players: Array, player_id: String) -> bool:
	for player in players:
		if player.id == player_id:
			return true
	return false

static func _simulate_vote_target(players: Array, seed: int) -> String:
	return players[seed % players.size()].id

static func _choose_vote_winner(present: Array, counts: Dictionary, seed: int) -> Dictionary:
	if counts.is_empty():
		return {
			"id": _simulate_vote_target(present, seed),
			"tied": false,
			"random": true
		}

	var top_score: int = -1
	var top_ids: Array = []
	for player_id in counts.keys():
		var score: int = int(counts[player_id])
		if score > top_score:
			top_score = score
			top_ids = [player_id]
		elif score == top_score:
			top_ids.append(player_id)

	var tied: bool = top_ids.size() > 1
	var chosen_id: String = str(top_ids[seed % top_ids.size()])
	return {
		"id": chosen_id,
		"tied": tied,
		"random": tied
	}

static func _simulate_duel_action(player: Dictionary, seed: int) -> String:
	if player.role == "Hors-la-loi" and seed % 2 == 0:
		return "shoot"
	if player.role == "Sherif" and player.sheriff_star_active and seed % 3 == 0:
		return "shoot"
	return "ask" if seed % 2 == 0 else "spare"

static func _action_label(action: String) -> String:
	match action:
		"shoot":
			return "Tirer"
		"ask":
			return "Demander role"
		_:
			return "Ne pas tirer"

static func _names_for_ids(players: Array, ids: Array) -> Array:
	var names: Array = []
	for player in players:
		if ids.has(player.id):
			names.append(player.name)
	return names

static func _make_summary(title: String, lines: Array, deaths: Array, swaps: Array, revealed: Array) -> Dictionary:
	return {
		"title": title,
		"lines": lines,
		"deaths": deaths,
		"swaps": swaps,
		"revealed": revealed
	}
