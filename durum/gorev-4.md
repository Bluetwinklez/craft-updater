# Craft Hub Görev 4 durumu

3–5 Aralık 2026 (TSİ). Windows 11 x64, PowerShell ve Rust stable x86_64-pc-windows-msvc.

| Depo | Taban | Sonuç |
| --- | --- | --- |
| craft-updater | `44d79daeb6e9c136219aee54664b36918e90eb66` | [Triyaj PR #9](https://github.com/Bluetwinklez/craft-updater/pull/9), squash `71d9c4e7bdac83e4c76a33c01b57eb7b86793e79` |
| craft-libs | `d12956345a0a58dca113edfe85cbf8ac4b27fe25` | [PR #1](https://github.com/Bluetwinklez/craft-libs/pull/1), squash `07e94b0fb0dd17855b090d26ba2eab60063e0bbc` |

İlk başarısız testler kütüphanenin `36477e6f95af223080541ac9c2b42f58d3aeed09` tabanında çalıştırıldı. Son tabanın Git ağaç kimliği aynı (`9a569ce87514f9eaba0a7974e801525885e69107`). İki tüketicide sınanan düzeltmenin ağacı da PR'ın son commit'i `e3395f130821916a2ae73773276debef3f33afd5` ile aynı.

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
- `cargo test --workspace` paralel derlemede Windows disk belleği hatası (1455) verdi. Tek işlemli tekrar önceki engeli geçti. Kullanıcının 5 Aralık talimatıyla test derlemesi durduruldu.

## Kalan işler

- Kullanıcı testleri istediğinde tam çalışma alanı testini çalıştırıp sonucu kaydet.

## Beş görevden sonraki tur

- PDFCraft ve Reels'i doğrulanmış `craft-libs` commit'ine sabitle.
- Her fork için imzalı eski ve yeni MSI üret. Windows'ta kurulum, açılış ve yükseltmeyi doğrula, resmî kurulumun üzerine yazılmadığını göster.
- Yalnızca kabul edilen fork'ları kataloğa al ve yeniden imzala.
- Ertelenen Hub testleri: eşzamanlı yükseltme, kapsam geçişi, yükseltme matrisi.
- Aynı yöntemi diğer yedi uygulamaya uygula.
