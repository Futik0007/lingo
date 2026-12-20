# Referans uygulama: ayrıntılı inceleme notları

> Kaynak: iPhone Mirroring ile referans uygulamanın (v4.5.15) bizzat kullanımı, 29.11.2026.
> Amaç: Slovo'nun özellik ve kalite hedefini belirlemek. Görsel kimlik ve metinler kopyalanmaz; davranış ve kapsam alınır.

## 1. Ana sayfa (yukarıdan aşağıya)

| Bölüm | Gözlem |
|---|---|
| **Başlık** | Uygulama adı ortada, sağda yuvarlak ayarlar butonu. |
| **Yolculuk kartı** | "Your Russian Journey" + bayrak; sıradaki kilometre taşı ("First Step — Your first milestone awaits"), alt satırda motivasyon metni, ilerleme çubuğu. Dokununca **Yolculuk** sayfası açılır. |
| **Teklif kartı** | Deneme iptalinde geri sayımlı lifetime indirimi. Süre bitince kayboluyor. *(kapsam dışı)* |
| **Kelime kartı** | Kelime (mor), sözlük + hoparlör butonları; translit; çeviri; örnek cümle + translit + çeviri + hoparlör; **Learning / Almost / Learned**; "Set reminder". |
| **Listelerim** | Liste yokken: "NEW — Introducing My Lists" banner'ı (kapatılabilir), "Start with a ready list" yatay kartları (ilgi alanına göre değişiyor: Feelings, Food, Travel, Work, Music…; her kartta 2 kelime önizleme, kelime sayısı, + butonu), "+ Create a List". Liste varken: liste satırları (ikon, ad, kelime sayısı) + "New List". |
| **Bildiğim kelimeler** | Sayaç rozeti; boşken "Mark words as known to see them here". |
| **Hatırlatıcılar** | Sayaç rozeti (turuncu); yatay kelime kartları (kelime, translit, çeviri). Hatırlatıcı yokken görünmüyor. |
| **Geçmiş** | Son 3 kelime ("Seen" rozeti) + "Show All". |
| **Hızlı Tekrar** | Sayaç rozeti; ana sayfada da quiz kartı (Yolculuk'taki ile aynı). Hatırlatıcı/öğrenilen kelime varsa görünüyor. |
| **Seviye temelleri** | Açıklama, 5 emoji önizleme, "100 basics" rozeti, ilerleme çubuğu. |
| **Blog** | Yatay makale kartları; dokununca web sayfası açılıyor. *(kapsam dışı)* |

## 2. Yolculuk sayfası (sheet)
- **Başarımlar:** 3 sütunlu ızgara, "Show All (1/13)". Kademeler: First Step (1), Explorer (5), Pathfinder (10), Adventurer (25), Scholar (50), Linguist (100), Sage (250), Polyglot (500), Master (750), Virtuoso (1000), Luminary (1500), Legend (2000) + **Keeper** (ilk hatırlatıcı). Kilitliler gri kilit ikonlu, açılanlar renkli. Dokununca detay yok.
- **İstatistik şeridi:** "0 words learned · 1 reminders".
- **Hızlı Tekrar (quiz):**
  - Durum rozeti ("Still learning") + yön göstergesi (🇷🇺→🇬🇧 ya da 🇬🇧→🇷🇺)
  - İki yön: "What does it mean?" (RU→EN, 3 seçenek) ve "How do you say it in Russian?" (EN→RU, seçeneklerde translit)
  - Doğru: yeşil kenarlık + ✓, "Well done!". Yanlış: seçilen turuncu ✕, doğru yeşil ✓, "The answer was: …"
  - Sonra "How well do you know it?" ve Learning / Almost / Learned, "Next"
  - Sorular hatırlatıcı ve öğrenilen kelimelerden geliyor.
- **Aktif Hatırlatıcılar:** kelime, çeviri, tarih ("Today") + "✓ Learned" butonu (hatırlatıcıyı bitirir).
- **Biliyor muydun?:** bilimsel bir öğrenme ipucu + kaynakça (ör. aktif hatırlama).

## 3. Listeler
- **Yeni liste:** isim alanı (seçili ikonla), öneri çipleri (Travel, Work, Food, Shopping…), 2 satır yatay ikon ızgarası, "Start with a ready list" kartları, "Create List".
- **Hazır liste önizleme:** 8 kelime, her biri seçili checkbox (çıkarılabilir), "Add List".
- **Liste detayı:** büyük başlık + ikon + kelime sayısı; "Put this list on your Home Screen — Pick it in your widget's settings" + "Show Me How"; "+ Add Word"; kelime satırları ("New" durum rozeti); "…" menüsü: Rename, Delete List (onaylı: "Its words will be deleted too").
- **Kelime ekle:** "Which word do you want to learn?" arama (hedef dil ya da ana dil), sonuç kartları (kelime, translit, hoparlör, çeviri, örnek + çeviri, "+ Add"), "Not what you meant? Type the meaning yourself", altta "Adding to [Liste ⌃]" seçici. *(Referansta çevrimiçi üretim; bizde yerel veritabanında arama.)*
- **"Show Me How" rehberi:** 3 adımlı animasyonlu telefon maketi (uzun bas → Edit Widget → Words'ten listeyi seç).

## 4. Geçmiş (tam ekran)
- Sol üstte filtre menüsü: All / Still learning / Almost got it / Learned; sağ üstte Done.
- Açılışta ilk satır kendiliğinden kayarak "Learned" kaydırma eylemini gösteriyor (ipucu animasyonu).
- Satır: dikey renk çizgisi, kelime, translit, çeviri, durum rozeti.

## 5. Kelime detayı (sheet)
- Bayrak + kelime (büyük, mor) + hoparlör; translit.
- Çeviri kutusu (bayraklı).
- Örnek kartı: cümle + translit + çeviri + hoparlör.
- Hatırlatıcı aktifse "🔔 Reminder active" satırı.
- Learning / Almost / Learned.
- Tanımlar: sözcük türüne göre gruplanmış (VERB, NOUN, INTERJECTION…), numaralı anlamlar. Çevrimiçi yükleniyor, yüklenirken iskelet görünüm.
- Klipler (beta, altyazılı GIF/video). *(kapsam dışı)*
- 5 örnek: cümle + çeviri + hoparlör (translit yok).

## 6. Seviye temelleri
- 100 temel kelime, her biri **emoji + ana dil → hedef dil** satırı ("👋 Hello → Привет").
- Kapsam: selamlaşma, nezaket, evet/hayır, temel emir fiilleri (Go, Open, Look, Listen, Speak, Repeat, Explain), durumlar (Tired, Sick, Fine, Happy, Sad, Hot, Cold), sıfatlar (Big, Small, Cheap), seyahat/restoran (Hotel, Room, Taxi, Bus, Menu, Order, Bill, Reservation, Available, Closed), genel (Problem, Important, Possible, Remember, Forget, Good Luck).
- Satıra dokununca kelime detayı açılıyor; kaydırınca "I know this".

## 7. Ayarlar
- **Öğrenme yapılandırması:**
  - "I speak" ve "I want to learn" bayrak + dil adıyla, ortada **değiştir (⇄)** butonu.
  - Dil seçici sheet'i ~28 dil içeriyor: English, Español, Français, Deutsch, Italiano, Português, 中文, 日本語, 한국어, Русский, العربية, हिन्दी, Türkçe, Bahasa Indonesia, Polski, Nederlands, Svenska, Ελληνικά, Українська, Română, Čeština, Slovenčina, Magyar, فارسی, Suomi, Dansk, বাংলা, اردو.
  - Ana dil olan, hedef listesinde pasif.
- **Seviye** (A1–C2 açıklamalı liste) ve **Kişiselleştirme**:
  - Hedefler: en fazla 3
  - İlgi alanları: Basit (7 kategori) / Detaylı (aranabilir alt etiketler, en fazla 10, seçili çipler üstte)
- **Görünüm:** Sistem / Açık / Koyu karoları.
- **Ses:**
  - Konuşma sesi sayfası: Enhanced ses yoksa uyarı + "See How to Download"
  - Ses listesi: dinle ve seç
  - "How to Download Voices"
  - Konuşma ayarları: hız, ton, "Play it slower on the second tap"
  - **Ses efektleri** anahtarı
- **Hatırlatıcılar:** açıklama, canlı bildirim önizlemesi, günlük adet (stepper), başlangıç ve bitiş saati (kompakt saat seçici).
- **Widget ayarları:** canlı önizleme, bayrak göster, stil (Cool/Minimal), görünüm, yenileme aralığı (4/8/12/24), kilit ekranı önizlemesi, dil sembolü (kod/bayrak), font (Regular/Bold).
- **Kelime yönetimi:** Bilinen kelimeleri yönet (0 iken pasif), Bilgiyi sıfırla (onay: "Reset All Known Words? This action cannot be undone.").
- **Hakkında:**
  - SSS (9 soru)
  - Geri bildirim, hata bildir, özellik öner (harici)
  - "Add Widget to Your Home Screen": 4 adımlı animasyonlu rehber + kilit ekranı ipucu + "Official Apple Guide" + "Don't show this again"
  - Sürüm ve atıflar

## 8. Widget
- **Boyutlar:**
  - Küçük: bayrak + kelime, translit, bayrak + çeviri, altta yenile / sözlük / seslendir
  - Orta: ana ekranda kullanılan
  - Üçüncü bir boyut daha var; Mirroring'de galeri kaydırılamadı, büyük olduğu tahmin ediliyor
  - Kilit ekranı widget'ı da var
- **Düzenleme ("Lingo Daily Word — Learn a new word every day."):**
  - **Words:** Lingo Picks ya da kullanıcının listelerinden biri
  - **Appearance:** Uygulamayla aynı / Sistem / Açık / Koyu
  - **Style:** Uygulamayla aynı / …
  - **Flags:** Uygulamayla aynı / …
- **Butonlar:**
  - Yenile: yerinde yeni kelime
  - Sözlük: uygulamada kelime detayını açar
  - Hoparlör: **uygulamayı açıyor**
  - Gövdeye dokunmak uygulamayı kaldığı yerden açar
- **Kelime değişimi:** gece yarısı ya da elle (SSS). Kelime "biliyorum" ya da yenile gelene kadar kalır.

## 9. SSS'den davranışlar
- Aynı kelime günlerce kalabilir: "biliyorum" ya da yenile beklenir.
- Dil ya da seviye değişince yeni kelime seti oluşur; öğrenilenler geçmişte korunur.
- "I know this word" o kelimeyi kalıcı olarak çıkarır.
- Yeni kelimeler için internet gerekir. **Slovo'da gerekmeyecek.**
- Cihazlar arası senkronizasyon yok.

---

## Slovo için eksik listesi (öncelik sırasıyla)

1. **Hedef dil seçimi + çok dilli içerik:** EN, DE, FR, ES, IT (+ RU). "I want to learn" seçicisi, her dil için hazır kelime seti, dile göre ses.
2. **Yolculuk:**
   - Başarımlar (13 kademe + hatırlatıcı başarımı)
   - İstatistikler
   - **Hızlı Tekrar quiz'i** (iki yön, 3 seçenek, geri bildirim, durum butonları, Next)
   - Aktif hatırlatıcılar
   - Öğrenme ipuçları
   - Ana sayfada yolculuk kartı (sıradaki başarım + ilerleme), Hatırlatıcılar ve Hızlı Tekrar bölümleri
3. **Listeler:**
   - Konu bazlı hazır listeler
   - Liste oluştur: isim, ikon, öneriler
   - Liste detayı: kelime ekleme (yerel arama, iki yönlü), yeniden adlandırma, silme, kelime çıkarma
4. **Widget yapılandırması (App Intent):** kelime kaynağı (Slovo seçkisi / liste), görünüm, stil, bayrak; varsayılan "uygulamayla aynı".
5. **Geçmiş:** filtre, kaydırarak işaretleme.
6. **Temel kelimeler:** her dilde ~100 kelime, emoji ile, kaydırarak "biliyorum".
7. **Ses efektleri:** doğru/yanlış, öğrendim ve başarım sesleri + haptik.
8. **Rehberler:** animasyonlu widget ekleme rehberi, "listeyi widget'a koy" rehberi.

Kapsam dışı: teklif/abonelik, blog, klipler, diğer uygulamalar, geri bildirim, SSS.
