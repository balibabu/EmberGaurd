class_name PauseMenu
extends CanvasLayer

signal resume_pressed
signal restart_pressed
signal menu_pressed

@onready var resume_button: Button = $Root/Center/Panel/VBox/Resume
@onready var restart_button: Button = $Root/Center/Panel/VBox/Restart
@onready var menu_button: Button = $Root/Center/Panel/VBox/Menu


func _ready() -> void:
	UiTheme.apply($Root)
	Audio.attach_clicks($Root)


func _on_resume_pressed() -> void:
	resume_pressed.emit()


func _on_restart_pressed() -> void:
	restart_pressed.emit()


func _on_menu_pressed() -> void:
	menu_pressed.emit()
