# Windows Sandbox

Windows 11 x64 Pro, Enterprise veya Education üzerinde Windows Sandbox özelliği ve donanım sanallaştırması gerekir. Kurulum için [Microsoft'un Windows Sandbox yönergesini](https://learn.microsoft.com/windows/security/application-security/application-isolation/windows-sandbox/windows-sandbox-install) izleyin. Özellik açıldığında Windows yeniden başlatma isteyebilir.

Depo kökünde Windows PowerShell ile oturumu açın.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\test-env\sandbox\start-sandbox.ps1
```

Resmî FilmCraft MSI provasını otomatik çalıştırmak için komuta `-SmokeTest` ekleyin. Başlatıcı, `.wsb` şablonunda iki mutlak yolu doldurur ve sonuç dizinini yazdırır. `-ResultsDirectory` ile yeni veya boş bir dizin seçebilirsiniz. `-GenerateOnly` yapılandırmayı üretir ve Sandbox'ı açmadan incelenmesini sağlar. Sandbox ağı açık, `test-env` paylaşımı salt okunur, sonuç paylaşımı yazılabilir. Konuk kabuğu `$CraftTestRoot` ve `$CraftTestResults` değişkenlerini hazırlar.

Sandbox kullanıcısı yönetici olduğu için **yönetici istemi reddedildi** ve **normal kullanıcı hesabı** senaryoları Sandbox'ta denenemez. Bu senaryoları [Hyper-V VM'de](../vm/README.md) çalıştırın. Her bağımsız senaryoya yeni Sandbox oturumuyla başlayın. PR'a göndermeden ekleri inceleyin ve makine yolları veya kişisel veri içeren kısımları temizleyin. Üretilen `.wsb` dosyası ana makinenin mutlak yollarını içerir.
