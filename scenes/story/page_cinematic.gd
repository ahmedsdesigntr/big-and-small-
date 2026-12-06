extends Node
## A story page cinematic (pages 1-4), in the style of the intro's old page: the torn page lies on a dark table,
## its ink drawings burn in while Mavren reads it, with sounds, light rays, embers, ash, rose petals and shakes.
## main.gd starts one when a player picks up page 1-4; the game stays paused until it ends.
##   1 Peace: the war "since the beginning of time" is a lie; giants and fairies shared everything; a shadow envied it.
##   2 The Mages: born from that love, stronger than both; the shadow feared them.
##   3 Betrayal: the Giant King and the Fairy Queen killed by a hand that was neither; war; the Mages hunted; it laughed.
##   4 The Demon: Mavren appears as a figure of light and speaks to them at once (who he is, why them) while his
##     memories appear around him in light; the Demon's name flares up in red light behind him. Then the old scroll:
##     the two legendary weapons and the choice. Then two doors rise in the garden (scenes/story/story_doors.gd).
## Kept short: Mavren's lines follow each other with no pauses, the camera and effects move under them.
## Emits finished. Skip: Options / Esc / Enter / Cross.
## Voices: audio/voice/pages (Mavren, Turkish), art: scenes/story/art, page words follow Settings.language.

signal finished

const VOICE := "res://audio/voice/pages/%s.ogg"
const ART := "res://scenes/story/art/ink_%s.png"
const INTRO_ART := "res://scenes/intro/art/"
const SFX := "res://audio/sfx/%s.ogg"
const MUSIC := "res://audio/music/%s.mp3"
const FONT := "res://ui/fonts/EBGaramond.ttf"
## A page with a finished video plays it full screen instead of its drawn scene (Godot plays Ogg Theora:
## convert with  ffmpeg -i in.mp4 -c:v libtheora -q:v 9 -c:a libvorbis -q:a 6 out.ogv). The drawn scene
## stays below as a fallback; delete a line here to go back to it.
const VIDEOS := {4: "res://scenes/story/page4.ogv"}
const CELL := Vector2(1440, 810)       ## one cell of the page fills the screen (1920 x 1080 at zoom 1)
const FRAME := Rect2(90, 160, 600, 600)   ## where a cell's drawing sits (square, clipped: it can zoom inside)
const TEXT := Rect2(750, 175, 610, 580)   ## where a cell's words are written
const RED := "#8b1a10"
const GOLD := "#8a5a00"

## Per page: title, caption (what the found page shows) and its drawings, one per cell, left to right.
const PAGES := {
	1: {"title": ["Barış", "Peace"],
		"caption": ["Bir aile portresi: bir dev, bir peri ve küçük kanatlı bir çocuk. İmza: Mavren.",
				"A family portrait: a giant, a fairy and a little winged child. Signed: Mavren."],
		"cells": ["battle", "family"]},
	2: {"title": ["Büyücüler", "The Mages"],
		"caption": ["Bir tarih kitabı; bir sayfası pençeyle yırtılmış.", "A history book; one page torn by a claw."],
		"cells": ["mages"]},
	3: {"title": ["İhanet", "Betrayal"],
		"caption": ["Eski resmin arkasında: yere düşmüş iki taçlı figür ve aralarında boynuzlu bir gölge.",
				"Behind the old painting: two fallen crowned figures and a horned shadow between them."],
		"cells": ["kings", "battle"]},
	4: {"title": ["İblis", "The Demon"],
		"caption": ["Güllerin altında iki mezar: Mavren'in anne babası, bir dev ve bir peri.",
				"Two graves under the roses: Mavren's parents, a giant and a fairy."],
		"cells": ["graves", "demon", "scrolls"]},
	5: {"title": ["Çelik Eldivenler", "Steel Gloves"],
		"caption": ["Dev Kralı'nın mührüyle kapalı gizli bir parşömen.", "A secret scroll sealed with the Giant King's seal."],
		"cells": ["fists"]},
}
## Mavren's lines [Turkish, English] (bbcode: the words that matter in red or gold).
const LINES := {
	"S1_A": ["Size bu savaşın zamanın başından beri sürdüğünü söylediler. [color=%s]Yalan.[/color]" % RED,
			"They told you this war has raged since the beginning of time. [color=%s]It is a lie.[/color]" % RED],
	"S1_B": ["Bir zamanlar devler ve periler yan yana yaşardı. Ormanlarını, şarkılarını, evlerini… hatta [color=%s]kalplerini[/color] paylaştılar." % GOLD,
			"Once, giants and fairies lived side by side. They shared their forests, their songs, their homes… even their [color=%s]hearts[/color]." % GOLD],
	"S1_C": ["Ama karanlıkta biri… bu barışı [color=%s]kıskanıyordu[/color]." % RED,
			"But someone in the dark… [color=%s]envied[/color] this peace." % RED],
	"S2_A": ["Onların sevgisinden [color=%s]Büyücüler[/color] doğdu. Ne dev, ne peri… büyüleri ikisinden de güçlü." % GOLD,
			"From their love the [color=%s]Mages[/color] were born. Neither giant nor fairy… their magic stronger than both." % GOLD],
	"S2_B": ["Karanlıktaki gölge onlardan [color=%s]korktu[/color]. Çünkü iki ırkın birleşen gücü… onu yok edebilirdi." % RED,
			"The shadow in the dark [color=%s]feared[/color] them. For the joined power of the two races… could destroy it." % RED],
	"S3_A": ["Bir gece Dev Kralı ve Peri Kraliçesi ölü bulundu. Onları öldüren el… [color=%s]ne dev ne periydi[/color]." % RED,
			"One night the Giant King and the Fairy Queen were found dead. The hand that killed them… [color=%s]was neither giant nor fairy[/color]." % RED],
	"S3_B": ["Ama her ırk diğerini suçladı… ve [color=%s]savaş[/color] başladı." % RED,
			"But each race blamed the other… and the [color=%s]war[/color] began." % RED],
	"S3_C": ["İki tarafın arasında kalan Büyücüler, hiçbiri kalmayana dek avlandı. Ve gölge… [color=%s]güldü[/color]." % RED,
			"The Mages, caught between both sides, were hunted until none were left. And the shadow… [color=%s]laughed[/color]." % RED],
	"S4_A": ["Gölgenin adı… [color=%s]İblis[/color]. Kralları o öldürdü, mektuplarını o taklit etti, savaşı o başlattı ve nefretle beslendi." % RED,
			"The shadow's name… is [color=%s]the Demon[/color]. He killed the kings, forged their letters, started the war and fed on the hatred." % RED],
	"S4_B": ["Ben Mavren'im, [color=%s]son Büyücü[/color]. Annem bir periydi, babam bir dev. Sizi buraya, birbirinizden en çok nefret ettiğiniz için getirdim. Siz yan yana durabilirseniz, halklarınız da durabilir." % GOLD,
			"I am Mavren, [color=%s]the last Mage[/color]. My mother was a fairy, my father a giant. I brought you here because you hated each other the most. If you two can stand side by side, so can your peoples." % GOLD],
	"S4_C": ["Eski Dev Kralı'nın [color=%s]çelik eldivenlerini[/color] ve Peri Kraliçesi'nin [color=%s]ışık asasını[/color], kralların mühürleriyle iki gizli parşömene sakladım: biri demir galeride, biri çalışma odamda." % [GOLD, GOLD],
			"I hid the old Giant King's [color=%s]steel gloves[/color] and the Fairy Queen's [color=%s]light wand[/color] in two secret scrolls, sealed with the kings' seals: one in the iron gallery, one in my study." % [GOLD, GOLD]],
	"S4_D": ["İblis balo salonunda sizi bekliyor. Kendinize güveniyorsanız hemen gidin… yoksa önce efsanevi silahları bulun. [color=%s]Seçim sizin.[/color]" % RED,
			"The Demon waits for you in the ballroom. If you trust yourselves, go now… or first find the legendary weapons. [color=%s]The choice is yours.[/color]" % RED],
	"S5_A": ["Bir devin gururu… [color=%s]yumruklarıdır[/color]." % RED,
			"A giant's pride… [color=%s]is his fists[/color]." % RED],
}
## Ink appears with a ragged edge sweeping left to right, glowing like hot embers as it is drawn
## (and burns away the same way when progress goes back to 0).
const INK_SHADER := """
shader_type canvas_item;
uniform float progress = 0.0;
uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float n = texture(noise_tex, UV * 1.7).r;
	float edge = UV.x * 0.55 + n * 0.45;
	float p = progress * 1.12;
	float shown = smoothstep(edge - 0.06, edge, p);
	float hot = smoothstep(edge - 0.12, edge - 0.02, p) * (1.0 - smoothstep(edge - 0.02, edge + 0.04, p - 0.1));
	vec3 col = mix(c.rgb, vec3(1.0, 0.45, 0.08), clamp(hot * (1.0 - progress) * 1.4, 0.0, 1.0));
	COLOR = vec4(col, c.a * shown);
}
"""

## Page 4's light scene: an ink drawing shown as lines of light (added onto the dark), with a soft glow,
## forming out of sparks (progress 0 -> 1) and gently shimmering.
const LIGHT_SHADER := """
shader_type canvas_item;
render_mode blend_add;
uniform vec4 tint : source_color = vec4(0.6, 0.85, 1.0, 1.0);
uniform float progress = 0.0;
uniform float strength = 1.0;
uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	float a = texture(TEXTURE, UV).a;
	float g = 0.0;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.785;
		g += texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * 0.006).a;
	}
	g /= 8.0;
	float n = texture(noise_tex, UV * 2.0 + vec2(TIME * 0.03)).r;
	float p = progress * 1.15;
	float shown = smoothstep(n - 0.12, n, p);
	float spark = shown * (1.0 - smoothstep(n, n + 0.1, p - 0.06));
	float shimmer = 0.88 + 0.12 * sin(TIME * 5.0 + UV.y * 24.0);
	float lines = max(a - g * 0.8, 0.0) * 3.2;               // the edges of the strokes, not the shaded areas
	vec3 col = tint.rgb * (lines + a * 0.22 + g * 0.3) * shimmer + vec3(1.0) * spark * (a + g) * 1.2;
	COLOR = vec4(col * shown * strength, 1.0);
}
"""

## The page burns away from its edges: black where burned, a glowing band at the fire's edge.
const BURN_SHADER := """
shader_type canvas_item;
uniform float progress = 0.0;
uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	vec2 uv = SCREEN_UV;
	float n = texture(noise_tex, uv * vec2(2.4, 1.35)).r;
	float d = min(min(uv.x, 1.0 - uv.x) * 1.6, min(uv.y, 1.0 - uv.y));
	float v = d * 1.6 + n * 0.55;
	float burned = 1.0 - smoothstep(progress - 0.015, progress, v);
	float band = smoothstep(progress - 0.0, progress + 0.05, v) * (1.0 - smoothstep(progress + 0.05, progress + 0.11, v));
	vec3 fire = mix(vec3(1.0, 0.25, 0.02), vec3(1.0, 0.85, 0.35), band);
	COLOR = vec4(mix(fire * band * 2.2, vec3(0.0), burned), max(burned, band));
}
"""

@export var number := 1
@export var hold_black := false   ## true: ends on black (a room scene follows, scenes/story/page_reaction.gd)

var _done := false
var _ui: CanvasLayer
var _fade: ColorRect
var _rig: Control             ## shaken; holds the page and everything drawn over it
var _page: Control
var _cells: Array[Dictionary] = []   ## per cell: frame, ink, text box, rays
var _vignette: TextureRect
var _fx := {}                 ## particles: embers, ash, motes, petals
var _burn: ColorRect
var _voice: AudioStreamPlayer
var _music: AudioStreamPlayer
var _loop: AudioStreamPlayer
var _page_tween: Tween
var _shake_tween: Tween
var _video: VideoStreamPlayer   ## the page's video (VIDEOS), if it has one
var _noise: NoiseTexture2D
var _ink_shader: Shader
var _light: Control           ## page 4's light scene, over the page until the weapons
var _light_shader: Shader
var _light_words: RichTextLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # runs while the game is paused under it
	_noise = _noise_tex(0.02)
	_ink_shader = Shader.new()
	_ink_shader.code = INK_SHADER
	_build_audio()
	_build_ui()
	_run()


func _run() -> void:
	if VIDEOS.has(number) and ResourceLoader.exists(VIDEOS[number]):
		await _play_video(VIDEOS[number])
		_finish()
		return
	match number:
		1: await _page_1()
		2: await _page_2()
		3: await _page_3()
		5: await _page_5()
		_: await _page_4()
	if _done:
		return
	await _burn_away()
	_finish()


## Ends the cinematic at once (tests).
func end(_which := "") -> void:
	_finish()


# ---------------------------------------------------------------- the four pages

## Peace: the war of the intro was a lie. The battle drawing burns away, the family appears, then the shadow.
## Kept tight: the lines follow each other with no pauses, the camera moves under them.
func _page_1() -> void:
	_music_play("short_emotional", -14.0)
	_view(0, 1.06, 0.0)
	_fade_to(0.0, 0.5)
	_ink_in(_cells[0].ink, 0.8)
	_fx.embers.emitting = true
	_sfx("intro_war", -14.0)
	_view(0, 1.0, 4.0)
	var lie := _speak("S1_A", 0)
	if await _wait(4.0):                      # "…Yalan."
		return
	_flash(Color(1, 0.97, 0.9), 0.85, 0.5)
	_shake(0.4, 22.0)
	_sfx("intro_burn", -6.0)
	_ink_out(_cells[0].ink, 0.5)
	_fx.embers.emitting = false
	if await _wait(lie - 4.0 + 0.1):
		return
	_view(1, 1.0, 0.9)
	_tint(Color(1.08, 1.0, 0.86), 1.0)
	_vignette_to(0.35, 1.0)
	_ink_in(_cells[1].ink, 1.1)
	_fx.motes.emitting = true
	_focus(1, Vector2(0.45, 0.55), 1.12, 8.0)
	var love := _speak("S1_B", 1)
	if await _wait(love - 0.6):
		return
	_sfx("story_dark", -4.0)              # warm chimes that turn into a growl in the dark
	_fx.motes.emitting = false
	_fx.ash.emitting = true
	_tint(Color(0.62, 0.6, 0.78), 1.2)
	_vignette_to(1.0, 1.2)
	_focus(1, Vector2(0.86, 0.3), 2.3, 3.0)   # the horned shadow between the trees
	if await _wait(0.7):
		return
	if await _say("S1_C", 1, 0.3):
		return


## The Mages: a burst of light, then the shadow watching them. Kept tight like page 1.
func _page_2() -> void:
	_music_play("short_emotional", -14.0)
	_view(0, 1.08, 0.0)
	_fade_to(0.0, 0.4)
	_sfx("story_magic", -3.0)
	_flash(Color(1.0, 0.9, 0.55), 0.8, 0.8)
	_rays(0, true)
	_ink_in(_cells[0].ink, 1.0)
	_fx.motes.emitting = true
	_tint(Color(1.1, 1.03, 0.85), 0.8)
	_view(0, 1.0, 5.0)
	_focus(0, Vector2(0.5, 0.4), 1.15, 6.0)
	if await _wait(0.2):
		return
	var born := _speak("S2_A", 0)
	if await _wait(born - 0.3):
		return
	_rays(0, false)                            # the light dies; something watches from the dark
	_fx.motes.emitting = false
	_fx.ash.emitting = true
	_sfx("intro_whisper", -5.0)
	_tint(Color(0.85, 0.62, 0.62), 0.9)
	_vignette_to(1.0, 0.9)
	_focus(0, Vector2(0.86, 0.45), 2.4, 2.5)   # the demon crouching behind the Mages
	if await _wait(0.4):
		return
	if await _say("S2_B", 0, 0.3):
		return


## Betrayal: thunder and falling crowns, whispers of blame, the war, then the shadow laughs. Kept tight like page 1.
func _page_3() -> void:
	_music_play("dark_melodic", -15.0)
	_view(0, 1.1, 0.0)
	_fade_to(0.0, 0.25)
	_sfx("story_crowns", -2.0)
	_flash(Color.WHITE, 0.95, 0.35)
	_shake(0.6, 24.0)
	_ink_in(_cells[0].ink, 0.8)
	_view(0, 1.0, 2.5)
	if await _wait(0.3):
		return
	_flash(Color(0.75, 0.1, 0.05), 0.45, 0.7)
	_vignette_to(0.8, 0.8)
	var kings := _speak("S3_A", 0)
	if await _wait(kings + 0.1):
		return
	_sfx("intro_whisper", -4.0)               # each race blames the other
	_tint(Color(0.8, 0.74, 0.8), 0.8)
	var blame := _speak("S3_B", 1)            # written where the war is drawn
	if await _wait(2.75):                     # "…ve savaş başladı"
		return
	_sfx("intro_war", -2.0)
	_flash(Color(0.9, 0.15, 0.05), 0.55, 0.6)
	_shake(0.9, 26.0)
	_view(1, 1.0, 0.7)
	_ink_in(_cells[1].ink, 0.8)
	_fx.embers.emitting = true
	_tint(Color(1.05, 0.85, 0.75), 0.6)
	if await _wait(blame - 2.75 + 0.1):
		return
	var hunted := _speak("S3_C", 1)
	_focus(1, Vector2(0.5, 0.5), 1.25, hunted)
	if await _wait(6.05):                     # "Ve gölge… güldü."
		return
	_fx.embers.emitting = false
	_sfx("story_laugh", -3.0)
	_view(0, 1.0, 0.6)
	_focus(0, Vector2(0.64, 0.35), 2.0, 1.2)   # the horned shadow over the kings
	_tint(Color(0.55, 0.48, 0.55), 0.9)
	_vignette_to(1.0, 0.8)
	_shake(1.0, 8.0)
	if await _wait(hunted - 6.05 + 1.0):
		return


## The Demon: Mavren speaks to them at once (who he is, why them), then the shadow's name, the two legendary
## weapons, and the choice: the Demon and the weapons side by side. Then the doors rise in the garden (story_doors.gd).
func _page_4() -> void:
	_build_light()
	_view(2, 1.0, 0.0)                         # the old page waits under the light, on the weapons
	_fade_to(0.0, 0.6)
	_loop_play("rain_loop", -20.0)
	_music_play("short_emotional", -16.0)
	var gather: CPUParticles2D = _light.get_node("Gather")
	gather.emitting = true                     # sparks of light gather in the dark
	if await _wait(0.7):
		return
	# He appears: a figure of light, and speaks to them at once.
	_sfx("story_magic", -4.0)
	_flash(Color(0.75, 0.88, 1.0), 0.55, 0.7)
	var figure := _light_drawing("mavren", Rect2(610, 130, 700, 700), Color(0.62, 0.84, 1.0), 1.1)
	var bob := create_tween().set_loops(20).set_trans(Tween.TRANS_SINE)
	bob.tween_property(figure, "position:y", 118.0, 1.4)
	bob.tween_property(figure, "position:y", 136.0, 1.4)
	var me := _speak_light("S4_B")
	if await _wait(2.45):                      # "Annem bir periydi, babam bir dev."
		return
	var family := _light_drawing("family", Rect2(70, 210, 560, 560), Color(1.0, 0.82, 0.45), 1.0)
	if await _wait(2.95):                      # "Sizi buraya, birbirinizden en çok nefret ettiğiniz için getirdim."
		return
	var elders := _light_drawing(INTRO_ART + "ink_elders.png", Rect2(1250, 260, 620, 420), Color(0.45, 0.6, 1.0), 1.0)
	if await _wait(4.15):                      # "Siz yan yana durabilirseniz, halklarınız da durabilir."
		return
	_light_fade(elders, 0.0, 0.8)
	_light_fade(family, 0.35, 0.8)
	var peoples := _light_drawing(INTRO_ART + "ink_peoples.png", Rect2(310, 130, 1300, 740), Color(1.0, 0.8, 0.42), 1.4, 0.6)
	_light.move_child(peoples, 2)              # behind him
	_fx.motes.emitting = true
	if await _wait(me - 9.55 + 0.1):
		return
	# The shadow's name: the memories go dark, then the Demon flares up in red light behind him.
	_fx.motes.emitting = false
	_fx.ash.emitting = true
	for m in [family, peoples]:
		_light_fade(m, 0.0, 0.7)
	_light_fade(figure, 0.45, 0.9)
	_vignette_to(1.0, 0.9)
	_loop_play("drone_loop", -12.0)
	var name_line := _speak_light("S4_A")
	if await _wait(2.5):                       # "Gölgenin adı… İblis."
		return
	_sfx("story_roar", 0.0)
	_flash(Color(0.85, 0.08, 0.04), 0.75, 0.9)
	_shake(1.2, 30.0)
	var demon := _light_drawing("demon", Rect2(470, 20, 980, 980), Color(1.0, 0.18, 0.08), 0.6, 0.9)
	_light.move_child(demon, 2)                # behind him
	_fx.ash.emitting = false
	_fx.embers.emitting = true
	_music_play("epic_orchestral", -13.0)
	if await _wait(1.5):                       # "Kralları o öldürdü,"
		return
	var kings := _light_drawing("kings", Rect2(60, 260, 520, 520), Color(1.0, 0.3, 0.15), 0.8)
	if await _wait(2.9):                       # "…savaşı o başlattı ve nefretle beslendi."
		return
	var war := _light_drawing(INTRO_ART + "ink_battle.png", Rect2(1290, 300, 600, 340), Color(1.0, 0.35, 0.12), 0.8)
	if await _wait(name_line - 6.9 + 0.1):
		return
	# To the old scroll: the light fades, the page of the weapons is underneath.
	_fx.embers.emitting = false
	_vignette_to(0.6, 0.6)
	var m1: ShaderMaterial = _cells[1].ink.material
	m1.set_shader_parameter("progress", 1.0)   # the Demon is already drawn on the page (seen again at the end)
	var out := create_tween()
	out.tween_property(_light, "modulate:a", 0.0, 0.6)
	out.tween_callback(_light.hide)
	# The legendary weapons: the steel gloves, the light wand, the two sealed scrolls.
	_fx.embers.emitting = false
	_view(2, 1.0, 0.9)
	_sfx("story_magic", -4.0)
	_flash(Color(1.0, 0.88, 0.5), 0.6, 0.8)
	_rays(2, true)
	_ink_in(_cells[2].ink, 1.0)
	_fx.motes.emitting = true
	_tint(Color(1.1, 1.02, 0.85), 0.8)
	_focus(2, Vector2(0.28, 0.66), 1.7, 1.2)    # the Giant King's steel gloves
	var scrolls := _speak("S4_C", 2)
	if await _wait(2.4):
		return
	_focus(2, Vector2(0.8, 0.25), 1.7, 1.4)     # the Fairy Queen's light wand
	if await _wait(2.6):
		return
	_focus(2, Vector2(0.5, 0.5), 1.0, 1.4)      # the two scrolls, sealed with the kings' seals
	if await _wait(scrolls - 5.0 + 0.1):
		return
	# The choice: the Demon and the weapons side by side, his last words in gold under them.
	_fx.motes.emitting = false
	_view_pair(1, 1.6)
	_rays(1, false)
	_last_words("S4_D")
	var choice_line := _speak("S4_D", -1)
	if await _wait(2.3):                      # "…hemen gidin": the Demon's side flares
		return
	_flare(1, Color(1.0, 0.25, 0.12))
	_sfx("story_roar", -16.0)
	if await _wait(2.1):                      # "…efsanevi silahları bulun": the weapons' side flares
		return
	_flare(2, Color(1.0, 0.82, 0.4))
	_sfx("story_magic", -12.0)
	if await _wait(2.75):                     # "Seçim sizin."
		return
	_flare(1, Color(1.0, 0.25, 0.12))
	_flare(2, Color(1.0, 0.82, 0.4))
	if await _wait(choice_line - 7.15 + 0.5):
		return


## Secret scroll 5, the Steel Gloves: the scroll writes the old Giant King's words, then the fists catch fire.
## Kept very short; Kaya then holds the scroll in the room and it turns into the gloves (page_reaction.gd).
func _page_5() -> void:
	_view(0, 1.06, 0.0)
	_fade_to(0.0, 0.4)
	_loop_play("drone_loop", -18.0)
	_view(0, 1.0, 3.6)
	_sfx("story_magic", -8.0)
	if await _wait(0.2):
		return
	var words := _speak("S5_A", 0)
	_ink_in(_cells[0].ink, 1.1)                # the fists, in ink, while he reads
	if await _wait(1.45):                      # "…yumruklarıdır."
		return
	_sfx("intro_burn", -3.0)
	_sfx("ground_slam", -10.0)
	_flash(Color(1.0, 0.5, 0.12), 0.4, 0.35)
	_shake(0.45, 18.0)
	_fx.embers.emitting = true
	_tint(Color(1.04, 0.95, 0.86), 0.5)
	_vignette_to(0.55, 0.6)
	_fire(0)
	_focus(0, Vector2(0.5, 0.5), 1.12, 2.2)
	if await _wait(words - 1.45 + 0.9):
		return


## The drawing in a cell catches fire: its lines glow orange over the ink and flicker.
func _fire(cell: int) -> void:
	var shader := Shader.new()
	shader.code = LIGHT_SHADER
	var ink: TextureRect = _cells[cell].ink
	var fire := TextureRect.new()
	fire.texture = ink.texture
	fire.expand_mode = ink.expand_mode
	fire.stretch_mode = ink.stretch_mode
	fire.size = ink.size
	fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("tint", Color(1.0, 0.42, 0.08))
	m.set_shader_parameter("noise_tex", _noise)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("strength", 0.7)
	fire.material = m
	ink.add_child(fire)                        # zooms with the drawing
	create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, 0.45)
	var flicker := create_tween().set_loops(12).set_trans(Tween.TRANS_SINE)
	flicker.tween_method(func(v: float) -> void: m.set_shader_parameter("strength", v), 0.7, 0.45, 0.12)
	flicker.tween_method(func(v: float) -> void: m.set_shader_parameter("strength", v), 0.45, 0.75, 0.17)


## Page 4: the dark where Mavren appears (over the page, under the vignette and the particles).
func _build_light() -> void:
	_light_shader = Shader.new()
	_light_shader.code = LIGHT_SHADER
	_light = Control.new()
	_light.size = Vector2(1920, 1080)
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rig.add_child(_light)
	_rig.move_child(_light, _rig.get_children().find(_page) + 1)
	var bg := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.07, 0.09, 0.17), Color(0.02, 0.02, 0.05)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.45)
	gt.fill_to = Vector2(1.1, 0.45)
	bg.texture = gt
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = Vector2(1920, 1080)
	_light.add_child(bg)
	var gather := CPUParticles2D.new()
	gather.name = "Gather"
	gather.emitting = false
	gather.one_shot = true
	gather.explosiveness = 0.3
	gather.amount = 140
	gather.lifetime = 1.4
	gather.position = Vector2(960, 470)
	gather.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE   # a circle around him: they fly in
	gather.emission_sphere_radius = 900.0
	gather.gravity = Vector2.ZERO
	gather.radial_accel_min = -900.0
	gather.radial_accel_max = -700.0
	gather.scale_amount_min = 0.4
	gather.scale_amount_max = 1.2
	gather.texture = _dot(Color(0.8, 0.92, 1.0), true)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	gather.material = add
	_light.add_child(gather)
	_light_words = RichTextLabel.new()
	_light_words.bbcode_enabled = true
	_light_words.scroll_active = false
	_light_words.position = Vector2(160, 860)
	_light_words.size = Vector2(1600, 170)
	_light_words.add_theme_font_override("normal_font", _font(600))
	_light_words.add_theme_font_size_override("normal_font_size", 40)
	_light_words.add_theme_color_override("default_color", Color("#e6f0ff"))
	_light_words.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.1, 0.9))
	_light_words.add_theme_constant_override("outline_size", 8)
	_light_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.add_child(_light_words)


## An ink drawing appearing as light (file: a story drawing's name, or a full path).
func _light_drawing(file: String, rect: Rect2, tint: Color, seconds: float, strength := 1.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(file if file.begins_with("res://") else ART % file)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = rect.position
	t.size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = _light_shader
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("noise_tex", _noise)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("strength", strength)
	t.material = m
	_light.add_child(t)
	_light.move_child(t, _light.get_child_count() - 2)   # under the words
	create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, seconds)
	var drift := create_tween().set_loops(10).set_trans(Tween.TRANS_SINE)   # memories float a little
	drift.tween_property(t, "position:x", rect.position.x + 8.0, 2.0)
	drift.tween_property(t, "position:x", rect.position.x - 8.0, 2.0)
	return t


func _light_fade(t: TextureRect, strength: float, seconds: float) -> void:
	var m: ShaderMaterial = t.material
	var from: float = m.get_shader_parameter("strength")
	create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("strength", v), from, strength, seconds)


## A line in the light scene: Mavren's voice, his words written in light under him.
func _speak_light(id: String) -> float:
	var length := _speak(id, -1)
	_light_words.text = "[center]%s[/center]" % String(LINES[id][1 if Settings.language == "en" else 0]).replace(RED, "#ff6a48").replace(GOLD, "#ffd27a")
	_light_words.visible_ratio = 0.0
	create_tween().tween_property(_light_words, "visible_ratio", 1.0, length * 0.85)
	return length


## Camera on two neighbouring cells at once (cell and cell + 1), a little above the middle (words go under).
func _view_pair(cell: int, seconds: float) -> void:
	var s := 1920.0 / (CELL.x * 2.0) * 0.97
	var centre := Vector2(CELL.x * (cell + 1), CELL.y * 0.5)
	_move_page(Vector2(960, 470) - centre * s, s, seconds)


## A cell's light rays flare in a colour for a moment.
func _flare(cell: int, color: Color) -> void:
	var rays: TextureRect = _cells[cell].rays
	rays.self_modulate = color
	var t := create_tween()
	t.tween_property(rays, "modulate:a", 1.0, 0.25)
	t.tween_property(rays, "modulate:a", 0.35, 1.2)
	var frame: Control = _cells[cell].frame
	var p := create_tween()
	p.tween_property(frame, "scale", Vector2(1.04, 1.04), 0.2).set_trans(Tween.TRANS_SINE)
	p.tween_property(frame, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	frame.pivot_offset = frame.size * 0.5


## Mavren's last words on page 4, written in gold on the table under the two drawings.
func _last_words(id: String) -> void:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.scroll_active = false
	var words: String = LINES[id][1 if Settings.language == "en" else 0]
	label.text = "[center]%s[/center]" % words.replace(RED, "#ff6a48")   # bright red on the dark table
	label.position = Vector2(160, 790)
	label.size = Vector2(1600, 200)
	label.add_theme_font_override("normal_font", _font(600))
	label.add_theme_font_size_override("normal_font_size", 44)
	label.add_theme_color_override("default_color", Color("#f2dcae"))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible_ratio = 0.0
	_rig.add_child(label)
	_rig.move_child(label, _rig.get_child_count() - 2)   # under the burn
	create_tween().tween_property(label, "visible_ratio", 1.0, 7.0)


func _input(event: InputEvent) -> void:
	if _done:
		return
	var skip: bool = (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]) \
			or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER, KEY_ESCAPE])
	if skip:
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	for p in [_voice, _music, _loop, _video]:
		if is_instance_valid(p):
			p.stop()
	finished.emit()
	queue_free()


# ---------------------------------------------------------------- helpers: time, voice, text

## Waits; true if the cinematic was ended meanwhile, so the page stops there.
func _wait(seconds: float) -> bool:
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout
	return _done


## Starts a line, writes it in ink in the cell, returns its length (by length, not `finished`).
func _speak(id: String, cell: int) -> float:
	_voice.stream = load(VOICE % id)
	_voice.play()
	var length: float = _voice.stream.get_length()
	if cell >= 0:   # -1: written elsewhere (page 4's last words)
		_write(id, cell, length)
	return length


## Plays a line and waits for it (plus `gap`); true if the page was ended or skipped meanwhile.
func _say(id: String, cell: int, gap: float) -> bool:
	return await _wait(_speak(id, cell) + gap)


func _write(id: String, cell: int, seconds: float) -> void:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.custom_minimum_size.x = TEXT.size.x
	label.text = LINES[id][1 if Settings.language == "en" else 0]
	label.add_theme_font_override("normal_font", _font(560))
	label.add_theme_font_size_override("normal_font_size", 40)
	label.add_theme_color_override("default_color", Color(0.22, 0.12, 0.04, 0.95))
	label.add_theme_constant_override("line_separation", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible_ratio = 0.0
	var box: VBoxContainer = _cells[cell].text
	box.add_child(label)
	create_tween().tween_property(label, "visible_ratio", 1.0, seconds * 0.85)


func _stop_voice() -> void:
	if is_instance_valid(_voice):
		_voice.stop()


# ---------------------------------------------------------------- helpers: camera and effects

## Camera on one cell (the page is moved and scaled; zoom 1 = the cell fills the screen).
func _view(cell: int, zoom: float, seconds: float) -> void:
	var s := 1920.0 / CELL.x * zoom
	_move_page(Vector2(960, 540) - (Vector2(cell, 0) + Vector2(0.5, 0.5)) * CELL * s, s, seconds)


## Camera pulls back to show the whole page.
func _overview(seconds: float) -> void:
	var w := CELL.x * _cells.size()
	var s := minf(1920.0 / w, 1080.0 / CELL.y) * 0.96
	_move_page(Vector2(960, 540) - Vector2(w, CELL.y) * 0.5 * s, s, seconds)


func _move_page(pos: Vector2, s: float, seconds: float) -> void:
	if _page_tween:
		_page_tween.kill()
	if seconds <= 0.0:
		_page.scale = Vector2(s, s)
		_page.position = pos
		return
	_page_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_page_tween.tween_property(_page, "scale", Vector2(s, s), seconds)
	_page_tween.tween_property(_page, "position", pos, seconds)


## Zooms the drawing inside its frame onto a point (0..1 of the drawing), so the words stay in view.
func _focus(cell: int, point: Vector2, zoom: float, seconds: float) -> void:
	var ink: TextureRect = _cells[cell].ink
	var size := FRAME.size
	var pos := size * 0.5 - point * size * zoom
	pos = pos.clamp(size - size * zoom, Vector2.ZERO)   # never past the drawing's edges
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(ink, "scale", Vector2(zoom, zoom), seconds)
	t.tween_property(ink, "position", pos, seconds)


func _ink_in(ink: CanvasItem, seconds: float) -> void:
	var m: ShaderMaterial = ink.material
	create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, seconds)


## The drawing burns away (its glowing edge runs back).
func _ink_out(ink: CanvasItem, seconds: float) -> void:
	var m: ShaderMaterial = ink.material
	create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 1.0, 0.0, seconds)


func _flash(color: Color, alpha: float, seconds: float) -> void:
	var f := ColorRect.new()
	f.color = Color(color, alpha)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(f)
	_ui.move_child(f, 1)
	var t := create_tween()
	t.tween_property(f, "color:a", 0.0, seconds)
	t.tween_callback(f.queue_free)


## Shakes the page's frame (not the page, so the camera moves on it are untouched).
func _shake(seconds: float, strength: float) -> void:
	if _shake_tween:
		_shake_tween.kill()
	if Settings.reduce_motion:
		strength *= 0.25   # the menu's motion setting: a gentle tremble instead
	_shake_tween = create_tween()
	var steps := int(seconds / 0.04)
	for i in steps:
		var k := strength * (1.0 - float(i) / steps)
		_shake_tween.tween_property(_rig, "position", Vector2(randf_range(-k, k), randf_range(-k, k)), 0.04)
	_shake_tween.tween_property(_rig, "position", Vector2.ZERO, 0.05)


func _tint(color: Color, seconds: float) -> void:
	create_tween().tween_property(_page, "modulate", color, seconds)


func _vignette_to(alpha: float, seconds: float) -> void:
	create_tween().tween_property(_vignette, "modulate:a", alpha, seconds)


## Soft light rays behind a cell's drawing (the Mages, the scrolls), slowly turning and pulsing.
func _rays(cell: int, on: bool) -> void:
	var rays: TextureRect = _cells[cell].rays
	var t := create_tween().set_parallel()
	t.tween_property(rays, "modulate:a", 0.9 if on else 0.0, 1.0)
	if on:
		var spin := create_tween().set_loops(12)
		spin.tween_property(rays, "rotation", TAU / 8.0, 2.5).as_relative()


func _fade_to(alpha: float, seconds: float) -> void:
	create_tween().tween_property(_fade, "color:a", alpha, seconds)


## The page's finished video, full screen on black, with its own sound; returns when it ends or is skipped.
## It ends on black, so with hold_black the next scene (page 4's doors) comes straight after.
func _play_video(path: String) -> void:
	_rig.visible = false
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(black)
	_video = VideoStreamPlayer.new()
	_video.stream = load(path)
	_video.expand = true
	_video.set_anchors_preset(Control.PRESET_FULL_RECT)
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.bus = _bus("SFX")
	_ui.add_child(_video)
	_video.play()
	while not _done and _video.is_playing():
		await get_tree().process_frame


func _burn_away() -> void:
	_sfx("intro_burn", -3.0)
	var m: ShaderMaterial = _burn.material
	create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), -0.2, 1.35, 1.1).set_ease(Tween.EASE_IN)
	for p in [_music, _loop]:
		create_tween().tween_property(p, "volume_db", -40.0, 1.0)
	await get_tree().create_timer(1.1).timeout
	_fade.color.a = 1.0
	_rig.visible = false
	if hold_black:
		return
	var out := create_tween()
	out.tween_property(_fade, "color:a", 0.0, 0.3)
	await out.finished


# ---------------------------------------------------------------- helpers: sound

func _bus(name: String) -> StringName:
	return StringName(name) if AudioServer.get_bus_index(name) != -1 else &"Master"


func _sfx(name: String, db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(SFX % name)
	p.volume_db = db
	p.bus = _bus("SFX")
	add_child(p)
	p.play()
	get_tree().create_timer(p.stream.get_length() + 0.5).timeout.connect(p.queue_free)


func _looped(path: String) -> AudioStream:
	var s: AudioStream = load(path).duplicate()
	if "loop" in s:
		s.loop = true
	return s


func _music_play(track: String, db: float) -> void:
	_music.stream = _looped(MUSIC % track)
	_music.volume_db = -30.0
	_music.play()
	create_tween().tween_property(_music, "volume_db", db, 1.2)


func _loop_play(name: String, db: float) -> void:
	_loop.stream = _looped(SFX % name)
	_loop.volume_db = db
	_loop.play()


func _build_audio() -> void:
	_voice = AudioStreamPlayer.new()
	_voice.volume_db = 2.0
	_voice.bus = _bus("SFX")
	add_child(_voice)
	_music = AudioStreamPlayer.new()
	_music.bus = _bus("Music")
	add_child(_music)
	_loop = AudioStreamPlayer.new()
	_loop.bus = _bus("SFX")
	add_child(_loop)


# ---------------------------------------------------------------- building the page

func _font(weight: int, italic := false) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load(FONT)
	f.variation_opentype = {"wght": weight}
	if italic:
		f.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	return f


func _noise_tex(freq: float) -> NoiseTexture2D:
	var noise := NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	var fnl := FastNoiseLite.new()
	fnl.frequency = freq
	noise.noise = fnl
	noise.seamless = true
	return noise


func _dot(color: Color, soft: bool) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([color, Color(color, 0.0)])
	if not soft:
		g.offsets = PackedFloat32Array([0.35, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	return t


## Particles over the page: embers (war, the Demon), ash (the shadow), gold motes (love, magic), rose petals (graves).
func _particles(kind: String) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	p.color_ramp = ramp
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	match kind:
		"embers":
			p.amount = 150
			p.lifetime = 3.5
			p.position = Vector2(960, 1140)
			p.emission_rect_extents = Vector2(1100, 30)
			p.direction = Vector2(0, -1)
			p.spread = 25.0
			p.gravity = Vector2(0, -40)
			p.initial_velocity_min = 220.0
			p.initial_velocity_max = 480.0
			p.scale_amount_min = 0.25
			p.scale_amount_max = 0.9
			p.texture = _dot(Color(1.0, 0.55, 0.15), true)
			p.material = add
		"ash":
			p.amount = 90
			p.lifetime = 5.0
			p.position = Vector2(960, 1140)
			p.emission_rect_extents = Vector2(1100, 30)
			p.direction = Vector2(0, -1)
			p.spread = 25.0
			p.gravity = Vector2(0, -10)
			p.initial_velocity_min = 60.0
			p.initial_velocity_max = 140.0
			p.scale_amount_min = 0.6
			p.scale_amount_max = 1.6
			p.texture = _dot(Color(0.3, 0.28, 0.34, 0.55), false)
		"motes":
			p.amount = 70
			p.lifetime = 6.0
			p.position = Vector2(960, 560)
			p.emission_rect_extents = Vector2(980, 560)
			p.direction = Vector2(0, -1)
			p.spread = 60.0
			p.gravity = Vector2(0, -6)
			p.initial_velocity_min = 10.0
			p.initial_velocity_max = 40.0
			p.scale_amount_min = 0.3
			p.scale_amount_max = 1.0
			p.texture = _dot(Color(1.0, 0.82, 0.4), true)
			p.material = add
		"petals":
			p.amount = 60
			p.lifetime = 7.0
			p.position = Vector2(960, -40)
			p.emission_rect_extents = Vector2(1100, 20)
			p.direction = Vector2(0.3, 1)
			p.spread = 30.0
			p.gravity = Vector2(18, 45)
			p.initial_velocity_min = 40.0
			p.initial_velocity_max = 110.0
			p.angular_velocity_min = -160.0
			p.angular_velocity_max = 160.0
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.1
			var petal := _dot(Color(0.72, 0.16, 0.2), false)
			petal.fill_to = Vector2(0.5, 0.15)
			p.texture = petal
	return p


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	_rig = Control.new()
	_rig.size = Vector2(1920, 1080)
	_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_rig)
	var table := ColorRect.new()
	table.color = Color(0.04, 0.025, 0.02)
	table.position = Vector2(-200, -200)
	table.size = Vector2(2320, 1480)
	_rig.add_child(table)
	_build_page()
	_rig.add_child(_page)
	_vignette = TextureRect.new()
	var vg := Gradient.new()
	vg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.25), Color(0.02, 0.0, 0.04, 0.92)])
	vg.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(1.05, 0.5)
	_vignette.texture = vt
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.size = Vector2(1920, 1080)
	_vignette.modulate.a = 0.5
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rig.add_child(_vignette)
	for kind in ["embers", "ash", "motes", "petals"]:
		_fx[kind] = _particles(kind)
		_rig.add_child(_fx[kind])
	_burn = ColorRect.new()
	_burn.size = Vector2(1920, 1080)
	_burn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bm := ShaderMaterial.new()
	var bs := Shader.new()
	bs.code = BURN_SHADER
	bm.shader = bs
	bm.set_shader_parameter("noise_tex", _noise_tex(0.012))
	bm.set_shader_parameter("progress", -0.2)
	_burn.material = bm
	_rig.add_child(_burn)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
	for top in [true, false]:   # letterbox
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size.y = 60
		if not top:
			bar.offset_top = -60
		_ui.add_child(bar)
	var hint := Label.new()
	var en := Settings.language == "en"
	hint.text = "Skip: Options / Esc" if en else "Atla: Options / Esc"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -520
	hint.offset_top = -48
	hint.offset_right = -40
	hint.offset_bottom = -16
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	hint.add_theme_font_size_override("font_size", 22)
	_ui.add_child(hint)


func _build_page() -> void:
	var data: Dictionary = PAGES[number]
	var names: Array = data.cells
	var en := 1 if Settings.language == "en" else 0
	_page = Control.new()
	_page.size = Vector2(CELL.x * names.size(), CELL.y)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = load(INTRO_ART + "paper.jpg")
	var corner := Vector2(0.0 if names.size() == 3 else float((number % 2) * 1440), 810.0 if number % 2 == 0 else 0.0)
	atlas.region = Rect2(corner, _page.size)   # a different stretch of the intro's paper per page
	paper.texture = atlas
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = _page.size
	_page.add_child(paper)
	for i in names.size():
		var origin := Vector2(CELL.x * i, 0)
		var rays := TextureRect.new()
		rays.texture = _rays_tex()
		rays.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rays.size = FRAME.size * 1.7
		rays.pivot_offset = rays.size * 0.5
		rays.position = origin + FRAME.get_center() - rays.size * 0.5
		rays.modulate.a = 0.0
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		rays.material = add
		_page.add_child(rays)
		var frame := Control.new()
		frame.clip_contents = true
		frame.position = origin + FRAME.position
		frame.size = FRAME.size
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page.add_child(frame)
		var ink := TextureRect.new()
		var file: String = names[i]
		ink.texture = load(INTRO_ART + "ink_battle.png") if file == "battle" else load(ART % file)
		ink.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ink.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		ink.size = FRAME.size
		var m := ShaderMaterial.new()
		m.shader = _ink_shader
		m.set_shader_parameter("noise_tex", _noise)
		m.set_shader_parameter("progress", 0.0)
		ink.material = m
		frame.add_child(ink)
		var text := VBoxContainer.new()
		text.position = origin + TEXT.position
		text.size = TEXT.size
		text.add_theme_constant_override("separation", 26)
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page.add_child(text)
		var heading: String = (("Page %d/4" if en else "Sayfa %d/4") % number) if number <= 4 else ("Secret scroll" if en else "Gizli parşömen")
		_page.add_child(_label("%s · %s" % [heading, data.title[en]],
				origin + Vector2(750, 78), Vector2(610, 60), 34, 640, HORIZONTAL_ALIGNMENT_RIGHT))
		_cells.append({"frame": frame, "ink": ink, "text": text, "rays": rays})
	_page.add_child(_label(data.caption[en], Vector2(90, 74), Vector2(620, 80), 26, 420, HORIZONTAL_ALIGNMENT_LEFT, true))


func _label(text: String, pos: Vector2, size: Vector2, font_size: int, weight: int,
		align: HorizontalAlignment, italic := false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", _font(weight, italic))
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(0.3, 0.17, 0.06, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _rays_tex() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.86, 0.5, 0.75), Color(1.0, 0.75, 0.35, 0.25), Color(1.0, 0.7, 0.3, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t
