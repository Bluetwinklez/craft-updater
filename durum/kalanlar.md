# Craft Hub · Genel durum ve kalan işler

> **9 Aralık güncellemesi:** canlı güncelleme 1.0.2 → 1.0.3 doğrulandı; fork dağıtımı önerilmiyor. Ayrıntılar: [9-aralik.md](9-aralik.md).

**Tarih:** 6–7 Aralık 2026 (TSİ). Bu belge bütün depolardaki bitenleri ve kalan işleri tek yerde topluyor.

## Bu turda birleşenler

| Depo | PR | Ne değişti |
| --- | --- | --- |
| craft-launcher | [#3](https://github.com/Bluetwinklez/craft-launcher/pull/3) (`637ba3b`) | Launcher kimliği Craft Hub oldu (ayrıntı aşağıda) |
| filmcraft-reels | [#9](https://github.com/Bluetwinklez/filmcraft-reels/pull/9) (`beb5930`) | Kullanıcıya görünen bağlantılar ve MSI bilgileri fork'a çevrildi ([issue #4](https://github.com/Bluetwinklez/filmcraft-reels/issues/4)) |
| gridcraft | [#1](https://github.com/Bluetwinklez/gridcraft/pull/1) (`aaa5952`) | İki veri kaybı hatası düzeltildi (ayrıntı aşağıda) |
| deckcraft | [#1](https://github.com/Bluetwinklez/deckcraft/pull/1) (`44a4932`) | DeckCraft dışında değişen bir dosyanın üzerine kaydetme reddediliyor (upstream #2233, PR 2314) |
| wordcraft | [#1](https://github.com/Bluetwinklez/wordcraft/pull/1) (`fe6cc1f9`) | AutoSave'i kapatmak yeniden açılışta da geçerli kalıyor (upstream #6238) |
| spotifast | [#1](https://github.com/Bluetwinklez/spotifast/pull/1) (`8ba9deaf`) | Craft Hub için güvenlik sertleştirmesi ([rapor](spotifast-guvenlik.md)) |
| spotifast | [#2](https://github.com/Bluetwinklez/spotifast/pull/2) (`ad102a11`) | `spotifast import-spicetify`: Spicetify renk şemalarını palet olarak içe aktarma |
| spotifast | [#3](https://github.com/Bluetwinklez/spotifast/pull/3) (`273a2cc9`) | Uygulama içi tema mağazası (Spicetify temalarının renkleri) |
| craft-launcher | [#4](https://github.com/Bluetwinklez/craft-launcher/pull/4) (`e2cbe84`) | Craft Hub kendini güncelliyor. `main`'e her push'ta `v1.0.<N>` imzalı yayın çıkıyor. Güncelleyici Ed25519 imzasını (`SHA256SUMS.txt.sig`) doğruluyor, MSI'ı sessizce kuruyor ve Craft Hub'ı yeniden açıyor. |
| pdfcraft | [#2](https://github.com/Bluetwinklez/pdfcraft/pull/2) (`2ebead9`) | UI testleri ondalıkları sistemin yerel ayarına göre yazıyor (Türkçe Windows'ta virgül). |
| craft-libs | `pdfcraft/6afe03f-decimals` dalı (`555c92c`) | `2.5` artık 25 diye okunmuyor. Grup işareti yalnızca tam 3 basamaktan önce sayılıyor. |

**craft-launcher #3:**
- Depo `Bluetwinklez/craft-launcher`, varlık kökü `craft-hub`.
- MSI yayıncısı `Bluetwinklez`; kayıt defteri anahtarı `SOFTWARE\Bluetwinklez\Craft Hub`; kurulum klasörü `Bluetwinklez\Craft Hub`.
- Arayüzdeki ve hata mesajlarındaki "ArtCraft Launcher" metni "Craft Hub" oldu.

**gridcraft #1:**
- Upstream PR 4617: PDF dosyası hücre olarak açılıp üzerine yazılıyordu (#4299).
- Upstream PR 4375: adı yanlış uzantılı bir xlsx dosyası düz metin olarak kaydediliyordu (#4350).

## Testler

| Depo | Komut | Sonuç |
| --- | --- | --- |
| craft-launcher | `cargo test` (core, native, ui-egui, uygulama) | Geçti: core 100, native 642. fmt ve clippy temiz. |
| craft-launcher #4 | native, brand, fmt, clippy, yayın doğrulaması | native 644 geçti, 3 atlandı; brand 3/3; fmt ve clippy temiz. İlk sürekli yayın v1.0.1 GitHub'da yayınlandı; imza ve MSI sağlaması bu PC'de doğrulandı. Kurulum ve canlı güncelleme henüz denenmedi. |
| filmcraft-reels | `cargo test --workspace -- --test-threads=2` | 4612 geçti, 1 kaldı, 28 atlandı. Kalan `perf_ui::queued_frames_do_not_poll_the_ui` testi `main`'de de kalıyor ([issue #8](https://github.com/Bluetwinklez/filmcraft-reels/issues/8)). |
| gridcraft | engine ve arayüzün `not_a_workbook` testleri | engine 1450/1450, arayüz 2/2. clippy temiz. |
| deckcraft | engine | 700/700. clippy temiz. |
| wordcraft | `cargo test -p wordcraft-ui-egui --lib` | 1201 geçti, 1 kaldı. Kalan `nav_pane_switching_tabs_keeps_search_highlights` testi `main`'de de kalıyor; fork'ta issue'lar kapalı olduğu için PR'a not edildi. clippy temiz. |
| spotifast | `cargo test --lib` (MilkDrop kapalı) | 1878 geçti, 0 kaldı. MilkDrop kapalıyken kullanılmayan kod için 6 clippy hatası var; bunlar önceden de vardı. MilkDrop dahil derleme vcpkg istiyor, bu makinede yapılamadı. |
| pdfcraft | `cargo test --workspace --no-fail-fast` | 9295 geçti, 1 kaldı (yerel ayar). Düzeltmeden sonra o test ve 4 benzeri tekrar çalıştırıldı: 5/5 geçti. |
| craft-libs | `cargo test --workspace` | Çalıştırılmadı. Windows disk belleği hatası (1455) verdi. Hedefli testler geçmişti ([Görev 4](gorev-4.md)). |

## Kalanlar: kullanıcı kararı veya onayı gerekenler

1. **Kullanıcılar fork düzeltmelerini henüz almıyor.** Katalogdaki dokuz uygulama hâlâ `storytold/*` resmî sürümlerini kuruyor. Yukarıdaki düzeltmeler yalnızca kaynakta duruyor. Kullanıcıya ulaşmaları için:
   - fork'ların `vX.Y.Z` yayınları (MSI ve `SHA256SUMS.txt`);
   - katalogda ilgili satırların fork depolarına çevrilmesi;
   - kataloğun yeniden imzalanması (`catalog/sign.ps1`).
2. **Spotifast kataloğa girecekse:**
   - Hukuki risk kararı gerekiyor: Spotify'ın özel protokolünü, kendi istemci kimliğini ve kapalı kaynaklı oynatıcısını kullanıyor; Premium gerekiyor.
   - Fork'un MSI yayını ve CI'da MilkDrop dahil derlenmesi gerekiyor.
   - Windows kurulum kimliğinin resmî spotifast ile yan yana kurulabilecek şekilde ayrılması gerekiyor.
3. **Çözüldü:** v1.0.1 yayınlandı, sonraki sürümler `main`'e her push'ta otomatik çıkıyor. İmza anahtarı `CRAFT_HUB_UPDATE_KEY` secret'ında; yedeği kullanıcının Belgeler klasöründe.
4. **İmza:** exe ve MSI dosyaları imzasız. Sertifika kararı kullanıcıda; SmartScreen uyarısı verilecek.
5. **filmcraft-reels'te Actions kapalı.** [PR #3](https://github.com/Bluetwinklez/filmcraft-reels/pull/3) (MSI dağıtım akışı) taslakta bekliyor. README'deki yayın depoları (`filmcraft-releases`, `filmcraft-releases-test`) 404 veriyor.
6. **Bağımlılık PR'ları:**
   - filmcraft-reels [#7](https://github.com/Bluetwinklez/filmcraft-reels/pull/7) 23 paketi birden, çoğunu büyük sürüm atlamasıyla yükseltiyor. Kapatılıp paket paket ele alınması öneriliyor.
   - [#1](https://github.com/Bluetwinklez/filmcraft-reels/pull/1) `harden-runner`: risksiz, ama Actions kapalı olduğu için şu an etkisi yok.
7. **Windows kabul testleri:** Windows Sandbox ve Hyper-V kapalı. Kurulum, açılış, kaldırma, resmî launcher ile yan yana çalışma ve yükseltme denenemedi ([kabul matrisi](../docs/acceptance-matrix.md)).
8. **Fork bağı:** craft-launcher, pdfcraft ve craft-libs GitHub'da hâlâ `storytold` fork'u. Kullanıcı bunu sona bıraktı.
9. **FilmCraft karar kayıtları** (issue #1/#7, #8, #5, #2): güncelleyicinin beklediği yayıncı "Learning Machines LLC" ve ortak `App Paths\filmcraft.exe` kaydı.
10. GitHub iki adımlı doğrulama (2FA) onayı istiyor; bir gün ertelendi. Onaylanmazsa Actions yine durabilir. Kullanıcı "Verify 2FA now" butonuyla onaylamalı.

## Kalanlar: teknik işler

- **spotifast:**
  - quick-xml 0.38 (RUSTSEC-2026-0194/0195): düzeltme 0.41'de, librespot yükseltmesi gerekiyor;
  - rsa (Marvin): yayımlanmış düzeltme yok;
  - Soloist exe'sinin Authenticode imzası denetlenmiyor;
  - tema mağazası çalışan uygulamada elle denenmedi.
- **wordcraft ve filmcraft-reels:** `main`'de de kalan birer arayüz testi var (yukarıdaki tablo).
- **craft-launcher:** `catalog.rs`'teki `WEBSITE_URL`, `GITHUB_OWNER`, `SOCIAL` ve Discord sabitleri, `notices.rs` ve `details.rs`'teki resmî adresler. Arayüzde bunlara bağlanan bir öğe kalmadı.
- **filmcraft-reels:** Başlıktaki "Join the ArtCraft Discord" düğmesi ve Yardım menüsündeki ArtCraft bağlantıları. Kaldırmak çeviri satırlarını da etkiler.
- **pdfcraft:** craft-libs bağımlılığı fork'taki `555c92c` sürümüne çevriliyor (`hub-13/craft-libs-decimals` dalı, deneniyor).
- **Craft Hub:** Taşınabilir (portable) kopya kendini güncellemiyor; yalnızca MSI kurulumu güncelleniyor.
- **Çalışma klasörü:** Codex çalışma klasörü (`Documents\Codex\2026-12-03\daha-ok-detayl-bir-plan-yap`) 5 Aralık 22:01'de boşalmış. Birleşen işler GitHub'da duruyor.
