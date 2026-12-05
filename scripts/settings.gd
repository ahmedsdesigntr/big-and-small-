extends Node
## Autoload "Settings": language, sound and who plays whom. Saved in user://settings.cfg.
## Texts on screen go through Settings.t("key"); add a key to both languages in TEXTS.

signal changed

const PATH := "user://settings.cfg"
const LANGUAGES := ["tr", "en"]
const TEXTS := {
	"tr": {
		"seal_title": "KRALLARIN SIRRI",
		"seal_full": "Parşömen birleşti!
Kralların sırrı ortaya çıktı: dev ile peri el ele verince İblis'in zırhı çatlar.",
		"title": "Dev ve Peri",
		"spirit_time": "RUH",
		"close_hint": "[H / R3] kapat",
		"hold_restart": "Odayı baştan başlatmak için touchpad'i basılı tut…",
		"start": "Başla",
		"levels": "Bölüm seç",
		"characters": "Karakter seçimi",
		"settings": "Ayarlar",
		"quit": "Çıkış",
		"back": "Geri",
		"resume": "Devam",
		"restart": "Odayı baştan başlat",
		"main_menu": "Ana menü",
		"paused": "Duraklatıldı",
		"language": "Dil: Türkçe",
		"sound_on": "Ses: Açık",
		"sound_off": "Ses: Kapalı",
		"volume": "Ses düzeyi",
		"music_volume": "Müzik düzeyi",
		"split_on": "Ekran: Bölünmüş",
		"split_off": "Ekran: Tek",
		"motion_on": "Hareket efektleri: Açık",
		"full_on": "Tam ekran: Açık",
		"full_off": "Tam ekran: Kapalı",
		"continue": "Devam et (Oda %d)",
		"door_stuck": "Kapı kıpırdamadı… Aşağıda bir şey eksik.",
		"door_needs_more": "Kol çekildi ama kapı kıpırdamadı… Bir ağırlık daha gerekiyor.",
		"boss_shield": "Dört kristal Kral'ın kalkanını besliyor! Amber dev kristallerini Kaya, mavi peri kristallerini Lira kırar. Gölgelere dikkat!",
		"boss_fury": "Kalkan düştü! Kılıcını yere saplayınca: Kaya, dibinde Daire ile tut! Lira, kılıcın üstünden koş, kalbine L2 ile vur!",
		"boss_fury_secret": "Kalkan düştü! Krallar'ın Sırrı sizinle: yan yana durun, Kral'ın zırhı çatlasın! Birlikteyken her vuruş daha güçlü.",
		"crystal_for_lira": "Bu bir peri kristali: onu yalnız Lira kırabilir (□ ya da ışığıyla).",
		"crystal_for_kaya": "Bu bir dev kristali: onu yalnız Kaya kırabilir (R1 ile yere vur ya da yumrukla).",
		"boss_name": "HAYALET KRAL",
		"g_pull": "Çek",
		"g_take": "Al",
		"g_push": "İt",
		"g_push_plate": "İt: parlayan taşın üstüne",
		"g_lift": "Kaldır",
		"g_pound": "Yere vur: kır",
		"g_hold_gate": "Kapıyı kaldır, tut",
		"g_under_gate": "Kapının altından geç",
		"g_spirit_bars": "Ruh: parmaklıktan geç",
		"g_glide": "Zıpla, basılı tut: süzül",
		"g_lift_lira": "Lira'yı kaldır",
		"g_throw": "Fırlat · □ ile bırak",
		"g_spirit_sight": "Ruh gözü: rünlü kitabı bul",
		"g_pull_book": "Rünlü kitabı çek",
		"g_lift_off_shaft": "Kaldır: bacayı aç",
		"g_spirit_tiles": "Ruh gözü: güvenli taşları bul",
		"g_safe_tiles": "Yalnız rünlü taşlara bas (Lira söylesin)",
		"g_pull_high": "Zıpla, havada kanat çırp: çek",
		"g_holding": "Tutuyorsun · bas: bırak",
		"g_spirit_out": "Bedenini buraya sıçrat · R1 geri çağır",
		"sword_hold": "Daire: TUT!",
		"sword_pull": "Kral çekiyor… bırakma!",
		"p_pound_crystal": "Amber dev kristalini kır: yere vur",
		"p_lift_lira": "Lira'yı kaldır",
		"p_throw": "Lira'yı yüksekteki kristale fırlat",
		"p_hold_sword": "Kılıcı tut!",
		"p_let_go": "Bırak",
		"p_hit": "Vur",
		"p_final": "Birlikte: son darbe!",
		"p_wait_lira": "Lira omzuna çıksın, kalbe yürü",
		"p_spirit_crystal": "Ruh: parmaklık arkasındaki kristal",
		"p_break_crystal": "Mavi peri kristalini kır",
		"p_flap": "Zıpla, havada kanat çırp",
		"p_run_blade": "Kılıcın üstünden koş",
		"p_hit_heart": "Kalbe vur",
		"p_shield_kaya": "Kaya'ya ışık at: kalkan",
		"p_climb": "Kaya'nın omzuna çık",
		"p_lock_on": "Kral'a kilitlen",
		"p_lock_off": "Kilidi bırak",
		"boss_together": "Kral diz çöktü! Lira, Kaya'nın omzuna çık (Üçgen). Kaya kalbin önüne gitsin, sonra ikiniz birlikte Üçgen!",
		"boss_retry": "Darbe yediniz! Bu evre baştan başlıyor.",
		"punch": "Çelik Eldivenler",
		"bolt": "Işık Asası",
		"slot_title": "Silah / Büyü",
		"slot_empty": "Boş",
		"slot_locked_kaya": "Gizli parşömen: Oda 5, demir galeri",
		"slot_locked_lira": "Gizli parşömen: Oda 6, çalışma odası",
		"slot_equipped": "Kuşanıldı",
		"slot_unequipped": "Çıkarıldı",
		"slot_hint": "L2: kullan · Sağ yön: kuşan/çıkar",
		"use": "Kullan",
		"attack": "Saldır",
		"equip_toggle": "Kuşan / Çıkar",
		"learned_punch": "Eski Dev Kralı'nın Çelik Eldivenleri! Kaya artık çelik yumruk atabilir (L2, yakın dövüş). Parşömen İblis'in zayıf noktasını da söylüyor: daha uzun sersem kalacak.",
		"learned_bolt": "Peri Kraliçesi'nin Işık Asası! Lira artık ışık atabilir (L2, uzak dövüş). İblis'i en kolay bu ışık yıkar.",
		"ending_1": "Bir ışık parlaması…",
		"ending_2": "Kaya ve Lira yan yana oturup gün batımını izledi.",
		"ending_3": "Kitabı ve mühürleri eve götürdüler. Dev Kralı ve Peri Kraliçesi okudu ve silahlarını bıraktı.",
		"ending_4": "Yıllar sonra… devler ve periler yeniden birlikte yaşıyor. Kaya ile Lira'nın küçük bir Büyücü çocuğu var; yaşlı Mavren yanlarında gülümsüyor.",
		"ending_5": "Birlikte.",
		"ending_credits": "Dev ve Peri · Marajel Takımı\nMüzik ve ses efektleri: ElevenLabs",
		"motion_off": "Hareket efektleri: Kapalı",
		"team": "Marajel Takımı · Game Jam 2026",
		"player1": "1. oyuncu (1. kol, klavye sol): %s",
		"player2": "2. oyuncu (2. kol, klavye sağ): %s",
		"swap": "Karakterleri değiştir",
		"kaya": "Kaya, Dev",
		"lira": "Lira, Peri",
		"room": "Oda %d: %s",
		"room_names": ["Kilitli yatak odası", "Kütüphane", "Avlu", "Sera", "Demir galeri", "Mavren'in çalışma odası", "Balo salonu"],
		"menu_help": "Seç: yön tuşları / sol çubuk · Onayla: Çarpı / Enter · Geri: Daire / Esc",
		"restarted": "Oda baştan başladı.",
		"fell": "Düştünüz! Oda baştan başlıyor.",
		"gesture_hint": "İkiniz birlikte Üçgen'e basın.",
		"page": "Sayfa %d/4",
		"scroll": "Gizli parşömen",
		"chose_fight": "Balo salonuna! İblis sizi bekliyor.",
		"chose_weapons": "Önce efsanevi silahlar: demir galeriye!",
		"doors_hint": "Kırmızı kapı: İblis, balo salonu. Altın kapı: efsanevi silahlar. Seçtiğiniz kapıda ikiniz birlikte Üçgen'e basın.",
		"no_pad": "kol yok, klavye",
		"pad": "kol %d: %s",
	},
	"en": {
		"seal_title": "THE KINGS' SECRET",
		"seal_full": "The parchment is whole!
The Kings' secret is out: when giant and fairy stand together, the Demon's armour cracks.",
		"title": "Giant & Fairy",
		"spirit_time": "SPIRIT",
		"close_hint": "[H / R3] close",
		"hold_restart": "Keep holding the touchpad to restart the room…",
		"start": "Start",
		"levels": "Choose room",
		"characters": "Characters",
		"settings": "Settings",
		"quit": "Quit",
		"back": "Back",
		"resume": "Resume",
		"restart": "Restart room",
		"main_menu": "Main menu",
		"paused": "Paused",
		"language": "Language: English",
		"sound_on": "Sound: On",
		"sound_off": "Sound: Off",
		"volume": "Volume",
		"music_volume": "Music volume",
		"split_on": "Screen: Split",
		"split_off": "Screen: Shared",
		"motion_on": "Motion effects: On",
		"full_on": "Full screen: On",
		"full_off": "Full screen: Off",
		"continue": "Continue (Room %d)",
		"door_stuck": "The door won't move… something is missing downstairs.",
		"door_needs_more": "The lever moved, the door didn't… it needs more weight.",
		"boss_shield": "Four crystals feed the King's shield! Kaya breaks the amber giant's crystals, Lira the blue fairy crystals. Watch the shadows!",
		"boss_fury": "The shield is down! When his sword sticks in the floor: Kaya, hold it with Circle! Lira, run up the blade and hit his heart with L2!",
		"boss_fury_secret": "The shield is down! The Kings' secret is yours: stand together and his armour cracks! Every hit is stronger while you are side by side.",
		"crystal_for_lira": "A fairy crystal: only Lira can break it (□ or her light).",
		"crystal_for_kaya": "A giant's crystal: only Kaya can break it (R1 ground pound or a punch).",
		"boss_name": "THE WRAITH KING",
		"g_pull": "Pull",
		"g_take": "Take",
		"g_push": "Push",
		"g_push_plate": "Push: onto the glowing stone",
		"g_lift": "Lift",
		"g_pound": "Ground pound: break it",
		"g_hold_gate": "Lift the gate, hold it",
		"g_under_gate": "Go under the gate",
		"g_spirit_bars": "Spirit: through the bars",
		"g_glide": "Jump, hold: glide up",
		"g_lift_lira": "Lift Lira",
		"g_throw": "Throw · □ to put down",
		"g_spirit_sight": "Spirit sight: find the book with a rune",
		"g_pull_book": "Pull the book with the rune",
		"g_lift_off_shaft": "Lift it off: open the shaft",
		"g_spirit_tiles": "Spirit sight: find the safe tiles",
		"g_safe_tiles": "Step only on tiles with runes (Lira tells you)",
		"g_pull_high": "Jump, flap in the air: pull",
		"g_holding": "Holding it · press: let go",
		"g_spirit_out": "Jump your body here · R1 calls it back",
		"sword_hold": "Circle: HOLD!",
		"sword_pull": "He's pulling… hold on!",
		"p_pound_crystal": "Break the amber giant's crystal: ground pound",
		"p_lift_lira": "Lift Lira",
		"p_throw": "Throw Lira up to the high crystal",
		"p_hold_sword": "Hold the sword!",
		"p_let_go": "Let go",
		"p_hit": "Punch",
		"p_final": "Together: the final strike!",
		"p_wait_lira": "Let Lira climb on, walk to the heart",
		"p_spirit_crystal": "Spirit: the crystal behind the bars",
		"p_break_crystal": "Break the blue fairy crystal",
		"p_flap": "Jump, flap in the air",
		"p_run_blade": "Run up the blade",
		"p_hit_heart": "Hit the heart",
		"p_shield_kaya": "Light on Kaya: a shield",
		"p_climb": "Climb onto Kaya's shoulder",
		"p_lock_on": "Lock on the King",
		"p_lock_off": "Unlock",
		"boss_together": "The King kneels! Lira, climb onto Kaya's shoulder (Triangle). Kaya, go to his heart, then press Triangle together!",
		"boss_retry": "You were hit! This phase starts over.",
		"punch": "Steel Gloves",
		"bolt": "Light Wand",
		"slot_title": "Weapon / Spell",
		"slot_empty": "Empty",
		"slot_locked_kaya": "Secret scroll: room 5, the iron gallery",
		"slot_locked_lira": "Secret scroll: room 6, the study",
		"slot_equipped": "Equipped",
		"slot_unequipped": "Unequipped",
		"slot_hint": "L2: use · D-pad right: equip/unequip",
		"use": "Use",
		"attack": "Attack",
		"equip_toggle": "Equip / Unequip",
		"learned_punch": "The old Giant King's Steel Gloves! Kaya can now throw a steel punch (L2, close combat). The scroll also tells the Demon's weak point: he stays dazed longer.",
		"learned_bolt": "The Fairy Queen's Light Wand! Lira can now cast light (L2, from afar). This light brings the Demon down most easily.",
		"ending_1": "A flash of light…",
		"ending_2": "Kaya and Lira sat side by side and watched the sunset.",
		"ending_3": "They carried the book and the seals home. The Giant King and the Fairy Queen read it and laid down their weapons.",
		"ending_4": "Years later… giants and fairies live together again. Kaya and Lira have a little Mage child, and old Mavren smiles beside them.",
		"ending_5": "Together.",
		"ending_credits": "Giant & Fairy · Team Marajel\nMusic and sound effects: ElevenLabs",
		"motion_off": "Motion effects: Off",
		"team": "Team Marajel · Game Jam 2026",
		"player1": "Player 1 (controller 1, keyboard left): %s",
		"player2": "Player 2 (controller 2, keyboard right): %s",
		"swap": "Swap characters",
		"kaya": "Kaya, the Giant",
		"lira": "Lira, the Fairy",
		"room": "Room %d: %s",
		"room_names": ["Locked bedroom", "Library", "Courtyard", "Greenhouse", "Iron gallery", "Mavren's study", "Ballroom"],
		"menu_help": "Move: d-pad / left stick · Confirm: Cross / Enter · Back: Circle / Esc",
		"restarted": "The room starts over.",
		"fell": "You fell! The room starts over.",
		"gesture_hint": "Press Triangle together.",
		"page": "Page %d/4",
		"scroll": "Secret scroll",
		"chose_fight": "To the ballroom! The Demon is waiting.",
		"chose_weapons": "The legendary weapons first: to the iron gallery!",
		"doors_hint": "Red door: the Demon, the ballroom. Gold door: the legendary weapons. Both press Triangle at the door you choose.",
		"no_pad": "no controller, keyboard",
		"pad": "controller %d: %s",
	},
}

var language := "tr"
var volume := 0.8          ## 0..1
var muted := false
var music_volume := 0.7    ## 0..1, the Music bus under the main volume
var swapped := false       ## true: player 1 (controller 1) plays Lira, player 2 plays Kaya
var split_screen := true
var reduce_motion := false  ## true: menus skip the floating logo, sparkles and fades
## Full screen: on by default in an exported game, off when run from the editor (F11 switches).
var fullscreen := not OS.has_feature("editor")
## Where the last game got to (main.gd saves it on every room): -1 = nothing to continue.
var progress_room := -1
var progress_pages: Array = []
var progress_choice := ""
var persist := true        ## tests turn this off so they never touch the real settings file


func _ready() -> void:
	_controller_confirms_menus()
	if "--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args():
		persist = false   # test runs (godot --script tests/...) never touch the real settings or progress
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		language = cfg.get_value("game", "language", language)
		volume = cfg.get_value("game", "volume", volume)
		muted = cfg.get_value("game", "muted", muted)
		music_volume = cfg.get_value("game", "music_volume", music_volume)
		swapped = cfg.get_value("game", "swapped", swapped)
		split_screen = cfg.get_value("game", "split_screen", split_screen)
		reduce_motion = cfg.get_value("game", "reduce_motion", reduce_motion)
		fullscreen = cfg.get_value("game", "fullscreen", fullscreen)
		progress_room = cfg.get_value("progress", "room", -1)
		progress_pages = cfg.get_value("progress", "pages", [])
		progress_choice = cfg.get_value("progress", "choice", "")
	if language not in LANGUAGES:
		language = "tr"
	_apply_sound()
	_apply_window()


## Godot's built-in "ui_accept" only lists Enter / Space, so Cross (and Xbox A) did nothing in
## the menus. Any controller's Cross now confirms the focused menu button too.
func _controller_confirms_menus() -> void:
	var cross := InputEventJoypadButton.new()
	cross.button_index = JOY_BUTTON_A
	cross.device = -1   # every controller
	if not InputMap.action_has_event("ui_accept", cross):
		InputMap.action_add_event("ui_accept", cross)


func t(key: String) -> Variant:
	return TEXTS[language].get(key, key)


## Controller / keyboard side for each character: 0 = player 1, 1 = player 2.
func device_for(character: String) -> int:
	var first := "Lira" if swapped else "Kaya"
	return 0 if character == first else 1


func next_language() -> void:
	language = LANGUAGES[(LANGUAGES.find(language) + 1) % LANGUAGES.size()]
	_save()


func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply_sound()
	_save()


func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_apply_sound()
	_save()


func toggle_mute() -> void:
	muted = not muted
	_apply_sound()
	_save()


func toggle_swap() -> void:
	swapped = not swapped
	_save()


func set_split_screen(on: bool) -> void:
	split_screen = on
	_save()


func toggle_motion() -> void:
	reduce_motion = not reduce_motion
	_save()


func toggle_fullscreen() -> void:
	fullscreen = not fullscreen
	_apply_window()
	_save()


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


## Saves how far the players got, so the menu can offer "Continue".
func save_progress(room: int, pages: Array, choice: String) -> void:
	progress_room = room
	progress_pages = pages.duplicate()
	progress_choice = choice
	_save()


func clear_progress() -> void:
	progress_room = -1
	progress_pages = []
	progress_choice = ""
	_save()


func _apply_sound() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, muted)
	var music_bus := AudioServer.get_bus_index("Music")
	if music_bus != -1:
		AudioServer.set_bus_volume_db(music_bus, linear_to_db(maxf(music_volume, 0.0001)))


func _save() -> void:
	changed.emit()
	if not persist:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("game", "language", language)
	cfg.set_value("game", "volume", volume)
	cfg.set_value("game", "muted", muted)
	cfg.set_value("game", "music_volume", music_volume)
	cfg.set_value("game", "swapped", swapped)
	cfg.set_value("game", "split_screen", split_screen)
	cfg.set_value("game", "reduce_motion", reduce_motion)
	cfg.set_value("game", "fullscreen", fullscreen)
	cfg.set_value("progress", "room", progress_room)
	cfg.set_value("progress", "pages", progress_pages)
	cfg.set_value("progress", "choice", progress_choice)
	cfg.save(PATH)
