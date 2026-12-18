# ilRadar — Türkiye ve Dünya Coğrafya Oyunu

**ilRadar**, Türkiye’nin 81 ilini ve döndürülebilen dünya küresi üzerinde ülkeleri keşfetmeye, farklı oyun modlarıyla coğrafya bilgisini geliştirmeye odaklanan, **SwiftUI** ile geliştirilmiş dokunmatik bir iOS coğrafya oyunudur. Klavye girişine ihtiyaç duymadan doğrudan vektörel harita etkileşimi ve sezgisel dokunma kontrolleriyle çalışır.

## Ekran görüntüleri

| Türkiye | Ustalık Pasaportu |
| :---: | :---: |
| ![Kayseri hedefli renkli il haritası](docs/screenshots/map.jpg) | ![Bölgesel ilerleme ve kişisel rekorlar](docs/screenshots/passport.jpg) |

---

## ✨ Öne Çıkan Özellikler

* **4 Ana Oyun Modu:** Türkiye, Dünya, Dedektif ve Meydan Okuma. Meydan Okuma altında 60 Saniye ve 3 Can seçenekleri bulunur.
* **Dünya Modu:** Döndürülebilen ve yakınlaştırılabilen 3B kürede hedef ülkeleri bul, doğru ve hatalı seçimlere anında geri bildirim al. Dünya modu bulunan ülke sayısını oyun sırasında gösterir.
* **Klavyesiz, Harita Odaklı Etkileşim:** Tüm oyun akışı harita üzerinde dokunma, yakınlaştırma (pinch) ve kaydırma (pan) hareketleriyle yönetilir.
* **Önbellekli & GPU Hızlandırmalı Vektör Harita:** `tr-cities.geojson` verisinden üretilen 81 il sınır yolu önbelleğe alınır; yakınlaştırma ve kaydırma işlemleri GPU matris dönüşümleriyle akıcı şekilde işlenir.
* **Ustalık Pasaportu (`PassportStore`):** Uzmanlaşılan illeri (`X/81`), dünya ülke ve bölgelerini, bölge ve kıta bazlı ilerlemeyi, en iyi 60 saniye skorunu ve en uzun 3 Can serisini cihazda kalıcı olarak takip eder.
* **Dokunsal Geri Bildirim (Haptics):** Seçim ve etkileşimlerde sistem titreşimleri (`UISelectionFeedbackGenerator`, `UIImpactFeedbackGenerator`, `UINotificationFeedbackGenerator`) kullanılarak fiziksel bir kontrol hissi sunulur.
* **Koyu Tema & Buzlu Cam (Glassmorphism) Arayüz:** Haritayı merkeze alan koyu lacivert gradyan zemin, yarı saydam hedef kartı ve üst çubukta merkezi oyun modu menüsü yer alır.

---

## 🎮 Oyun Modları

| Mod | Açıklama | Odak |
| :--- | :--- | :--- |
| **Türkiye** | 81 ili plaka kodu ve adı birlikte gösterilerek tek turda bul (ör. 01 Adana). | İl konumu ve plaka bilgisi |
| **Dünya** | Küreyi döndürerek ve yakınlaştırarak hedef ülkeyi bul. | Dünya coğrafyası |
| **Dedektif** | Dönüşümlü coğrafi, tarihi ve kültürel ipuçlarından ili bul. | Coğrafya ve kültür bilgisi |
| **Meydan Okuma** | 60 Saniye ile süreye karşı yarış veya 3 Can ile serini koru. | Hız ve doğruluk |

---

## 🗺️ Harita, Dokunma ve Arayüz Mimarisi

* **Vektörel Harita Çizimi (`TurkeyMapView` & `TurkeyGeoJSONLoader`):** İl poligonları ve merkez noktaları ekran boyutuna göre hesaplanıp önbelleklenir. Yakınlaştırma (`1.0x` – `6.0x`) ve kaydırma sırasında tüm noktalar yeniden hesaplanmak yerine doğrudan dönüşüm matrisi uygulanır; bulunan illerin plaka ve şehir etiketleri yakınlaştırma seviyesine göre dinamik ölçeklenir.
* **Dünya Küresi (`WorldGlobeView` & `WorldGeoJSONLoader`):** Ülke sınırları yerel GeoJSON dosyasından okunur. Enlem ve boylam noktaları küre üzerine yansıtılır. Kullanıcı sürükleyerek küreyi döndürebilir, yakınlaştırabilir ve ülkeleri seçebilir.
* **Çoklu Dokunma Yönetimi (`MapGestureOverlay`):** Tek/çift parmak kaydırma, kıstırarak yakınlaştırma ve tek dokunuş eşzamanlı olarak yönetilir; tıklanan ekran koordinatı ters dönüşümle temel harita koordinatına çevrilerek il eşleştirmesi yapılır.
* **Merkezi Mod Seçici (`modeSelectorMenu`):** Üst araç çubuğunda (`.principal`) yer alan tek kapsül menü ile modlar açıklamalarıyla birlikte listelenir; harita alanı geniş tutulurken yanlışlıkla mod değiştirme riski azaltılır.
* **Yüzen Hedef Kartı & İstatistik Barı:** Haritanın sol üst köşesinde aktif ipucu/hedef ve pas geçme (`skipCurrent`) butonu, alt kısımda ise bulunan il sayısı, skor ve moda göre süre/can/seri göstergeleri bulunur.
* **Tur Sonu ve Paylaşım:** Tur tamamlandığında skor ve bulunan il sayısı özetlenir; `ShareLink` ile metin olarak paylaşılabilir veya tek dokunuşla yeniden başlatılabilir.

---

## 🧱 Proje Yapısı

```text
ilRadar/
├── ilRadar.xcodeproj/          # Xcode proje yapılandırması
└── ilRadar/
    ├── ilRadarApp.swift         # Uygulama giriş noktası (@main)
    ├── ContentView.swift       # Ana ekran, mod menüsü, hedef kartı, istatistikler ve Pasaport ekranı
    ├── GameEngine.swift        # Oyun durumları, mod kuralları, skor/can/süre yönetimi
    ├── Models.swift            # İl, bölge, oyun modu ve pasaport veri modelleri (`PassportStore`)
    ├── TurkeyMapView.swift     # Önbellekli Canvas harita çizimi ve çoklu dokunma katmanı
    ├── TurkeyGeoJSONLoader.swift # `tr-cities.geojson` ayrıştırıcı ve geometri yardımcıları
    ├── tr-cities.geojson       # Türkiye 81 il sınır verisi
    ├── WorldGlobeView.swift    # Etkileşimli dünya küresi
    ├── WorldGeoJSONLoader.swift # Dünya sınır verisinin ayrıştırılması
    ├── world-countries.geojson # Ülke ve bölge sınırları
    └── Assets.xcassets/        # `AppIcon` (1024x1024) ve renk varlıkları
```

## Xcode ile çalıştırma

`ilRadar.xcodeproj` dosyasını açın. **ilRadar** şemasını ve iOS 17.5 veya üzeri bir iPhone simülatörünü seçip **⌘R** tuşlarına basın. Harita verisi proje içinde yer alır.

## Harita verileri

Dünya haritası Natural Earth 1:50m Admin 0 veri setinden gelen 242 ülke ve bölge kaydını kullanır. [Natural Earth](https://www.naturalearthdata.com/) · [Kullanım koşulları](https://www.naturalearthdata.com/about/terms-of-use/). Türkiye ve dünya harita verileri uygulama paketinde bulunur.
