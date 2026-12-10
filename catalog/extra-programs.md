# Ek program ekleme

1. `Bluetwinklez/*` altındaki public depoda Windows x64 MSI yayınlayın. Dosya adı `<id>-<sürüm>-windows-x64.msi` biçiminde olmalı. İmzalanmış MSI’ın SHA-256 özetini release digest’i veya `SHA256SUMS.txt` ile sunun.
2. MSI görünen adını, üreticisini ve benzersiz UpgradeCode değerini doğrulayın. Kurulumun `<id>.exe` dosyasını kullandığını ve Windows Installer kaydını oluşturduğunu kontrol edin.
3. `[[apps]]` satırını aşağıdaki biçimde hazırlayın. `authenticode_subject`, Windows’un geçerli imzada döndürdüğü tam `SignerCertificate.Subject` değeri olmalıdır.

```toml
[[apps]]
id = "example-app"
name = "Example App"
tagline = "A short description"
kind = "community"
repo = "Bluetwinklez/example-app"
publisher = "Bluetwinklez"
msi_publisher = "Bluetwinklez"
authenticode_subject = "CN=Example Signing Subject"
upgrade_code = "01234567-89AB-4CDE-8F01-23456789ABCD"
msi_asset = "example-app-{version}-windows-x64.msi"
checksums = "SHA256SUMS.txt"
color = [52, 84, 164]
ink_light = [36, 62, 132]
ink_dark = [185, 205, 250]
```

4. Satır dosyasını `generate.ps1 -Channel test -Extra <ek-programlar.toml>` çağrısına ekleyin. Üretici ikon, özet ve artan sıra numarası yazar. Test anahtarıyla imzalayıp `validate.ps1 -Channel test -Online` çalıştırın.
5. Aynı test derlemesinde önce dokuz satırlı kataloğu, sonra onuncu satırı içeren daha yüksek sırayı açın. Sandbox ya da anlık görüntülü VM’de kurulum, algılama ve açılışı sınayın. Kendinden imzalı sertifikanın yalnızca açık kısmını bu ortamın güvenilir kök ve yayıncı listelerine ekleyin.
6. Ek uygulama satırını kaldırıp daha yüksek sırayı imzaladığınızda eski kurulum yönetilebilir kalır. Kaldırılan uygulama için kataloğa dayalı kurma ve güncelleme yetkisi sona erer. Aynı kimliği başka yayıncıya veya depoya aktarmak yeni bir uygulama kimliği gerektirir.
