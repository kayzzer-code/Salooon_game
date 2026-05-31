class_name SaloonSeatLayout
extends RefCounted

const DEFAULT_SEAT_ORDER := [4, 3, 5, 2, 1]

const LAYOUTS := {
	"The Golden Spur": {
		"chat_anchor": Vector2(0.83, 0.14),
		"chat_size": Vector2(410, 168),
		"assignment_order": DEFAULT_SEAT_ORDER,
		"foreground": {
			"path": "res://assets/images/backgrounds/layers/the_golden_spur_table_foreground_overlay.png",
			"z": 35
		},
		"seats": {
			1: {"anchor": Vector2(0.300, 0.488), "size": Vector2(240, 292), "z": 4},
			2: {"anchor": Vector2(0.763, 0.521), "size": Vector2(240, 292), "z": 5},
			3: {"anchor": Vector2(0.873, 0.662), "size": Vector2(260, 260), "z": 3},
			4: {"anchor": Vector2(0.527, 0.450), "size": Vector2(200, 270), "z": 2},
			5: {"anchor": Vector2(0.158, 0.637), "size": Vector2(280, 277), "z": 1}
		}
	},
	"The Black Lantern": {
		"chat_anchor": Vector2(0.83, 0.14),
		"chat_size": Vector2(410, 168),
		"assignment_order": DEFAULT_SEAT_ORDER,
		"foreground": {
			"path": "res://assets/images/backgrounds/layers/the_black_lantern_table_foreground_overlay.png",
			"z": 35
		},
		"seats": {
			1: {"anchor": Vector2(0.314, 0.510), "size": Vector2(240, 292), "z": 4},
			2: {"anchor": Vector2(0.722, 0.513), "size": Vector2(240, 292), "z": 5},
			3: {"anchor": Vector2(0.889, 0.633), "size": Vector2(260, 260), "z": 3},
			4: {"anchor": Vector2(0.532, 0.471), "size": Vector2(200, 270), "z": 2},
			5: {"anchor": Vector2(0.158, 0.668), "size": Vector2(280, 277), "z": 1}
		}
	},
	"The Dust Rose": {
		"chat_anchor": Vector2(0.83, 0.14),
		"chat_size": Vector2(410, 168),
		"assignment_order": DEFAULT_SEAT_ORDER,
		"foreground": {
			"path": "res://assets/images/backgrounds/layers/the_dust_rose_table_foreground_overlay.png",
			"z": 35
		},
		"seats": {
			1: {"anchor": Vector2(0.311, 0.496), "size": Vector2(240, 292), "z": 4},
			2: {"anchor": Vector2(0.782, 0.553), "size": Vector2(240, 292), "z": 5},
			3: {"anchor": Vector2(0.886, 0.661), "size": Vector2(260, 260), "z": 3},
			4: {"anchor": Vector2(0.528, 0.455), "size": Vector2(200, 270), "z": 2},
			5: {"anchor": Vector2(0.158, 0.637), "size": Vector2(280, 277), "z": 1}
		}
	},
	"The Silver Coyote": {
		"chat_anchor": Vector2(0.83, 0.14),
		"chat_size": Vector2(410, 168),
		"assignment_order": DEFAULT_SEAT_ORDER,
		"foreground": {
			"path": "res://assets/images/backgrounds/layers/the_silver_coyote_table_foreground_overlay_redrawn.png",
			"z": 35
		},
		"seats": {
			1: {"anchor": Vector2(0.319, 0.491), "size": Vector2(240, 292), "z": 4, "label_y": -0.04},
			2: {"anchor": Vector2(0.763, 0.547), "size": Vector2(240, 292), "z": 5, "label_y": -0.04},
			3: {"anchor": Vector2(0.878, 0.642), "size": Vector2(307, 307), "z": 3, "label_y": -0.04},
			4: {"anchor": Vector2(0.536, 0.484), "size": Vector2(200, 270), "z": 2, "label_y": -0.04},
			5: {"anchor": Vector2(0.165, 0.642), "size": Vector2(330, 327), "z": 1, "label_y": -0.04}
		}
	}
}

static func seat_order(saloon: String) -> Array:
	var seats: Dictionary = _seats(saloon)
	var ordered: Array = seats.keys()
	ordered.sort_custom(func(a, b): return int(seats[a].get("z", 0)) < int(seats[b].get("z", 0)))
	return ordered

static func assignment_order(saloon: String) -> Array:
	return _layout(saloon).get("assignment_order", DEFAULT_SEAT_ORDER).duplicate()

static func seat_anchor(saloon: String, seat_id: int) -> Vector2:
	return _seat_data(saloon, seat_id).get("anchor", Vector2(0.50, 0.50))

static func seat_size(saloon: String, seat_id: int) -> Vector2:
	return _seat_data(saloon, seat_id).get("size", Vector2(205, 280))

static func seat_z(saloon: String, seat_id: int) -> int:
	return int(_seat_data(saloon, seat_id).get("z", 0))

static func seat_label_y(saloon: String, seat_id: int) -> float:
	return float(_seat_data(saloon, seat_id).get("label_y", -0.04))

static func chat_anchor(saloon: String) -> Vector2:
	return _layout(saloon).get("chat_anchor", Vector2(0.17, 0.19))

static func chat_size(saloon: String) -> Vector2:
	return _layout(saloon).get("chat_size", Vector2(340, 132))

static func foreground_path(saloon: String) -> String:
	var foreground: Dictionary = _layout(saloon).get("foreground", {})
	return str(foreground.get("path", ""))

static func foreground_z(saloon: String) -> int:
	var foreground: Dictionary = _layout(saloon).get("foreground", {})
	return int(foreground.get("z", 35))

static func _layout(saloon: String) -> Dictionary:
	if saloon.begins_with("The Silver Coyote"):
		return LAYOUTS["The Silver Coyote"]
	return LAYOUTS.get(saloon, LAYOUTS["The Golden Spur"])

static func _seats(saloon: String) -> Dictionary:
	return _layout(saloon).get("seats", {})

static func _seat_data(saloon: String, seat_id: int) -> Dictionary:
	return _seats(saloon).get(seat_id, {})
