# Craft Hub Görev 2 · İmzalı katalog

Tarih 3 Aralık 2026. Ortam Windows 11 x64, PowerShell 7, Rust stable ve WiX 5.0.2.

| Depo | Taban | Sonuç |
| --- | --- | --- |
| craft-updater | `910876d` | [PR #10](https://github.com/Bluetwinklez/craft-updater/pull/10), squash `d71959136b9f66450c11b023522b690d1cb4f1f3` |
| craft-launcher | `b66948621694f54593a35aeb134269eb07d6d070` | [PR #1](https://github.com/Bluetwinklez/craft-launcher/pull/1), baş `b6cd712754235033509620e71a56e778753f0f56` |
| craft-hub-test-app | Yeni depo | `c216ddd955a49e9b43227c1bdbde451d48aed579`, [v0.1.0 test yayını](https://github.com/Bluetwinklez/craft-hub-test-app/releases/tag/v0.1.0) |

## Geçen kontroller

- `catalog/generate.ps1`, `catalog/sign.ps1`, `catalog/validate.ps1`. Kararlı sıra **1** dokuz uygulama. Test kataloğunun sıra **1** kopyası `catalog/pilot/nine/` dizininde, sıra **2** on uygulama içeriyor.
- `catalog/validate.ps1 -Channel stable -Online` dokuz resmî depoda son kararlı sürüm için Windows x64 MSI ve SHA-256 metadatasını doğruladı.
- Test programında `cargo fmt --all -- --check`, `cargo clippy --workspace --all-targets -- -D warnings`, `cargo test --workspace` ve `cargo build --release --locked --target x86_64-pc-windows-msvc` geçti.
- WiX 5.0.2 ile gerçek test MSI paketi üretildi. PE başlığı x64 Windows GUI, MSI platform bilgisi x64;1033 olarak okundu. Windows Installer COM üzerinden `ProductVersion=0.1.0`, üretici `Bluetwinklez` ve UpgradeCode `{E8E7E334-D5EE-40F7-98D3-0438B81E53C7}` doğrulandı.
- Windows SDK SignTool ile MSI imzalandı. `Get-AuthenticodeSignature` imzalayanı `CN=Craft Hub Test App` olarak bildirdi. Ana makinede test sertifikasına güven verilmedi.
- Yüklenen MSI özeti GitHub release digest alanında doğrulandı: `ae6a3772047c04d640a84bb51805b36ed6cf565c29b15e424aaac494999fd356`.
- Launcher yerel katmanında katalog önbelleği ve MSI güvenlik için dört hedefli test geçti. Launcher çekirdeğinde `cargo test -p artcraft-launcher-core hosted_catalog::tests --locked` ilk katalog koruma testlerini geçirdi.

- GitHub raw adreslerinde kararlı 9 ve test 10 satırının imzaları ve ikon SHA-256 değerleri doğrulandı.
- `catalog/keys.ps1` tekrar çalıştırıldı. İki mevcut açık anahtar aynı kaldı ve Windows ACL denetimi geçti.
- Gerçek imzalı test fixture’ı ile test kanalında 9 → 10 uygulama verisi doğrulandı.

## Açık Launcher kontrolleri

- `cargo clippy --locked --workspace --all-targets -- -D warnings`, Görev 1 kapsamındaki `crates/core/src/details.rs` dosyasının kullanılmayan `shot` yardımcısı yüzünden durdu.
- Son geniş çekirdek koşusunda 95 test geçti, 5 test kaldı ve 1 test zaten atlanmıştı. Kalan `details.rs`, `feed.rs` ve `release.rs` testleri ekran görüntüsü veya artık gömülmeyen eski uygulamaları bekledi. Katalog kapsamındaki kart testleri geçti. Yayımlanan adresle yeniden derlemede 11 çekirdek ve 4 Windows yerel katman testi geçti. Launcher PR’ı taslak.

- 4 Aralık 2026. Son Windows yerel katman koşusunda 613 test geçti, 27 test başarısız oldu, 3 test atlandı. Kalan hatalar eski Nightly, katalog sırası, ekran görüntüsü ve katalog dışındaki uygulamalara bağlı fixture’larda. Görev 2 dosyalarındaki eski uygulamalara bağlı iki test güncellendi.
- `cargo test --locked --workspace` işlemi `ash` derlenirken bellek ayıramadığı için durdu. Hedefli canlı katalog derlemesi ve testlerinde toplam 15 test geçti.
- Tekrar çalıştırılabilir anahtar izni düzeltmesi [PR #11](https://github.com/Bluetwinklez/craft-updater/pull/11) ile birleşti. Squash `2f201812464eaaf0d5279494dfb0608891c954d5`.

## Son MSI ve katalog kontrolleri

- Windows Installer COM ile yayımlanmış MSI’ın Template Summary alanı `x64;1033` olarak okundu. `cargo test --offline --locked --jobs 1 -p artcraft-launcher-native --lib install::community_msi::tests` ile imzalayan, dosya özeti ve x86 reddi kontrolleri geçti.
- Yayımlanan test kataloğunun TOML baytları ve imzası Rust fixture ile eşleşti. Kararlı kanal fixture’ı reddetti. `CRAFT_HUB_CATALOG_CHANNEL=test` ile çalıştırılan `published_test_catalog_persists_and_cannot_be_rolled_back` testi, 10 uygulamanın çevrimdışı kalıcılığını ve eski dokuz uygulamalı imzalı kataloğun reddini doğruladı.
- Tek derleme işiyle başlatılan workspace tekrarı, kapsam dışı Clippy ve fixture engelleri devam ederken hedefli testlere derleme kilidini vermek için `craft-ui-contract` derlenirken durduruldu.

- Görev 1 dosyasındaki bilinen `dead_code` uyarısı yalnızca teşhis koşusunda ayrıldığında yerel katalog kodunda gereksiz bir `return` bulundu ve kaldırıldı. Aynı yerel teşhis koşusu geçti. Zorunlu Clippy koşusu `details.rs` uyarısı nedeniyle hâlâ başarısız.
- Son Launcher commit’inde test kataloğu derlemesiyle 5 çekirdek ve 5 yerel katman testi geçti. Bu koşu katalog imzası, kanal ayrımı, çevrimdışı geri alma ve MSI mimarisi ile imzalayan kontrollerini kapsadı.

## Pilot sonucu

**Denenemedi.** İzole bir Windows Sandbox ya da anlık görüntülü Windows VM erişimi bulunmadı. Bu yüzden aynı Hub ikilisini başlatıp sıra **1** ve **2** arasında kartların yeniden yüklendiğini, onuncu programın kurulduğunu, algılandığını ve süreç olarak açıldığını gözlemleyemedik. Ayrı test sertifikasının açık kısmı test yayınına kondu.

## Görev 1'e not

Katalog yolu ve ikon ağı Görev 2 kapsamındaki dosyalarda değişti. Haber, genel release feed, ekran görüntüsü ve diğer üst proje uç noktaları Görev 1’in dosyalarındadır. Hub’ın bütün ağ trafiği ve görünen marka doğrulaması bu katmandaki değişiklikleri de gerektirir. Bazı üst proje testleri artık gömülmeyen uygulamaları veya ekran görüntülerini fixture olarak kullanıyor.

## 4 Aralık 2026 · Sonuç

Launcher [PR #1](https://github.com/Bluetwinklez/craft-launcher/pull/1) güncel ana dal üzerine alındı. Birleşme SHA: 6343a808c713af90d8101233eb96eaefb0b67e9a. Doğrulanan dal başı: 249e853d48cb772925ffa8fd74ef62bf9979e214.

- Windows 11 x64 üzerinde biçim, tam workspace Clippy ve tam workspace testleri geçti. Çekirdekte 100, Windows yerel katmanında 642, arayüz birimlerinde 189 ve ana arayüz entegrasyon paketinde 173 test geçti.
- Windows egui testinde imzalı test kataloğu dokuz karttan on karta geçti. Onuncu kart Craft Hub Test App olarak göründü.
- **Denenemedi.** Windows Sandbox ve Hyper-V kapalı. MSI kurulumu, Windows Installer kaydından algılama ve uygulamayı açma uçtan uca doğrulanmadı.
