# Craft Hub Görev 4 durumu

3–4 Aralık 2026 (TSİ). Windows 11 x64, PowerShell ve Rust stable x86_64-pc-windows-msvc.

| Depo | Taban | Sonuç |
| --- | --- | --- |
| craft-updater | `910876d600c392151b928ce652b90d72f73b8495` | [Triyaj PR #9](https://github.com/Bluetwinklez/craft-updater/pull/9) |
| craft-libs | `36477e6f95af223080541ac9c2b42f58d3aeed09` | [Ortak kütüphane PR #1](https://github.com/Bluetwinklez/craft-libs/pull/1) |

## Geçti

- `gh api rate_limit` ile çekirdek kotası denetlendi. GitHub Issues API kullanılarak yedi uygulamada 18.136 açık kayıt alındı. Bu sayı PR'ları, bot kayıtlarını ve bir sayfalama tekrarını da içerir. Bunlar elendikten ve raporlar önceliklendirildikten sonra tablolarda 64 satır kaldı.
- Açık issue metinleri, uygulamaların sabitlenen kaynak commit'leri ve ilgili `Cargo.lock` dosyaları karşılaştırıldı. Çakışan belirtiler [ortak bulgulara](../triage/ortak.md) bağlandı.
- `cargo test -p craft-font-catalog --lib named_`, taban kaynak üzerinde iki beklenen ad çözümleme hatasını gösterdi. Düzeltmelerle `cargo test -p craft-font-catalog` 44 birim ve 2 dokümantasyon testini geçti. `cargo clippy -p craft-font-catalog --all-targets -- -D warnings` geçti.
- Rustfmt, 252 çalışma alanı üyesi için 12 üyelik gruplarla çalıştırıldığında bütün gruplar geçti.
- DeckCraft ve VectorCraft hedefli testleri tabanda beklenen iki hatayı gösterdi ve geçici yerel `[patch]` ile geçti. Kaynak ve bağımlılık SHA'ları ile test komutları [ortak bulgularda](../triage/ortak.md).

## Kaldı veya denenemedi

- Taban `cargo fmt --all -- --check` denemesi Windows komut uzunluğu sınırına takıldı (işletim sistemi hatası 206).
- Taban `cargo clippy --workspace --all-targets -- -D warnings`, `craft-develop` ve `craft-raster3d` içindeki Clippy uyarılarına takıldı. Son commit'te çalışma alanı Clippy denemesi `craft-font-manager/src/picker/rank.rs:238` uyarısında durdu. Bu kaynak dosya tabanla aynı.
- Windows Sandbox ve Hyper-V kapalı. Windows MSI ve konuk kurulum denemeleri yapılmadı.
- `cargo test --workspace` yeniden çalıştırılıyor. Birleşmiş ortak düzeltme SHA'sı henüz yok.

## Kalan işler

- Çalışma alanı test sonucunu PR'a ekle.
- Ortak kütüphane PR'ının squash SHA'sını [ortak bulgulara](../triage/ortak.md) kaydet. Triyaj PR'ını güncel `origin/main` üzerine alıp birleştir.

## Beş görevden sonraki tur

- PDFCraft ve Reels'i doğrulanmış `craft-libs` commit'ine sabitle.
- Her fork için imzalı eski ve yeni MSI üret. Windows'ta kurulum, açılış ve yükseltmeyi doğrula, resmî kurulumun üzerine yazılmadığını göster.
- Yalnızca kabul edilen fork'ları kataloğa al ve yeniden imzala.
- Ertelenen Hub testleri: eşzamanlı yükseltme, kapsam geçişi, yükseltme matrisi.
- Aynı yöntemi diğer yedi uygulamaya uygula.
