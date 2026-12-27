class_name PauseMenu
extends CanvasLayer

signal resume_pressed
signal restart_pressed
signal menu_pressed
signal how_to_pressed

@onready var root: Control = $Root
@onready var resume_button: TextureButton = $Root/Panel/Buttons/Resume
@onready var restart_button: TextureButton = $Root/Panel/Buttons/Restart
@onready var menu_button: TextureButton = $Root/Panel/Buttons/Menu
@onready var how_to_button: Button = $Root/Panel/HowTo


func _ready() -> void:
	UiTheme.apply(root)
	Audio.attach_clicks(root)
	UiTheme.icon_button(resume_button, "play", 56.0)
	UiTheme.icon_button(restart_button, "restart", 56.0)
	UiTheme.icon_button(menu_button, "home", 56.0)
	resume_button.pressed.connect(func() -> void: resume_pressed.emit())
	restart_button.pressed.connect(func() -> void: restart_pressed.emit())
	menu_button.pressed.connect(func() -> void: menu_pressed.emit())
	how_to_button.pressed.connect(func() -> void: how_to_pressed.emit())
