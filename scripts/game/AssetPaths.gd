class_name AssetPaths
extends RefCounted

const MAIN_MENU_BACKGROUND := "res://assets/images/backgrounds/main_menu_background.png"
const OUTSIDE_DUEL_BACKGROUND := "res://assets/images/backgrounds/outside_duel_background.png"

const SALOON_BACKGROUNDS := {
	"The Golden Spur": "res://assets/images/backgrounds/the_golden_spur_background.png",
	"The Black Lantern": "res://assets/images/backgrounds/the_black_lantern_background.png",
	"The Dust Rose": "res://assets/images/backgrounds/the_dust_rose_background.png",
	"The Silver Coyote": "res://assets/images/backgrounds/the_silver_coyote_background_redrawn.png",
	"The Silver Coyote A": "res://assets/images/backgrounds/the_silver_coyote_background_redrawn.png",
	"The Silver Coyote B": "res://assets/images/backgrounds/the_silver_coyote_background_redrawn.png"
}

static func saloon_background(saloon: String) -> String:
	return str(SALOON_BACKGROUNDS.get(saloon, SALOON_BACKGROUNDS["The Golden Spur"]))

static func character_pose(character: Dictionary, pose_name: String) -> String:
	var slug: String = str(character.get("pose_slug", ""))
	if slug == "":
		return str(character.get("image_path", ""))
	return "res://assets/images/characters/poses/full_set/sprites/%s/%s_%s.png" % [slug, slug, pose_name]

static func duel_pose(character: Dictionary, pose_name: String) -> String:
	var slug: String = str(character.get("pose_slug", ""))
	if slug == "":
		return str(character.get("image_path", ""))
	var duel_path := "res://assets/images/characters/duel/duel_%s_%s.png" % [slug, pose_name]
	if ResourceLoader.exists(duel_path):
		return duel_path
	var fallback_pose := "duel_left" if pose_name == "aim_right" else "duel_right"
	return character_pose(character, fallback_pose)
