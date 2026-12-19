# Bilgisayarda oynamak ve geliştirmek (Windows)

## Sadece oynamak için: tek tık kurulum

1. İndir: https://github.com/hasanali6/hasanali6.github.io/releases/download/citysim-latest/CityLand-Kurulum.exe
   - Linki PC'deki tarayıcıya yapıştır.
   - Edge "yaygın olarak indirilmiyor" derse: *… → Sakla → Yine de sakla*.
2. Çift tıkla.
   - Windows "korumalı" uyarısı verirse: *Ek bilgi → Yine de çalıştır*. Kurulum
     imzasız olduğu için çıkar.
3. Masaüstünde ve Başlat menüsünde **City Land** belirir. Yönetici izni istemez.
   Oyun `%LOCALAPPDATA%\CityLand` klasörüne kurulur.

**Güncellemeler kendiliğinden gelir:**
- Telefon için gönderilen her değişiklik aynı anda PC kurulumuna da girer;
  ikisi aynı koddan, aynı derlemede çıkar.
- Oyun açılınca yeni sürüm var mı diye bakar. Varsa saatin altında yeşil
  **"Yeni sürüm: Güncelle"** düğmesi çıkar.
- Dokununca şehir kaydedilir, yeni sürüm iner, kurulur ve oyun yeniden açılır.
- Telefonda aynı düğme APK'yı indirir; Android kurulumu sana onaylatır.
- Ayarlar'ın altında hangi sürümde olduğun yazar. Oradaki **Güncellemeyi
  denetle** düğmesiyle elle de bakabilirsin.

**Düğmeler büyük ya da küçük gelirse:** Ayarlar → **Arayüz boyutu** (Küçük /
Orta / Büyük / Telefon). Bilgisayarda varsayılan Orta; grafik kalitesi
varsayılan **Ultra** (`render_scale` %100, uzak gölge ve detay). Ayarlar kartı
artık kaydırılabilir, büyük arayüz boyutunda da ekrandan taşmaz.

**Kaldırmak:** Başlat menüsü → City Land → *City Land'i kaldır*, ya da Ayarlar →
Uygulamalar. Şehirlerin silinmez (`%APPDATA%\Godot\app_userdata\Şehir Simülasyonu`).

**Şehri telefonla PC arasında taşımak:** aşağıdaki "Şehri telefon ile bilgisayar
arasında taşımak" bölümü.

---

# Bilgisayarda geliştirme (Godot editörü)

Bilgisayarda Godot editöründe değiştir, GitHub Desktop ile gönder: ~10 dakika sonra
**aynı linkten** yeni APK (ve Windows sürümü) iner. Claude da aynı dalda çalışmaya devam
eder; ikimizin değişiklikleri aynı APK'da birleşir.

- APK: https://github.com/hasanali6/hasanali6.github.io/releases/download/citysim-latest/SehirSim.apk
- Windows kurulum: https://github.com/hasanali6/hasanali6.github.io/releases/download/citysim-latest/CityLand-Kurulum.exe
  (kurulumsuz zip: .../SehirSim-Windows.zip)

## 1. Bir kez kurulum (~10 dakika)

1. **GitHub Desktop**'ı kur: https://desktop.github.com → GitHub hesabınla giriş yap.
2. *File → Clone repository* → `hasanali6/hasanali6.github.io` → *Clone*.
   - **OneDrive dışında bir klasör seç** (ör. `C:\Projeler\`). Godot proje içinde binlerce
     küçük önbellek dosyası üretir; OneDrive bunları eşitlerken bilgisayarı yavaşlatır ve
     dosyaları kilitleyebilir. Yanlış yere klonladıysan: *Repository → Remove*, sonra
     yeniden *Clone*.
3. Üstte **Current branch** → **`ccr-36f23ef9-qlqpvv`** seç. Önemli: APK bu daldan derleniyor.
4. Klasörde `citysim\pc\kurulum.bat` dosyasına çift tıkla. Godot 4.7.2'yi indirip
   (yaklaşık 86 MB) projeyi açar. İlk açılışta dokular 1–2 dakika yüklenir.
   - Windows "korumalı" uyarısı verirse *Ek bilgi → Yine de çalıştır*.
   - Başka bir Godot sürümü kullanma: dosya biçimini değiştirip derlemeyi bozabilir.

### İndirme takılırsa (zaman aşımı, 504 vb.)

Betik iki ayrı sunucuyu dener, her birini birkaç kez yeniden dener ve yarım kalan
indirmeyi kaldığı yerden sürdürür; `kurulum.bat`'ı tekrar çalıştırmak çoğu zaman yeter.
Yine olmazsa elle:

1. Tarayıcıda aç (Godot'un kendi sunucusu):
   https://downloads.godotengine.org/?version=4.7.2&flavor=stable&slug=win64.exe.zip&platform=windows.64
2. İnen **zip dosyasını açmadan** `citysim\pc\godot\` klasörüne taşı.
3. `kurulum.bat`'a tekrar çift tıkla: zip'i kendisi açar ve projeyi başlatır.

(Zip'i kendin açtıysan içindeki `Godot_v4.7.2-stable_win64.exe` dosyasını aynı klasöre
koyup `gelistir.bat`'ı çalıştırman da olur.)

## 2. Her çalışmada

1. GitHub Desktop → **Fetch origin**, sonra **Pull origin**. Claude'un son değişikliklerini alırsın.
   Bunu her işe başlamadan önce yap.
2. `citysim\pc\gelistir.bat` → editör açılır. Değiştir, **F5** ile dene.
   (`oyna.bat` editörsüz direkt oyunu açar.)
3. GitHub Desktop'ta sol altta *Summary*'ye kısa bir not yaz (ör. "Okul fiyatı düşürüldü")
   → **Commit to ccr-36f23ef9-qlqpvv** → **Push origin**.
4. ~10 dakika sonra APK linkinden yeni sürümü indir.
   - Derleme durumu: GitHub'da repo → **Actions**. Yeşil tamam demek, kırmızıysa Claude'a yaz.

## Kontroller (bilgisayarda)

| Fare | İş |
|---|---|
| Sol tık sürükle | Kaydır / yol çiz / imar boya |
| Sağ tık sürükle | Döndür ve eğ |
| Orta tık sürükle | Haritayı kaydır (inşa modunda da çalışır) |
| Tekerlek | Zoom |
| Sol tık basılı tut | Konum / bina bilgisi |
| Binada sol tık basılı tut + sürükle | Binayı taşı (bırakınca ✓) |

| Klavye | İş |
|---|---|
| W A S D / oklar | Kaydır (Shift ile hızlı) |
| Q / E | Sola / sağa döndür |
| R / F | Eğ |
| + / − (PageUp / PageDown) | Yakınlaştır / uzaklaştır |
| Boşluk | Durdur / devam |
| 1 / 2 / 3 | Hız 1× / 2× / 3× |
| Ctrl+Z | Geri al |
| Esc | Açık paneli kapat |
| B / L / G | İnşa menüsü / Katmanlar / Görevler |
| N | Olaylar (uyarı geçmişi) |
| H | Fotoğraf modu aç/kapa |
| P | Fotoğraf çek (`Resimler\SehirSim`) |
| F11 | Tam ekran / pencere |

## Şehri telefon ile bilgisayar arasında taşımak

Ayarlar → Kayıtlar → **Dışa aktar**: şehir `Belgeler\SehirSim\sehir_tarih.save`
olarak yazılır ve klasör açılır. Dosyayı telefona at (kablo, Drive, WhatsApp),
telefonda `Belgeler/SehirSim` ya da `İndirilenler` klasörüne koy → Kayıtlar →
**İçe aktar** → **Al** → "İçe aktarılan" satırından **Yükle**. Tersi de aynı.

## Nerede ne var

| Klasör | İçerik |
|---|---|
| `data/*.json` | **Bütün denge sayıları**: fiyatlar, vergiler, talep (`economy.json`), imar ve bina boyutları (`zones.json`, `catalog.json`), hizmetler (`services.json`), suç, afet, görevler (`life.json`). Kod bilmeden buradan oynayabilirsin. |
| `scripts/` | Oyun kodu (GDScript) |
| `locale/strings.csv` | Ekrandaki bütün yazılar (Türkçe / İngilizce) |
| `tests/run_tests.gd` | Otomatik testler. CI her gönderimde çalıştırır, kırılırsa APK çıkmaz. |
| `OYUN_REHBERI.md` | Oyunun nasıl oynandığı |

Godot'nun oluşturduğu `.uid` dosyalarını da commit'le. `pc\godot\` klasörü (indirilen editör)
zaten gönderilmez.

## Çakışmayı önlemek (ikimiz aynı dalda)

- İşe başlamadan **önce Pull**, bitirince **hemen Push**. Değişikliği günlerce bekletme.
- Aynı dosyada aynı anda çalışmayalım. Büyük bir şeye başlarken Claude'a hangi dosyayla
  uğraştığını yaz.
- Claude her göndermeden önce senin değişikliklerini çeker; seninkiler ezilmez.
- GitHub Desktop "conflict" derse hiçbir şeyi silme: **Abort merge** de ve Claude'a hangi
  dosya olduğunu yaz, birlikte çözeriz.

## Kayıtlar

Bilgisayardaki şehir ayrı tutulur (`%APPDATA%\Godot\app_userdata\Şehir Simülasyonu\saves`).
Telefondaki şehir bilgisayara kendiliğinden gelmez.
