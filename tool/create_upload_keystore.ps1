# Ahto Ocean - Google Play yükleme anahtarı (upload key) oluşturma
#
# Bu betik anahtarı PROJE KLASÖRÜNÜN DIŞINA yazar ve hiçbir şifreyi dosyaya
# kaydetmez. keytool şifreleri sizden etkileşimli olarak ister.
# Anahtarı ve şifreleri bir parola yöneticisinde ve ayrı bir yedekte saklayın.
# Google Play App Signing açıkken bu anahtar kaybolursa Play Console'dan
# yükleme anahtarı sıfırlama talep edilebilir.

param(
    [string]$KeystorePath = "$env:USERPROFILE\.ahto-ocean-keys\ahto-upload.jks",
    [string]$Alias = "ahto-upload"
)

$ErrorActionPreference = 'Stop'

$keytool = 'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe'
if (-not (Test-Path $keytool)) {
    $keytool = (Get-Command keytool -ErrorAction Stop).Source
}

if (Test-Path $KeystorePath) {
    throw "Bu yolda zaten bir anahtar var, üzerine yazılmadı: $KeystorePath"
}

$projectRoot = [IO.Path]::GetFullPath("$PSScriptRoot\..").TrimEnd('\') + '\'
$KeystorePath = [IO.Path]::GetFullPath($KeystorePath)
if ($KeystorePath.StartsWith($projectRoot, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Anahtar proje klasörünün içine oluşturulamaz.'
}

New-Item -ItemType Directory -Force (Split-Path $KeystorePath -Parent) | Out-Null

& $keytool -genkeypair -v `
    -keystore $KeystorePath `
    -storetype JKS `
    -keyalg RSA -keysize 4096 -validity 10000 `
    -alias $Alias `
    -dname 'CN=Ahto Ocean, O=Ahto Ocean, C=TR'

if ($LASTEXITCODE -ne 0) { throw 'keytool başarısız oldu.' }

Write-Host ''
Write-Host "Anahtar oluşturuldu: $KeystorePath"
Write-Host "Alias: $Alias"
Write-Host ''
Write-Host 'Yerel release derlemesi için android\key.properties dosyasını'
Write-Host 'android\key.properties.example dosyasından kopyalayıp doldurun.'
Write-Host ''
Write-Host 'GitHub secret ANDROID_UPLOAD_KEYSTORE_BASE64 için base64 metnini panoya kopyalamak:'
Write-Host "  [Convert]::ToBase64String([IO.File]::ReadAllBytes('$KeystorePath')) | Set-Clipboard"
