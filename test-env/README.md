# FilmCraft Reels Windows MSI test ortamı

Kurulum, sertifika güveni ve ağ arızası denemelerini yalnızca [Windows Sandbox](sandbox/README.md) veya `temiz` checkpoint'i alınmış [Hyper-V Windows 11 x64 VM](vm/README.md) içinde çalıştırın. Komutlar Windows PowerShell 5.1 içindir.

## Resmî MSI provası

Depo kökünden tek komutla kullanıcı kapsamındaki Sandbox provasını açın. Ana makinedeki komutun yazdırdığı sonuç dizinini not edin.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\test-env\sandbox\start-sandbox.ps1 -SmokeTest
```

Prova [v0.20.1](https://github.com/storytold/filmcraft/releases/tag/v0.20.1) ve [v0.21.0](https://github.com/storytold/filmcraft/releases/tag/v0.21.0) paketlerinin yayın SHA-256 değerini doğrular. Önce boş makine durumunu, sonra ilk kurulum ve yükseltme durumlarını kaydeder. Karşılaştırma özgün klasör, kapsam, iki ayrı sürüm ve tek MSI kaydı için doğrulama yapar. Çıktı dizininde `upgrade-report.txt`, snapshot JSON'ları, MSI dönüş kodları, `logs.zip` ve etkileşimli konsolda alınabilirse `upgrade.png` bulunur. Bu prova iki MSI'ın elle kurulmasıyla yapılan Windows Installer yükseltmesidir. Reels'in uygulama içi güncellemesi için [kabul matrisini](../docs/acceptance-matrix.md) kullanın.

Makine kapsamı provasını VM içinde `scripts\test-official-upgrade.ps1 -Scope Machine -ResultsDirectory <dizin>` ile çalıştırın. Önceden indirilen ve değişmemiş dosyalar için `-PackagesDirectory` kullanılabilir. Kesinti veya 3010 kodunda çalışmayı başarısız olarak kaydedin, kanıtı koruyun, gerekli yeniden başlatmayı konukta yapın ve sıradaki adımdan elle devam edin.

## Reels pilotu

1. Yeni Sandbox açın veya VM'de `temiz` checkpoint'ine dönün. VM'de test kabuğunu `vm\enter-test-shell.ps1 -Checkpointed` ile etkinleştirin.
2. İki pilot MSI'ın Windows x64 kararlı paketleri olduğunu doğrulayın. Eski kurulumdaki EXE ve gelen MSI için geçerli Authenticode imzası ve aynı sertifika özne adı gerekir. Her derleme kendi geçici sertifikasını ürettiyse parmak izleri ayrı olacaktır. Eski uygulamanın derleme zamanı güncelleme kaynağı `Bluetwinklez/filmcraft-releases-test` olmalı. Kararlı kanalın Reels kimliğini [matristeki yan yana kurulum senaryosunda](../docs/acceptance-matrix.md) doğrulayın. Test için yalnızca herkese açık test kanalını değiştirin.
3. Yükseltilmiş konuk kabuğunda pilotun dışa aktarılmış kamusal `.cer` dosyasını ekleyin. İki derlemenin sertifikaları farklıysa iki dosya için de `trust-test-cert.ps1` çalıştırın. Parmak izlerini pilot çıktılarıyla karşılaştırın. Pozitif denemeden önce imzaları `Get-AuthenticodeSignature` ile denetleyin.
4. Uygulamayı kullanacak hesaptan eski MSI'ı kurun ve snapshot alın. Makine kapsamı kurulumunu yönetici yapar, uygulamayı daha sonra hedef kullanıcı açar. İki snapshot'ı aynı hesapla alın.

   ```powershell
   $evidence = Join-Path $env:USERPROFILE 'CraftEvidence\pilot'
   # Sandbox'ta ana makineye aktarılan kanıt için $evidence = Join-Path $CraftTestResults 'pilot'
   $logs = Join-Path $evidence 'msi'
   $cert = Read-Host 'Pilot .cer dosyasının yolu'
   .\scripts\trust-test-cert.ps1 -CertificatePath $cert
   $oldMsi = Read-Host 'Eski pilot MSI dosyasının yolu'
   $install = .\scripts\install-msi.ps1 -MsiPath $oldMsi -Scope User -LogDirectory $logs
   $install
   if (-not $install.Succeeded -or $install.RebootRequired) { throw "MSI: $($install.Outcome)" }
   $before = Join-Path $evidence 'before.json'
   .\scripts\snapshot-state.ps1 -OutputPath $before
   ```

   Özel yol için `-InstallFolder`, makine kapsamı için `-Scope Machine` kullanın. 1602 iptal, 1603 kurulum hatası, 1618 başka bir etkin MSI işlemi, 3010 başarı ve yeniden başlatma gereksinimidir. 1618'de diğer işlem bitmeden tekrar denemeyin.
5. Etkileşimli test boyunca ayrı bir yükseltilmiş konuk kabuğunda `watch-msi.ps1 -OutputPath <yol> -Seconds 300` çalıştırın. Uygulamayı hedef kullanıcı olarak açın. Yardım menüsünden güncellemeyi denetleyin ve matristeki işlemi uygulayın. Süreç izinde istemci `msiexec` başlangıcını Windows Installer hizmet sürecinden ebeveyn PID ve oturumla ayırın.
6. Güncelleme bitince aynı hesaptan durumu tekrar ölçün ve logları toplayın.

   ```powershell
   $after = Join-Path $evidence 'after.json'
   .\scripts\snapshot-state.ps1 -OutputPath $after
   .\scripts\compare-state.ps1 -Before $before -After $after |
       Tee-Object -FilePath (Join-Path $evidence 'compare.txt')
   .\scripts\collect-logs.ps1 -MsiLogDirectory $logs -OutputZip (Join-Path $evidence 'logs.zip')
   ```

   Başarılı bir yükseltmede `compare-state.ps1` komutuna `-ExpectUpgradeCode C35F047B-E64A-4D1E-82B0-8679484A5457 -FromVersion <eski> -ToVersion <yeni> -ExpectScope User` ekleyin. Makine kapsamı için `-ExpectScope Machine` kullanın. Snapshot mevcut hesabın MSI kayıtlarını ve makine kurulumlarını okur. Uygulama başka hesaptan açıldıysa logları o hesaptan ayrıca alın. İnceleme için `-ExtraInstallFolder` ile diskteki beklenmeyen bir kopyayı da kaydedebilirsiniz.
7. Kanıtları ve ekran görüntülerini dışarı alın. Eklediğiniz her geçici sertifikayı yükseltilmiş konuk kabuğunda `trust-test-cert.ps1 -CertificatePath $cert -Remove` ile kaldırın, ardından oturumu veya checkpoint'i sıfırlayın.

## Log konumları

- FilmCraft uygulaması ve çökme logları `%APPDATA%\FilmCraft\Logs` altındadır. Veri kökü `FILMCRAFT_DATA_DIR` veya `--data-dir` ile seçildiyse, `collect-logs.ps1 -FilmCraftDataDirectory <veri-kökü>` kullanın. [Uygulama log kodu](https://github.com/storytold/filmcraft/blob/v0.21.0/apps/filmcraft/src/logging.rs) · [Veri kökü](https://github.com/storytold/filmcraft/blob/v0.21.0/crates/engine/src/autosave.rs#L530-L550)
- craft-update yardımcısının `self-update-error.txt` dosyası `%LOCALAPPDATA%\<App.name>\logs` altında, Windows Installer güncelleme logu indirilmiş MSI'ın yanında `%LOCALAPPDATA%\<App.name>\downloads` altındadır. Toplayıcı `FilmCraft` ve `FilmCraft Reels` köklerini dener. Hata bildirimi sonraki açılışta tüketilebildiğinden kurulumu takiben hemen kanıt alın. [Yollar](https://github.com/storytold/craft-libs/blob/a4db799563c9ccd7217e1731ec34c58f6ba57248/crates/update/src/paths.rs) · [Yardımcı hata dosyası](https://github.com/storytold/craft-libs/blob/a4db799563c9ccd7217e1731ec34c58f6ba57248/crates/update/src/self_update/helper.rs#L307-L322) · [MSI logu](https://github.com/storytold/craft-libs/blob/a4db799563c9ccd7217e1731ec34c58f6ba57248/crates/update/src/install.rs#L879-L902)

`-AdditionalLogDirectory` ile başka bir kesin log yolunu toplayabilirsiniz. ZIP manifesti bulunmayan dizinleri belirtir. PR eklerinden önce loglarda kullanıcı yolları, proje adları ve hassas değerleri gözden geçirin.
