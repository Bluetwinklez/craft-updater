# Craft Hub Görev 2 · İmzalı katalog

Tarih 3 Aralık 2026. Ortam Windows 11 x64, PowerShell 7, Rust stable ve WiX 5.0.2.

| Depo | Taban | Sonuç |
| --- | --- | --- |
| craft-updater | `910876d` | [PR #10](https://github.com/Bluetwinklez/craft-updater/pull/10), squash `d71959136b9f66450c11b023522b690d1cb4f1f3` |
| craft-launcher | `b66948621694f54593a35aeb134269eb07d6d070` | [PR #1](https://github.com/Bluetwinklez/craft-launcher/pull/1), baş `834b167` |
| craft-hub-test-app | Yeni depo | `c216ddd955a49e9b43227c1bdbde451d48aed579`, [v0.1.0 test yayını](https://github.com/Bluetwinklez/craft-hub-test-app/releases/tag/v0.1.0) |

## Geçen kontroller

- `catalog/generate.ps1`, `catalog/sign.ps1`, `catalog/validate.ps1`. Kararlı sıra **1** dokuz uygulama. Test kataloğunun sıra **1** kopyası `catalog/pilot/nine/` dizininde, sıra **2** on uygulama içeriyor.
- `catalog/validate.ps1 -Channel stable -Online` dokuz resmî depoda son kararlı sürüm için Windows x64 MSI ve SHA-256 metadatasını doğruladı.
- Test programında `cargo fmt --all -- --check`, `cargo clippy --workspace --all-targets -- -D warnings`, `cargo test --workspace` ve `cargo build --release --locked --target x86_64-pc-windows-msvc` geçti.
- WiX 5.0.2 ile gerçek test MSI’ı üretildi. Windows Installer COM üzerinden `ProductVersion=0.1.0`, üretici `Bluetwinklez` ve UpgradeCode `{E8E7E334-D5EE-40F7-98D3-0438B81E53C7}` doğrulandı.
- Windows SDK SignTool ile MSI imzalandı. `Get-AuthenticodeSignature` imzalayanı `CN=Craft Hub Test App` olarak bildirdi. Ana makinede test sertifikasına güven verilmedi.
- Yüklenen MSI özeti GitHub release digest alanında doğrulandı: `ae6a3772047c04d640a84bb51805b36ed6cf565c29b15e424aaac494999fd356`.
- Launcher yerel katmanında katalog önbelleği ve MSI güvenlik için dört hedefli test geçti. Launcher çekirdeğinde `cargo test -p artcraft-launcher-core hosted_catalog::tests --locked` ilk katalog koruma testlerini geçirdi.

- GitHub raw adreslerinde kararlı 9 ve test 10 satırının imzaları ve ikon SHA-256 değerleri doğrulandı.
- `catalog/keys.ps1` tekrar çalıştırıldı. İki mevcut açık anahtar aynı kaldı ve Windows ACL denetimi geçti.
- Gerçek imzalı test fixture’ı ile test kanalında 9 → 10 uygulama verisi doğrulandı.

## Pilot sonucu

**Denenemedi.** İzole bir Windows Sandbox ya da anlık görüntülü Windows VM erişimi bulunmadı. Bu yüzden aynı Hub ikilisini başlatıp sıra **1** ve **2** arasında kartların yeniden yüklendiğini, onuncu programın kurulduğunu, algılandığını ve süreç olarak açıldığını gözlemleyemedik. Ayrı test sertifikasının açık kısmı test yayınına kondu.

## Görev 1'e not

Katalog yolu ve ikon ağı Görev 2 kapsamındaki dosyalarda değişti. Haber, genel release feed, ekran görüntüsü ve diğer üst proje uç noktaları Görev 1’in dosyalarındadır. Hub’ın bütün ağ trafiği ve görünen marka doğrulaması bu katmandaki değişiklikleri de gerektirir. Bazı üst proje testleri artık gömülmeyen uygulamaları veya ekran görüntülerini fixture olarak kullanıyor.
