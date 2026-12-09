# Craft Hub · 9 Aralık 2026 turu

Bu tur, [kalanlar.md](kalanlar.md) ve 9 Aralık özetindeki önerilen sırayla ilerledi. Sonuçlar ve kararlar aşağıda.

## 1. Canlı güncelleme denendi

- Craft Hub 1.0.1 MSI'ı bu PC'ye kuruldu. SHA-256, yayındaki `SHA256SUMS.txt` ile eşleşti.
- Hub açılışta 1.0.2'yi buldu ve "Craft Hub 1.0.2 is available / Update and restart" penceresini gösterdi. Ayarlarda **otomatik güncelleme varsayılan olarak kapalı**. Bu yüzden Hub güncellemeyi sessizce kurmuyor, önce soruyor. Otomatik güncelleme açıksa soru sormadan kuruyor.
- İndirme ve Ed25519 imza doğrulaması çalıştı. Ardından Windows Installer **1619** ile durdu.
- **Neden:** Hub'ı Claude masaüstü uygulamasının kabuğundan başlattım. Bu uygulama bir MSIX paketi. İçinden başlatılan programların `AppData` yazmaları paketin özel klasörüne (`Packages\Claude_…\LocalCache`) yönlendiriliyor. Windows Installer hizmeti bu klasörü göremediği için yol bulunamadı (`STG_E_PATHNOTFOUND`). Aynı MSI başka bir yoldan kurulunca 0 ile bitti. Hub 1.0.1'den 1.0.2'ye yükseldi.
- **Sonuç:** Hub'da hata yok. Başlat menüsünden açılan Hub bu yönlendirmeyi yaşamaz.
- Uçtan uca deneme (Hub kendini indirip kurup yeniden açıyor) 1.0.2'den 1.0.3'e geçti: bkz. bölüm 5.

## 2. FilmCraft PR #11: testler çalıştırılamadı

- `filmcraft-reels` özel (private) bir depo. Bu PC'de ise Rust yok, diskte 3 GB boş yer var; derleme yapılamıyor.
- Testler için depoya isteğe bağlı bir iş akışı eklendi: `.github/workflows/craft-hub-tests.yml` (`main`, `7e21eaa6`). Upstream iş akışlarının hepsi devre dışı bırakıldı.
- GitHub işi başlatmadı: *"recent account payments have failed or your spending limit needs to be increased"*. Özel depolarda Actions dakikası ödeme gerektiriyor.
- Actions eski haline, yani kapalıya getirildi. PR #11 taslak olarak kaldı ve testsiz birleştirilmedi.
- **Yapılacak:** GitHub → Settings → Billing'de ödeme ya da harcama limitini düzelt. Sonra Actions'ı aç ve `Craft Hub tests` iş akışını `ref = hub-15/no-artcraft-discord` ile çalıştır. Kalan tek test `main`'de de kalan `perf_ui::queued_frames_do_not_poll_the_ui` ise birleştir.

## 3. Düzeltmeleri fork'lardan dağıtmak: önerilmiyor

Ayrıntılı inceleme, bu yolun kullanıcıya zarar vereceğini gösterdi:

| Bulgu | Etkisi |
| --- | --- |
| Fork'lar upstream'in gerisinde: PDFCraft 0.23.1 (resmî 0.23.2), WordCraft 0.20.1 (0.20.2), FilmCraft 0.21.0 (0.21.1). Geçmişler kopmuş, binlerce commit ayrışmış. | Fork yayını kullanıcıları eski sürüme düşürür. Upstream'in haftalık düzeltmeleri kaybolur. |
| Resmî MSI'lar Learning Machines LLC tarafından imzalı. Fork MSI'ları imzasız olur. | Her uygulamada SmartScreen uyarısı çıkar. İmzalı bir paketin yerini imzasız bir paket alır. |
| Launcher resmî uygulamaların deposunu derlemede sabitliyor (`storytold/<id>`, `GITHUB_OWNER = "storytold"`, `catalog.rs` testleri). Topluluk girdileri ise geçerli Authenticode imzası istiyor. | Yalnızca kataloğu değiştirmek yetmez. Launcher kodu da değişmeli. |
| Katalog imza anahtarı (`%USERPROFILE%\.craft-hub\catalog-signing.key`) bu PC'de yok. | Katalog burada yeniden imzalanamaz. |

Düzeltmelerin upstream durumu:

| Düzeltme | Upstream |
| --- | --- |
| GridCraft PDF'nin hücre olarak açılması | [storytold/gridcraft#4617](https://github.com/storytold/gridcraft/pull/4617) açık (TaiyoRay) |
| GridCraft yanlış uzantılı xlsx | [storytold/gridcraft#4375](https://github.com/storytold/gridcraft/pull/4375) açık (Hamza0101) |
| DeckCraft dışarıda değişen dosya | [storytold/deckcraft#2314](https://github.com/storytold/deckcraft/pull/2314) açık, 8 Aralık'ta güncellendi (Naseq) |
| PDFCraft "2.5" → 25 | [storytold/craft-libs#6222](https://github.com/storytold/craft-libs/pull/6222) aynı sorun ailesi, açık |
| WordCraft otomatik kaydetme | [storytold/wordcraft#6238](https://github.com/storytold/wordcraft/issues/6238) açık; PR yok |

**Karar:** Craft Hub resmî, imzalı ve güncel storytold sürümlerini kurmaya devam ediyor. Düzeltmeler upstream'de birleşince kendiliğinden gelir. Düzeltmesi upstream'de PR'ı olmayan tek madde WordCraft'taki otomatik kaydetme. Fork'taki düzeltme upstream'e taşındı: [storytold/wordcraft#10224](https://github.com/storytold/wordcraft/pull/10224) (fmt, clippy ve `wordcraft-ui-egui` testleri 1321/1321 geçti; test düzeltme olmadan kalıyor).

## 4. Küçük işler

- PDFCraft'ın bağlı olduğu craft-libs commit'i etiketlendi: `pdfcraft-decimals-555c92c`. Dal silinse de commit kaybolmaz, PDFCraft derlenmeye devam eder.

## 5. Uçtan uca kendini güncelleme (v1.0.3)

- `main`'den v1.0.3 yayını çıkarıldı (Continuous #3, elle tetiklendi; yayın 04:41 UTC).
- Kurulu Hub 1.0.2, Claude paketinin dışında (Explorer üzerinden) otomatik güncelleme açık olarak başlatıldı.
- **Geçti:** Hub açılışta 1.0.3'ü buldu, MSI'ı indirdi, imzayı doğruladı ve sessizce kurdu. 12 saniye sonra kendini 1.0.3 olarak yeniden açtı. `craft-hub.exe` artık 1.0.3; `failed.txt` yok.
- Otomatik güncelleme kapalıyken (varsayılan) Hub soru penceresi gösteriyor. "Update and restart" aynı yolu çalıştırıyor.

## Kalanlar

1. GitHub ödeme/harcama limiti (özel depolarda Actions için), ardından FilmCraft PR #11 testleri.
2. GitHub 2FA onayı ("Verify 2FA now").
3. [storytold/wordcraft#10224](https://github.com/storytold/wordcraft/pull/10224) incelemesini takip etmek (3 gün içinde yanıt beklenir).
4. İmza sertifikası, Spotifast ve fork bağı kararları değişmedi; hepsi sende.
5. Kabul testleri (kaldırma, resmî launcher ile yan yana çalışma) temiz bir Windows'ta hâlâ yapılmadı.
