# Görev 1 · Craft Hub launcher ve Windows kimliği

**Tarih:** 3–4 Aralık 2026 (Europe/Istanbul)
**Ortam:** Windows 11 Pro x64 (build 26300), Rust stable MSVC, WiX 5.0.2, .NET SDK 8
**İş bölümü:** Claude kod, test ve paketleme işlerini yaptı. agy UI metinlerini, i18n kataloglarını, README'yi ve wxl dosyasını üstlendi.

| Depo | Taban SHA | Dal | Sonuç |
| --- | --- | --- | --- |
| [Bluetwinklez/craft-launcher](https://github.com/Bluetwinklez/craft-launcher) | `b66948621694f54593a35aeb134269eb07d6d070` | `hub-1/launcher-windows` (`cf53de8`, `79b0ad8`) | [PR #2](https://github.com/Bluetwinklez/craft-launcher/pull/2), squash `5865176969031eed5719132b650498405f7a8f8e` |

## Yapılanlar

- **Kimlik:**
  - Ad Craft Hub, ikili `craft-hub.exe`, yayıncı Bluetwinklez.
  - Uygulama kimliği (AUMID) `com.bluetwinklez.crafthub`, sürüm 1.0.0.
- **MSI:**
  - Yeni UpgradeCode `799B7328-2EAB-4C1A-8D51-674CF7FB0753` ve yeni bileşen GUID'leri.
  - Kullanıcı kapsamında `%LOCALAPPDATA%\Programs\Bluetwinklez\Craft Hub` klasörüne kurulur.
  - Kayıt defteri anahtarları `HKCU\Software\Bluetwinklez\Craft Hub` altında.
  - App Paths kaydı `craft-hub.exe` adıyla.
- **Resmî launcher'dan ayrım:**
  - veri klasörleri `Craft Hub` ve taşınabilir sürüm için `CraftHubData`;
  - tek örnek portları 47433 ve 47434;
  - protokol öneki `craft-hub:`;
  - oturum açılışında başlatma kaydı "Craft Hub";
  - User-Agent `CraftHub/<sürüm>`.
- **Kapatılanlar:**
  - Kendi kendini güncelleme kapalı (`SELF_UPDATE_ENABLED = false`). Launcher, kendi yayın sayfasına yönlendiriyor.
  - Uzak duyuru çekme kapalı.
- **Kaynaklar:**
  - Katalog sunucusu `raw.githubusercontent.com/Bluetwinklez/craft-updater/` adresine sabitlendi.
  - Ekran görüntüleri yalnızca GitHub'daki varlık deposundan geliyor.
- **Marka:**
  - ArtCraft adı, işareti ve yazı logosu kaldırıldı.
  - Kendi "hub" simgemiz `assets/brand` ve `assets/app-icon` klasörlerinde; svg, png, ico ve icns biçimlerinde.
  - Discord ve sosyal bağlantılar kaldırıldı.
- **CI:**
  - Yalnızca Windows x64 iş akışları kaldı.
  - `release.yml`, `vX.Y.Z` etiketiyle MSI, taşınabilir zip ve `SHA256SUMS.txt` içeren bir taslak yayın oluşturuyor.
- **Test:** Yeni `tests/brand.rs` eski marka metnini, UpgradeCode değerlerini ve kendi kendini güncellemenin kapalı olduğunu denetliyor.

## Komutlar ve sonuçlar

| Komut | Sonuç |
| --- | --- |
| `cargo fmt --all --check` | Geçti |
| `cargo clippy --workspace --all-targets -- -D warnings` | Geçti |
| `cargo test --workspace` (`cf53de8`) | Geçti: 1226 geçti, 5 yok sayıldı |
| `cargo test -p artcraft-launcher-ui-egui --lib nightly` (`79b0ad8`) | Geçti: 71 test |
| `packaging/windows/package.ps1 -Arch x64` | Geçti: `craft-hub-1.0.0-windows-x64.msi` (19,2 MB) ve `craft-hub-1.0.0-windows-x64-portable.zip` (22,6 MB) |
| `check-icons.ps1`, ICE50, `check-install-policy.ps1` | Geçti. Bu denetimler kurulum yapmıyor. |
| `cargo xtask wasm` | Çalıştırılmadı. Web derlemesi bu Windows fork'unun kapsamı dışında. |
| Authenticode imzası | Yapılmadı. İmza sertifikası yok, exe ve MSI imzasız. |

## Kabul matrisi

| Senaryo | Sonuç |
| --- | --- |
| MSI derleniyor, kimlik ve klasör politikası doğru | Geçti (statik denetim) |
| Temiz Windows 11'de kurulum ve açılış | Denenemedi: Windows Sandbox ve Hyper-V kapalı |
| Resmî ArtCraft Launcher ile yan yana kurulum | Denenemedi: Sandbox kapalı |
| Kaldırma ve kalıntı kontrolü | Denenemedi: Sandbox kapalı |
| Dokuz uygulama kartı ve bir uygulamanın kurulup açılması | Denenemedi: Görev 2 kataloğu birleşmedi, Sandbox kapalı |

## Sonraki tur

- Resmî launcher ile aynı uygulamayı aynı anda güncelleme
- Kullanıcı kapsamından makine kapsamına geçiş
- Eski sürümden yeni sürüme yükseltme matrisi (gerçek Sandbox veya VM'de)
- İmzalı MSI (sertifika kararı gerekiyor)

## Görev 2'ye not

- `crates/core/src/catalog.rs`: `LAUNCHER` ve `LAUNCHER_REPO` hâlâ `storytold/craft-launcher` deposunu gösteriyor.
- `crates/core/build.rs` ve `hosted_catalog.rs`, derleme sırasında kataloğu getartcraft adresinden çekiyor. `hosted_catalog.rs` içindeki gece sürümü simgesi URL'si de getartcraft'ta.
- `crates/native/src/install.rs:410` satırında "ArtCraft Launcher" metni duruyor.
- `packages.rs` ve `nightly_trust.rs` getartcraft'a başvuruyor. Bu yalnızca Linux'u ilgilendiriyor; Windows'ta kullanılmıyor.
- [PR #1](https://github.com/Bluetwinklez/craft-launcher/pull/1), PR #2 birleştikten sonra `main` üzerine rebase edilmeli.
