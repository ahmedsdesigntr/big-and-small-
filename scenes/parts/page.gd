extends Area3D
## A torn page of the book: a player next to it presses Square (use) to take it.
## Tells the game (group "hud") which page it was; the game shows the old man's line.
## revealed_by: a cracked piece (e.g. the iron box) that hides the page until it is smashed.

signal taken

@export var number := 1
@export_multiline var text := ""
@export_multiline var text_en := ""   ## the same page in English (menu language); empty = the Turkish text
@export var revealed_by: NodePath

var is_taken := false
var _t := 0.0
@onready var _paper: Sprite3D = $Paper


## The page's text in the menu's language.
func shown_text() -> String:
	return text_en if Settings.language == "en" and text_en != "" else text


func _ready() -> void:
	add_to_group("usable")
	_show_piece()
	if not revealed_by.is_empty():
		hide()
		get_node(revealed_by).smashed.connect(show)


## The pickup is the parchment piece this page gives (main.gd picks the piece per game), cut out of its sheet.
func _show_piece() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null or not hud.has_method("piece_for"):
		return
	var tex: Texture2D = load("res://ui/parchment/piece_%d.png" % hud.piece_for(number))
	_paper.texture = tex
	_paper.region_enabled = true
	_paper.region_rect = Rect2(tex.get_image().get_used_rect()).grow(4.0)


func _process(delta: float) -> void:
	_t += delta
	_paper.position.y = 0.9 + 0.08 * sin(_t * 2.0)       # a gentle float


func try_use(player: Node3D) -> void:
	if is_taken or not visible or not overlaps_body(player):
		return
	is_taken = true
	if player.has_method("play_press"):
		player.play_press()
	hide()
	set_deferred("monitoring", false)
	get_tree().call_group("hud", "page_found", number, shown_text())
	taken.emit()
