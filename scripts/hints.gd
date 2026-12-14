extends Node
## Help for players who are stuck (main.gd makes one). Each room is a list of steps, in order; the first one not
## done yet is where the players are. When that step does not change for FIRST seconds one of the two says
## something about it; LATER seconds after that they say it plainly. Asking (the phone's "?" button, H, or
## D-pad up) gives the next one at once. Doing the step, or leaving the room, starts over; dying does not.

const FIRST := 75.0
const LATER := 60.0
const SHOWN := 9.0
const LEAVE := ["Exit.done", "", ["Işıklı daire çıkış. İkimiz de orada olmalıyız.", "The circle of light is the way out. We both have to be there."],
		["İkimiz de ışıklı dairenin içinde duralım ve aynı anda işaret verelim.", "Let's both stand inside the circle of light and give the sign together."]]
const PAGE := ["Page.is_taken", "", ["Buralarda kitaptan kopmuş bir sayfa olmalı.", "A torn page must be around here."],
		["Altın gibi parlayan sayfayı almadan çıkış açılmaz.", "Take the page that glows like gold; the exit stays shut without it."]]
## room -> [what must be true, who does it ("" = either), [vague TR, EN], [plain TR, EN]]
## "Node.property" is done when it is true, "Node.gone" when the node was smashed, "Node.phase>1" compares.
const STEPS := {
	0: [
		["Lever.pulled", "Lira", ["Kafesin parmaklıkları bedenini tutar, ama ruhunu tutamaz.", "Those bars hold your body, not your spirit."],
			["Ruhunu kafesten çıkar, bedenini ona sıçrat. Sonra duvardaki parmaklıktan da öyle geç: kol koridorda.", "Send your spirit out of the cage and leap to it. Pass the barred vent the same way: the lever is in the corridor."]],
		["WardrobePlate.pressed", "Kaya", ["Şu dolap ağır. Tam senlik.", "That wardrobe is heavy. Just your thing."],
			["Dolabı, yerde parlayan taşın üstüne kadar it.", "Push the wardrobe onto the glowing stone in the floor."]],
		PAGE, LEAVE],
	1: [
		["Book2.pulled", "Lira", ["Yukarıdaki balkonda kitaplar var. Oraya kendin çıkamazsın…", "There are books up on the balcony. You can't get there alone…"],
			["Kaya seni balkona fırlatsın. Ruh gözünle bak: rünlü kitabı çek.", "Let Kaya throw you onto the balcony. Look with your spirit: pull the book with the rune."]],
		["HiddenDoor.is_open", "Kaya", ["Yerdeki taşların ikisi farklı. Ruhum görebilir.", "Two of the floor tiles are different. My spirit can see them."],
			["İki rünlü taşın üstüne birer sandık koy. Rünsüz taşlara dokunma.", "Put one crate on each of the two tiles with runes. Leave the plain ones alone."]],
		PAGE, LEAVE],
	2: [
		["LedgePlate.pressed", "Lira", ["Yerdeki ızgaralardan sıcak hava çıkıyor. Kanatların var, değil mi?", "Hot air comes out of those grates. You do have wings, don't you?"],
			["Kaya ızgaraların üstünü açsın. Sonra zıpla, tuşu basılı tut ve süzülerek pencere pervazındaki taşa kon.", "Let Kaya clear the grates. Then jump, hold the button and glide up to the stone on the window ledge."]],
		["Page.is_taken", "Kaya", ["Ben taşın üstünde durdukça merdiven aşağıda kalır.", "The stairs stay down while I stand on this stone."],
			["Lira taşın üstünde beklesin. Sen merdivenden yukarı çık, sayfa orada.", "Lira waits on the stone. You climb the stairs; the page is up there."]],
		LEAVE],
	3: [
		["CrackedPots.gone", "Kaya", ["Bu taşların hepsi sağlam değil. Ruhum hangilerinin sağlam olduğunu görür.", "Not all of these tiles will hold. My spirit can see which ones do."],
			["Yalnız rünlü taşlara basarak çukuru geç. Karşıda saksılardan duvarın önünde yere vur.", "Cross the pit on the tiles with runes only. On the other side, pound the ground by the wall of pots."]],
		["GardenGate.is_open", "Kaya", ["Bahçe kapısı bir ağırlık bekliyor.", "The garden gate is waiting for a weight."],
			["Sandığı büyük ağırlık taşının üstüne it ya da taşıyıp bırak.", "Push the crate onto the big weight stone, or carry it there."]],
		PAGE,
		["Exit.done", "", ["İki kapı, iki yol. Hangisi?", "Two doors, two roads. Which one?"],
			["Kırmızı kapı doğrudan İblis'e, altın kapı efsanevi silahlara gider. Seçtiğimiz kapıda birlikte duralım.", "The red door leads straight to the Demon, the gold one to the legendary weapons. Let's stand together at the one we choose."]]],
	4: [
		["Gate1.locked", "Lira", ["Ben kapıyı kaldırabilirim. Ama ikimiz birden geçemeyiz.", "I can lift the gate. But we can't both walk under it."],
			["Kaya kapıyı kaldırıp tutsun, sen altından geç ve arkadaki kolu çek.", "Kaya lifts the gate and holds it; you run under and pull the lever behind it."]],
		["Gate2.locked", "Lira", ["İkinci kapının kolu görünmüyor. Parmaklıkların arkasına bak.", "The second gate's lever is out of sight. Look behind the bars."],
			["Kaya ikinci kapıyı tutsun. Altından geç, ruhunla parmaklığı aş, zıplayıp kanat çırparak yüksekteki kolu çek.", "Kaya holds the second gate. Run under it, pass the bars with your spirit, then jump and flap up to the high lever."]],
		LEAVE],
	5: [
		["Bookcase.is_open", "Lira", ["O kol kanatların için bile yüksek. Benim omzum ise epey yüksekte.", "That lever is too high even for your wings. My shoulder is quite high, though."],
			["Omzuma çık, seni kolun altına taşıyayım, oradan çek.", "Climb onto my shoulder, I'll carry you under the lever, and you pull it."]],
		["Door.is_open", "Lira", ["Kitaplığın arkasında bir geçit var. Dar yerler senin işin.", "There is a passage behind the bookcase. Narrow places are your kind of thing."],
			["Çukuru uçarak, parmaklığı ruhunla geç. Çalışma masasının yanındaki kol kapımı açar.", "Fly over the pit and pass the bars with your spirit. The lever by the desk opens my door."]],
		LEAVE],
	7: [
		["Mirror2.lit", "Kaya", ["Ay ışığı bir yere gitmek istiyor. Büyük ayna onu yanlış yöne yolluyor.", "The moonlight wants to go somewhere. The big mirror sends it the wrong way."],
			["Büyük taş aynayı çevir, sonra ışığın önündeki sandığı kaldırıp kenara koy.", "Turn the big stone mirror, then lift the crate out of the light and put it aside."]],
		["Mirror3.lit", "Lira", ["Işık parmaklıktan geçer. Senin gibi.", "Light passes through bars. So do you."],
			["Parmaklığın bu yanındaki küçük gümüş aynayı çevir ki ışık karşı odaya geçsin.", "Turn the little silver mirror on this side, so the light passes through the bars."]],
		["Lens1.lit", "Lira", ["Karşı odada bir gümüş ayna daha var.", "There is another silver mirror in the far room."],
			["Ruhunla parmaklığı aş, oradaki gümüş aynayı çevir ve ışığı yakındaki ay taşına düşür.", "Pass the bars with your spirit, turn the silver mirror there and send the light to the moonstone next to it."]],
		["Lens2.lit", "", ["Bir ay taşı daha karanlıkta duruyor. Işığın iki aynaya birden ihtiyacı var.", "One more moonstone is still dark. The light needs both of these mirrors."],
			["Lira gümüş aynayı geri çevirsin, Kaya büyük aynayı çevirsin: ışık duvardaki ay taşına ulaşsın.", "Lira turns the silver mirror back and Kaya turns the big one, so the light reaches the moonstone on the wall."]],
		LEAVE],
	8: [
		["Lever.pulled", "Lira", ["Kulenin asansörü bir terazi. Ben ağırım, sen hafifsin…", "The tower's lift is a pair of scales. I am heavy, you are light…"],
			["Kaya yerdeki ağırlık plakasında dursun, sen asansöre bin. Yukarıdaki kolu çek.", "Kaya stands on the weight plate, you step onto the lift. Pull the lever up there."]],
		["Lift.counter>5", "Kaya", ["Seni yukarı kaldırmak için senden ağır bir şey lazım.", "To lift you, we need something heavier than you."],
			["İki sandığı da ağırlık plakasının üstüne koy. Biri yetmez.", "Put both crates on the weight plate. One is not enough."]],
		["Exit.done", "", ["Sarkaç hep aynı tempoda sallanıyor. Dinle.", "The pendulum always keeps the same beat. Listen."],
			["Asansörle çık, sarkaç yana gidince köprüden koş. İkimiz de ışıklı daireye varalım.", "Ride the lift up and run over the bridge while the pendulum is off to the side. We both have to reach the circle of light."]]],
	6: [
		["Demon.phase>0", "", ["Kalkanı altı kristal besliyor. Amber olanlar benim, mavi olanlar senin.", "Six crystals feed his shield. The amber ones are the giant's, the blue ones the fairy's."],
			["Kaya amber kristallerin yanında yere vursun. Lira mavi olanlara ulaşsın: kanatla, ruhla, sıcak havayla ya da Kaya'nın fırlatmasıyla.", "Kaya pounds the ground by the amber crystals. Lira reaches the blue ones: with her wings, her spirit, the hot air, or a throw from Kaya."]],
		["Demon.phase>1", "", ["Kırmızı daireler nereye vuracağını söylüyor. Vurduktan sonra yorulur.", "The red circles tell where he will strike. After a strike he is tired."],
			["Dairelerden çıkın; pençesini yere vurunca sersemler, o an saldırın. Yan yanayken vuruşlar daha güçlü.", "Get out of the circles; when his claw hits the ground he is dazed: strike then. Side by side your hits are stronger."]],
		["Demon.phase>2", "", ["Kalbi açıkta. Bunu yalnız yapamayız.", "His heart is open. We can't do this alone."],
			["Lira, Kaya'nın omzuna çıksın. Kalbe yaklaşıp birlikte vurun.", "Lira climbs onto Kaya's shoulder. Walk up to the heart and strike together."]]],
}

var main: Node
var level := 0                  ## hints already given for this step
var waited := 0.0               ## seconds since the step, or the last hint, began
var _step := ""                 ## "room/step" the count is for


func _process(delta: float) -> void:
	if not main.room or main.cinematic or get_tree().paused:
		return
	var at := "%d/%d" % [main.room_index, step()]
	if at != _step:
		_step = at
		level = 0
		waited = 0.0
	waited += delta
	if step() >= 0 and level < 2 and waited >= (FIRST if level == 0 else LATER):
		ask()


## Says the next hint for where the players are (the plain one again once it was said).
func ask() -> void:
	var i := step()
	if i < 0:
		return
	level = mini(level + 1, 2)
	waited = 0.0
	var s: Array = STEPS[main.room_index][i]
	var speaker: String = {"Kaya": "Lira", "Lira": "Kaya"}.get(s[1], ["Kaya", "Lira"].pick_random())   # to the one who has to do it
	main.polish.say(speaker, s[1 + level][1 if Settings.language == "en" else 0], SHOWN)
	Sound.play("ui_hover", -4.0)


## The first step not done yet, -1 = none.
func step() -> int:
	var steps: Array = STEPS.get(main.room_index, [])
	for i in steps.size():
		if not _done(steps[i][0]):
			return i
	return -1


func _done(what: String) -> bool:
	var parts := what.split(".")
	var node: Node = main.room.get_node_or_null(parts[0])
	if parts[1] == "gone":
		return node == null or node.is_queued_for_deletion() or not node.visible
	if node == null:
		return false
	var compare := parts[1].split(">")
	var value: Variant = node.get(compare[0])
	return value != null and (value > int(compare[1]) if compare.size() > 1 else bool(value))
