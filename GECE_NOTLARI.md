# Gece notları (telefon sürümü, `mobile` dalı)

Son güncelleme: 14 Aralık 2026, gece. Her şey yalnız bu bilgisayarda kayıtlı, GitHub'a gönderilmedi.

## Yapılanlar
- **1. aşama, tek telefon:** dokunmatik tuşlar, Kaya/Lira geçişi, telefona göre menü ve yazılar, hafif grafik, Android ayarı, simge. (commit `e385021`)

- **Tek kişi gerçekten bitirebiliyor:** robot parmak, yalnız dokunarak 7 odanın bulmacalarını çözüyor ve boss'u yeniyor (`tests/test_solo.gd`). Odalar arası uzun yürüyüşler atlanıyor.
- Kaya Lira'yı fırlatınca oyuncu kendiliğinden Lira'ya geçiyor (son odadaki yüksek kristal tek kişiyle başka türlü olmuyordu).
- "Tut" düğmesi artık yalnız kapı tutulabilecek kadar yakınken görünüyor. Lira'nın bedeni yeniden oluşurken işe yaramayan düğmeler gizleniyor.
- Bütün testler tek komutla, yaklaşık 2 dakikada: `bash tests/run_all.sh "<Godot console exe>"`.

- **2. aşama, iki telefon (aynı Wi-Fi):** menüde "İki telefon" → "Oyun kur (Kaya)" / "Oyuna katıl (Lira)" (`scripts/net.gd`). Kurucu oyunu başlatır; oda, sayfa, bulmaca, duraklatma ve boss durumu ikisinde de aynı. Biri koparsa kurucu ikisini tek başına oynayabilir, öbürü yeniden katılabilir.

## Test sonuçları
- 17 testin hepsi geçti (`bash tests/run_all.sh "<Godot console exe>"`), telefon modunda baştan sona oynanış da.
- İki telefon testi (`tests/test_net.gd`) bu bilgisayarda iki oyun kopyasıyla: hepsi geçti; adres yazmadan bulma da çalıştı.
- Gerçek telefonda ve gerçek Wi-Fi'da **denenmedi**.

## Eksik / bilinen
- Deneme APK'sı hazır: `C:\BigAndSmall-build\DevVePeri.apk` (169 MB, arm64, imza doğrulandı). Telefonda henüz denenmedi. Araçlar `C:\android-tools` içinde. Mağaza için ayrıca AAB ve yayın imza anahtarı gerekecek.
- En ağır oda 7. oda (balo salonu).
- **Oda hafifletme alındı:** duvarlar tek dokuya indi, dekor birleşti (`scripts/phone_room.gd`); 7. odada çizim 1585→1219, görüntü aynı. İlk açılışta bekleme: bilgisayarda en çok 1,2 sn (siyah ekranda), telefonda daha uzun olabilir.
- İki telefonda bazı modemler cihazların birbirini görmesini engeller; elle adres yazma ekranı yok.
- İki telefonda boss dövüşü baştan sona oynanarak denenmedi (yalnız evre ve can eşitliği).

## Ahmed'in karar vermesi gerekenler
1. ~~Araç indirme ve SDK lisansı~~ onaylandı, yapıldı.
2. Mağazadaki paket adı `com.marajel.devveperi` olsun mu? Yayından sonra değiştirilemez.
