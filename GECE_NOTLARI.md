# Gece notları (telefon sürümü, `mobile` dalı)

Son güncelleme: 14 Aralık 2026, gece. Her şey yalnız bu bilgisayarda kayıtlı, GitHub'a gönderilmedi.

## Yapılanlar
- **1. aşama, tek telefon:** dokunmatik tuşlar, Kaya/Lira geçişi, telefona göre menü ve yazılar, hafif grafik, Android ayarı, simge. (commit `e385021`)

- **Tek kişi gerçekten bitirebiliyor:** robot parmak, yalnız dokunarak 7 odanın bulmacalarını çözüyor ve boss'u yeniyor (`tests/test_solo.gd`). Odalar arası uzun yürüyüşler atlanıyor.
- Kaya Lira'yı fırlatınca oyuncu kendiliğinden Lira'ya geçiyor (son odadaki yüksek kristal tek kişiyle başka türlü olmuyordu).
- "Tut" düğmesi artık yalnız kapı tutulabilecek kadar yakınken görünüyor. Lira'nın bedeni yeniden oluşurken işe yaramayan düğmeler gizleniyor.
- Bütün testler tek komutla, yaklaşık 2 dakikada: `bash tests/run_all.sh "<Godot console exe>"`.

## Test sonuçları
- Son tam koşuda 16 testin 15'i geçti. `test_camera` yalnız hızlı kipte kaldı: kare başına ölçtüğü için yanılıyor, `run_all.sh` onu artık normal hızda çalıştırıyor. Normal hızda daha önce geçmişti.
- Gerçek telefonda **denenmedi**.

## Eksik / bilinen
- APK henüz yok (aşağıdaki karara bağlı).
- En ağır oda 7. oda (balo salonu).
- **Yarım iş, `mobile-oda-hafifletme` dalında:** duvarların üç yönlü dokusunu tek dokuya indiriyor ve dekoru birleştiriyor (`scripts/phone_room.gd`). 7. odada çizim 1585'ten 1219'a indi, ekran kartı kazancı küçük ve değişken. Eksikler: önce/sonra görüntüleri karşılaştırılmadı; 7. odanın ilk açılışını bilgisayarda 1,2 sn uzatıyor, telefonda daha uzun sürer. `mobile` dalına alınmadı.
- 2. aşama (iki telefon, aynı Wi-Fi) **başlamadı**.

## Ahmed'in karar vermesi gerekenler
1. APK üretmek için yaklaşık 1,7 GB araç indirilsin mi ve Google'ın Android SDK lisansı senin adına kabul edilsin mi?
2. Mağazadaki paket adı `com.marajel.devveperi` olsun mu? Yayından sonra değiştirilemez.
