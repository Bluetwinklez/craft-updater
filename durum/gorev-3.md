# Görev 3 · PDFCraft ve FilmCraft Windows pilotu

3–5 Aralık 2026’da PDFCraft için 13, FilmCraft için 15 aday önceliklendirildi. Altı hata sentetik girdilerle Windows 11 Pro x64 (build 26300) üzerinde tekrarlandı. Her uygulamada üç düzeltme yapıldı. [PDFCraft triyajı](../triage/pdfcraft.md) · [FilmCraft triyajı](../triage/filmcraft.md)

## Windows sonuçları

| Uygulama | Düzeltme öncesi | Düzeltmeden sonra |
| --- | --- | --- |
| PDFCraft #9102 | Aynı dosya yeniden açıldığında iki belge kimliği oluşuyordu. | Açık belgenin kimliği korundu. Kaydedilip yeniden açılan sayfada 90° dönüş korundu. |
| PDFCraft #7681 | XFDF çıktısı açık notu kapalı gösteriyordu. | Dolaylı PDF boolean değeri çözüldü, XFDF çıktısı açık durumu korudu. |
| PDFCraft #7862 | Resim 0×0 görünüyordu ve dışa aktarılmıyordu. | 2×1 resim doğru boyutta listelendi ve bir çıktı dosyası yazıldı. |
| FilmCraft #5449 | Yeniden açma sırasında kaydedilmemiş altyazı kayboluyordu. | Düzenleme korundu. Kaydedilen altyazı yeniden açıldıktan sonra dışa aktarılabildi. |
| FilmCraft #4598 | Toplu işlem durduğunda son kaydın atlandığı anlaşılmıyordu. | Hata bildirildi, özgün dosyanın özeti korundu. |
| FilmCraft #4640 | Kuyruktaki eski hata, yeni dışa aktarımı başarısız gösteriyordu. | Windows CLI ve sentetik yerel kuyruk yanıtıyla yeni çıktının başarılı olduğu doğrulandı. |

Altı hedefli Rust regresyon testi ve iki Reels kimlik testi geçti. Her iki uygulamada biçim denetimi geçti. FilmCraft çalışma alanı Clippy denetimi geçti. PDFCraft Clippy denetimi, hem pilot dalında hem de değişiklik öncesi tabanda aynı satırdaki uyarıyla durdu (`crates/render/src/text/layout.rs:291`). Test komutları ve depo düzeyindeki sonuçlar ilgili PR’larda yer alır.

## Sonraki tur

Kalan 10 PDFCraft ve 12 FilmCraft adayı triyaj tablolarında izleniyor. FilmCraft #5470 ortak codec kütüphanesine iletilmek üzere işaretlendi. Fork MSI üretimi, imzalama, katalog değişikliği ve kurulum deneyi sonraki dağıtım turuna ait.

## Teslim

- PDFCraft değişiklikleri [PR #1](https://github.com/Bluetwinklez/pdfcraft/pull/1) ile ana dala alındı. [59d95b3c](https://github.com/Bluetwinklez/pdfcraft/commit/59d95b3c0ab205876a72957115f128eeae85d339)
- FilmCraft değişiklikleri [PR #6](https://github.com/Bluetwinklez/filmcraft-reels/pull/6) ile ana dala alındı. [a66eddef](https://github.com/Bluetwinklez/filmcraft-reels/commit/a66eddef0dcfeee71f1f144801280b8ddf3a4c08)
- 5 Aralık’ta kullanıcı tam testleri sonraya bıraktı. İki çalışmayı durdurduk. PDFCraft’ta ilk tam çalışmada üç otomasyon testi kaldı ve takip düzeltmesi birleştirildi. FilmCraft’ta paralel koşuda kalan bir test tek başına geçti. Tam testlerin sonucu açık.
