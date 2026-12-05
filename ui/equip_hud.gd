extends VBoxContainer
## One player's weapon / spell slot, on the right side of that player's screen half.
## The slot shows the weapon as a picture: Kaya's Stone Fist (a stone boxing glove, page 5) or
## Lira's Light Spell (a staff with a glowing crystal, page 6). A dark silhouette until it is learned,
## faded while unequipped. Under the slot: the name, the state, and the controller buttons.
## main.gd creates one per player and sets `player`.
# shortcut: icons drawn for the jam (ui/icons/); Murat's designs can replace the PNGs as they are.

const GOLD := Color("#e8b04a")
const CYAN := Color("#7fe6f7")
const CREAM := Color("#f4e9d2")
const MUTED := Color("#a89bb8")
const ICONS := {
	"punch": preload("res://ui/icons/stone_fist.png"),
	"bolt": preload("res://ui/icons/light_staff.png"),
}
const SLOT_SIZE := 112

var player: Node3D
var _slot: PanelContainer
var _icon: TextureRect
var _name: Label
var _power: Label
var _state: Label
var _hints: HBoxContainer
var _l2_label: Label
var _box: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 4)
	_box = StyleBoxFlat.new()
	_box.bg_color = Color(0.06, 0.045, 0.11, 0.82)
	_box.set_border_width_all(3)
	_box.set_corner_radius_all(14)
	_box.set_content_margin_all(8)
	_slot = PanelContainer.new()
	_slot.add_theme_stylebox_override("panel", _box)
	_slot.size_flags_horizontal = Control.SIZE_SHRINK_END
	add_child(_slot)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_slot.add_child(_icon)
	_name = _label(16, MUTED)
	_power = _label(24, CREAM)
	_state = _label(16, MUTED)
	_hints = HBoxContainer.new()
	_hints.alignment = BoxContainer.ALIGNMENT_END
	_hints.add_theme_constant_override("separation", 4)
	add_child(_hints)
	_l2_label = _hint(preload("res://ui/icons/btn_l2.png"), "attack")
	_hint(preload("res://ui/icons/btn_dpad_right.png"), "equip_toggle")


func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	var kaya: bool = player.can_push_heavy
	var accent := GOLD if kaya else CYAN
	var learned: bool = player.ability != ""
	_icon.texture = ICONS["punch" if kaya else "bolt"]
	_name.text = "Kaya" if kaya else "Lira"
	# L2 always attacks: the page power when equipped, the basic attack otherwise
	_l2_label.text = Settings.t("use" if learned and player.equipped else "attack")
	for i in [2, 3]:
		_hints.get_child(i).visible = learned   # equip / unequip only once there is something to equip
	if not learned:
		_icon.modulate = Color(0, 0, 0, 0.75)   # silhouette: not learned yet
		_power.text = Settings.t("slot_empty")
		_power.add_theme_color_override("font_color", MUTED)
		_state.text = Settings.t("slot_locked_kaya" if kaya else "slot_locked_lira")
		_box.border_color = Color(1, 1, 1, 0.12)
		_box.shadow_size = 0
		return
	_power.text = Settings.t(player.ability)
	_state.text = Settings.t("slot_equipped" if player.equipped else "slot_unequipped")
	_power.add_theme_color_override("font_color", accent if player.equipped else MUTED)
	_icon.modulate = Color.WHITE if player.equipped else Color(1, 1, 1, 0.35)
	_box.border_color = accent if player.equipped else Color(1, 1, 1, 0.2)
	_box.shadow_color = Color(accent, 0.45)
	_box.shadow_size = 10 if player.equipped else 0


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	add_child(l)
	return l


## One controller button picture with what it does, e.g. [L2] Use.
func _hint(icon: Texture2D, text_key: String) -> Label:
	var pic := TextureRect.new()
	pic.texture = icon
	pic.custom_minimum_size = Vector2(36, 36)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hints.add_child(pic)
	var l := Label.new()
	l.text = Settings.t(text_key)
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", CREAM)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	_hints.add_child(l)
	return l
