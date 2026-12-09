# Craft Hub · 9 Aralık 2026 turu

Bu tur, [kalanlar.md](kalanlar.md) ve 9 Aralık özetindeki önerilen sırayla ilerledi. Sonuçlar ve kararlar aşağıda.

## 1. Canlı güncelleme denendi

- Craft Hub 1.0.1 MSI'ı bu PC'ye kuruldu. SHA-256, yayındaki `SHA256SUMS.txt` ile eşleşti.
- Hub açılışta 1.0.2'yi buldu ve "Craft Hub 1.0.2 is available / Update and restart" penceresini gösterdi. Ayarlarda **otomatik güncelleme varsayılan olarak kapalı**. Bu yüzden Hub güncellemeyi sessizce kurmuyor, önce soruyor. Otomatik güncelleme açıksa soru sormadan kuruyor.
- İndirme ve Ed25519 imza doğrulaması çalıştı. Ardından Windows Installer **1619** ile durdu.
- **Neden:** Hub'ı Claude masaüstü uygulamasının kabuğundan başlattım. Bu uygulama bir MSIX paketi. İçinden başlatılan programların `AppData` yazmaları paketin özel klasörüne (`Packages\Claude_…\LocalCache`) yönlendiriliyor. Windows Installer hizmeti bu klasörü göremediği için yol bulunamadı (`STG_E_PATHNOTFOUND`). Aynı MSI başka bir yoldan kurulunca 0 ile bitti. Hub 1.0.1'den 1.0.2'ye yükseldi.
- **Sonuç:** Hub'da hata yok. Başlat menüsünden açılan Hub bu yönlendirmeyi yaşamaz.
- Uçtan uca deneme (Hub kendini indirip kurup yeniden açıyor) 1.0.2'den 1.0.3'e geçti: bkz. bölüm 5.

## 2. FilmCraft PR #11: birleşti

- Önce GitHub, depo özel (private) olduğu için Actions işini ödeme engeliyle başlatmadı.
- Gizli bilgi taraması yapıldı: bütün dallar ve 4378 commit'lik geçmişte token ya da özel anahtar yok, depoda tanımlı secret da yok. Ardından `filmcraft-reels` herkese açık yapıldı ve Actions açıldı. Upstream iş akışları kapalı; yalnızca `Craft Hub tests` (`.github/workflows/craft-hub-tests.yml`) etkin.
- `cargo test --workspace --locked --no-fail-fast -- --test-threads=2` (ubuntu-24.04):
  - PR dalı: [run 48241170243](https://github.com/Bluetwinklez/filmcraft-reels/actions/runs/48241170243), 0 başarısız test.
  - `main`: [run 48241176705](https://github.com/Bluetwinklez/filmcraft-reels/actions/runs/48241176705), 0 başarısız test.
  - Daha önce yerelde kalan `perf_ui::queued_frames_do_not_poll_the_ui` iki çalışmada da geçti.
- [PR #11](https://github.com/Bluetwinklez/filmcraft-reels/pull/11) squash ile birleşti (`61d02100`).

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

1. GitHub ödeme/harcama limiti: yalnızca ileride özel bir depoda Actions gerekirse.
2. GitHub 2FA onayı ("Verify 2FA now").
3. [storytold/wordcraft#10224](https://github.com/storytold/wordcraft/pull/10224) incelemesini takip etmek (3 gün içinde yanıt beklenir).
4. İmza sertifikası, Spotifast ve fork bağı kararları değişmedi; hepsi sende.
5. Kabul testleri (kaldırma, resmî launcher ile yan yana çalışma) temiz bir Windows'ta hâlâ yapılmadı.
