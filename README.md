# Lingo (Slovo)

Kişisel iOS kelime uygulaması + ana ekran widget'ı (Rusça öncelikli; en/de/fr/es/it, çeviri dili Türkçe).
Uygulamanın içindeki adı **Slovo** (bundle `com.fuad.slovo`, App Group `group.com.fuad.slovo`).

## Çalışma düzeni (Fuad Player ile aynı)

- **Tüm iş bu GitHub reposunda.** Mac'teki `~/Lingo` klasörü eski çalışma kopyası; oraya yazılmaz.
- Her push'ta GitHub Actions (`.github/workflows/build.yml`) XcodeGen ile projeyi üretir, imzasız
  `Slovo.ipa` derler ve `version.json` ile birlikte **latest** sürümüne koyar.
- Sürüm: `project.yml` → `MARKETING_VERSION`. Build numarası = Actions run numarası.
- Telefonda: Ayarlar → **Güncelleme** → "Güncelle" (ya da açılışta çıkan uyarı) AltStore'u açar,
  yeni IPA'yı indirip mevcut uygulamanın üstüne kurar; ilerleme korunur.
- İlk kurulum: AltStore → `+` → şu adresi verin ya da IPA'yı indirip açın:
  `https://github.com/Futik0007/lingo/releases/latest/download/Slovo.ipa`
- AltStore App Group adını değiştirebilir; uygulama gerçek adı `ALTAppGroups` (Info.plist) üzerinden okur
  (`Shared/Core/Store.swift`).

## İçerik

`content/words/<dil>/NN_ad.json` → `python3 -I content/pipeline/build.py` → `Shared/Resources/slovo.sqlite`.
Ayrıntılar ve kurallar: `docs/HANDOFF.md`, `content/CONCEPTS.md`. Kelime kimliklerini asla değiştirme/silme.

## Yerelde (isteğe bağlı)

`make sim` (simülatör), `make install DEVICE=…` (Xcode ile telefona, ücretsiz hesapta 7 gün).
