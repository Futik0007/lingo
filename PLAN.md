# Rusça Kelime Widget'ı: Plan v2 (kişisel kullanım)

> **Kapsam:** yalnızca senin kullanımın için. App Store'a çıkmayacak, cila yok.
> **Merkez:** ana ekran widget'ı. Uygulama, widget'ın ihtiyaç duyduğu kadar var: ayarlar, kelime detayı, bilinen kelimeler.
> **Referans:** ekran görüntüleri + iPhone Mirroring'de bizzat kullanım (§1).
> **"İddialı"nın anlamı:** widget'ta ve içerikte derinlik. Özellik sayısı artmıyor.

---

## 0. Ortam (kontrol edildi)

| Konu | Durum |
|---|---|
| Xcode | 27.2, iOS 27.2 SDK, Swift 6.4 |
| Hedef cihaz | ✅ **Ana telefon** (Mirroring'deki, Dynamic Island'lı). Henüz Xcode'a bağlı değil: bir kez kabloyla bağlanıp eşleştirilmesi ve Geliştirici Modu'nun açılması gerekiyor. Xcode'da şu an yalnızca iPhone SE (iOS 27.2.1) görünüyor. |
| İmzalama | **Ücretsiz Apple ID (Personal Team).** Mevcut profiller 7 gün geçerli. |
| XcodeGen / Tuist | Kurulu değil, `brew install xcodegen` ile kurulacak |

**Ücretsiz hesabın iki sonucu var:**
1. **7 gün sınırı:** uygulama ve widget 7 günde bir çalışmayı durdurur. Telefon Mac'e bağlıyken tek komutla yeniden kuracağız (`make install`: build + `devicectl` ile kurulum). Yıllık 99 $'lık ücretli hesap bu sorunu tamamen kaldırır.
2. **App Group: ✅ ücretsiz hesap izin veriyor.** Faz 0'da cihaz için imzalanan build'de hem uygulama hem widget `group.com.fuad.slovo` yetkisiyle imzalandı (profil süresi 7 gün). Çalışma anında konteynerin açıldığı telefonda doğrulanacak. Buna göre **Durum A** (§3.1) geçerli.

### Faz 0 ilerlemesi
- ✅ XcodeGen projesi (`project.yml`), `Makefile` (`make sim`, `make install DEVICE=…`)
- ✅ Test kodu: uygulama + orta boy widget; seslendirme (canlı / önceden üretilmiş dosya) ve sonraki kelime butonları; vurgu testi (за́мок / замо́к)
- ✅ Simülatörde derleniyor ve açılıyor; cihaz için imzalı build başarılı
- ✅ Ana telefon (iPhone 18 Pro, iOS 27.2.1) eşleşti, Geliştirici Modu açık, geliştirici sertifikasına güven verildi, Slovo kurulu
- ✅ **App Group çalışma anında OK:** uygulama ve widget aynı dosyayı okuyup yazıyor
- ✅ **Widget'tan ses, uygulama açılmadan çalışıyor:** hoparlör butonu uygulama sürecinde arka planda koştu (`liveWord in app: ok, 1.4s`), ekrana gelmedi. Kaydedilmiş ses yolu da çalışıyor (`fileWord in app: ok, 1.1s`). → **Canlı TTS ana yol**, kayıtlı dosya yedek olarak kalıyor.
- ✅ Yenile butonu widget sürecinde çalışıp kelimeyi değiştiriyor (`w:widget`)
- ✅ Uzun kelime düzeni: butonlar sağ sütunda, kelime kesilmek yerine küçülüyor
- ℹ️ Telefonda tek Rusça ses var: Milena (standart). Enhanced/Premium ses indirilebilir.
- ✅ Kullanıcı teyidi: widget'tan gelen ses duyuluyor
- ❌ Vurgu işareti (U+0301) TTS'i etkilemiyor: за́мок ve замо́к aynı okunuyor. İşaret sadece görsel; seslendirmeden önce temizleniyor.
- ✅ **IPA ile vurgu çalışıyor:** за́мок [ˈzamək] "ZA-mık", замо́к [zɐˈmok] "z-MOK" diye farklı okunuyor. Bu, Rusçadaki vurgusuz ünlü kısalmasıyla da uyumlu. → İçerik hattı her kelime ve örnek cümle için vurgulu yazımdan **kurallı Rusça→IPA** üretecek; TTS IPA ile okuyacak, IPA'sı olmayan metinde düz okumaya düşecek. SSML ve IPA attribute aynı sonucu veriyor; **attribute yöntemi seçildi**, çünkü cümlede kelime kelime IPA aralığı vermek bununla daha kolay.

---

## 1. Referans uygulamada gözlenenler

### Widget
- **Yenile butonu**, uygulamayı açmadan yerinde yeni kelime getiriyor.
- **Sözlük butonu**, uygulamayı açıp "Word Details" sayfasını gösteriyor.
- **Hoparlör butonu da uygulamayı açıyor.** Ses widget içinde çalmıyor.
- Widget ile uygulama senkron: uygulamada değişen kelime widget'a da yansıyor.

### Word Details sayfası
- Kelime ve seslendirme.
- Çeviri ve widget'taki örnek cümle.
- Öğreniyorum / Neredeyse / Öğrendim butonları.
- Tanımlar: sözcük türü + numaralı anlamlar.
- Klipler (beta, GIF/video).
- ~5 örnek cümle (Tatoeba), her biri seslendirilebiliyor.

### Ayarlar
- **Kişiselleştirme**
  - Hedefler: en fazla 3 (Seyahat, İş, Eğitim, Kişisel, Yurt dışında yaşam, Kültür, Kişisel gelişim).
  - İlgi alanları: en az 3. Basit görünümde 7 kategori, detaylı görünümde aranabilir alt etiketler (en fazla 10).
- **Seviye:** A1–C2, açıklamalı liste.
- **Ses seçici:** yüklü sistem sesleri; Enhanced ses yoksa indirme rehberi; hız (yavaş/normal/hızlı), ton (düşük/normal/yüksek), "ikinci dokunuşta yavaş oku".
- **Widget:** bayrak, stil (Cool/Minimal), görünüm, yenileme aralığı (4/8/12/24 saat), kilit ekranı önizlemesi, dil sembolü (kod/bayrak), font (Normal/Kalın).
- **Hatırlatıcılar:** bildirimde kelime, translit, çeviri ve örnek cümle + çevirisi var.

### SSS'den çıkan davranışlar
- Kelime gece yarısı değişiyor; öğrenildi denince ya da elle yenilenince de değişiyor.
- "Biliyorum" denen kelime bir daha gösterilmiyor.
- **Yeni kelimeler internetten (sunucuda) üretiliyor**; internet yoksa widget aynı kelimede kalıyor.

### Ana ekran
- "Set reminder" kelimeyi hatırlatma havuzuna atıyor ve karta yeni kelime getiriyor (Undo var).
- Level Essentials: kaydırarak "biliyorum" işaretlenebilen temel kelime listesi.

### Görmediklerim
- Widget galerisindeki boyutlar ve "Widget'ı Düzenle" menüsü
- Journey detayı, History "Tümünü göster", Bilinen kelimeleri yönet, dil seçici
- Gerçek bir bildirim

**Referanstan daha iyi yapacaklarımız:** internetsiz çalışma, sesin uygulama açılmadan widget'tan çalması, Rusçaya özel bilgiler (vurgu, çekim, fiil görünüş çifti).

---

## 2. Kapsam

### Yapılacak (çekirdek)
1. **Ana ekran widget'ı: orta boy** (referanstaki). Bilgiler: kelime (**vurgu işaretli**: отправля́ть), translit, çeviri, örnek cümle + translit + çeviri. Butonlar: sözlük, kelimeyi seslendir, cümleyi seslendir, yenile.
2. **Ana ekran widget'ı: küçük** (kelime + çeviri + seslendir) ve **büyük** (orta boyun içeriği + Öğreniyorum / Neredeyse / Öğrendim butonları). Büyük boyda öğrenme döngüsü uygulamayı açmadan widget üzerinden döner.
3. **Uygulama, sade:**
   - Ana kart (widget'la aynı kelime + durum butonları + son 10 kelime)
   - **Kelime detayı**
   - **Ayarlar**
   - **Bilinen kelimeler** (geri al / sıfırla)
4. **Kelime detayı, referanstan derin:**
   - Vurgulu yazım
   - Sözcük türü, cins (isim), görünüş + çifti (fiil: отправлять ↔ отправить)
   - **Çekim tablosu:** fiilde şimdiki/gelecek zaman, geçmiş zaman, emir kipi; isimde 6 hâl × tekil/çoğul; sıfatta kısa formlar
   - 3–5 örnek cümle, hepsi seslendirilebilir
5. **Ayarlar (sadece kullanımla ilgili olanlar):**
   - **Çeviri dili:** EN / TR
   - **Seviye:** A1–C2
   - **Hedefler ve ilgi alanları:** kelime sırasını etkiler
   - **Ses:** ses seçimi, hız, ton, ikinci dokunuşta yavaş oku
   - **Widget:** stil, görünüm, bayrak/kod, font, yenileme aralığı, translit göster, vurgu göster, gizli çeviri modu (§2 ek A)
   - **Kelime yönetimi:** bilinen kelimeler, sıfırla
   - **Görünüm:** sistem / açık / koyu

### Yapılmayacak
Onboarding, Journey, Listelerim, Level Essentials ekranı, Blog, ödeme/paywall, "Diğer uygulamalar", Hakkında/SSS, marka/isim çalışması, arayüz çevirisi, App Store hazırlığı. Arayüz İngilizce ya da Türkçe olacak, sen seç.

### İsteğe bağlı ekler (sen seçersen)
- **A. Gizli çeviri modu:** widget çeviriyi bulanık gösterir, dokununca açılır (aktif hatırlama). Ucuz ve etkili; çekirdeğe alınmasını öneriyorum.
- **B. Hatırlatıcı bildirimler:** günde N adet, saat aralıklı. Bildirimde "Biliyorum / Tekrar göster" butonları uygulamayı açmadan çalışır.
- **C. Kilit ekranı widget'ı:** dikdörtgen + satır içi.
- **D. Kontrol Merkezi / Kısayollar:** "kelimeyi seslendir", "yeni kelime".

---

## 3. Teknik mimari

### 3.1 Uygulama ile widget arasındaki veri paylaşımı

**Durum A: App Group çalışıyor (tercih edilen)**
- App Group klasöründe: içerik veritabanı (salt okunur SQLite) + kullanıcı durumu (küçük Codable JSON dosyaları).
- Durum dosyaları: kelime durumları, kuyruk imleci, geçmiş, ayarlar.
- Widget butonları (App Intents) aynı dosyaları günceller. Uygulama ve widget her zaman senkron kalır, referanstaki gibi.
- SwiftData kullanılmıyor. Veri küçük, iki process'in aynı anda yazması JSON + dosya koordinasyonu ile daha güvenli.

**Durum B: App Group yok (ücretsiz hesap izin vermezse)**
- **Widget tek doğruluk kaynağı olur.** İçerik veritabanı widget extension'ının içine gömülür, durum extension'ın kendi alanında tutulur.
- Ayarlar uzun basınca açılan **"Widget'ı Düzenle"** ekranına taşınır (`AppIntentConfiguration` parametreleri): seviye, çeviri dili, ilgi alanları, stil, translit/vurgu.
- Uygulama durumsuz bir sözlük olur: Kelime detayı ve seslendirme. Kelimeye deep link ile gelir.
- Bu durumda "bilinen kelimeleri yönet" sadece widget üzerinden sıfırlanabilir.
- Ücretli hesaba geçilirse Durum A'ya taşımak kolay.

### 3.2 Proje
```
Lingo/
├── project.yml              XcodeGen (App + WidgetExtension, entitlements)
├── Makefile                 make build / make install (cihaza kurulum, 7 günde bir)
├── App/                     SwiftUI uygulama
├── Widget/                  WidgetKit + App Intents
├── Core/                    Yerel Swift Package
│   ├── Content              SQLite okuma (vurgu, formlar, örnekler)
│   ├── Engine               Kelime seçimi, aralıklı tekrar, kuyruk
│   ├── Store                Durum/ayar JSON'ları, dosya koordinasyonu
│   ├── Speech               AVSpeechSynthesizer, ses listesi, vurgu temizleme
│   └── UI                   Paylaşılan kart görünümleri (widget + uygulama)
├── content/                 İçerik hattı (Python): içe aktar, temizle, birleştir, doğrula, SQLite üret
└── PLAN.md
```
- Minimum iOS: **27.0.** İki telefon da güncel görünüyor; `#available` dallarına gerek kalmaz.

### 3.3 Kelime değişim kuralı (tek kural)
- Kelime, **seçilen aralıkta** değişir (varsayılan 8 saat). Timeline önceden bu aralıkla doldurulur.
- Yenile, Öğrendim ve Biliyorum butonları kelimeyi **hemen** değiştirir.
- Referanstaki "gece yarısı" kuralı kaldırıldı. Aralık ayarı ile çelişiyordu.

### 3.4 Kelime seçim motoru
- **Kuyruk:** seviyene uygun yeni kelimeler + vadesi gelmiş tekrarlar (yaklaşık %70 yeni / %30 tekrar). İlgi alanı etiketleri sıralamayı öne çeker.
- **Durumlar:**
  - Öğreniyorum → 1 gün sonra tekrar
  - Neredeyse → 3 gün sonra
  - Öğrendim → bilinen olur, kuyruktan çıkar
- Bilinen kelimeler listeden geri alınabilir.
- Aynı kelime kısa sürede tekrar gelmez (son 50 kelime hariç tutulur).

### 3.5 Ses
- `AVSpeechSynthesizer` kullanılır. Vurgu işareti (U+0301) TTS'i etkilemediği için (Faz 0) **telaffuz IPA ile verilir**; IPA, içerik hattında vurgulu yazımdan kurallı olarak üretilir. Görünen metindeki vurgu işareti sadece görsel.
- **Widget'tan ses: kesin gereksinim, uygulama açılmayacak.** Referans burada uygulamayı açıyor; biz açmıyoruz. Denenecek iki yol var:
  1. **`AudioPlaybackIntent`:** sistem uygulamayı ekrana getirmeden arka planda çalıştırır, `AVSpeechSynthesizer` orada okur.
  2. **Önceden üretilmiş ses dosyası:** uygulama, sıradaki kelimelerin ve cümlelerin sesini önceden dosyaya yazar (`AVSpeechSynthesizer.write`, seçili ses/hız/ton ile). Widget butonu yalnızca bu dosyayı çalar. Ses ayarı değişince dosyalar yeniden üretilir.
  - Uygulamayı açmak plan dahilinde değil. İkisi de cihazda tutmazsa bunu sana getirip birlikte karar veririz.

---

## 4. İçerik: uygulamanın kalbi

**Önceki cevabımı düzeltiyorum:** Claude API anahtarı **gerekmiyor**. İçerik iki kaynaktan geliyor:

**1. OpenRussian veri seti** (github.com/Badestrand/russian-dictionary, CC BY-SA 4.0; kişisel kullanımda sorun yok). Kontrol ettim; içinde şunlar var:
- Vurgulu yazım (`отправля'ть` biçiminde, U+0301'e çevrilecek)
- İngilizce ve Almanca çeviriler
- Fiil: görünüş + çifti, emir kipi, geçmiş zaman, şimdiki/gelecek zaman çekimi
- İsim: cins, canlılık, 6 hâl × tekil/çoğul
- Sıfat: kısa formlar, karşılaştırma ve hâl tabloları

İçinde olmayanlar ve sorunlar:
- **Seviye (CEFR) ve frekans sütunu yok.** Satır sırası frekansa benziyor ama doğrulanmadı.
- **Türkçe yok.**
- **Örnek cümle yok** (CSV'ler eski; cümle tablosu ayrı ve eski).
- **Kirli veri var:** örneğin говорить'in çevirisinde "gapirish", знать'ta isim anlamları karışmış. Temizlik gerekiyor.

**2. Bu oturumda benim üreteceklerim** (API'siz, doğrudan ben yazarım):
- Seviye ve konu etiketleri
- Temizlenmiş İngilizce + Türkçe çeviri
- **Widget'a sığacak kısa bir örnek cümle** + 2–4 ek örnek, hepsinin EN/TR çevirisi
- Translit **kodla** üretilir (deterministik, referanstaki format)

**Doğrulama scripti şunları kontrol eder:**
- Şema
- Vurgu formatı
- **Örnek cümlede kelimenin bir çekimli hâli geçiyor mu.** OpenRussian'ın form tablolarıyla kontrol edilir; referansın örneklerinde bu karışıyor (отправлять yerine отправляться).
- Widget için uzunluk sınırları

**Boyut:**
- **İlk parti:** A1–A2'den ~300 kelime (seviyen A2). Kaliteyi birlikte kontrol ederiz.
- **Sonra:** ~2.000 kelimeye (A1–B1) büyütürüz. Bu kadar üretim için paralel alt ajanlar kullanmam gerekir; bu adımda ayrıca onayını isteyeceğim.

---

## 5. Fazlar (her biri gerçek telefonda çalışır hâlde biter)

| Faz | İş | Bitti sayılır… |
|---|---|---|
| **0. Kurulum + riskler** | XcodeGen projesi, App + Widget, `make install`. Cihazda dört test: **App Group**, **widget'tan ses (`AudioPlaybackIntent`)**, vurgulu metnin TTS ile okunması, Rusça ses listesi. | Telefonda boş widget görünüyor. Durum A/B kararı ve ses yöntemi kararı verilmiş. |
| **1. İçerik v0** | OpenRussian içe aktarma ve temizlik, ilk 300 kelimenin üretimi, doğrulama, SQLite. | 300 kelimelik veritabanı doğrulamadan geçiyor; örnekleri birlikte gözden geçirmişiz. |
| **2. Widget + motor** | Orta/küçük/büyük widget, butonlar, timeline, kuyruk ve durumlar, widget stil ayarları. | Widget telefonda kullanılabilir. Gün boyu kendi başına dönüyor, butonlar çalışıyor. |
| **3. Uygulama** | Ana kart, Kelime detayı (çekim tabloları), Ayarlar, Bilinen kelimeler, ses ayarları. | Widget'taki sözlük butonu doğru kelimenin detayını açıyor; tüm ayarlar widget'a yansıyor. |
| **4. İçerik büyütme** | ~2.000 kelime, kalite turu. | Haftalarca tekrarsız kullanım. |
| **5. Seçilen ekler** | §2'den seçtiklerin. | — |

---

## 6. Riskler

1. ~~**App Group ücretsiz hesapta olmayabilir**~~ → ✅ çalışıyor, Durum A.
2. **7 günlük imza süresi** → `make install`. Kalıcı çözüm ücretli hesap.
3. ~~**Widget'tan ses (uygulama açılmadan)**~~ → ✅ Faz 0'da çözüldü: `AudioPlaybackIntent` + canlı TTS telefonda çalışıyor.
4. **WidgetKit yenileme bütçesi** → önceden doldurulmuş timeline. Reload sadece buton etkileşiminde yapılır.
5. **İçerik kalitesi** → doğrulama scripti + ilk partiyi birlikte okumak.
6. **Ana telefon Mac'e bağlı değil** → ilk kurulum için kablo + eşleştirme + Geliştirici Modu gerekiyor (bir kerelik). Sonra Wi-Fi üzerinden de kurulabilir.

---

## Durum (29.11.2026)

Telefonda kurulu ve çalışıyor:
- **6 öğrenme dili:** Rusça (141), İngilizce (60), Almanca (61), Fransızca (58), İspanyolca (59), İtalyanca (59). Çeviri dili TR/EN.
- **Widget:** küçük, orta, büyük ve kilit ekranı.
  - Hoparlör uygulamayı açmıyor; yenileme yerinde.
  - Rusçada IPA ile doğru vurgu.
  - **"Widget'ı Düzenle":** kelime kaynağı (Slovo seçkisi / liste), görünüm, stil, bayrak.
- **Ana sayfa:** Yolculuk kartı, kelime kartı, Listelerim, Bildiklerim, Hatırlatıcılar, Geçmiş, Hızlı tekrar, Temel kelimeler.
- **Yolculuk:** 13 başarım, istatistikler, iki yönlü quiz, aktif hatırlatıcılar, kaynaklı öğrenme ipuçları.
- **Listeler:** hazır konu listeleri, liste oluşturma, iki yönlü yerel kelime araması, yeniden adlandırma ve silme.
- **Geçmiş:** filtre ve kaydırarak işaretleme.
- **Kelime detayı:** çekim tabloları (Rusça).
- **Ayarlar:** dil seçiciler, seviye, kişiselleştirme, dile göre ses, ses efektleri, hatırlatıcılar, widget ayarları.

Referans incelemesi: [docs/REFERENCE.md](docs/REFERENCE.md).

Sırada:
- İçerik büyütme: her dilde ~100 temel kelime, Rusçada ~300+
- Animasyonlu widget rehberleri
