# Spotifast · Güvenlik incelemesi ve Craft Hub kararı

**Tarih:** 6 Aralık 2026 (TSİ)
**Kaynak:** [crmne/spotifast](https://github.com/crmne/spotifast) `b6f90f7cfd954104543907dc672d4fe27c3f9340`. Sürüm 0.17.3, MIT lisansı, 171 dosyada yaklaşık 190 bin satır Rust.
**Fork:** [Bluetwinklez/spotifast](https://github.com/Bluetwinklez/spotifast), [PR #1](https://github.com/Bluetwinklez/spotifast/pull/1) ile `main`'e birleşti (`8ba9deaf`).

## Yöntem ve sınırlar

- **Tür:** Yalnızca kaynak kod incelemesi. Bu makinede Windows Sandbox ve Hyper-V kapalı. Bu yüzden inceleme sırasında hedef kod derlenmedi ve çalıştırılmadı; build betikleri, testler ve projectM de buna dahil.
- **İncelenen yüzeyler:**
  - ağ dinleyicileri;
  - OAuth akışı;
  - kimlik bilgisi saklama;
  - tek örnek IPC'si;
  - bağlantı açma;
  - Spotify Connect ve Google Cast el değiştirmesi;
  - kendi kendini güncelleme;
  - Soloist indirme ve çalıştırma;
  - skin arşivleri;
  - bağımlılıklar.
- **Bağımlılık taraması:** `Cargo.lock` içindeki 753 kayıt paketi OSV veritabanında sorgulandı.
- **Kapsam dışı:** 302 `unsafe` kullanımı (çoğu macOS ve Windows API sarmalayıcısı), MilkDrop/projectM C++ kodu ve fastframe kütüphanesinin içi tek tek incelenmedi. Bu bir tam kapsama iddiası değil.

## Sağlam bulunanlar

| Yüzey | Gözlem |
| --- | --- |
| OAuth (`src/auth.rs`) | PKCE (S256) ve rastgele `state` kullanılıyor. Dinleyici yalnızca `127.0.0.1` adresinde, istek satırı boyutu ve süresi sınırlı. Hata sayfası sabit metin gösteriyor. |
| Kimlik bilgisi | Kalıcı izinler işletim sisteminin anahtar deposunda (`keyring-core`) tutuluyor, düz JSON'a yazılmıyor. |
| Tek örnek IPC'si (`src/single_instance.rs`) | Windows'ta loopback bağlantı noktası, yalnızca kullanıcının klasöründeki rastgele token'ı taşıyan isteğe yanıt veriyor. Komutlar ayrıştırılıp doğrulanıyor. |
| Bağlantı açma (`src/ui/collection.rs`) | Çalma listesi açıklamalarındaki bağlantılarda yalnızca `http(s)` ve `spotify:` açılıyor. `file:` ve diğer protokol işleyicileri açılmıyor. |
| Google Cast (`src/cast.rs`) | TLS sertifikası kabul ediliyor, ama ardından cihaz sertifikası Google kök sertifikasına zincirleniyor ve imzalı meydan okuma doğrulanıyor. Token yalnızca bu adımdan sonra gönderiliyor. |
| Kendi kendini güncelleme (`src/updates.rs`) | `checksums.txt` için Ed25519 yayıncı imzası zorunlu. |
| Soloist (`src/soloist/install.rs`) | İndirme yalnızca HTTPS ile ve `soloist-builds.spotifycdn.com` sunucusundan yapılıyor, yönlendirme dışarı çıkamıyor. Boyut sınırları var. Arşivden yol kaçışı, bağlantı, yinelenen giriş ve başlık tutarsızlığı reddediliyor. |
| Skin betikleri | Yorumlayıcıda adım, dize ve dizi sınırları var. Bitmap boyutu 8192 piksel ile sınırlı. |

## Bulgular

### 1. Spotify Connect el değiştirmesi kimliği doğrulanmamış cihaza hesap veriyor (orta)

- **Nerede:** `src/zeroconf.rs` (`add_user`) ve `src/backend.rs` (`activate_receiver`).
- **Ne oluyor:** Kullanıcı yerel ağdaki bir Connect cihazına tıkladığında, librespot'un **yeniden kullanılabilir** hesap kimlik bilgisi o cihaza gönderiliyor. Bilgi, cihazın Diffie-Hellman anahtarıyla şifreleniyor. Ancak mDNS duyurusu doğrulanmıyor.
- **Saldırı:** Aynı ağdaki biri, kullanıcının hoparlörünün adıyla bir sahte cihaz duyurabilir. Kullanıcı o cihazı seçerse saldırgan kalıcı bir oturum anahtarı elde eder.
- **Kaynak:** Bu, Spotify'ın ZeroConf protokolünden geliyor; resmî istemcide de aynı. Cast'te bu risk yok, çünkü orada cihaz kimliği doğrulanıyor.
- **Fork'ta yapılanlar:**
  - Kimlik bilgisi yalnızca yerel ağ adreslerine gönderiliyor: özel, link-local, benzersiz yerel ve loopback.
  - Alıcının HTTP yönlendirmeleri izlenmiyor.
  - Cihaz satırı, tıklamanın hesaba giriş yaptırdığını açıkça söylüyor.
- **Kalan risk:** Aynı yerel ağdaki bir saldırgan hâlâ kimlik bilgisini alabilir. Bu, protokolü değiştirmeden kapatılamaz.

### 2. Fork kendini upstream sürümüyle güncellerdi (fork'a özgü)

- **Sorun:** Güncelleyici `crmne/spotifast` sürümlerini indirip kuruyor. Craft Hub'ın denetlediği derleme, ilk açılışta denetlenmemiş upstream sürümüyle değişirdi.
- **Fork'ta yapılan:** `MANAGED_BY_CRAFT_HUB` sabiti açık:
  - arka plandaki denetim hiçbir şey bulmuyor;
  - elle yapılan denetim "Craft Hub günceller" diyor;
  - indirme ve kurma komutları reddediliyor.

### 3. Soloist exe'si yalnızca TLS ile doğrulanıyor (öneri)

- **Ne oluyor:** Spotify'ın kapalı kaynaklı Soloist oynatıcısı Spotify CDN'inden indirilip çalıştırılıyor. Doğruluğunun tek dayanağı TLS ve sunucu adı.
- **Öneri:** Windows'ta `WinVerifyTrust` ile Authenticode imzasının ve imzalayanın "Spotify AB" olduğunun denetlenmesi.
- **Neden yapılmadı:** Gerçek arşivin imzalı olup olmadığını görmek için dosyayı indirmek gerekiyor. Bu da kullanıcı onayı gerektiriyor.

### 4. Bağımlılık uyarıları

| Paket | Uyarı | Durum |
| --- | --- | --- |
| quinn-proto 0.11.17 → 0.11.19 | RUSTSEC-2026-0338/0340/0343/0523/0524 | Fork'ta düzeltildi |
| quinn-udp 0.5.15 → 0.5.16 | RUSTSEC-2026-0538 | Fork'ta düzeltildi |
| url 2.5.8 → 2.5.9 | RUSTSEC-2026-0592 | Fork'ta düzeltildi |
| webpki-roots 1.0.9 → 1.0.12 | RUSTSEC-2026-0381 | Fork'ta düzeltildi |
| rustix 1.1.4 → 1.1.6 | RUSTSEC-2026-0486 | Fork'ta düzeltildi |
| ctutils 0.4.2 → 0.4.8 | RUSTSEC-2026-0385 | Fork'ta düzeltildi |
| quick-xml 0.38.4 | RUSTSEC-2026-0194/0195 | **Açık.** Düzeltme 0.41'de; librespot'un yükseltilmesi gerekiyor. |
| rsa 0.9.10 | RUSTSEC-2023-0071 (Marvin) | **Açık.** Yayımlanmış düzeltme yok. Saldırı özel anahtarla şifre çözme zamanlamasını hedefliyor, istemci tarafında etkisi düşük. |
| chrono, ttf-parser, zbus_names, zvariant | Bakımı bırakılmış | Bilgi |

## Kullanıcı kararı gerekenler

1. **Hukuki risk:** Spotifast'in işleyişi şöyle:
   - Spotify'ın özel protokolünü (librespot) kullanıyor;
   - Spotify'ın kendi masaüstü istemci kimliğini kullanıyor (`PLAYBACK_CLIENT_ID`);
   - Spotify'ın kapalı kaynaklı Soloist oynatıcısını indiriyor.

   Bunları Spotify Kullanım Koşulları açısından riskli buluyorum, ama hukuki bir değerlendirme değil. Ayrıca Premium hesap gerekiyor. Craft Hub kataloğuyla dağıtmak bu riski üstlenmek demek.
2. **Yayın:** Fork için yayın, MSI ve imza gerekiyor. Yayımlamak kullanıcı onayı ister.
3. **Yer:** Spotifast ayrı bir fork'ta tutuluyor. `craft-libs` yalnızca Craft uygulamalarının ortak Rust kütüphanelerini taşıyor, bir uygulama barındırmıyor. Spotifast oraya taşınırsa 750 bağımlılığı ve projectM C++ kodu bütün Craft uygulamalarının derlemesine girer.

## Doğrulama

| Komut | Sonuç |
| --- | --- |
| `cargo fmt --all --check` | Geçti |
| OSV taraması (güncellemeden sonra) | 19 uyarıdan 10'u kaldı. Bunların 2'si quick-xml, 2'si rsa, kalanı bakımı bırakılmış paketler için. |
| `cargo test` (zeroconf, updates; MilkDrop kapalı) | 39 test geçti |
| `cargo clippy` (MilkDrop kapalı) | Değişen dosyalarda uyarı yok. MilkDrop kapalıyken kullanılmayan kod için 6 hata var: `wmp.rs`, `app.rs`, `milkdrop.rs`, `lyrics.rs`. |
| MilkDrop dahil derleme | Yapılmadı. projectM, vcpkg'nin glew paketini istiyor; bu makinede vcpkg yok. Yayından önce CI'da derlenmeli. |
| MSI derlemesi ve Windows'ta kurulum | Yapılmadı |

## Ek: Spicetify renk temaları

- **Ne:** [spicetify/cli](https://github.com/spicetify/cli), resmî Spotify uygulamasının web dosyalarını (JS/CSS) yamalayan bir araç. Spotifast'in arayüzü yerel (Rust/egui) olduğu için Spicetify'ın eklentileri ve CSS'i burada çalışmaz.
- **Karar:** Kullanıcının seçimiyle yalnızca renk şemaları alındı. Spicetify CLI ayrı bir uygulama olarak eklenmedi.
- **Yapılan:** `spotifast import-spicetify <color.ini> [--name AD] [--replace]` komutu eklendi. Her şemayı tema klasörüne bir palet dosyası olarak yazar. [PR #2](https://github.com/Bluetwinklez/spotifast/pull/2) ile birleşti (`ad102a11`).
- **Güvenlik:**
  - Yalnızca düz onaltılık renk değerleri okunur; dosyadaki hiçbir şey çalıştırılmaz.
  - Dosya en fazla 256 KB olabilir ve en fazla 64 şema alınır.
  - Dosya adları temizlenir, böylece yol kaçışı olmaz.
  - Mevcut paletlerin üzerine `--replace` verilmeden yazılmaz.
  - Her palet yazılmadan önce spotifast'in tema okuyucusundan geçirilir.
  - Yazma işlemi geçici dosya ve yeniden adlandırmayla yapılır.
- **Test:** 8 test geçti.

## Ek: Tema mağazası

- **Ne:** Uygulama içinde Spicetify Marketplace benzeri bir mağaza. Ayarlar › Görünüm › Tema › "Theme store…" ile açılıyor. [PR #3](https://github.com/Bluetwinklez/spotifast/pull/3) ile birleşti (`273a2cc9`).
- **Kaynak:**
  - resmî `spicetify-themes` manifestosu;
  - GitHub'da `spicetify-themes` etiketli en çok yıldızlı 60 depo;
  - Marketplace kara listesindeki depolar çıkarılıyor.
- **Güvenlik:**
  - Yalnızca `color.ini` indiriliyor. Manifestolardaki CSS/JS adresleri (`usercss`, `include`) hiç indirilmiyor.
  - Yalnızca HTTPS kullanılıyor ve yalnızca deponun sahibinin alanından (`raw.githubusercontent.com/<sahip>/…` veya `<sahip>.github.io`) indiriliyor.
  - Yönlendirme izlenmiyor.
  - Boyut sınırları: manifesto 128 KB, liste 1 MB, `color.ini` 256 KB.
  - Metinler temizleniyor ve kısaltılıyor.
  - Kara liste okunamazsa topluluk temaları gizleniyor.
- **Test:**
  - Tüm kütüphane: 1878 test geçti.
  - 13 yeni test eklendi. Arayüz testleri ağa çıkmıyor.
  - Gerçek kaynaklar 200 dönüyor ve yönlendirme yok.
  - Çalışan uygulamada elle tıklama denemesi yapılmadı.
