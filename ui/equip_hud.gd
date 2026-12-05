extends PanelContainer
## One player's weapon / spell slot, on the right side of that player's screen half.
## Shows the power learned from pages 5 / 6 (Kaya: Stone Fist, Lira: Light Spell), whether it is
## equipped, and the buttons. main.gd creates one per player and sets `player`.
# shortcut: a plain card with text; Murat's slot and spell icons replace the look.

const GOLD := Color("#e8b04a")
const CYAN := Color("#7fe6f7")
const CREAM := Color("#f4e9d2")
const MUTED := Color("#a89bb8")

var player: Node3D
var _name: Label
var _power: Label
var _state: Label
var _hint: Label
var _box: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = StyleBoxFlat.new()
	_box.bg_color = Color(0.06, 0.045, 0.11, 0.78)
	_box.set_border_width_all(2)
	_box.set_corner_radius_all(10)
	_box.set_content_margin_all(10)
	add_theme_stylebox_override("panel", _box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	add_child(col)
	_name = _label(col, 18, MUTED)
	_power = _label(col, 24, CREAM)
	_state = _label(col, 16, MUTED)
	_hint = _label(col, 14, MUTED)
	custom_minimum_size = Vector2(250, 0)


func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	var kaya: bool = player.can_push_heavy
	var accent := GOLD if kaya else CYAN
	_name.text = ("Kaya" if kaya else "Lira") + " · " + Settings.t("slot_title")
	if player.ability == "":
		_power.text = Settings.t("slot_empty")
		_power.add_theme_color_override("font_color", MUTED)
		_state.text = Settings.t("slot_locked_kaya" if kaya else "slot_locked_lira")
		_hint.text = ""
		_box.border_color = Color(1, 1, 1, 0.12)
		return
	_power.text = Settings.t(player.ability)
	_power.add_theme_color_override("font_color", accent if player.equipped else MUTED)
	_state.text = Settings.t("slot_equipped" if player.equipped else "slot_unequipped")
	_hint.text = Settings.t("slot_hint")
	_box.border_color = accent if player.equipped else Color(1, 1, 1, 0.2)


func _label(parent: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l
