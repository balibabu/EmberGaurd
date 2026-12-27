extends Node

const PATH := "user://emberguard.cfg"

var best_score := 0
var muted := false
var path := PATH


func _ready() -> void:
	load_data()


func load_data() -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	best_score = int(config.get_value("scores", "best", 0))
	muted = bool(config.get_value("audio", "muted", false))


func save_data() -> void:
	var config := ConfigFile.new()
	config.set_value("scores", "best", best_score)
	config.set_value("audio", "muted", muted)
	config.save(path)


func submit_score(score: int) -> bool:
	if score <= best_score:
		return false
	best_score = score
	save_data()
	return true


func set_muted(value: bool) -> void:
	if muted == value:
		return
	muted = value
	save_data()
