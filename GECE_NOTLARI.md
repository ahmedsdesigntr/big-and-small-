# Gece notları (telefon sürümü, `mobile` dalı)

Son güncelleme: 14 Aralık 2026, gece. Her şey yalnız bu bilgisayarda kayıtlı, GitHub'a gönderilmedi.

## Yapılanlar
- **1. aşama, tek telefon:** dokunmatik tuşlar, Kaya/Lira geçişi, telefona göre menü ve yazılar, hafif grafik, Android ayarı, simge. (commit `e385021`)

- **Tek kişi gerçekten bitirebiliyor:** robot parmak, yalnız dokunarak 7 odanın bulmacalarını çözüyor ve boss'u yeniyor (`tests/test_solo.gd`). Odalar arası uzun yürüyüşler atlanıyor.
- Kaya Lira'yı fırlatınca oyuncu kendiliğinden Lira'ya geçiyor (son odadaki yüksek kristal tek kişiyle başka türlü olmuyordu).
- "Tut" düğmesi artık yalnız kapı tutulabilecek kadar yakınken görünüyor. Lira'nın bedeni yeniden oluşurken işe yaramayan düğmeler gizleniyor.
- Bütün testler tek komutla, yaklaşık 2 dakikada: `bash tests/run_all.sh "<Godot console exe>"`.

## Test sonuçları
- Son tam koşuda 16 testin hepsi ve telefon modunda baştan sona oynanış geçti.
- Gerçek telefonda **denenmedi**.

## Eksik / bilinen
- APK henüz yok (aşağıdaki karara bağlı).
- En ağır oda 7. oda (balo salonu).
- **Oda hafifletme alındı:** duvarlar tek dokuya indi, dekor birleşti (`scripts/phone_room.gd`); 7. odada çizim 1585→1219, görüntü aynı. İlk açılışta bekleme: bilgisayarda en çok 1,2 sn (siyah ekranda), telefonda daha uzun olabilir.
- 2. aşama (iki telefon, aynı Wi-Fi) **başlamadı**.

## Ahmed'in karar vermesi gerekenler
1. APK üretmek için yaklaşık 1,7 GB araç indirilsin mi ve Google'ın Android SDK lisansı senin adına kabul edilsin mi?
2. Mağazadaki paket adı `com.marajel.devveperi` olsun mu? Yayından sonra değiştirilemez.
