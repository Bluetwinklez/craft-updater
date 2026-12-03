# FilmCraft Reels yayın kılavuzu

Bu akış Windows x64 kararlı MSI yayınları içindir. Kaynak depo [Bluetwinklez/filmcraft-reels](https://github.com/Bluetwinklez/filmcraft-reels), kararlı kanal [Bluetwinklez/filmcraft-releases](https://github.com/Bluetwinklez/filmcraft-releases) ve test kanalı [Bluetwinklez/filmcraft-releases-test](https://github.com/Bluetwinklez/filmcraft-releases-test) deposudur.

## Normal sürüm

1. Kaynak depoda `Cargo.toml` sürümünü artır. Yalnızca `X.Y.Z` biçimini kullan. MSI'da `X` ve `Y` en çok 255, `Z` en çok 65535 olabilir. Sürüm değişikliğini `main` dalına birleştir.
2. `main` üzerindeki onaylı commit'i `dist-vX.Y.Z` ile etiketle. Örneğin `v0.21.1` için kaynak depoda `git tag dist-v0.21.1 <main-commit>` ve `git push origin refs/tags/dist-v0.21.1` çalıştır. [Windows dağıtım iş akışını](https://github.com/Bluetwinklez/filmcraft-reels/actions/workflows/windows-dist.yml) takip et. Kararlı depoda `v0.21.1` etiketli taslak oluşmalıdır.
3. Kararlı taslağı Windows PowerShell 5.1 veya PowerShell 7 ile doğrula. Taslakları görebilen bir GitHub CLI oturumu kullan. Denetleyici mevcut `GH_TOKEN` veya `GITHUB_TOKEN` değişkenlerini de okuyabilir. Kullanılan kimliğin kararlı yayın deposunda push erişimi olmalıdır.

   ```powershell
   .\tools\check-release.ps1 -Repo Bluetwinklez/filmcraft-releases -Tag v0.21.1 -ExpectDraft
   ```

   İmzalı MSI ve `SHA256SUMS.txt` dışında ek dosya olmamalıdır. SHA-256 listesini imzalama tamamlandıktan sonra üret. Listeyi BOM'suz olarak kaydet. Her denetim kendi sonucunu yazdırır. Tek bir `KALDI` bile çıkış kodunu 1 yapar.
4. Aynı sürüm için iş akışını `channel=test` girdisiyle çalıştır. Bu derleme test deposunu hedeflemelidir. Test deposundaki yayın yayımlandığında şu komutla doğrula.

   ```powershell
   .\tools\check-release.ps1 -Repo Bluetwinklez/filmcraft-releases-test -Tag v0.21.1 -AllowTestSignature -Publisher 'FilmCraft Reels Test'
   ```

   Test işinde oluşturulan geçici sertifikanın açık `.cer` dosyasını iş akışından al ve yalnızca Windows Sandbox veya anlık görüntüsü alınmış test VM’inin güvenilir kök deposuna ekle. Önceki test sürümünün EXE imzası ve yeni MSI’ın imzası Windows tarafından kabul edilmeli ve sertifika özne adları eşleşmelidir. Güncellemeyi ve uygulamanın yeniden açılmasını [kabul matrisine](acceptance-matrix.md) göre doğrula. `-AllowTestSignature` seçeneğini kararlı yayın denetiminde kullanma. Test yayıncı adı dağıtım iş akışındaki geçici sertifikayı izler. [Yayıncı adı kararı](https://github.com/Bluetwinklez/craft-updater/issues/5)
5. Test kanalı geçtikten ve kararlı taslak denetlendikten sonra depo sahibi kararlı taslağı yayımlar. Yayın sonrası aynı komutu `-ExpectDraft` olmadan çalıştır.

Yerel inceleme için `-Path` kullan. `-Tag` verirsen MSI ve dosya adı bu etiketle karşılaştırılır. Yerel klasörün yayın durumu ve GitHub özeti için GitHub üzerinden de denetim yap.

```powershell
.\tools\check-release.ps1 -Path .\release -Tag v0.21.1
```

## Hatalı sürümü geri çekme

Hatalı yayını ön sürüme çevir veya sil. Ardından kararlı deponun `releases/latest` sonucunda hatalı etiketin sunulmadığını doğrula. Sabitlenmiş FilmCraft istemci yolu `releases?per_page=30` listesini kullanır, taslakları ve ön sürümleri atlar. Hatalı etiketin o listede de kararlı yayın olarak kalmadığını doğrula. Bu işlem yeni istemcilere sunumu durdurur. İndirilmiş ancak kurulmamış paketler için [craft-update analizine](craft-update-analysis.md#7-hatalı-bir-yayının-geri-çekilmesi) bak. [API yolu kararı](https://github.com/Bluetwinklez/craft-updater/issues/2)

## Düzeltilmiş sürüm

Aynı sürüm numarasını tekrar kullanma. Örneğin `v0.21.1` geri çekildiyse düzeltmeyi `v0.21.2` olarak çıkar. Yeni kaynak etiketi, yayın etiketi, MSI dosyası ve SHA-256 listesiyle [normal yayın akışını](#normal-sürüm) tekrarla.

## Secret'lar

Secret’ları özel kaynak deponun GitHub Actions ayarlarında yalnızca ilgili dağıtım işine ver. Dağıtım işi bir environment kullanıyorsa secret’ları o environment ile sınırla. Değerleri depoya, PR’a, iş günlüğüne veya belgelere koyma.

| Secret | İşlev ve kapsam | Yenileme |
| --- | --- | --- |
| `DIST_RELEASES_TOKEN` | Yayın depolarında yayın ve dosya yüklemek için kullanılır. Erişimi iki yayın deposuyla ve GitHub `Contents: write` izniyle sınırla. | Aynı kapsamda ve son kullanma tarihli yeni kimlik bilgisi oluştur. Secret'ı güncelle, test kanalındaki yüklemeyi doğrula, eski kimlik bilgisini iptal et. |
| `WINDOWS_CERTIFICATE` | Kararlı MSI’ı imzalayan, kod imzalama yetkili sertifika ve özel anahtarıdır. İş akışının beklediği korumalı PFX biçimini kullan. Yalnızca kararlı imzalama işi erişmelidir. | Süre dolmadan aynı yayıncı adına yeni sertifikayı al. PFX ve parolasını birlikte değiştir. İmzayı taslak üzerinde ve önceki sürümden güncellemeyi yalıtılmış Windows ortamında doğrula. |
| `WINDOWS_CERTIFICATE_PASSWORD` | Kararlı PFX’i açan paroladır. Yalnızca kararlı imzalama işi erişmelidir. | Yeni PFX için benzersiz parola belirle. Sertifika secret’ıyla birlikte güncelle ve yeni taslak üzerinde imzayı doğrula. |

## Üst projeyle birleştirme

[storytold/filmcraft](https://github.com/storytold/filmcraft) değişiklikleri alınırken `crates/ui-egui/src/lib.rs` içindeki `UPDATE_APP.repo` değerini doğrula. Varsayılan `Bluetwinklez/filmcraft-releases` olmalı. `FILMCRAFT_UPDATE_REPO` yalnızca derleme zamanında kaynak değiştirebilir. `App.id` değeri `filmcraft` kalır.

Windows paketinde `UpgradeCode` değeri `C35F047B-E64A-4D1E-82B0-8679484A5457`, ürün adı `FilmCraft Reels` ve üretici `Bluetwinklez` olmalıdır. Kaynak depoda `crates/ui-egui/tests/update_identity.rs` entegrasyon testini çalıştır ve yeniden üretilen MSI’ı bu depodaki araçla doğrula.

## Kontrol listesi

- [ ] `Cargo.toml`, `dist-vX.Y.Z`, yayın etiketi, MSI sürümü ve dosya adı aynı sürümü gösteriyor.
- [ ] Kararlı taslakta doğru MSI ve `SHA256SUMS.txt` var. `-ExpectDraft` ile bütün denetimler geçti.
- [ ] Aynı sürümün test kanalı güncellemesi Sandbox veya VM’de başarılı.
- [ ] Kararlı MSI, `Bluetwinklez` yayıncısının geçerli imzasına sahip.
- [ ] Yayın notları incelendi ve kararlı taslağı depo sahibi yayımlıyor.
