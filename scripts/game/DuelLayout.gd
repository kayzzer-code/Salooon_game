class_name DuelLayout
extends RefCounted

const DEFAULT_LAYOUT := {
	"background": "res://assets/images/backgrounds/outside_duel_background.png",
	"slots": {
		"left": {
			"anchor": Vector2(0.355, 0.485),
			"size": Vector2(350, 500),
			"z": 5,
			"pose": "aim_right",
			"label_y": 1.04
		},
		"right": {
			"anchor": Vector2(0.645, 0.485),
			"size": Vector2(350, 500),
			"z": 5,
			"pose": "aim_left",
			"label_y": 1.04
		}
	}
}

static func slot_data(side: String) -> Dictionary:
	return DEFAULT_LAYOUT.get("slots", {}).get(side, DEFAULT_LAYOUT["slots"]["left"])

static func slot_anchor(side: String) -> Vector2:
	return slot_data(side).get("anchor", Vector2(0.5, 0.5))

static func slot_size(side: String) -> Vector2:
	return slot_data(side).get("size", Vector2(330, 480))

static func slot_z(side: String) -> int:
	return int(slot_data(side).get("z", 5))

static func slot_pose(side: String) -> String:
	return str(slot_data(side).get("pose", "aim_right"))

static func slot_label_y(side: String) -> float:
	return float(slot_data(side).get("label_y", 1.04))
