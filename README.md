# big-and-small-
game jam oyunumuz marajel takimi

**Giant & Fairy (Dev ve Peri)**: 2 kişilik co-op 3D bulmaca oyunu. Doğuştan düşman Dev Kaya ve Peri Lira, Mavren'in büyülü evine kilitlenir; kaçmak için birlikte çalışıp eski bir kitabın 6 kayıp sayfasını bulmaları gerekir.

Tam plan (hikâye, 7 aşama, roller, 40 saatlik takvim, kişi başı görev listeleri): https://claude.ai/artifact/Vo4p1ajKkFG7Lci8U4U2kt

## Kurulum (herkes)

1. **Godot 4.7.2**'yi kurun (standart sürüm, .NET değil); hepimiz **aynı** sürümde olmalıyız: https://godotengine.org/download
2. `git clone https://github.com/ahmedsdesigntr/big-and-small-.git`
3. Godot Project Manager → **Import** → klonlanan klasördeki `project.godot` dosyasını seçin.
4. **F5**'e basın. Oyun ana menüyle açılır: Başla, Bölüm seç, Karakter seçimi, Ayarlar (dil Türkçe/İngilizce, ses aç/kapa, ses düzeyi, bölünmüş/tek ekran), Çıkış. Menü kolla da gezilir (yön / sol çubuk, Çarpı onay, Daire geri). Ayarlar `user://settings.cfg`'ye kaydedilir.
   Oyun It Takes Two gibi bölünmüş ekranda oynanır: sol yarı 1. oyuncu, sağ yarı 2. oyuncu. Karakter seçiminde 1. oyuncu Kaya ya da Lira olabilir.

Oyun içinde:
- **Tab**: bölünmüş ekran ↔ sabit oda kamerası (tek ekran, yalnız gerekirse).
- **1–7**: o odaya atla (test için). Oda bitince oyun 3 saniye sonra sonraki odaya geçer.
- Eski test odası: `scenes/rooms/room_00_test.tscn`'yi açıp **F6**.

## Kontroller

| | Kaya, Dev (5 m, 3D model) | Lira, Peri (0,5 m, parlayan mavi) |
| --- | --- | --- |
| Kol | 1. PS kolu | 2. PS kolu |
| Yürü (kameranın baktığı yöne göre) | Sol çubuk / WASD | Sol çubuk / ok tuşları |
| Kamerayı çevir | Sağ çubuk / Z, X | Sağ çubuk / J, L |
| Zıpla | Çarpı / Boşluk | Çarpı / Enter; havada tekrar bas: kanat çırp (en fazla 2); basılı tut: süzül |
| Kullan (kol çek, sayfa al) | Kare / F | Kare / `/` |
| Kaldır / yere bırak | Kare / F (yanındaki sandık ya da Lira) | (Kaya'nın elindeyken Çarpı: atla) |
| Fırlat | Daire / E (kaldırmışken; yerde sarı işaret iniş yerini gösterir) | |
| Yere vur | R1 / Q (havadaysa önce aşağı çakılır) | |
| Destek (demir kapıyı tut) | Daire / E (elleri boşken demir kapının yanında; tekrar: bırak) | |
| Omuza bin / in | | Üçgen / M (Kaya'nın yanında; tekrar ya da Çarpı: in) |
| Çıkış hareketi | Üçgen / R (çıkışta, ikiniz 0,5 sn içinde) | Üçgen / M (çıkışta) |
| İt | Ağır şeylere doğru yürü | (itemez) |
| Koş (basılı tut) | R2 ya da L3 / Shift | R2 ya da L3 / B |
| Çömel (basılı tut) | L1 / C | L1 / N |
| Pes et (öl, oda baştan başlar) | Share (PS5: Create) / K | Share (PS5: Create) / O |
| Saldır (gizli parşömen 5 / 6 kuşanılıysa onun gücü) | L2 / G: 3 ağır savurma yumruk, sonra elleri enerjiyle dolar; 4. basış alkış dalgası (Çelik Eldivenler hasarı artırır) | L2 / P: ışık kıvılcımı (Işık Asası) |
| Kuşan / çıkar | Sağ yön tuşu / T | Sağ yön tuşu / U |
| Kral'a kilitlen (yalnız İblis savaşında; kamera ona döner, saldırılar ona gider) | R3 / V | R3 / I |
| Odayı baştan başlat | Dokunmatik yüzey / Backspace | Dokunmatik yüzey |
| Duraklat (menü: Devam, Odayı baştan başlat, Karakter seçimi, Ayarlar, Ana menü, Çıkış) | Options / Esc | Options |
| Ruh yürüyüşü | | Daire / `.` : ruh çıkar, çubukla yönlendir; tekrar bas: beden oraya sıçrar |
| Ruh uçuşu | | Ruh dışarıdayken: Çarpı / `Enter` yüksel, Kare / `/` alçal (en fazla +3 m) |
| Ruhu geri çağır | | R1 / `,` : ruh döner, beden yerinde kalır |

## Odalar (plana göre, gri kutularla)

| Dosya | Oda | Çözüm |
| --- | --- | --- |
| `room_01` | Kilitli yatak odası | Lira ruhla kafesten çıkar; Kaya dolabı kapıdan iter; Lira ruhla parmaklıklı menfezden koridora geçip kolu çeker; sayfa komodinde |
| `room_02` | Kütüphane | Kaya Lira'yı 7 m'lik balkona fırlatır; 6 kitaptan rünü olanı (ruh gözüyle görünür) çekince gizli kapı açılır; sayfa gizli rafta |
| `room_03` | Avlu (ara bölüm) | Alçak çıkıntılarda kanat; Kaya sandıkları iter, molozu yere vurur; Lira sıcak hava sütunlarıyla pencere çıkıntısına çıkıp köprüyü indirir; sayfa tablonun altında |
| `room_04` | Sera | Çukurun üstündeki taşlardan yalnız rünlü olanlar Kaya'yı taşır; Kaya saksı duvarını yıkar; sandığı ağır plakaya iter, bahçe kapısı açılır; sayfa mezarlarda |
| `room_05` | Demir galeri | Kaya 1. demir kapıyı tutar, Lira altından geçip öbür taraftaki kolla kapıyı Kaya için açar; 2. kapıyı tutarken Lira parmaklıklı yan odaya geçip o kapıyı açan kolu çeker; gizli parşömen (Çelik Eldivenler) sonda |
| `room_06` | Mavren'in çalışma odası | 6 m'lik kol omuzdan çekilir, kitaplık kayar; Lira çukur + parmaklık yolundan masaya gider, Kaya'nın kapısını açar; Kaya demir kutuyu kırar, gizli parşömen (Işık Asası) çıkar |
| `room_07` | Balo salonu (İblis savaşı) | **Kalkan:** 3 kristal (yerde → yere vur; tavanda → fırlat + sıcak hava; parmaklık arkasında → ruh) kalkanı besler; İblis gölgeyle uyararak uzaktan darbe atar. **Öfke:** üstünüze sıçrar (gölge 1 sn önce uyarır), inince 2 sn sersem kalır; Kaya yanında yere vurursa darbe yer, 3 darbede diz çöker. **Birlikte:** avize üstüne düşüp kafes olur; Kaya kaldırır (Daire), Lira altından geçer, ikisi birlikte Üçgen = son darbe, ardından son ekranı. Vurulan ölürse yalnız o evre baştan başlar |

Plandaki bütün yetenekler hazır: yürüme, zıplama, itme, ruh yürüyüşü, ruh gözü, kaldır/fırlat, yere vurma (`smash()`), kanat çırpma, süzülme (`is_gliding()` + `ride_updraft()`), destek (`hold()/release()`), omuz, çıkış hareketi.
Çıkış hareketi şimdilik `press_button` animasyonunu oynatır; baş selamı, yumruk tokuşturma ve çak bir beşlik animasyonları gelince `play_gesture()` değişecek.

Test odasında denenecekler:
- Gri blok 1,5 m yüksekliğinde: Lira üstüne zıplayabilir, Kaya zıplayamaz.
- Ortadaki çit: tahta **parmaklıklar** iki bedeni de durdurur ama Lira'nın ruhu içinden geçer. Koyu **demir** duvar ruhu da durdurur.
- Kaya tarafındaki parlayan taş yalnız Lira'nın ruhu dışarıdayken görünür (ruh gözü).
- Ruh 5 saniye sürer, 8 m'ye kadar gider ve gövdenin 3 m üstüne kadar çıkabilir (Lira'nın kendi erişimi kadar: fırlatma/omuz bulmacaları bozulmaz). Lira'nın bedeni bir duvarın içine ya da zemini olmayan havaya sıçramaz.

Ölme: çukura ya da boşluğa düşen (ya da Share'e basan) karakter ölüm animasyonunu baştan sona oynatır (Kaya ~3 sn, Lira ~2,4 sn), sonra oda baştan başlar (planda can yok).
Kol çekerken ve sayfa alırken karakter "düğmeye basma" animasyonunu oynatır.
Oyun açılınca ekranda hangi kolun hangi karaktere bağlı olduğu yazar ("kol yok, klavye" yazıyorsa Godot o kolu görmüyor).
Animasyon kodundaki eski klavye test tuşları (B, O, C, K, Shift) kapalı; ikinizi birden etkilemiyorlar.

Steam açıksa Steam Input kolları ele geçirebilir: test ederken Steam'i (ve DS4Windows'u) kapatın.

## Hikâye: 4 sayfa ve 2 gizli parşömen

Mavren'in kitabından **dört sayfa** koparıldı. Her sayfa alınınca oyun durur ve **sayfanın sinematiği** oynar
(`scenes/story/page_cinematic.gd`, giriş videosundaki eski sayfa gibi: mürekkep çizimler, Mavren'in sesi, efektler).
Sinematik bitince parşömen parçası gelir. Atla: Options / Esc (4. sayfada seçime atlar).
1. sayfadan sonra odada kısa bir sahne oynar (`scenes/story/page_reaction.gd`): sayfa Kaya'nın elinde, Lira üstünde uçuyor, şok olup birbirlerine bakarlar ve ikisi birden "Bu… gerçek mi?" der; sonra oyun devam eder. 2. sayfadan sonra ara sahne yok, oyun hemen devam eder; Lira ve Kaya oynarken konuşur (`scenes/story/page_banter.gd`): "Büyücüler… yarı dev, yarı peri mi? Bu gerçek olamaz." / "Duvarlardaki o ihtiyar… o da onlardan biri mi?" (lambalar titrer, bir fısıltı). 3. sayfadan sonra da öyle: Kaya "Dev Kralı… dedem, perilerin onu zehirlediğini söylerdi." / Lira "Bize de Kraliçemizi uykusunda bir devin ezdiği söylendi." / Kaya "Belki… ikimize de gerçek söylenmedi." Sinematikler kısa tutuldu: Mavren biraz daha hızlı okur, satırlar arasında bekleme yok.

| Sayfa | Oda | Ne anlatıyor |
| --- | --- | --- |
| 1 · Barış | Yatak odası | "Savaş hep vardı" bir yalan: devler ve periler yan yana yaşadı, kalplerini paylaştı; karanlıkta biri bu barışı kıskandı |
| 2 · Büyücüler | Kütüphane | Sevgilerinden Büyücüler doğdu, ikisinden de güçlü; gölge iki ırkın birleşen gücünden korktu |
| 3 · İhanet | Avlu | Dev Kralı ve Peri Kraliçesi'ni öldüren el ne dev ne periydi; her ırk diğerini suçladı, savaş başladı, Büyücüler avlandı; gölge güldü |
| 4 · İblis | Sera | Gölgenin adı İblis (kralları öldürdü, mektupları taklit etti, savaşı başlattı). Mavren son Büyücü, annesi peri, babası dev; Kaya ve Lira'yı en çok nefret ettikleri için seçti. **Eski Dev Kralı'nın çelik eldivenleri ve Peri Kraliçesi'nin ışık asası iki gizli parşömende.** Sonra **seçim** |

**4. sayfa ve iki kapı:** Mavren karanlıkta **ışıktan bir figür** olarak belirir ve hemen kahramanlarla konuşur; o anlatırken anıları ışıkla çevresinde belirir (annesi ve babası altın, Büyücüler mavi, iki halk yan yana). İblis'in adı geçince arkasında kırmızı ışıkla İblis, öldürülen krallar ve savaş belirir. Silahlar ve seçim yine eski sayfada anlatılır (çelik eldivenler, ışık asası, iki gizli parşömen). Sonra sayfa yanar ve bahçede, mezarların iki yanında **iki kapı yerden yükselir** (`scenes/story/story_doors.gd`): **kırmızı kapı "İBLİS"** → seradan doğrudan balo salonuna (oda 7); **altın kapı "EFSANEVİ SİLAHLAR"** (odanın kendi çıkışı) → önce demir galeri (oda 5) ve çalışma odası (oda 6), sonra balo salonu. Kapı da bir çıkıştır: ikiniz kapının ışıklı zeminine durup birlikte Üçgen'e basarsınız. Oda baştan başlarsa kapılar zaten oradadır.

**5. parşömen (çelik eldivenler):** kısa bir sahne. Parşömen kendi kendine yazar: *"Bir devin gururu… yumruklarıdır."* (Mavren'in sesi, `S5_A`), alevli iki yumruk çizimi belirir ve tutuşur. Sonra demir galeride Kaya parşömeni elinde tutar; parşömen yanar, eski Dev Kralı'nın çelik eldivenleri (`hand_weapon.gd` modeli) önünde belirir, yumruklarına uçar ve Kaya bir kez vurur. Toplam ~10 sn; Esc/Options ile geçilir (geçilse de eldivenler verilir).

**İblis'in ölüm sahnesi (`scenes/story/boss_death.gd`):** son darbeden hemen sonra, kendi kamerasıyla (sinema bantları, altyazı): İblis kalbindeki ışık kılıcıyla geriye sendeler: *"HAYIR! Hayır… bu imkânsız!"*; balo salonu yıkılmaya başlar (tavandan taşlar yağar, yanına büyük kubbe parçaları düşer, sütunlar duvar boyunca devrilir, aynalar patlar, rün dairesi titrer, kırmızı ışık, gümbürtü, sarsıntı): *"Bütün gücüm…"*; zırhının çatlaklarından ışık fışkırır, çığlık atar (*"AAAAAAGHHH!"*), çöküp küle döner; beyaz bir parlama, sonra siyah. Sesler `audio/voice/boss/` (çevrimdışı Türkçe TTS, hafif iblis efekti). Atla: Esc / Enter / Cross / Options.

**Son sahnesi (`scenes/story/ending.gd`):** ölüm sahnesinin siyahından doğrudan oynayan kısa bir film (~57 sn), sonra emeği geçenler ve bitiş ekranı. Siyah ekranda *"Beş yıl sonra…"*; güneşin pencereden girdiği sıcak bir kulübe mutfağı, masada yemek; Lira (artık Kaya'nın karısı): *"Yemek hazır, canım!"*, Kaya: *"Geliyorum, aşkım!"*; Kaya dört yaşındaki Büyücü oğullarını omzunda taşıyarak gelir, birlikte yerler, çocuk büyüyle elmayı annesine uçurur, gülerler. Sonra kasaba (dev evleri ve mantar peri evleri, devin omzunda bir peri), meyhanede devlerle perilerin kadeh kaldırması, çayırda büyü güçleriyle oynayan küçük Büyücüler (insan çocukları; cübbe ve sivri şapka, ışık küreleri, rün çemberi, ışık sütununda yükselen oğulları); gökyüzü ve anlatıcı: *"O günden beri… devler ve periler, sonsuza dek barış ve uyum içinde, birlikte yaşadılar."* → *SON*. Görüntü `video/ending.ogv` (yapay zekâyla üretilmiş 7 klip, birleştirildi), ses `audio/music/ending_film.ogg` (müzik, sesler ve efektler görüntüye göre miksli); altyazılar oyunda çizilir (TR/EN). Ardından emeği geçenler: koyu meyhane tahtaları üzerinde altın meyhane yazısıyla (Pirata One ve Cinzel Decorative yazı tipleri, SIL OFL) yukarı kayan liste: Hikâye ve Animasyonlar · Zeyd Masri, Karakter Tasarımları · Murad Alsalom, Koordinasyon ve Görevler · Ahmet Watfe, Oda Dekorasyonu · Muhammet Haj Othman, Test ve İnceleme · Abdulrahman Jabouli, Müzik ve Ses Efektleri · ElevenLabs; sonunda *"Oynadığınız için teşekkürler!"* ortada durur. Esc/Enter/Cross/Options filmde emeği geçenlere, emeği geçenlerde sona atlar. Lira/Kaya çağrısı ve anlatıcı şimdilik yedek seslerle (ElevenLabs kredisi bitti); `audio/voice/ending/` dosyaları değiştirilip ses yeniden miksleniyor.

| Gizli parşömen | Oda | Ne veriyor |
| --- | --- | --- |
| 5 | Demir galeri | **Çelik Eldivenler** (eski Dev Kralı'nın): Kaya çelik yumruk atar (yakın dövüş). İblis'in zayıf noktası: daha uzun sersem kalır |
| 6 | Çalışma odası | **Işık Asası** (Peri Kraliçesi'nin): Lira ışık atar (uzak dövüş). İblis'i en kolay bu ışık yıkar |

**6. parşömenin sinematiği** (`scenes/story/scroll_cinematic.gd`, ilk alınışta, 5. parşömeninki gibi kısa): eski kâğıtta mürekkeple bir kalp çizilir, içinden çiçekler büyüyüp açar, yazı yazılır: "Bir perinin gücü… kalbinden gelir." Çizim mavi ışıkla parlar, kâğıt kenarlarından yanar. Sonra odada: Lira rün dairesinin üstünde süzülür, parşömen bir ışık çizgisine dönüşüp Işık Asası olur ve Lira'nın eline uçar. Kâğıt kısmında Peri Kraliçesi'nin sesi bu cümleyi söyler (`audio/voice/pages/SC6.ogg`). Atla: Options / Esc.

**Videolar** (`scenes/story/video_clip.gd`, tam ekran, oyun altta durur; atla: Cross / Options / Enter / Esc):
6. parşömen ilk alınınca `scenes/story/scroll6.ogv` (bu video varsa yukarıdaki çizimli sahnenin yerine oynar),
balo salonuna her oyunda ilk girişte `scenes/story/boss_entrance.ogv`.
Video yoksa eski sahne oynar. (Son sahne oyunun içinde oynar, aşağıya bakın: `scenes/story/ending.gd`, HD film + altyazı + emeği geçenler; `scenes/story/ending.ogv` onun bir kaydı, kullanılmıyor.) Yeni video: `ffmpeg -i in.mp4 -c:v libtheora -q:v 9 -c:a libvorbis -q:a 6 out.ogv`.

Parşömenler isteğe bağlı: alınmazsa da oda geçilir ama İblis savaşı zorlaşır. Altı parşömen parçasının hepsi (4 sayfa + 2 gizli parşömen) toplanınca Kralların Sırrı açılır.
Silah her oyuncunun ekranının **sağındaki yuvada** görünür. **L2** kullanır, **sağ yön tuşu** kuşanır / çıkarır (klavye: Kaya G / T, Lira P / U).
Sesler: `audio/voice/pages` (Mavren), çizimler: `scenes/story/art`. Silahların görünümü Murat'ın tasarımıyla değişecek: `scenes/parts/fairy_bolt.gd` (ışık), `kaya.gd` içindeki `_punch_flash()` (yumruk), `ui/equip_hud.gd` (yuva).


### İblis'le dövüş (20 m'lik Hayalet Kral, 3 evre)

1. **Kalkan:** Dört kristal kalkanı besler (her biri kalkana renkli bir enerji ışınıyla bağlı). İki amber **dev kristalini** yalnız Kaya kırar (R1 yere vur ya da yumruk), iki mavi **peri kristalini** yalnız Lira kırar (□ ya da ışığı). Yanlış kişi vurursa kristal seker. Kral ateş püskürür: aynı anda 3 mor ateş topu (biri Kaya'ya, biri Lira'ya, biri aralarına); yerdeki halkalar nereye düşeceğini gösterir. Düştüğü yerde 4,5 sn yanan bir alan kalır: içinde duran saniyede 1 kalp kaybeder ve yarı hızla yürür (Lira üstünden süzülürse yanmaz). Bütün saldırılar kalkana çarpar.
2. **Öfke (10 can):** Kral sırayla ateş püskürür ve ultisini yapar: kılıcını başının üstüne kaldırır, kılıç kırmızı yanar, oyuncuların olduğu yerde kırmızı bir rün dairesi 2,4 sn dolar, sonra kılıcı dairenin içine savurur ve zemine saplar.
   Kılıç zemine takılır: yerden **göğsündeki parlayan kalbe** uzanan bir yokuş olur.
   - **Kaya**, kılıcın dibine gidip **Daire** ile tutar. Kimse tutmazsa Kral 2,5 saniyede kılıcı çeker; Kaya tutarsa 8 saniye (gizli parşömen 5 ile 11) takılı kalır.
   - **Lira** kılıcın üstünden koşup kalbe **L2** ile vurur. Gizli parşömenin silahı kuşanılıysa L2 onu kullanır.
   - Kılıç takılı değilken hiçbir saldırı işlemez.

| Hamle (kılıç takılıyken) | Kralın başka yerine | Kalbine |
|---|---|---|
| Kaya yumruk / 3. yumruk (L2) | 0 / 1 | 1 / 2 |
| Lira ışık kıvılcımı (L2) | 0 | 2 |
| Çelik Eldivenler (gizli parşömen 5) | 2 | 3 |
| Kaya alkış dalgası (3 savuruştan sonra L2, 12 m ileri gider) | 3 | 4 |
| Alkış dalgası, Çelik Eldivenlerle | 4 | 6 |
| Işık Asası (gizli parşömen 6) | 2 | 3 |
| Kaya Lira'yı kalbe fırlatır | | 3 |

   Işık Kalkanı: Lira kıvılcımını Kaya'ya atar, 8 saniye Kaya bir darbeye dayanır ve yumrukları +1 vurur.
   Kaya'nın dövüşü: her savuruş sayılır (boşa gitse de). 3. savuruştan sonra elleri şok dalgasıyla dolar, 4 sn bekler; basılmazsa söner. Alkış dalgası önündeki ±50° yaydaki kristalleri ve kırılabilir parçaları da kırar. Animasyonlar `kaya.glb` içinde (`haymaker_R/L`, `charge`, `charged`, `clap`), efektler `scenes/parts/fx/kaya_power.gd`.
3. **Son darbe:** Kalbi kırılan Kral diz çöker. Lira Kaya'nın omzuna çıkar (Üçgen), Kaya kalbin önüne yürür, ikisi birlikte **Üçgen**.

**Tuş ipuçları:** Savaşta her oyuncunun ekranında, kalplerin üstünde, o an ne yapabileceği tuş simgeleriyle yazar (kalkan, kılıç, son darbe aşamasına göre değişir).

**Kral'ın kalbi:** Ekranın tepesinde Kral'ın kristal kalbi: kalkan varken mor halkalı, her vuruşta yeni bir çatlak açılır ve parça kopar, can bitince kalp parçalanır. Altında adı ve can işaretleri.

**Kalpler:** Savaşta Kaya'nın 6, Lira'nın 4 kalbi var (her oyuncunun ekranının sol altında). Ateş alanı saniyede 1 (geri fırlatmaz), ultinin dairesi 3, bıçağın altında kalmak 3 kalp götürür; vurulan geri fırlar ve bir an yanıp söner. Kalpler bitince o aşama baştan başlar, kalpler dolar.

**Kılıç:** Saplanan kılıcın üstünde bir çubuk Kral'ın onu ne zaman çekeceğini gösterir ("Daire: TUT!"). Kaya tutarken Kral kılıcı çekiştirir; süre dolunca söküp alır, Kaya geri fırlar, bıçaktaki Lira havaya fırlar.

**Kralların Sırrı:** Altı parşömen parçasının hepsi (4 sayfa + 2 gizli parşömen) toplandıysa, öfke evresinde Kaya ve Lira birbirine 11 m'den yakın durdukça Kral'ın zırhı parlayan çatlaklarla yarılır ve her vuruş +1 hasar verir.

**Çıkış hareketleri** (iki oyuncu çıkışta Üçgen'e basınca) dostluk büyüdükçe ısınır: 1–2. odada soğuk bir baş sallama, 3–5. odada yumruk tokuşturma, 6–7. odada çak bir beşlik (Kaya eğilir, Lira zıplar).

## Oyuncu yönlendirme

`scenes/parts/guide.gd` her odaya kendiliğinden eklenir (oda dosyaları değişmez; parçaları kodlarından tanır):
- **Yakınlık ipucu:** bir oyuncu yapabileceği bir şeye yaklaşınca, onun üstünde tuş simgesi ve kısa bir fiil çıkar (□ Çek, ◯ Kapıyı tut, R1 Yere vur…). Yalnız o oyuncunun ekranında görünür (Kaya'nınkiler 11., Lira'nınkiler 12. görüntü katmanında). Taşırken "Fırlat", kapı tutarken "bırak", ruh dışarıdayken "bedenini sıçrat" der.
- **Hedef halkası:** bir şeyin gitmesi gereken yerde altın, dönen bir halka ve ok (dolabın taşı, sandığın plakası, balkon, pencere çıkıntısı, yüksek kolun altı).
- **Kapı ışığı:** açılan kapı ya da demir kapıda birkaç saniye ışık sütunu.
- Bulmacanın cevabını söylemez: 2. ve 4. odada yalnız "ruh gözüyle bak" der, hangi kitap ya da taş olduğunu değil.

## Ses ve müzik

Bütün sesler `scripts/sound.gd` (otomatik yüklenen `Sound`) üzerinden çalar: `Sound.play("lever_pull")`, sürekli sesler için `Sound.loop_on(...)` / `loop_off(...)`, müzik için `Sound.music("villa")`.
Dosyalar `audio/sfx/` (Zaid'in paketi, 58 efekt) ve `audio/music/`. a/b/c çeşitleri rastgele seçilir, perde biraz oynatılır.

| Müzik | Nerede |
| --- | --- |
| `gentle_mysterious.mp3` | Ana menü |
| `music_villa.ogg` | Oda 1–3 |
| `music_tension.ogg` | Oda 4–6 |
| `music_boss.ogg` | Oda 7 |
| `music_ending.ogg` | Son ekranı (yazılınca) |

Hangi müziğin nerede çaldığı `sound.gd` içindeki `MUSIC` ve `main.gd` içindeki `ROOM_MUSIC` listelerinden değişir. Ayarlarda ana ses düzeyi, müzik düzeyi ve ses aç/kapa var.
Henüz bağlanmayanlar: İblis sesleri (`mavren_*`, `chandelier_fall`, `final_blow`) İblis savaşı yazılınca; Kairoski'nin `dark_melodic`, `epic_orchestral`, `short_emotional` parçaları boşta.
**Jenerik / jam sayfası:** "Music and sound effects: ElevenLabs" yazılmalı (ücretsiz planın şartı, bkz. `audio/README.md`).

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
| `wardrobe.tscn`, `crate.tscn` | Ağır: yalnız Kaya iter. Ağır plakaya basar, kırılgan zemini çökertir; sandık sıcak hava bacasını tıkar |
| `lever.tscn`, `book_lever.tscn` | Kare ile çekilir, `toggled(true)` gönderir. `who`: "any", "Kaya" ya da "Lira" |
| `plate.tscn`, `plate_heavy.tscn` | Basılıyken `toggled(true)`. Ağır olana yalnız Kaya ya da sandık basabilir |
| `door.tscn`, `bookcase.tscn` | `trigger`'a bir kol/plaka bağlayın; açılınca `open_offset` kadar kayar (kapı yere gömülür, kitaplık yana kayar) |
| `iron_gate.tscn` | Bedeni ve ruhu durdurur. Kaya tutunca (`hold()`) 3 m kalkar, Lira geçer; `trigger` gelirse yere gömülür, Kaya da geçer |
| `cracked_wall.tscn`, `rubble.tscn`, `cracked_box.tscn` | Yere vurma `smash()` çağırınca kırılır |
| `fragile_floor.tscn`, `safe_tile.tscn` | Kırılgan taş Kaya'nın altında çöker, 3 sn sonra geri gelir. Sağlam taşın rünü yalnız ruh gözüyle görünür |
| `rune.tscn` | Yalnız Lira'nın ruhu dışarıdayken görünen işaret |
| `tunnel_wall.tscn` | 0,8 m'lik delikli duvar: Lira geçer, Kaya geçemez |
| `shaft.tscn` | Sıcak hava bacası, `height` kadar yükseltir; üstünde sandık/moloz varken çalışmaz |
| `page.tscn` | Kitabın sayfası: Kare ile alınır, `number` ve `text` ekrana gelir. `revealed_by`: kırılınca görünür |
| `exit.tscn` | `page` alınmışsa ve ikisi birden içindeyse oda biter |
| `crystal.tscn`, `shield.gd` | Kristal kırılınca (yere vurma ya da Kare) `toggled`; kalkan bütün kristalleri bekler |
| `pit.gd` | Çukurun dibi: düşen başlangıç noktasına döner |

## Testler

İki otomatik test var. Proje klasöründen:
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_spirit.gd` (ruh yürüyüşü)
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_rooms.gd` (7 odanın hepsi)
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_abilities.gd` (fırlatma, yere vurma, kanat, süzülme)
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_menu.gd` (menüler ve ayarlar)
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_boss.gd` (İblis savaşı baştan sona)
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_pages.gd` (gizli parşömenler, silahlar, yuva, kuşanma)
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_story.gd` (sayfa sinematikleri, atlama, 4. sayfadaki seçim ve yol)
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_camera.gd` (bölünmüş ekran kameraları: her odada karakterini görüyor mu, duvara sıkışıyor mu)
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_sound.gd` (sesler: her ses adının dosyası var mı, olaylar doğru sesi çalıyor mu)
`<Godot_v4.7.2-stable_win64_console.exe yolu> --headless --path . --script res://tests/test_polish.gd` (geçişler, grafik ayarı, vuruş donması, kırmızı kenar, repliklar, affedici zıplama, zemin sesleri, F9, kayıt / Devam et, bitiş ekranı)
Her kontrol için PASS/FAIL yazar.

## Sunum (yarışma, 10 dakika)

- **Oyunu .exe olarak:** Godot'ta *Project → Export → Windows Desktop → Export Project* (ayar `export_presets.cfg`'de hazır,
  çıktı `../BigAndSmall-build/BigAndSmall.exe`). Tek dosya, kurulum yok.
- **F9:** bu oda bitti sayılır, sonraki odaya geçilir (sunumda takılırsanız). **1–7:** o odaya atla. **F11:** tam ekran.
- **Esc / Options:** her sinematiği atlar. Ana menüdeki **Devam et**, kalınan odadan sürdürür.
- Zayıf bilgisayarda: Ayarlar → **Grafik: Düşük** (hacimsel sis ve AO kapanır, 3D daha düşük çözünürlükte).
- Kod: `scripts/polish.gd` (geçişler, vuruş donması, kırmızı kenar, Kaya ve Lira'nın oyun içi replikleri, bitiş ekranı,
  grafik ayarı, F9 / F11), `scripts/progress.gd` (kayıt). Karakterler, parçalar ya da odalar değişince çalıştırın.

## Kim neye dokunur (Git çakışmasını önler)

| Klasör | Sahibi |
| --- | --- |
| `scripts/player.gd`, `scripts/kaya.gd`, `scripts/lira.gd`, `scenes/characters/` | 1. kişi: oyuncu programcısı |
| `scenes/parts/`, diğer `scripts/` | 2. kişi: dünya programcısı |
| `art/characters/` | 3. kişi: karakter sanatçısı |
| `scenes/rooms/`, `art/environment/` | 4. kişi: bölüm kurucu ve test |
| `story/`, `ui/`, `audio/` | 5. kişi: hikâye, arayüz ve ses (menü: `ui/menu.gd`; ekrandaki yazılar iki dilde `scripts/settings.gd` içinde) |

`scripts/main.gd` şimdilik küçük bir GameManager (oda sırası, sayfa sayacı, kart, kamera modu); 2. kişinin GameManager'ı onun yerine geçecek.

Kurallar: başlamadan önce pull yapın, küçük ve sık commit edin, `.godot/` klasörünü asla commit etmeyin (zaten yok sayılıyor).
Bir oda = bir sahne dosyası (`room_01.tscn`, `room_02.tscn`...), böylece iki kişi aynı odayı düzenlemez.

## Ölçek

1 Godot birimi = 1 metre. Kaya 5 m, Lira 0,5 m, İblis yaklaşık 7 m. Kaya'nın kapıları 6 m, tüneller 0,8 m, parmaklık aralığı 0,15 m, omuz kolları yaklaşık 6 m, fırlatma hedefleri 7–8 m.
Her odada sabit bir `RoomCamera` var (Tab ile). Bölünmüş ekran kamerası (`scripts/camera_rig.gd`) her zaman odanın içinde kalır: duvar, tavan, eşya ve ön duvar onu durdurur; parmaklık ve kafesler (`camera_pass` grubu) durdurmaz. Duvar sıkıştırınca kamera yukarı kalkıp tepeden bakar, oda açılınca oyuncunun arkasında en çok boşluk olan yönü seçer, sağ çubuğa dokunulmadan yürünürse yavaşça arkaya döner. Ardışık bölümler yan yana dizilir, böylece sabit kameradan hiçbir yer duvar arkasında kalmaz.
