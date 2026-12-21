# Dev ve Peri: yayın planı (Google Play)

Durum (22 Aralık 2026): oyun telefonda çalışıyor (S23 Ultra'da 60 kare/sn). Kapalı testten sonra Google Play'e çıkacak. iPhone sonra.

## 0. Yayından önce bitmesi gerekenler (teknik)

| İş | Durum | Not |
|---|---|---|
| İki telefonun birbirini bulması | Gerçek iki telefonda denenmedi | Elle adres yazma var. Yayından önce en az iki gerçek telefonla denenmeli. |
| Zayıf telefonlar (4 GB) | A14'te çökme bitti, 15 kare/sn | Yayın için "Çok hafif" grafik modu eklenmeli (ayarlardan seçilir). |
| Yayın imzası (keystore) | Yok, şimdiki APK "debug" imzalı | Play Store debug imzalı dosyayı kabul etmez. Aşağıda 2. adım. |
| AAB dosyası | Yok, şimdiki dosya APK | Play yeni uygulamalarda AAB ister. Godot'ta "Gradle ile derle" açılıp Android derleme şablonu kurulmalı. |
| Hedef Android sürümü (target API) | Şimdi 36 | Play her yıl asgari sürümü yükseltiyor. 2026 koşulunu Play Console'da kontrol et, doğrulayamadım. |
| Sürüm numarası | 0.1 / kod 1 | İlk yayın için 1.0.0 / kod 1. |
| Hata kaydı ve test | Yalnız 2 telefon | En az 3 farklı telefonda oyun baştan sona oynanmalı. |
| Telefondaki gizli deney anahtarları | Var, oyuncu görmez | İstenirse yayından önce kaldırılır. |

## 1. Hesap (para ve zaman)

- **Google Play geliştirici hesabı:** bir kerelik 25 dolar. Kimlik doğrulaması istenir (birkaç gün sürebilir).
- **Kişisel hesap kuralı (resmi):** 13 Kasım 2023'ten sonra açılan kişisel hesaplarda, uygulamayı herkese açmadan önce en az **12 test kullanıcısıyla 14 gün üst üste kapalı test** yapılması gerekir. Test süresince 12'nin altına düşmemesi gerekir. Test bittikten sonra "Üretim erişimi" için başvurulur, onay otomatik değildir.
- **Firma hesabı** bu kuraldan muaf diye okudum ama D-U-N-S numarası ister (30 güne kadar sürebilir). Tek kişilik başlangıç için kişisel hesap daha kolay.
- Kaynak: https://support.google.com/googleplay/android-developer/answer/14151465

## 2. Yayın imzası (bir kerelik, çok önemli)

1. Bir imza anahtarı (keystore) üretilir. Bu dosya **kaybolursa uygulama bir daha güncellenemez.** İki yere yedeklenir (bilgisayar + USB ya da özel bulut).
2. Şifresi bir şifre yöneticisine yazılır. Hiçbir yerde herkese açık paylaşılmaz (GitHub deposu herkese açık, oraya konmaz).
3. Play Console'da "Play Uygulama İmzalama" açık bırakılır: Google yedek anahtarı kendi tutar.

## 3. Mağaza sayfası için hazırlanacaklar

- **Uygulama adı:** Dev ve Peri (Giant & Fairy)
- **Kısa açıklama (80 karakter):** İki karakter, tek hikâye: Dev ve Peri birlikte kaçıyor.
- **Uzun açıklama:** hikâye, iki kişilik (iki telefon ya da tek telefon), 9 oda, mini oyunlar, yıldızlar ve hatıralar.
- **Görseller:**
  - Simge 512×512 (mevcut logodan)
  - Öne çıkan görsel 1024×500
  - En az 2, ideali 8 telefon ekran görüntüsü (her odadan bir tane + menü + halat çekme)
  - İsteğe bağlı: 30 sn'lik tanıtım videosu
- **Diller:** Türkçe (ana) ve İngilizce.
- **Gizlilik politikası:** Play bunu zorunlu tutar. Oyun kullanıcıdan veri toplamıyor, reklam yok, hesap yok. Tek sayfalık bir metin yeter. Bir web adresinde durması gerekir (GitHub Pages ya da Vercel ile ücretsiz).
- **Veri güvenliği formu:** "Hiçbir veri toplanmıyor / paylaşılmıyor" seçilir. İki telefon modu yerel Wi-Fi kullanır, internete veri göndermez.
- **İçerik derecelendirme anketi:** hafif fantezi şiddeti (İblis'le savaş). Büyük olasılıkla 7+ ya da 10+.
- **Hedef kitle:** 13 yaş ve üstü seç (çocuklara yönelik seçilirse ek kurallar gelir).
- **Telif kaynakları:** Poly Haven modelleri (CC0), EB Garamond yazı tipi (OFL), Godot (MIT). Müzik ve ses ElevenLabs: ücretsiz planın ticari kullanım ve atıf kuralı **yayından önce** kontrol edilmeli. Ücretsiz plan ticari kullanıma izin vermiyorsa ücretli plana geçmek ya da sesleri yeniden üretmek gerekir.

## 4. Zaman çizelgesi (öneri)

| Hafta | İş |
|---|---|
| 1 | Hesap açılır (25 dolar). Çok hafif grafik modu, AAB ve yayın imzası hazırlanır. İki telefon bağlantısı gerçek telefonlarla denenir. |
| 2 | Mağaza metinleri, görseller, gizlilik sayfası. İlk AAB "kapalı test"e yüklenir. 12 arkadaş davet edilir. |
| 2-4 | 14 gün kapalı test. Geri bildirimle hata düzeltmeleri (her düzeltme yeni bir sürüm olarak yüklenir). |
| 4 | Üretim erişimi için başvuru. Google'ın incelemesi bir kaç gün sürebilir. |
| 5 | Yayın. Önce Türkiye'de ya da yüzde 20'lik kademeli açılışla başlamak güvenli. |

## 5. Yayından sonra

- Çökme raporlarını Play Console'dan izle (ücretsiz).
- İlk iki haftada gelen yorumlara yanıt ver.
- Güncellemeler: yeni oda, yeni mini oyun (It Takes Two tarzı çeşitlilik).
- iPhone: bir Mac ve yıllık 99 dolarlık Apple üyeliği gerekir. Android'de 100 kişi memnun kalınca başlamak mantıklı.

## 6. Riskler

1. **12 kişiyi 14 gün tutmak** en büyük engel. Arkadaş, okul, aile listesi şimdiden yapılmalı.
2. **Yavaş telefonlar:** düşük kare hızı kötü yorum getirir. Çok hafif mod şart.
3. **Ses lisansı:** yukarıda belirtilen ElevenLabs kuralı.
4. **Anahtar kaybı:** imza anahtarı yedeksiz bırakılmamalı.
