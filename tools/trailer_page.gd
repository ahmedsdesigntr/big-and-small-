extends "res://scenes/story/page_cinematic.gd"
## The trailer's opening page (tools/record_trailer.gd, shot "page"): page 1's cinematic (paper, burning ink,
## embers, sounds, camera) with two new drawings and the trailer narrator's Turkish lines instead of Mavren's.
##   cell 0: the war of giants and fairies   "Devlerle periler arasındaki savaş… zamanın başlangıcından beri sürüyor."
##   cell 1: a horned shadow holding them both on strings   "Yoksa… öyle mi?"
## The narration plays here so the writing follows it; record_trailer.gd sets the paths before adding it.

var art_dir := ""      ## war.png and strings.png (ink on transparent, like scenes/story/art)
var vo_path := ""      ## the narrator's take (mp3); line times below are seconds into it
const LINE_1 := [0.33, 4.88]
const LINE_2 := [6.27, 7.84]
const VO_START := 0.6  ## seconds into the page when the narrator starts
const TEXT_1 := "Devlerle periler arasındaki savaş… zamanın başlangıcından beri [color=%s]sürüyor.[/color]"
const TEXT_2 := "[color=%s]Yoksa… öyle mi?[/color]"


func _build_page() -> void:
	super()
	_cells[0].ink.texture = _png("war.png")
	_cells[1].ink.texture = _png("strings.png")
	for child in _page.get_children():
		if child is Label:
			if child.text.begins_with("Sayfa"):
				child.text = "Efsane"
			else:
				child.text = "Mavren'in günlüğünden yırtılmış bir sayfa."


func _png(file: String) -> Texture2D:
	return ImageTexture.create_from_image(Image.load_from_file(art_dir.path_join(file)))


func _run() -> void:
	_view(0, 1.08, 0.0)
	_fade_to(0.0, 0.5)
	_ink_in(_cells[0].ink, 1.0)
	_fx.embers.emitting = true
	_sfx("intro_war", -12.0)
	_view(0, 1.0, 5.5)
	_focus(0, Vector2(0.5, 0.5), 1.08, 6.0)
	if await _wait(VO_START):
		return
	var mp3 := AudioStreamMP3.new()
	mp3.data = FileAccess.get_file_as_bytes(vo_path)
	_voice.stream = mp3
	_voice.volume_db = 4.0
	_voice.play()
	if await _wait(LINE_1[0]):
		return
	_write_text(TEXT_1 % GOLD, 0, LINE_1[1] - LINE_1[0])
	if await _wait(LINE_1[1] - LINE_1[0] + 0.15):
		return
	# "…Yoksa": the war burns away, the shadow behind it comes out of the dark
	_flash(Color(1, 0.97, 0.9), 0.85, 0.5)
	_shake(0.45, 24.0)
	_sfx("intro_burn", -5.0)
	_ink_out(_cells[0].ink, 0.5)
	_fx.embers.emitting = false
	if await _wait(0.35):
		return
	_view(1, 1.0, 0.8)
	_sfx("story_dark", -3.0)
	_tint(Color(0.62, 0.6, 0.78), 1.0)
	_vignette_to(1.0, 1.2)
	_ink_in(_cells[1].ink, 1.0)
	_fx.ash.emitting = true
	_focus(1, Vector2(0.5, 0.3), 1.5, 3.5)
	if await _wait(LINE_2[0] - LINE_1[1] - 0.5):
		return
	_write_text(TEXT_2 % RED, 1, LINE_2[1] - LINE_2[0])
	if await _wait(LINE_2[1] - LINE_2[0] + 0.9):
		return
	_voice.stop()   # the rest of the take plays over the trailer's gameplay
	print("RECORD: page done")
	_finish()


## Like _write, with words given here instead of from LINES.
func _write_text(words: String, cell: int, seconds: float) -> void:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.custom_minimum_size.x = TEXT.size.x
	label.text = words
	label.add_theme_font_override("normal_font", _font(560))
	label.add_theme_font_size_override("normal_font_size", 46)
	label.add_theme_color_override("default_color", Color(0.22, 0.12, 0.04, 0.95))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible_ratio = 0.0
	_cells[cell].text.add_child(label)
	create_tween().tween_property(label, "visible_ratio", 1.0, seconds * 0.9)
