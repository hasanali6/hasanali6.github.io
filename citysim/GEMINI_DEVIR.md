# City Land — Gemini'ye devir notu

Bu belge, projeyi devralan yapay zekâ asistanı (Gemini) için yazıldı. Önce bunu, sonra
`README.md`, `OYUN_REHBERI.md` ve `BILGISAYAR.md` dosyalarını oku.

**Proje sahibi:** Hasan. Oyunu kendisi için yapıyor; telefonda (Android APK) ve
Windows PC'de oynuyor.
- **Dil:** Türkçe ve samimi ("kanka"). Önce mantığı, sonra kuralı anlat; uzun teori
  sevmiyor.
- **Bilgi ve kararlar:** finans alanında çalışıyor, oyun geliştirici değil. Teknik
  kararları sen ver, sonuçları sade dille anlat.

**Durum** (13 Aralık 2026, son commit `10bd5d6`):
- Dal: `ccr-36f23ef9-qlqpvv`. Bütün çalışma bu dalda; ana dala (`main`) dokunma.
- 241 birim testi geçiyor, CI yeşil.

---

## 1. Proje bir bakışta

| Konu | Bilgi |
|---|---|
| Oyun | City Land: mobil öncelikli 3B şehir kurma oyunu (yol, imar, hizmetler, trafik, toplu taşıma, ekonomi, afetler) |
| Motor | **Godot 4.7.2** (başka sürüm kullanma, dosya biçimi değişir). Mobile renderer (Vulkan) + OpenGL karşılaştırma APK'sı |
| Dil | GDScript. Klasör: `citysim/` |
| Veri | Bütün denge sayıları `citysim/data/*.json`; kodda sabit sayı yok (`GameData.value("dosya/anahtar")`) |
| Metinler | `citysim/locale/strings.csv` (TR + EN; oyun Türkçe) |
| Testler | `godot --headless --path citysim -s res://tests/run_tests.gd` → "Tests: N checks, 0 failed" |
| Derleme | GitHub Actions `.github/workflows/citysim-android.yml`, her push'ta |
| Yayın | GitHub sürümü `citysim-latest`: `SehirSim.apk`, `SehirSim-GL.apk`, `SehirSim-Windows.zip`, `CityLand-Kurulum.exe` |

**İndirme linkleri** (her push'ta kendiliğinden yenilenir):
- APK: https://github.com/hasanali6/hasanali6.github.io/releases/download/citysim-latest/SehirSim.apk
- PC kurulum: https://github.com/hasanali6/hasanali6.github.io/releases/download/citysim-latest/CityLand-Kurulum.exe

**Tek kod, iki platform:**
- Aynı commit'ten hem APK hem PC kurulumu çıkar.
- Oyun açılışta sürüm sayfasına bakar (`scripts/systems/update_checker.gd` + `scripts/data/update_rules.gd`).
- Yeni derleme varsa saatin altında "Güncelle" düğmesi çıkar:
  - PC'de kurulum sessizce yapılır ve oyun yeniden açılır.
  - Telefonda APK indirilir.
- Bu düzen sayesinde senin her push'un iki cihaza da kendiliğinden gider.

## 2. Çalışma kuralları (bunlara uy)

1. **Push etmeden önce:**
   - `git pull --rebase origin ccr-36f23ef9-qlqpvv`. Hasan da PC'den GitHub Desktop ile aynı dala push ediyor.
   - Testleri çalıştır, kırmızıysa push etme.
2. **Yeni dosya ve import:** yeni `.gd`/doku eklediysen `godot --headless --path citysim --import`. Ortaya çıkan `.uid` ve `.import` dosyalarını commit'le.
3. **Kayıtları kırma:**
   - `project.godot` içindeki `config/name="Şehir Simülasyonu"` değiştirilmez. PC'de kayıt klasörü bu adla açılır, değişirse şehirler kaybolur.
   - Uygulama görünen adı ayrı yerde ("City Land").
   - Kayıt biçimi değişirse `data/game.json` → `save_version` artır ve `scripts/data/save_format.gd` → `migrate()` içine dönüşüm adımı yaz.
4. **İmza anahtarları:**
   - `.github/citysim-debug.keystore` bilerek commit'li bir debug anahtarı. Değiştirme, yoksa telefona güncelleme kurulamaz.
   - Gerçek bir yayın anahtarı asla commit'lenmez.
5. **Mobil öncelik:**
   - Telefonda FPS hâlâ düşük. Her görsel ekleme performans kartıyla ölçülmeli (bkz. §5).
   - Dokular ≤1024 px, VRAM sıkıştırmalı + mipmap'li olmalı (`.import`: `compress/mode=2`, `mipmaps/generate=true`).
6. **Kod mimarisi:**
   - Sistemler birbirini doğrudan tanımaz, `scripts/systems/event_bus.gd` sinyalleriyle konuşur.
   - Saf kurallar (test edilebilir) `scripts/data/*_rules.gd` içinde.
   - Test çalıştırıcıda autoload yoktur: test edilecek mantık saf sınıfa konur.
7. **Oyun içi doğrulama:**
   - Değişikliği ekran görüntüsüyle gör. `xvfb-run` + Godot `--rendering-method mobile` ile ayrı bir proje kopyasında bir autoload betiği çalıştırılarak alınır.
   - Örnek akış `BILGISAYAR.md`'de yok; basit bir autoload yazıp `get_viewport().get_texture().get_image().save_png()` kullan.

## 3. Mimari haritası

| Sistem | Dosya | Ne yapar |
|---|---|---|
| Olay yolu | `scripts/systems/event_bus.gd` | Bütün sinyaller |
| Veri | `scripts/systems/game_data.gd`, `data/*.json` | Ayarlar ve denge |
| Zaman | `scripts/systems/time_system.gd`, `scripts/data/sim_clock.gd` | 10 Hz simülasyon tiki, ay sonu |
| Yollar | `scripts/systems/road_network.gd`, `scripts/data/road_graph.gd`, `scripts/world/road_tool.gd`, `road_mesh_builder.gd` | Yol çizimi, kavşak, köprü, üst geçit, geri al |
| İmar | `scripts/systems/zone_system.gd`, `scripts/data/zone_grid.gd`, `scripts/world/zone_tool.gd` | İmar kareleri |
| Binalar | `scripts/systems/building_system.gd` | Büyüme, seviye, bina parçaları (`_parts_house/_apartment/_tower...`), MultiMesh çizimi, **taşıma** (`move_building`) |
| Hizmet binası modelleri | `scripts/world/service_models.gd`, `leisure_models.gd` | Okul, hastane, santral vb. parçalı modeller |
| Hizmetler | `scripts/systems/service_system.gd`, `scripts/world/power_lines.gd` | Kapsama, elektrik/su ağı, çöp/mezarlık doluluğu, elektrik direkleri |
| Ekonomi | `economy_system.gd`, `company_system.gd`, `citizen_system.gd`, `demand_system.gd` | Bütçe, vergiler, hane/şirket, talep |
| Trafik | `scripts/systems/traffic_system.gd`, `scripts/data/traffic_*.gd`, `lane_geometry.gd` | Rota ataması (arka plan iş parçacığı), şerit geometrisi |
| Araçlar | `scripts/world/vehicle_system.gd`, `vehicle_models.gd`, `assets/materials/vehicle.gdshader` | Ekran kartında hareket eden araçlar, ışıklar, ışıksız kavşakta yol verme, kaza, hizmet araçları |
| Toplu taşıma | `scripts/systems/transit_system.gd`, `scripts/ui/transit_panel.gd` | Otobüs/tramvay/metro/tren, aktarma, durak düzenleme |
| Şehir hayatı | `scripts/systems/city_life_system.gd` | Arsa değeri, suç, yangın + itfaiye, afetler, görevler, grafik geçmişi |
| Ağaçlar | `scripts/world/vegetation.gd` | 512 m parçalar; gölge kopyaları ve uzak kaba şekiller (FPS için) |
| Hava | `scripts/systems/weather_system.gd`, `scripts/world/day_night_cycle.gd`, `weather_effects.gd` | Mevsim, yağmur, kar, gece |
| Arayüz | `scripts/ui/hud.gd` (büyük), `ui_style.gd`, diğer paneller | Bütün HUD, kartlar, Performans kartı |
| Grafik ayarları | `scripts/systems/graphics_settings.gd`, `data/graphics.json` | Kalite, pil modu, dinamik çözünürlük, **arayüz boyutu** |
| Ölçüm | `scripts/data/perf_meter.gd` | Sistem başına ms (FPS satırına dokun → kart) |
| Kayıt | `scripts/systems/save_system.gd`, `scripts/data/save_format.gd` | Yuvalar, .bak yedeği, dışa/içe aktarma |
| PC kurulum | `pc/installer.nsi`, CI | NSIS kurulum, masaüstü kısayolu, sessiz güncelleme |
| Araçlar (tools) | `tools/*.py` | Doku içe aktarma, cephe, marka, ses üretimi |

## 4. Şimdiye kadar yapılanlar (kısaca)

- **Temel oyun (fazlar 1–9):**
  - Yollar ve imar, binalar ve seviyeler, ekonomi.
  - Hizmetler, trafik, toplu taşıma, bölgeler.
  - İlerleme ve kilitler, kayıt yuvaları, hava ve mevsimler.
  - Ses, otoyol bağlantısı, metro, tren, liman ve havalimanı.
  - Parklar, üretim zinciri, yayalar.
- **Kayıt güvenliği:** sürüm dönüşümü, `.bak` yedeği, telefon ↔ PC dışa/içe aktarma, PC klavye kısayolları.
- **Oyun özellikleri:**
  - Olay günlüğü ("Git" ile konuma gider), imar geri al, grafikler sekmesi.
  - Yangına giden itfaiye aracı ve ambulans, polis devriyesi.
  - Detaylı bina kartı, fotoğraf modu, pil modu.
- **Görseller:**
  - Ev tipleri (kalkan çatı, veranda, L plan), bahçe çiti ve çiçek, apartman balkonu ve klima.
  - Gece yanan dükkân tabelaları, kavak ağaçları, uzak detay gizleme.
- **AI cephe görselleri ve isim:** Higgsfield ile okul ve hastane ön cephesi; uygulamanın adı "City Land".
- **Bina taşıma:** binaya basılı tut + sürükle, geri al destekli.
- **FPS:** ağaç üçgenleri ~3'te 1'e indi; Performans kartı eklendi.
- **Şehir ve hizmetler:** şehir adı, çöp alanı/mezarlık boşaltma, elektrik direkleri, su katmanında borular.
- **Trafik:** ışıksız kavşakta yol verme (iç içe geçme %35 → %15, akış %88 korundu), kazalar.
- **Toplu taşıma:** hatlar arası aktarma, durak düzenleme.
- **Kış ve müzik:** kar küreme garajı, kış ısınma gideri, 3 parçalık müzik listesi.
- **PC sürümü:** tek tık kurulum (`CityLand-Kurulum.exe`), oyun içi otomatik güncelleme (PC + telefon), PC için küçük arayüz (Ayarlar → Arayüz boyutu).

## 5. Kalan işler (öncelik sırasıyla)

1. **Telefonda FPS (en önemli).**
   - Hasan telefonda 30'un altında görüyor.
   - Ondan **Performans kartının ekran görüntüsünü** iste (sol alttaki FPS yazısına dokun).
   - Kart, saniyede en çok ms yiyen sistemi sıralar.
     - İşlemci ağırsa: o sistemi seyrelt (ör. `vehicle_system.gd`, `pedestrians.gd`, `building_system.gd` → `_render_now`).
     - Ekran kartı ağırsa (GPU ms yüksek): Orta kalitede `surface_detail`, gölge mesafesi, `render_scale` (`data/graphics.json`).
2. **Ayarlar kartı en büyük arayüz boyutunda ekrana sığmıyor.** Kartı `ScrollContainer` içine al (`hud.gd` → `_build_settings_panel`).
3. **Görsel gerçekçilik**: §6'daki Nano Banana planı.
4. **Daha büyük işler** (Hasan isterse):
   - Arazi yüksekliği (tepe/vadi), karayolu tüneli.
   - Bisiklet, gerçek yaya yolculukları.
   - 3B konumlu ses.
   - Aktarmada birden fazla değişim, ayrı otobüs şeridi.
   - Yol düzenlenince araçların kaybolmaması.
5. **Bilinen küçük sınırlar:**
   - Işıksız kavşakta 5 sn bekleyen araç akış için zorla geçer (bilinçli).
   - Metro trenleri yer altında olduğu için çizilmiyor.

## 6. Gerçekçi görseller: Nano Banana ile

Hasan'ın isteği: **Gemini'nin görsel modeli Nano Banana** ile binaları, araçları ve
çevreyi daha gerçekçi yap. Hasan "Nano Banana 3" diyor. Bu adı, senin tarafındaki
en güncel Nano Banana / Gemini görsel modeliyle eşleştir.

### 6.1 Bugün görseller nasıl yapılıyor (bunu bozma, üstüne kur)
- **Bina şekilleri kodla kuruluyor:** kutu + çatı parçaları, bina başına birkaç MultiMesh örneği.
  - Şekiller: `building_system.gd` (`_parts_*`) ve `service_models.gd`.
  - Hepsi tek bir MultiMesh içinde çizilir; bu yüzden **bina başına ayrı doku yerine dokular paylaşılır**.
  - Cepheler `assets/materials/building_placeholder.gdshader` ile boyanır: pencere ızgarası + tuğla/sıva dokusu.
- **Yüzey dokuları** (`assets/textures/*_detail.png` + `*_normal.png`):
  - Higgsfield ile üretilip `tools/import_ai_textures.py` ile işlendi.
  - İşlem: kırp → döşenebilir yap → detay (RGB gri etrafında, A = pürüzlülük) + normal haritası.
  - Kaynak fotoğraflar: `assets/textures/source/*.jpg` (Godot görmez).
- **Okul ve hastane ön cephesi:**
  - `tools/make_facades.py` AI görselini kırpıyor; `facade_school.png` / `facade_hospital.png` üretiyor.
  - `service_models.gd` binanın sokak yüzüne doku kaplı ince bir pano koyuyor (`front_school`, `front_hospital`; shader `assets/materials/facade_panel.gdshader`).
  - **Bu desen başka binalara da uygulanabilir.**
- **Araçlar:** `scripts/world/vehicle_models.gd` içinde kodla kurulan kutular. Renk örnek başına, ekran kartında hareket ediyor (`vehicle.gdshader`). UV ve doku yok.
- **Zemin, çimen, kum, su, asfalt:** `assets/materials/terrain.gdshader`, `road_asphalt.gdshader`, `water.gdshader` + yukarıdaki dokular.
- **Ağaçlar:** `scripts/world/vegetation.gd` içinde düşük poligonlu kodla şekiller.

### 6.2 Nano Banana ile üretilecekler (sırayla, her adımda ölçerek)

**1. Yüzey dokularını yenile (en ucuz, en etkili).**
- Yeniden üretilecekler: `brick`, `plaster`, `rooftile`, `asphalt`, `concrete`, `grass`, `sand`.
- Kurallar:
  - Kare, dik açıdan (top-down / straight-on), **gölgesiz ve düz ışıkta**, döşenebilir (seamless).
  - 2048 px üret; betik 512–1024'e indirir.
- Kaynakları `assets/textures/source/` içine aynı adla koy, sonra `python3 tools/import_ai_textures.py` çalıştır.
- Örnek istem: *"seamless tileable photo texture of weathered red clay brick wall, straight-on orthographic, flat even lighting, no shadows, no perspective, 2048x2048"*

**2. Bina tipi başına ön cephe görselleri** (okul/hastane deseniyle).
- Konut (2 katlı ev, 5 katlı apartman), dükkân, ofis kulesi, fabrika, itfaiye, karakol, sağlık ocağı, lise, üniversite.
- Kurallar:
  - Dik açıdan, perspektifsiz, cephe kareyi tam kaplasın, gökyüzü ve zemin olmasın.
  - Türkçe tabela isteniyorsa yazıyı kontrol et: model harfleri bozabilir. Hastane görselinde çift haç ve çift yazı çıktı, `make_facades.py` içinde elle düzeltildi.
- Çeşitlilik için her tipten 2–4 varyant üret; seçimi bina tohumuna (`seed`) göre yap.
- Bağlama:
  - `make_facades.py`'yi genişlet: her görsel için kırpma kutusu.
  - Shader'ı paylaşmak için hepsini tek bir **doku atlasına** (ör. 4096×4096, 4×4 hücre) koy.
  - Atlas hücresini `INSTANCE_CUSTOM` ile seç. Böylece tek MultiMesh ve tek çizim çağrısı kalır.
- Gece ışığı: `facade_panel.gdshader` cam piksellerini ayırıp yakıyor; atlas için de aynı mantık.

**3. Çatı üstleri** (kuşbakışı oynandığı için çok görünür).
- Düz çatı dokuları: çakıl, membran, güneş paneli, klima kutuları.
- Kiremit çatı dokusu.
- `roof.gdshader` → `tile_tex` için.

**4. Araçlar.**
- Bugün UV yok. Önce `vehicle_models.gd` kutularına UV ekle.
- Sonra Nano Banana ile **araç yan/üst görünüm doku atlası** üret: sedan, hatchback, minibüs, kamyon, otobüs, tramvay, polis, ambulans, itfaiye.
- Dikkat: araç sayısı yüksek (Orta'da 800'e kadar). Tek atlas + tek shader şart; ayrı malzeme ekleme.

**5. Çevre.**
- Ağaç yaprak dokusu: alfa kesimli kartlar (billboard/impostor). Uzak ağaçlar için gerçekçi ve ucuz.
- Çimen ve toprak geçişleri, kıyı kumu, su yüzeyi için detay ve normal.

**6. 3B model gerekirse** (Nano Banana görsel üretir, model değil):
- Görselden 3B'ye bir araç kullanılabilir. Düşük poligonlu (≤3.000 üçgen) GLB alıp `building_system.gd` → `KENNEY_MODELS` yoluyla bağla.
- Mobil için dikkatli ol; önceki ölçümler üçgen sayısının telefonda belirleyici olduğunu gösterdi.

### 6.3 Her görsel adımında doğrulama
- **Önce/sonra ekran görüntüsü:** aynı kamera, gündüz ve gece.
- **Performans kartı:** GPU ms ve üçgen sayısı önce/sonra. Orta kalitede kötüleşme %10'u geçmesin.
- **Dokular:** `.import` → VRAM sıkıştırma + mipmap. Dosya boyutu APK'yı şişirmesin (önce/sonra boyutu sürüm sayfasından karşılaştır).
- **Test ve dağıtım:** testler + CI yeşil. Push sonrası Hasan'ın telefonunda ve PC'sinde "Güncelle" düğmesi çıkar.

## 7. Hasan'la çalışırken

- Kısa, Türkçe, samimi yaz.
- Her teslimde APK ve PC linkini ver; neyin değiştiğini ve neyin doğrulandığını madde madde söyle.
- Yapamadığın ya da denemediğin bir şeyi açıkça söyle.
- Kredi harcayan üretimlerden önce maliyeti söyle (Higgsfield'da da öyle yapıldı).
