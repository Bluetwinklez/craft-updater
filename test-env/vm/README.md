# Hyper-V Windows 11 x64

1. Hyper-V etkin bir Windows ana makinesinde **Generation 2** VM oluşturun. Windows 11 x64 ISO'sunu bağlayın, Secure Boot ve sanal TPM'yi etkinleştirin. En az 4 GB bellek, 2 sanal işlemci ve 64 GB disk ayırın. Konuğu Default Switch veya izole test ağınız üzerinden internete çıkarın.
2. Windows'u kurun. Konukta iki yerel hesap oluşturmak için yükseltilmiş PowerShell açın. Kullanıcı adı ve parola çalışma anında sorulur.

   ```powershell
   $adminName = Read-Host 'Test yönetici hesabı'
   $userName = Read-Host 'Standart test hesabı'
   New-LocalUser -Name $adminName -Password (Read-Host 'Yönetici parolası' -AsSecureString)
   New-LocalUser -Name $userName -Password (Read-Host 'Standart kullanıcı parolası' -AsSecureString)
   Add-LocalGroupMember -SID 'S-1-5-32-544' -Member $adminName
   Add-LocalGroupMember -SID 'S-1-5-32-545' -Member $userName
   ```

3. Hyper-V Manager'da VM için **Guest Service Interface** entegrasyonunu etkinleştirin. İki hesapla da giriş yapılabildiğini, standart hesabın yükseltme için yönetici kimlik bilgisi istediğini ve UAC'nin etkin olduğunu doğrulayın. Konuğu kapatın.
4. Ana makinede yönetici Windows PowerShell ile depo kökünden temiz checkpoint alın.

   ```powershell
   $vmName = Read-Host 'Test VM adı'
   .\test-env\vm\checkpoint.ps1 -VMName $vmName -Action Create
   ```

5. Yeni senaryodan önce kanıtı dışarı alın ve `temiz` checkpoint'ine dönün. Sonra VM'yi açın.

   ```powershell
   .\test-env\vm\checkpoint.ps1 -VMName $vmName -Action Restore
   Start-VM -Name $vmName
   ```

6. Ana makinede test betiklerini paketleyip çalışır VM'ye gönderin. MSI veya kamusal test sertifikası gönderirken de aynı kopyalama betiğini her dosya için çalıştırın.

   ```powershell
   $zip = Join-Path $env:TEMP "CraftTest-$([guid]::NewGuid()).zip"
   Compress-Archive -Path .\test-env\* -DestinationPath $zip
   .\test-env\vm\copy-to-vm.ps1 -VMName $vmName -SourcePath $zip -Destination C:\CraftTest\test-env.zip
   ```

7. VM'de kullanacağınız hesapla oturum açın. Aşağıdaki komutları **konuk** kabuğunda çalıştırın. Makine kapsamlı kurulum, sertifika ve güvenlik duvarı kuralı için yükseltilmiş kabuk açın. Uygulamayı standart hesapla çalıştıracağınız senaryolarda PowerShell'i o hesaptan ayrıca açın ve `enter-test-shell.ps1` komutunu bu oturumda da çalıştırın.

   ```powershell
   Expand-Archive -LiteralPath C:\CraftTest\test-env.zip -DestinationPath C:\CraftTest\test-env -Force
   Set-Location C:\CraftTest\test-env
   .\vm\enter-test-shell.ps1 -Checkpointed
   ```

8. Resmî makine kapsamı provasını yükseltilmiş, etkileşimli konuk kabuğunda başlatın. Yeniden başlatma gerekirse çıktı dosyalarında 3010 görünür. Konuğu yeniden başlatın ve [ana yönergedeki](../README.md) adımlarla kaldığınız yerden elle devam edin.

   ```powershell
   .\scripts\test-official-upgrade.ps1 -Scope Machine -ResultsDirectory "$env:USERPROFILE\CraftEvidence\official-machine"
   ```

9. Checkpoint'e dönmeden `CraftEvidence` klasörünü dışarı alın. VM'de PowerShell Direct kullanıyorsanız ana makinede `New-PSSession -VMName $vmName -Credential (Get-Credential)` ile oturum açın ve `Copy-Item -FromSession $session` ile çıktı klasörünü kopyalayın. Ekran görüntüsünü VMConnect üzerinden de alabilirsiniz. Birden fazla hesap çalıştırdıysanız her hesabın uygulama loglarını aynı hesaptan toplayın.

[Windows 11 Hyper-V kurulumu](https://learn.microsoft.com/windows-server/virtualization/hyper-v/get-started/install-hyper-v) · [PowerShell Direct](https://learn.microsoft.com/windows-server/virtualization/hyper-v/manage/manage-windows-virtual-machines-with-powershell-direct)
