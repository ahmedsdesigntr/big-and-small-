# big-and-small-
game jam oyunumuz marajel takimi

**Giant & Fairy (Dev ve Peri)**: 2 kişilik co-op 3D bulmaca oyunu. Savaştaki iki ırktan Dev Kaya ve Peri Lira, Mavren'in villasına kilitlenir; kaçmak ve savaşı bitirmek için birlikte çalışmak zorundadırlar.

Tam plan (hikâye, 7 aşama, roller, 40 saatlik takvim, kişi başı görev listeleri): https://claude.ai/artifact/Vo4p1ajKkFG7Lci8U4U2kt

## Kurulum (herkes)

1. **Godot 4.7.2**'yi kurun (standart sürüm, .NET değil); hepimiz **aynı** sürümde olmalıyız: https://godotengine.org/download
2. `git clone https://github.com/ahmedsdesigntr/big-and-small-.git`
3. Godot Project Manager → **Import** → klonlanan klasördeki `project.godot` dosyasını seçin.
4. **F5**'e basın. Oyun bölünmüş ekranda 1. aşamayla (kilitli yatak odası) açılır: sol yarı Kaya, sağ yarı Lira.
   Eski test odası için `scenes/rooms/room_00_test.tscn`'yi açıp **F6**'ya basın.

## Kontroller

| | Kaya, Dev (3D model) | Lira, Peri (mavi) |
| --- | --- | --- |
| Kol | 1. PS kolu | 2. PS kolu |
| Yürü (kameranın baktığı yöne göre) | Sol çubuk / WASD | Sol çubuk / ok tuşları |
| Kamerayı çevir | Sağ çubuk / Z, X | Sağ çubuk / J, L |
| Zıpla | Çarpı / Boşluk | Çarpı / Enter |
| Kullan (kol çek, ipucu al) | Kare / F | Kare / `/` |
| İt | Ağır şeylere doğru yürü | (itemez) |
| Ruh yürüyüşü | | Daire / `.` : ruh çıkar, çubukla yönlendir; tekrar bas: beden oraya sıçrar |
| Ruhu geri çağır | | R1 / `,` : ruh döner, beden yerinde kalır |

1. aşamanın çözümü: Lira ruhunu kafesin parmaklıklarından geçirip dışarı sıçrar. Kaya dolabı kapının önünden iter. Lira ruhunu soldaki parmaklıklı pencereden koridora geçirir, bedeni de oraya sıçrar ve kapının yanındaki kolu çeker. İpucu komodinin üstünde. İkisi koridordaki yeşil çıkışa girince aşama biter.

Test odasında denenecekler:
- Gri blok 1,5 m yüksekliğinde: Lira üstüne zıplayabilir, Kaya zıplayamaz.
- Ortadaki çit: tahta **parmaklıklar** iki bedeni de durdurur ama Lira'nın ruhu içinden geçer. Koyu **demir** duvar ruhu da durdurur.
- Kaya tarafındaki parlayan taş yalnız Lira'nın ruhu dışarıdayken görünür (ruh gözü).
- Ruh 4 saniye sürer ve 8 m'ye kadar gider. Lira'nın bedeni bir duvarın içine sıçramaz.

Steam açıksa Steam Input kolları ele geçirebilir: test ederken Steam'i kapatın.

## Fizik katmanları (parça yapanlar için)

| Katman | Ne için |
| --- | --- |
| 1 | Bedenler için katı olan her şey (zemin, duvar, parmaklık, sandık) |
| 3 | Ruhu ve kamerayı da durdurur: oda duvarları, zemin, kapılar, demir. Bunlar 1 + 3 katmanlarını kullanır (collision_layer = 5) |

`spirit_only` grubundaki node'lar gizli başlar ve yalnız Lira'nın ruhu dışarıdayken görünür.

## Parçalar (scenes/parts/)

| Parça | Nasıl kullanılır |
| --- | --- |
| `bars.tscn` | 3 m geniş, 2,5 m yüksek. Bedenler geçemez, Lira'nın ruhu geçer |
| `iron_wall.tscn` | 3 m geniş, 2,5 m yüksek. Bedenleri ve ruhu durdurur |
| `wardrobe.tscn` | Yalnız Kaya'nın itebildiği ağır dolap (`pushable.gd`; sandıklar için de kullanılır) |
| `lever.tscn` | Kare ile çekilir, `toggled(true)` gönderir. `who`: "any", "Kaya" ya da "Lira" |
| `door.tscn` | `trigger`'a bir kol bağlayın; kol çekilince açılır. `lift`: kaç metre kalkar (eksi: yere gömülür) |
| `clue.tscn` | Kare ile alınır, `text` ekranda kart olarak çıkar |
| `exit.tscn` | İkisi birden içine girince aşama biter, `message` ekranda çıkar |

## Testler

İki otomatik test var. Proje klasöründen:
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_spirit.gd` (ruh yürüyüşü)
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_room_01.gd` (1. aşama baştan sona)
Her kontrol için PASS/FAIL yazar. `player.gd`, `lira.gd`, parçalar ya da `room_01` değişince çalıştırın.

## Kim neye dokunur (Git çakışmasını önler)

| Klasör | Sahibi |
| --- | --- |
| `scripts/player.gd`, `scripts/lira.gd`, `scenes/characters/` | 1. kişi: oyuncu programcısı |
| `scenes/parts/`, diğer `scripts/` | 2. kişi: dünya programcısı |
| `art/characters/` | 3. kişi: karakter sanatçısı |
| `scenes/rooms/`, `art/environment/` | 4. kişi: bölüm kurucu ve test |
| `story/`, `ui/`, `audio/` | 5. kişi: hikâye, arayüz ve ses |

Kurallar: başlamadan önce pull yapın, küçük ve sık commit edin, `.godot/` klasörünü asla commit etmeyin (zaten yok sayılıyor).
Bir oda = bir sahne dosyası (`room_01.tscn`, `room_02.tscn`...), böylece iki kişi aynı odayı düzenlemez.

## Ölçek

1 Godot birimi = 1 metre. Kaya 3 m, Lira 1 m, Mavren 2 m. Duvarlar 5 m yüksek, böylece arkadaki kameralar odanın içinde kalır. Bölünmüş ekran: her oyuncunun arkasında kendi kamerası var (`scripts/camera_rig.gd`); `main.gd` hangi odanın açılacağını seçer.
