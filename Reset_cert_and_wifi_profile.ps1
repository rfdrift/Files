# ==============================
# Helpdesk Wi-Fi Cert Reset
# SSID: WIFI-KONTOR
# CA  : online-ONLINEDC04-CA
# ==============================

$WifiName       = "WIFI-KONTOR"
$ExpectedIssuer = "online-ONLINEDC04-CA"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host " Helpdesk – Återställ Wi-Fi-certifikat" -ForegroundColor Cyan
Write-Host " SSID : $WifiName"
Write-Host " CA   : $ExpectedIssuer"
Write-Host "============================================`n" -ForegroundColor Cyan

# 1. Hämta och filtrera certifikat
Write-Host "Söker personliga certifikat från rätt CA..." -ForegroundColor Cyan

$allCerts = Get-ChildItem Cert:\CurrentUser\My
$filteredCerts = $allCerts | Where-Object {
    $_.Issuer -like "*$ExpectedIssuer*"
}

if ($filteredCerts.Count -eq 0) {
    Write-Host "❌ Inga certifikat från '$ExpectedIssuer' hittades." -ForegroundColor Yellow
    Write-Host "Ingen åtgärd utförd."
    exit
}

# 2. Bygg lista med index
$certs = for ($i = 0; $i -lt $filteredCerts.Count; $i++) {
    [PSCustomObject]@{
        Index      = $i + 1
        Subject    = $filteredCerts[$i].Subject
        Issuer     = $filteredCerts[$i].Issuer
        NotAfter   = $filteredCerts[$i].NotAfter
        Thumbprint = $filteredCerts[$i].Thumbprint
    }
}

# 3. Visa cert
$certs | Format-Table Index, Subject, Issuer, NotAfter -AutoSize

# 4. Välj cert
$choice = Read-Host "`nAnge INDEX på certifikatet som ska tas bort (eller tryck Enter för att avbryta)"

if ([string]::IsNullOrWhiteSpace($choice)) {
    Write-Host "Avbrutet. Ingen ändring gjord." -ForegroundColor Yellow
    exit
}

$selectedCert = $certs | Where-Object { $_.Index -eq [int]$choice }

if (-not $selectedCert) {
    Write-Host "❌ Ogiltigt val. Avslutar." -ForegroundColor Red
    exit
}

# 5. Bekräftelse
Write-Host "`nValt certifikat:" -ForegroundColor Cyan
Write-Host "Subject : $($selectedCert.Subject)"
Write-Host "Issuer  : $($selectedCert.Issuer)"
Write-Host "Giltigt : $($selectedCert.NotAfter)"

$confirm = Read-Host "`nSkriv JA för att bekräfta borttagning"

if ($confirm -ne "JA") {
    Write-Host "Ingen åtgärd utförd." -ForegroundColor Yellow
    exit
}

# 6. Ta bort cert
Remove-Item "Cert:\CurrentUser\My\$($selectedCert.Thumbprint)" -Confirm:$false
Write-Host "✅ Certifikatet är borttaget." -ForegroundColor Green

# 7. Ta bort Wi-Fi-profil
Write-Host "`nTar bort Wi-Fi-profil: $WifiName" -ForegroundColor Cyan
netsh wlan delete profile name="$WifiName" | Out-Null
Write-Host "✅ Wi-Fi-profilen är borttagen."

# 8. Starta om Intune Management Extension
Write-Host "`nStartar om Intune Management Extension..." -ForegroundColor Cyan
Restart-Service IntuneManagementExtension -ErrorAction SilentlyContinue
Write-Host "✅ Intune Management Extension omstartad."

# 9. Öppna Intune-synk
Write-Host "`nÖppnar Intune-synk." -ForegroundColor Cyan
Write-Host "➡️ Klicka på 'Synkronisera' i fönstret som öppnas."
Start-Process ms-settings:workplace

Write-Host "`n🎯 Klar!" -ForegroundColor Green
Write-Host "Certifikatet bör återutdelas inom några minuter efter synk."
