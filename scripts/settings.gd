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
		"close_hint": "[X / R3] kapat",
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
		"door_stuck": "Kapı kıpırdamadı… Aşağıda bir şey eksik.",
		"door_needs_more": "Kol çekildi ama kapı kıpırdamadı… Bir ağırlık daha gerekiyor.",
		"boss_shield": "Altı kristal İblis'in kalkanını besliyor! Amber dev kristallerini Kaya, mavi peri kristallerini Lira kırar. Gölgelere dikkat!",
		"boss_fury": "Kalkan düştü, İblis peşinize düştü! Kırmızı dairelerden çıkın. Kaya, yanına git, L2 ile yumrukla! Lira, uzaktan L2 ile ışık at!",
		"boss_fury_secret": "Kalkan düştü! Krallar'ın Sırrı sizinle: yan yana durun, İblis'in zırhı çatlasın! Birlikteyken her vuruş daha güçlü.",
		"crystal_for_lira": "Bu bir peri kristali: onu yalnız Lira kırabilir (□ ya da ışığıyla).",
		"crystal_for_kaya": "Bu bir dev kristali: onu yalnız Kaya kırabilir (R1 ile yere vur ya da yumrukla).",
		"boss_name": "İBLİS",
		"t_hint": "İpucu",
		"relic": "Mavren'in hatırası",
		"keepsakes": "Yıldız %d / %d   ·   Hatıra %d / %d",
		"g_turn_mirror": "Aynayı çevir",
		"g_weight": "Ağırlık plakası: üstünde ne varsa asansörü kaldırır",
		"g_lift_ride": "Asansör: karşı ağırlık senden ağırsa çıkar",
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
		"g_shoulder_lever": "Kaya'nın omzuna çık, sonra çek",
		"g_climb_shoulder": "Kaya'nın omzuna çık",
		"g_break_giant": "Dev kristalini kır",
		"g_break_fairy": "Peri kristalini kır",
		"g_stand_plate": "Basınç taşına bas: merdiven insin",
		"g_stay_plate": "Üstünde kal! İnersen merdiven kalkar",
		"p_pound_crystal": "Amber dev kristalini kır: yere vur",
		"p_lift_lira": "Lira'yı kaldır",
		"p_throw": "Lira'yı yüksekteki kristale fırlat",
		"p_hit": "Yanına git, yumrukla",
		"p_final": "Birlikte: son darbe!",
		"p_spirit_crystal": "Ruh: parmaklık arkasındaki kristal",
		"p_break_crystal": "Mavi peri kristalini kır",
		"p_flap": "Zıpla, havada kanat çırp",
		"p_shoot": "Uzaktan ışık at",
		"p_carry_heart": "Lira'yla kalbe yaklaş",
		"p_near_kaya": "Kaya'nın omzuna çık",
		"p_lock_on": "İblis'e kilitlen",
		"p_lock_off": "Kilidi bırak",
		"boss_together": "İblis diz çöktü, kalbi açıkta! Lira, Kaya'nın omzuna çık (ya da yanında dur). Kaya kalbe yaklaşsın, sonra ikiniz birlikte Üçgen: Kaya Lira'yı ışıktan bir kuyrukluyıldız gibi kalbine fırlatsın!",
		"boss_retry": "Darbe yediniz! Bu evre baştan başlıyor.",
		"punch": "Çelik Eldivenler",
		"bolt": "Işık Asası",
		"slot_title": "Silah / Büyü",
		"slot_empty": "Boş",
		"slot_locked_kaya": "Gizli parşömen: demir galeride",
		"slot_locked_lira": "Gizli parşömen: çalışma odasında",
		"slot_equipped": "Kuşanıldı",
		"slot_unequipped": "Çıkarıldı",
		"slot_hint": "L2: kullan · Sağ yön: kuşan/çıkar",
		"use": "Kullan",
		"attack": "Saldır",
		"equip_toggle": "Kuşan / Çıkar",
		"learned_punch": "Eski Dev Kralı'nın Çelik Eldivenleri! Kaya artık çelik yumruk atabilir (L2, yakın dövüş). Parşömen İblis'in zayıf noktasını da söylüyor: pençe darbesinden sonra daha uzun sersem kalacak.",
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
		"room_names": ["Kilitli yatak odası", "Kütüphane", "Avlu", "Sera", "Demir galeri", "Mavren'in çalışma odası", "Balo salonu", "Gözlemevi", "Saat kulesi"],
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
		# the words on the phone's buttons (button_word() in player.gd, kaya.gd, lira.gd)
		"t_jump": "Zıpla", "t_use": "Kullan", "t_put_down": "Bırak", "t_throw": "Fırlat", "t_hold": "Tut", "t_let_go": "Bırak",
		"t_pound": "Yere vur", "t_punch": "Yumruk", "t_light": "Işık at", "t_lock": "Kilitlen", "t_unlock": "Kilidi bırak",
		"t_together": "Birlikte", "t_flap": "Kanat çırp", "t_spirit": "Ruh", "t_rise": "Yüksel", "t_sink": "Alçal",
		"t_leap": "Sıçra", "t_recall": "Geri dön", "t_get_off": "İn", "t_shoulder": "Omza çık",
		"t_to_kaya": "Kaya'ya geç", "t_to_lira": "Lira'ya geç", "t_skip": "Atla",
		"credits": "Emeği geçenler", "credits_team": "Marajel Takımı",
		"credits_assets": "Müzik ve ses efektleri: ElevenLabs\n3B modeller ve dokular: Poly Haven (CC0)\nYazı tipi: EB Garamond (OFL)\nMotor: Godot Engine",
		"two_phones": "İki telefon", "net_host": "Oyun kur (Kaya)", "net_join": "Oyuna katıl (Lira)", "net_stop": "Bağlantıyı kes",
		"net_waiting": "Arkadaşın aynı Wi-Fi'da \"Oyuna katıl\"a bassın…", "net_searching": "Aynı Wi-Fi'da oyun aranıyor…",
		"net_linked_host": "Bağlandı! Sen Kaya'sın. Oyunu sen başlat.", "net_linked_guest": "Bağlandı! Sen Lira'sın. Kurucu başlatacak.",
		"net_your_address": "Adresin: %s\nArkadaşın aramada bulamazsa bunu yazsın.",
		"net_type_hint": "Aramada bulamazsa: kurucunun ekranındaki adresi (ya da yalnız son sayıyı) yaz",
		"net_join_typed": "Adresle katıl (Lira)", "net_bad_address": "Adres geçersiz. Örnek: 192.168.1.23 ya da yalnız 23",
		"net_failed": "Bağlanamadı. İki telefon aynı Wi-Fi'da mı?", "net_lost": "Bağlantı koptu. Yeniden katılabilirsin.",
		"net_lost_host": "Arkadaşın koptu. İkisini de sen oynayabilirsin; yeniden katılabilir.",
		"touch_help": "Solda sürükle: yürü, uca kadar it: koş\nSağda sürükle: etrafa bak\nSağ üstteki düğme: öbür karaktere geç",
	},
	"en": {
		"seal_title": "THE KINGS' SECRET",
		"seal_full": "The parchment is whole!
The Kings' secret is out: when giant and fairy stand together, the Demon's armour cracks.",
		"title": "Giant & Fairy",
		"spirit_time": "SPIRIT",
		"close_hint": "[X / R3] close",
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
		"door_stuck": "The door won't move… something is missing downstairs.",
		"door_needs_more": "The lever moved, the door didn't… it needs more weight.",
		"boss_shield": "Six crystals feed the Demon's shield! Kaya breaks the amber giant's crystals, Lira the blue fairy crystals. Watch the shadows!",
		"boss_fury": "The shield is down and the Demon comes after you! Get out of the red circles. Kaya, get close and punch with L2! Lira, shoot light from afar with L2!",
		"boss_fury_secret": "The shield is down! The Kings' secret is yours: stand together and his armour cracks! Every hit is stronger while you are side by side.",
		"crystal_for_lira": "A fairy crystal: only Lira can break it (□ or her light).",
		"crystal_for_kaya": "A giant's crystal: only Kaya can break it (R1 ground pound or a punch).",
		"boss_name": "THE PUPPETEER",
		"t_hint": "Hint",
		"relic": "Mavren's keepsake",
		"keepsakes": "Stars %d / %d   ·   Keepsakes %d / %d",
		"g_turn_mirror": "Turn the mirror",
		"g_weight": "Weight plate: whatever stands here lifts the lift",
		"g_lift_ride": "Lift: rises when the counterweight is heavier than you",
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
		"g_shoulder_lever": "Climb onto Kaya's shoulder, then pull",
		"g_climb_shoulder": "Climb onto Kaya's shoulder",
		"g_break_giant": "Break the giant's crystal",
		"g_break_fairy": "Break the fairy crystal",
		"g_stand_plate": "Stand on the pressure stone: the stairs come down",
		"g_stay_plate": "Stay on it! Step off and the stairs rise",
		"p_pound_crystal": "Break the amber giant's crystal: ground pound",
		"p_lift_lira": "Lift Lira",
		"p_throw": "Throw Lira up to the high crystal",
		"p_hit": "Get close, punch",
		"p_final": "Together: the final strike!",
		"p_spirit_crystal": "Spirit: the crystal behind the bars",
		"p_break_crystal": "Break the blue fairy crystal",
		"p_flap": "Jump, flap in the air",
		"p_shoot": "Shoot light from afar",
		"p_carry_heart": "Go close to the heart with Lira",
		"p_near_kaya": "Get on Kaya's shoulder",
		"p_lock_on": "Lock on the Demon",
		"p_lock_off": "Unlock",
		"boss_together": "The Demon kneels, his heart open! Lira, get on Kaya's shoulder (or stand beside him). Kaya, go close to the heart, then both press Triangle: Kaya throws Lira into his heart like a comet of light!",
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
		"learned_punch": "The old Giant King's Steel Gloves! Kaya can now throw a steel punch (L2, close combat). The scroll also tells the Demon's weak point: after his claw strike he stays dazed longer.",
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
		"room_names": ["Locked bedroom", "Library", "Courtyard", "Greenhouse", "Iron gallery", "Mavren's study", "Ballroom", "Observatory", "Clock tower"],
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
		"t_jump": "Jump", "t_use": "Use", "t_put_down": "Put down", "t_throw": "Throw", "t_hold": "Hold", "t_let_go": "Let go",
		"t_pound": "Ground pound", "t_punch": "Punch", "t_light": "Cast light", "t_lock": "Lock on", "t_unlock": "Unlock",
		"t_together": "Together", "t_flap": "Flap", "t_spirit": "Spirit", "t_rise": "Rise", "t_sink": "Sink",
		"t_leap": "Leap", "t_recall": "Come back", "t_get_off": "Get off", "t_shoulder": "Climb up",
		"t_to_kaya": "Play Kaya", "t_to_lira": "Play Lira", "t_skip": "Skip",
		"credits": "Credits", "credits_team": "Team Marajel",
		"credits_assets": "Music and sound effects: ElevenLabs\n3D models and textures: Poly Haven (CC0)\nFont: EB Garamond (OFL)\nEngine: Godot Engine",
		"two_phones": "Two phones", "net_host": "Host a game (Kaya)", "net_join": "Join a game (Lira)", "net_stop": "Disconnect",
		"net_waiting": "Your friend taps \"Join a game\" on the same Wi-Fi…", "net_searching": "Looking for a game on this Wi-Fi…",
		"net_linked_host": "Connected! You are Kaya. You start the game.", "net_linked_guest": "Connected! You are Lira. The host starts.",
		"net_your_address": "Your address: %s\nIf your friend's search finds nothing, they type this.",
		"net_type_hint": "If the search finds nothing: type the host's address (or only its last number)",
		"net_join_typed": "Join by address (Lira)", "net_bad_address": "That address is not valid. Example: 192.168.1.23 or just 23",
		"net_failed": "Could not connect. Are both phones on the same Wi-Fi?", "net_lost": "Connection lost. You can join again.",
		"net_lost_host": "Your friend left. You can play both; they can join again.",
		"touch_help": "Drag on the left: walk, push to the edge: run\nDrag on the right: look around\nButton at the top right: the other character",
	},
}
## On a phone the texts that name controller buttons, or speak to two players, say it this way instead.
const TOUCH_TEXTS := {
	"tr": {
		"close_hint": "Kapatmak için dokun",
		"boss_fury": "Kalkan düştü, İblis peşine düştü! Kırmızı dairelerden çık. Kaya yanına gidip yumruklar, Lira uzaktan ışık atar.",
		"boss_fury_secret": "Kalkan düştü! Krallar'ın Sırrı seninle: ikisini yakın tut, İblis'in zırhı çatlasın! Yakınken her vuruş daha güçlü.",
		"crystal_for_lira": "Bu bir peri kristali: onu yalnız Lira kırabilir.",
		"crystal_for_kaya": "Bu bir dev kristali: onu yalnız Kaya kırabilir (yere vur ya da yumrukla).",
		"g_throw": "Yüksek bir yere at",
		"g_spirit_bars": "Parmaklıktan geç",
		"g_glide": "Basılı tut: süzül",
		"p_spirit_crystal": "Parmaklık arkasındaki kristal",
		"p_flap": "Havada tekrar bas: kanat çırp",
		"g_holding": "Tutuyorsun",
		"g_spirit_out": "Bedenini buraya sıçrat",
		"g_safe_tiles": "Yalnız rünlü taşlara bas (Lira'nın ruh gözü gösterir)",
		"boss_together": "İblis diz çöktü, kalbi açıkta! Lira'yı Kaya'nın omzuna çıkar, Kaya'yla kalbe yaklaş ve Birlikte'ye bas: Kaya Lira'yı ışıktan bir kuyrukluyıldız gibi kalbine fırlatsın!",
		"boss_retry": "Darbe yedin! Bu evre baştan başlıyor.",
		"learned_punch": "Eski Dev Kralı'nın Çelik Eldivenleri! Kaya artık çelik yumruk atabilir (yakın dövüş). Parşömen İblis'in zayıf noktasını da söylüyor: pençe darbesinden sonra daha uzun sersem kalacak.",
		"learned_bolt": "Peri Kraliçesi'nin Işık Asası! Lira artık ışık atabilir (uzak dövüş). İblis'i en kolay bu ışık yıkar.",
		"fell": "Düştün! Oda baştan başlıyor.",
		"gesture_hint": "İkisi de burada: Birlikte'ye bas.",
		"doors_hint": "Kırmızı kapı: İblis, balo salonu. Altın kapı: efsanevi silahlar. Kaya'yı ve Lira'yı seçtiğin kapıya götür, sonra Birlikte'ye bas.",
	},
	"en": {
		"close_hint": "Tap to close",
		"boss_fury": "The shield is down and the Demon comes after you! Get out of the red circles. Kaya punches up close, Lira casts light from afar.",
		"boss_fury_secret": "The shield is down! The Kings' secret is yours: keep the two close together and his armour cracks! Every hit is stronger side by side.",
		"crystal_for_lira": "A fairy crystal: only Lira can break it.",
		"crystal_for_kaya": "A giant's crystal: only Kaya can break it (ground pound or a punch).",
		"g_throw": "Aim somewhere high",
		"g_spirit_bars": "Through the bars",
		"g_glide": "Hold: glide up",
		"p_spirit_crystal": "The crystal behind the bars",
		"p_flap": "Press again in the air: flap",
		"g_holding": "Holding it",
		"g_spirit_out": "Leap your body here",
		"g_safe_tiles": "Step only on tiles with runes (Lira's spirit sight shows them)",
		"boss_together": "The Demon kneels, his heart open! Get Lira onto Kaya's shoulder, walk Kaya close to the heart and press Together: Kaya throws Lira into his heart like a comet of light!",
		"learned_punch": "The old Giant King's Steel Gloves! Kaya can now throw a steel punch (close combat). The scroll also tells the Demon's weak point: after his claw strike he stays dazed longer.",
		"learned_bolt": "The Fairy Queen's Light Wand! Lira can now cast light (from afar). This light brings the Demon down most easily.",
		"gesture_hint": "Both are here: press Together.",
		"doors_hint": "Red door: the Demon, the ballroom. Gold door: the legendary weapons. Bring Kaya and Lira to the door you choose, then press Together.",
	},
}

var language := "tr"
var volume := 0.8          ## 0..1
var muted := false
var music_volume := 0.7    ## 0..1, the Music bus under the main volume
var swapped := false       ## true: player 1 (controller 1) plays Lira, player 2 plays Kaya
var split_screen := true
## A phone (scripts/touch.gd): buttons on the glass, one player who plays both, one character on the screen
## at a time. `-- --touch` shows it on a computer.
var touch := OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
var reduce_motion := false  ## true: menus skip the floating logo, sparkles and fades
## Debug switches for a phone under test: words in user://exp.txt (adb run-as ... > files/exp.txt), e.g. "nolods nolight".
var exp: PackedStringArray = FileAccess.get_file_as_string("user://exp.txt").split(" ", false) if FileAccess.file_exists("user://exp.txt") else PackedStringArray()
var persist := true        ## tests turn this off so they never touch the real settings file


func _ready() -> void:
	_controller_confirms_menus()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		language = cfg.get_value("game", "language", language)
		volume = cfg.get_value("game", "volume", volume)
		muted = cfg.get_value("game", "muted", muted)
		music_volume = cfg.get_value("game", "music_volume", music_volume)
		swapped = cfg.get_value("game", "swapped", swapped)
		split_screen = cfg.get_value("game", "split_screen", split_screen)
		reduce_motion = cfg.get_value("game", "reduce_motion", reduce_motion)
	elif touch and OS.get_locale_language() != "tr":
		language = "en"   # the first start on a phone in another language
	if language not in LANGUAGES:
		language = "tr"
	if touch:
		split_screen = true   # one camera behind each character; main.gd shows the one being played
		swapped = false
	_apply_sound()


## Godot's built-in "ui_accept" only lists Enter / Space, so Cross (and Xbox A) did nothing in
## the menus. Any controller's Cross now confirms the focused menu button too.
func _controller_confirms_menus() -> void:
	var cross := InputEventJoypadButton.new()
	cross.button_index = JOY_BUTTON_A
	cross.device = -1   # every controller
	if not InputMap.action_has_event("ui_accept", cross):
		InputMap.action_add_event("ui_accept", cross)


func t(key: String) -> Variant:
	if touch and TOUCH_TEXTS[language].has(key):
		return TOUCH_TEXTS[language][key]
	return TEXTS[language].get(key, key)


## Two players side by side on this screen, each in their own half.
func halves() -> bool:
	return split_screen and not touch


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
	cfg.save(PATH)
