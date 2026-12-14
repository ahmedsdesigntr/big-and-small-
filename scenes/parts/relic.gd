extends Area3D
## A hidden keepsake of Mavren's, one in every room but the ballroom: a small thing from the years when giants and
## fairies lived together, off the path. Taken with Square (use) by either player; it stays found for good
## (scripts/stars.gd), so a found one is not there the next time. main.gd puts it in the room it loads.

const STARS := preload("res://scripts/stars.gd")
const MODELS := "res://art/environment/polyhaven/models/%s/%s_1k.gltf"
const SIZE := 0.55               ## metres: every keepsake is shown this big
## room -> [where, model, [name and memory TR], [EN]]
const ALL := {
	0: [Vector3(12, 0, 10), "vintage_suitcase", ["Küçük bavul", "Mavren bir zamanlar bir devle yolculuğa çıkmıştı. Bavulda iki kişilik yer var: biri kocaman, biri minicik."],
		["The little suitcase", "Mavren once set out on a journey with a giant. There is room for two in it: one huge, one tiny."]],
	1: [Vector3(-8.2, 7.0, -5.4), "standing_picture_frame_01", ["Çerçeve", "Resim solmuş. Yine de görünüyor: bir devin omzunda oturan bir peri, ikisi de gülüyor."],
		["The picture frame", "The picture has faded. It still shows: a fairy sitting on a giant's shoulder, both of them laughing."]],
	2: [Vector3(-11.0, 8.0, -7.0), "wooden_lantern_01", ["Bahçe feneri", "Barış zamanında devler bu fenerleri yakardı ki periler geceleyin eve dönebilsin."],
		["The garden lantern", "In the years of peace the giants lit these so the fairies could find their way home at night."]],
	3: [Vector3(20.6, 0, -6.6), "planter_pot_clay", ["İsimli saksı", "Dibine iki isim kazınmış. Biri koca harflerle, biri büyüteçle okunacak kadar küçük."],
		["The pot with the names", "Two names are scratched into the bottom. One in great letters, one so small it needs a glass."]],
	4: [Vector3(5.9, 0, -8.6), "brass_goblets", ["İki kadeh", "Mavren bu kadehleri barış şöleni için yaptırmıştı. Şölen hiç kurulmadı."],
		["Two goblets", "Mavren had these made for the feast of peace. The feast was never held."]],
	5: [Vector3(9.1, 0, 5.8), "mantel_clock_01", ["Durmuş saat", "Mavren'in İblis'e kapıyı açtığı anı gösteriyor. Bir daha kurmadı."],
		["The stopped clock", "It shows the moment Mavren opened the door to the Demon. He never wound it again."]],
	7: [Vector3(12.6, 0, 2.8), "seadogs_compass", ["Pusula", "İğnesi kuzeyi göstermiyor. Kim tutarsa, arkadaşının olduğu yeri gösteriyor."],
		["The compass", "Its needle does not point north. It points to the friend of whoever holds it."]],
	8: [Vector3(1.7, 6.5, -9.2), "vintage_oil_lamp", ["Saatçinin lambası", "Kuleyi bir dev ile bir peri birlikte kurdu: o çarkları taşıdı, o da aralarına girip yağladı."],
		["The clockmaker's lamp", "A giant and a fairy built this tower together: one carried the gears, the other crept between them with the oil."]],
}

var room_index := 0
var is_taken := false
var _model: Node3D
var _t := 0.0


## The keepsake of this room, or null (none here, or found before).
static func of(index: int) -> Node3D:
	if not ALL.has(index) or STARS.has_relic(index):
		return null
	var r: Node3D = load("res://scenes/parts/relic.gd").new()
	r.name = "Relic"
	r.room_index = index
	r.position = ALL[index][0]
	return r


func _ready() -> void:
	add_to_group("usable")
	var zone := CollisionShape3D.new()
	zone.shape = SphereShape3D.new()
	zone.shape.radius = 1.6
	add_child(zone)
	var id: String = ALL[room_index][1]
	_model = load(MODELS % [id, id]).instantiate()
	add_child(_model)
	var box := AABB()
	var first := true
	for m: VisualInstance3D in _model.find_children("*", "VisualInstance3D", true, false):
		var b: AABB = _model.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	_model.scale = Vector3.ONE * SIZE / maxf(box.size.x, maxf(box.size.y, box.size.z))
	var light := OmniLight3D.new()
	light.light_color = Color("#7fe6f7")
	light.light_energy = 0.8
	light.omni_range = 1.8
	light.position.y = 0.5
	add_child(light)


func _process(delta: float) -> void:
	_t += delta
	_model.rotation.y = _t * 0.7
	_model.position.y = 0.2 + 0.05 * sin(_t * 1.7)


func try_use(player: Node3D) -> void:
	if is_taken or not overlaps_body(player):
		return
	is_taken = true
	player.play_press()
	STARS.found(room_index)
	hide()
	Sound.play("clue_pickup")
	get_tree().call_group("hud", "relic_found", "\n".join(ALL[room_index][3 if Settings.language == "en" else 2]))
