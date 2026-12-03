# Pilot ağı ve kanıt

## Sunucuya erişilemiyor

Konukta yükseltilmiş test kabuğundan, uygulama kapalıyken API, yayın ve indirme hostlarını engelleyin. Önce sağlıklı bir bağlantı ölçün. Kural FQDN'nin o andaki A ve AAAA adreslerini kullanır. IP değişirse betiği yeniden çalıştırıp probu tekrarlayın. Aynı IP'yi kullanan hostlar da etkilenebilir. Başka bir proxy, VPN veya arayüz üzerinden ulaşılabiliyorsa ölçüm geçersizdir.

```powershell
$hostsToBlock = 'api.github.com', 'github.com', 'release-assets.githubusercontent.com'
$hostsToBlock | ForEach-Object { .\scripts\simulate-network.ps1 -HostName $_ }
$hostsToBlock | ForEach-Object { .\scripts\simulate-network.ps1 -HostName $_ -Probe }
# FilmCraft'ı açın ve kabul matrisindeki denemeyi yapın.
$hostsToBlock | ForEach-Object { .\scripts\simulate-network.ps1 -HostName $_ -Remove }
```

Probların `TcpTestSucceeded` değerlerini kanıta ekleyin. İndirme yönlendirmesi farklı bir CDN hostu gösterirse, doğruladığınız hostu listeye ekleyin. Arıza sonunda ağın geri geldiğini aynı problarla doğrulayın.

## Gecikme, veri bozulması ve yayın kaynağı

Bu üç durumda yalnızca konukta [mitmdump](https://docs.mitmproxy.org/stable/overview-installation/) ve verilen eklenti kullanılır. Ayrı bir yükseltilmemiş konuk kabuğundan kısa ömürlü bir test proxy'si açın. `none` yalnızca rota ve aktarım satırlarını kaydeder. `delay` test kanalının API isteğini yanıt gelmeden 30 saniye bekletir. `corrupt` test kanalının CDN üzerinden dönen MSI gövdesinde bir baytı değiştirir ve GitHub'ın sunduğu özet değerini korur. Bu modları ayrı temiz denemelerde kullanın.

```powershell
$proxyDir = Join-Path $env:TEMP "CraftProxy-$([guid]::NewGuid())"
$proxyDir # Diğer konuk kabuğunda aynı yolu kullanın.
$evidence = Join-Path $env:USERPROFILE 'CraftEvidence\network'
New-Item -ItemType Directory -Path $evidence -Force | Out-Null
mitmdump --listen-host 127.0.0.1 --listen-port 8080 --set "confdir=$proxyDir" --set craft_fault=none --set flow_detail=0 --set termlog_verbosity=error -s .\network\observe-updates.py |
    Tee-Object -FilePath (Join-Path $evidence 'network.txt')
```

Başlatınca proxy'nin ürettiği TLS CA'sının yalnızca kamusal `.cer` dosyasını FilmCraft'ı açacak test hesabının `CurrentUser\Root` deposuna geçici olarak ekleyin. Proxy dizinini kanıta eklemeyin. İlk proxy doğrulamasını ve uygulama başlangıcını aynı standart konuk kabuğundan yapın.

```powershell
$proxyDir = Read-Host 'Konuk proxy klasörü'
$proxyCa = Import-Certificate -FilePath (Join-Path $proxyDir 'mitmproxy-ca-cert.cer') -CertStoreLocation 'Cert:\CurrentUser\Root'
$env:HTTPS_PROXY = 'http://127.0.0.1:8080'
$env:HTTP_PROXY = $env:HTTPS_PROXY
$env:NO_PROXY = ''
$exe = Read-Host 'Test edilecek filmcraft.exe yolu'
Start-Process -FilePath $exe
# Uygulama kapanınca ve proxy durunca temizlik
Remove-Item -LiteralPath "Cert:\CurrentUser\Root\$($proxyCa.Thumbprint)"
Remove-Item Env:HTTPS_PROXY, Env:HTTP_PROXY, Env:NO_PROXY -ErrorAction SilentlyContinue
```

`network.txt` içinde denediğiniz repo ve `release-check` satırı görülmeden ağ senaryosunu değerlendirmeyin. Genel ağ veya TLS hatası aranan olayın kanıtı sayılmaz. Yarıda kesme için proxy'yi `craft_fault=none` ve ek olarak `--set stream_large_bodies=1m` ile başlatın. İndirme ilerlemesi sıfırı geçince CDN kuralını açın ve proxy'yi durdurun. Yarım dosyanın boyutunun sıfırdan büyük, yayın boyutundan küçük olduğunu ölçün. Aktarım çok hızlı biterse daha yavaş izole bağlantıyla tekrarlayın. Bu denemede CDN erişimi geri geldiğinde uygulamanın yeniden deneme davranışını da kaydedin.

[Mitmproxy eklenti örnekleri](https://docs.mitmproxy.org/stable/addons/examples/) · [Geçici TLS CA dosyaları](https://docs.mitmproxy.org/stable/concepts/certificates/)
