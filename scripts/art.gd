class_name Art
extends RefCounted

const SCALE := 1.0 / 3.0
const SHEETS := {
	"fire": {"texture": preload("res://assets/art/sheets/fire.png"), "w": 384, "h": 384, "anims": {
		"blaze": [0, 0, 8, 12.0, true],
		"steady": [1, 0, 8, 12.0, true],
		"low": [2, 0, 8, 12.0, true],
		"hurt": [3, 0, 4, 14.0, false],
		"extinguish": [4, 0, 7, 10.0, false],
		"smoke": [5, 0, 8, 8.0, true],
	}},
	"campfire": {"texture": preload("res://assets/art/sheets/campfire.png"), "w": 384, "h": 384, "anims": {
		"back": [0, 0, 1, 1.0, true],
		"front": [0, 1, 1, 1.0, true],
		"charredBack": [0, 2, 1, 1.0, true],
		"charredFront": [0, 3, 1, 1.0, true],
	}},
	"shield": {"texture": preload("res://assets/art/sheets/shield.png"), "w": 192, "h": 224, "anims": {
		"idle": [0, 0, 6, 8.0, true],
		"block": [1, 0, 6, 18.0, false],
	}},
	"creatures": {"texture": preload("res://assets/art/sheets/creatures.png"), "w": 192, "h": 192, "anims": {
		"raindrop": [0, 0, 6, 10.0, true],
		"raindropFace": [1, 0, 6, 6.0, true],
		"storm": [2, 0, 6, 10.0, true],
		"stormFace": [3, 0, 6, 6.0, true],
		"moth": [4, 0, 6, 14.0, true],
		"firefly": [5, 0, 6, 10.0, true],
	}},
	"fx": {"texture": preload("res://assets/art/sheets/fx.png"), "w": 256, "h": 256, "anims": {
		"splash": [0, 0, 8, 18.0, false],
		"stormSplash": [1, 0, 8, 18.0, false],
		"mothBurst": [2, 0, 8, 18.0, false],
		"steam": [3, 0, 8, 10.0, false],
		"fireflyCatch": [4, 0, 8, 18.0, false],
		"shieldSpark": [5, 0, 6, 18.0, false],
	}},
	"ui": {"texture": preload("res://assets/art/sheets/ui.png"), "w": 160, "h": 160, "anims": {
		"play": [0, 0, 1, 1.0, true],
		"pause": [0, 1, 1, 1.0, true],
		"restart": [0, 2, 1, 1.0, true],
		"soundOn": [0, 3, 1, 1.0, true],
		"soundOff": [0, 4, 1, 1.0, true],
		"home": [0, 5, 1, 1.0, true],
		"left": [1, 0, 1, 1.0, true],
		"right": [1, 1, 1, 1.0, true],
		"x1": [1, 2, 1, 1.0, true],
		"x2": [1, 3, 1, 1.0, true],
		"x3": [1, 4, 1, 1.0, true],
		"x5": [1, 5, 1, 1.0, true],
	}},
	"digits": {"texture": preload("res://assets/art/sheets/digits.png"), "w": 96, "h": 128, "anims": {
		"0": [0, 0, 1, 1.0, true], "1": [0, 1, 1, 1.0, true], "2": [0, 2, 1, 1.0, true],
		"3": [0, 3, 1, 1.0, true], "4": [0, 4, 1, 1.0, true], "5": [0, 5, 1, 1.0, true],
		"6": [0, 6, 1, 1.0, true], "7": [0, 7, 1, 1.0, true], "8": [0, 8, 1, 1.0, true],
		"9": [0, 9, 1, 1.0, true], "+": [0, 10, 1, 1.0, true], "×": [0, 11, 1, 1.0, true],
		"-": [0, 12, 1, 1.0, true],
	}},
}


static func frame_texture(sheet: String, anim: String, frame := 0) -> AtlasTexture:
	var def: Dictionary = SHEETS[sheet]
	var anim_def: Array = def["anims"][anim]
	var atlas := AtlasTexture.new()
	atlas.atlas = def["texture"]
	atlas.region = Rect2((int(anim_def[1]) + frame) * int(def["w"]), int(anim_def[0]) * int(def["h"]), int(def["w"]), int(def["h"]))
	return atlas


static func apply(sprite: SheetAnim, sheet: String, anim: String) -> void:
	var def: Dictionary = SHEETS[sheet]
	var anim_def: Array = def["anims"][anim]
	sprite.texture = def["texture"]
	sprite.hframes = sprite.texture.get_width() / int(def["w"])
	sprite.vframes = sprite.texture.get_height() / int(def["h"])
	sprite.first = Vector2i(int(anim_def[1]), int(anim_def[0]))
	sprite.count = int(anim_def[2])
	sprite.fps = float(anim_def[3])
	sprite.loop = bool(anim_def[4])
	sprite.anim = anim
	sprite.elapsed = 0.0
	sprite.playing = sprite.count > 1
	sprite.frame_coords = sprite.first


static var badges := {}


static func badge(multiplier: int) -> AtlasTexture:
	var anim := "x2"
	if multiplier >= 5:
		anim = "x5"
	elif multiplier >= 3:
		anim = "x3"
	if not badges.has(anim):
		badges[anim] = frame_texture("ui", anim)
	return badges[anim]
