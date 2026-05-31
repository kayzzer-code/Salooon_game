class_name PlatformService
extends RefCounted

var _achievements: Dictionary = {}
var _lobby: Dictionary = {}

func get_player_name() -> String:
	return "Joueur local"

func is_platform_connected() -> bool:
	return true

func unlock_achievement(id: String) -> void:
	_achievements[id] = true

func has_achievement(id: String) -> bool:
	return _achievements.has(id)

func list_achievements() -> Array:
	return _achievements.keys()

func open_invite_overlay() -> String:
	return "Overlay d'invitation simule"

func create_lobby() -> Dictionary:
	_lobby = {
		"id": "local-lobby",
		"name": "Lobby local Steam-ready",
		"members": [get_player_name()],
		"ready": true
	}
	return _lobby

func join_lobby(lobby_id: String) -> Dictionary:
	_lobby = {
		"id": lobby_id,
		"name": "Lobby rejoint",
		"members": [get_player_name()],
		"ready": true
	}
	return _lobby

func leave_lobby() -> void:
	_lobby = {}
