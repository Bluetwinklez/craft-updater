# craft-updater

FilmCraft Reels’in Windows x64 kararlı MSI dağıtımı için yayın denetimi, yayın kılavuzu ve kabul testi kaynakları. FilmCraft Reels’in kaynak kodu [filmcraft-reels](https://github.com/Bluetwinklez/filmcraft-reels) deposundadır. Paketler [kararlı yayın deposunda](https://github.com/Bluetwinklez/filmcraft-releases) ve [test yayın deposunda](https://github.com/Bluetwinklez/filmcraft-releases-test) dağıtılır.

| Klasör | İçerik |
| --- | --- |
| `docs/` | [Yayın kılavuzu](docs/RELEASING.md), [güncelleyici analizi](docs/craft-update-analysis.md) ve [kabul matrisi](docs/acceptance-matrix.md) |
| `tools/` | [Yayın denetleyicisi](tools/check-release.ps1) ve WiX 5 ile örnek paket üreten [Pester testleri](tools/tests/) |
| `test-env/` | Windows Sandbox ve VM kabul ortamı (Görev 5) |

Windows PowerShell 5.1 veya PowerShell 7 ile bir klasörü denetle:

```powershell
.\tools\check-release.ps1 -Path .\release -Tag v0.21.1
```

Klasörde imzalı `filmcraft-0.21.1-windows-x64.msi` ve `SHA256SUMS.txt` bulunmalıdır. GitHub taslağı ve test kanalı örnekleri [yayın kılavuzunda](docs/RELEASING.md#normal-sürüm) yer alır.

Testler için Windows'ta Pester 5 ve PATH üzerinde WiX 5 gerekir. Testler geçici ve kurulamayan örnek MSI’lar üretir.

```powershell
Invoke-Pester .\tools\tests -Output Detailed
```
