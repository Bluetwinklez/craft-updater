# Lantern imzalı katalog

Kararlı kanal, eski istemciler zorunlu tuttuğu için dokuz paket uygulamayı ve topluluk uygulamalarını içerir. Test kanalı ayrı Ed25519 anahtarına ve ayrı sıra geçmişine sahiptir. TOML dosyası kimlik, görsel ve kurulum kurallarını içerir. Sürüm ve MSI özeti her uygulamanın GitHub release’inden alınır.

## Kataloğu üret ve doğrula

Komutları depo kökünden PowerShell 7 ile çalıştırın. Bakım araçları Python 3.11+ ve `cryptography` kullanır. Launcher’ın Cargo bağımlılıkları değişmez.

1. Resmî TOML ile imzasını aynı sürümden alın. Üst launcher’ın sabit commit’indeki açık anahtarı kullanın. Üretici kaynak imzasını alanları ayıklamadan önce doğrular.
2. Bir kez `./catalog/keys.ps1 -Launcher <launcher-çalışma-kopyası>` çalıştırın. Açık anahtarlar SPKI PEM olarak iki deponun ilgili dizinlerine yazılır.
3. `./catalog/generate.ps1 -Channel stable -Source <resmî.toml> -SourceSignature <resmî.toml.sig> -SourceKey <üst-anahtar.pem>` ile güncel kararlı kataloğu üretin. Aynı girdiler ve aynı önceki sıra numarası aynı baytları verir. Her üretim sırayı bir artırır.
4. `./catalog/sign.ps1 -Channel stable` ile tam TOML baytlarını imzalayın.
5. `./catalog/validate.ps1 -Channel stable` çevrimdışı şemayı, ikonları ve imzayı; `./catalog/validate.ps1 -Channel stable -Online` ayrıca release MSI ve özet metadatasını denetler.
6. Katalog, imza ve yeni ikonları tek commit’te PR’a koyun. Dosyaların LF baytlarını koruyun. CI doğrulama için açık anahtarları kullanır.

Test yayını için aynı komutlarda `-Channel test` kullanın.

Launcher yerel prova için `LANTERN_CATALOG_DIR` üzerinden doğrulanmış bir çift alabilir. Dizin `stable` veya `test` olmalı ve kardeş `icons` dizini bulunmalıdır. Test derlemesine `LANTERN_CATALOG_CHANNEL=test` verin. Kanal seçimi çalışma zamanında değiştirilemez.

## Anahtarlar

Özel anahtarlar `%USERPROFILE%\.lantern\catalog-signing.key` ve `%USERPROFILE%\.lantern\test-signing.key` konumundadır. Kullanıcı erişimine açık olan bu dosyaları sürüm kontrolüne eklemeyin. Yedeğini çevrimdışı, şifreli bir USB’de kullanıcı saklar.

Bir özel anahtar kaybolur ya da ele geçirilirse yeni bir anahtar çifti oluşturun, yeni açık anahtarı gömen yeni Lantern sürümü yayımlayın ve kataloğu yeni anahtarla imzalayın. Eski Lantern sürümleri yeni anahtarı tanıyana kadar kendi gömülü anahtarlarıyla doğrulamaya devam eder.

## İki katalog dosyası

Elle düzenlenen dosya `<kanal>/launcher-catalog.toml`. Eski Lantern sürümleri bunu okur ve dokuz paket uygulama satırını zorunlu tutar. `sign` komutu aynı dosyadan paket uygulamaları çıkarıp `<kanal>/apps-catalog.toml` dosyasını da yazar ve imzalar; güncel Lantern onu okur. Dört dosyayı (iki TOML, iki imza) aynı commit'te gönderin. `validate` ikisini de denetler.

## Duyurular

Lantern her açılışta `<kanal>/launcher-announcements.toml` dosyasını ve imzasını okur. İmzası kanalın katalog anahtarıyla doğrulanmayan dosya hiç gösterilmez. Zil menüsünde görünen duyuru için `[[announcements]]`, kullanıcının onaylaması gereken uyarı için `[[alerts]]` satırı ekleyin (`announcements = []` satırını silin):

```toml
[[announcements]]
id = "yeni-surum"
title = "Lantern 1.1 çıktı"
body = "Yenilikler..."
link = "https://github.com/Bluetwinklez/lantern/releases"
published = "2026-12-10T09:00:00Z"
expires = "2027-01-10T00:00:00Z"
```

Sonra `python catalog/catalog_tool.py sign-announcements --channel stable` ile imzalayın ve dosyayla imzasını aynı commit'te gönderin.

## Sürüm akışı

Lantern, uygulamaların son sürümlerini GitHub API'sine tek tek sormadan önce `feed` dalındaki `releases.toml` dosyasını ve imzasını okur. Böylece GitHub'ın saatte 60 isteklik kimliksiz sınırına takılmaz.

- `.github/workflows/release-feed.yml` 15 dakikada bir (ayrıca katalog değişince ve elle) çalışır. Her iki kanalın kataloğundaki launcher ve uygulamaların kararlı, ön sürüm ve nightly yayınlarını `catalog/release_feed.py build` ile yazar.
- Dosya ayrı bir Ed25519 anahtarıyla imzalanır. Özel anahtar yalnızca bu deponun `RELEASE_FEED_SIGNING_KEY` secret'ında ve yedeği `%USERPROFILE%\.lantern\release-feed-signing.key` dosyasındadır. Açık anahtar `catalog/release-feed-public-key.pem` ve Lantern'in `crates/core/assets/release-feed-public-key.pem` dosyasındadır. Katalog anahtarı CI'a hiç girmez.
- İçerik değişmediyse dosya 6 saatte bir tazelenir. Lantern 24 saatten eski akışa güvenmez ve GitHub'a döner.
- Akış yalnızca sürüm bilgisini taşır. Lantern indirmeleri yine uygulamanın sabit deposundan kabul eder ve `SHA256SUMS.txt` ile MSI kimliğine göre denetler.
- Bir uygulama yayınından hemen sonra akışı tazelemek için: `gh workflow run release-feed.yml -R Bluetwinklez/lantern-catalog`.
