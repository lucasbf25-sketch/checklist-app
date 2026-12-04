# Instalador do app Checklist (Windows)
# Faz tudo sozinho: instala o que falta, gera o app Android (.apk) e, se o celular estiver no cabo, instala nele.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Raiz = Split-Path -Parent $PSScriptRoot
Set-Location $Raiz
Start-Transcript -Path (Join-Path $Raiz 'instalador.log') -Force | Out-Null

function Passo($n, $txt) { Write-Host ""; Write-Host "[$n/7] $txt" -ForegroundColor Magenta }
function Ok($txt) { Write-Host "   OK  $txt" -ForegroundColor Green }
function Info($txt) { Write-Host "   ... $txt" -ForegroundColor Gray }
function Falha($txt) {
  Write-Host ""; Write-Host "   NAO DEU CERTO: $txt" -ForegroundColor Red
  Write-Host "   Mande o arquivo instalador.log (nesta pasta) para o Claude que ele te ajuda." -ForegroundColor Yellow
  Stop-Transcript | Out-Null; exit 1
}
function AtualizaPath { $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User') }
function TemWinget { return [bool](Get-Command winget -ErrorAction SilentlyContinue) }

Write-Host "=============================================" -ForegroundColor Magenta
Write-Host "   Instalador do Checklist  -  pode levar uns 15-30 min na 1a vez" -ForegroundColor Magenta
Write-Host "   Deixe esta janela aberta ate aparecer PRONTO." -ForegroundColor Magenta
Write-Host "=============================================" -ForegroundColor Magenta

# 1) Node.js -----------------------------------------------------------------
Passo 1 'Node.js'
$nodeOk = $false
if (Get-Command node -ErrorAction SilentlyContinue) { $v = [int]((node -v).TrimStart('v').Split('.')[0]); if ($v -ge 24) { $nodeOk = $true } }
if (-not $nodeOk) {
  if (-not (TemWinget)) { Falha 'Instale o Node.js (versao LTS) em https://nodejs.org e rode o instalador de novo.' }
  Info 'Instalando Node.js...'
  winget install -e --id OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements --silent | Out-Host
  AtualizaPath
  if (-not (Get-Command node -ErrorAction SilentlyContinue)) { Falha 'O Node.js foi instalado, mas o Windows ainda nao achou. Feche esta janela e de dois cliques no instalador de novo.' }
  $v = [int]((node -v).TrimStart('v').Split('.')[0]); if ($v -lt 24) { Falha "Node.js $v e antigo. Instale a versao LTS mais nova em https://nodejs.org" }
}
Ok "Node.js $(node -v)"

# 2) Java 21 -----------------------------------------------------------------
Passo 2 'Java 21'
function AchaJava {
  $c = @()
  foreach ($base in @("$env:ProgramFiles\Microsoft", "$env:ProgramFiles\Eclipse Adoptium", "$env:ProgramFiles\Java")) {
    if (Test-Path $base) { $c += Get-ChildItem $base -Directory -Filter 'jdk-21*' -ErrorAction SilentlyContinue }
  }
  return ($c | Sort-Object Name -Descending | Select-Object -First 1)
}
$jdk = AchaJava
if (-not $jdk) {
  if (-not (TemWinget)) { Falha 'Instale o Java 21 em https://learn.microsoft.com/java/openjdk/download e rode de novo.' }
  Info 'Instalando Java 21...'
  winget install -e --id Microsoft.OpenJDK.21 --accept-source-agreements --accept-package-agreements --silent | Out-Host
  $jdk = AchaJava
  if (-not $jdk) { Falha 'Nao achei o Java 21 depois de instalar.' }
}
$env:JAVA_HOME = $jdk.FullName
$env:Path = "$($jdk.FullName)\bin;$env:Path"
Ok "Java em $($jdk.FullName)"

# 3) Pecas do Android (sem precisar do Android Studio) -----------------------
Passo 3 'Pecas do Android'
$Sdk = if ($env:ANDROID_HOME -and (Test-Path $env:ANDROID_HOME)) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$sdkm = Join-Path $Sdk 'cmdline-tools\latest\bin\sdkmanager.bat'
if (-not (Test-Path $sdkm)) {
  Info 'Baixando ferramentas do Android...'
  New-Item -ItemType Directory -Force -Path (Join-Path $Sdk 'cmdline-tools') | Out-Null
  $zip = Join-Path $env:TEMP 'android-cmdline-tools.zip'
  $baixou = $false
  foreach ($n in @('13114758','12266719','11076708')) {
    try { Invoke-WebRequest "https://dl.google.com/android/repository/commandlinetools-win-$($n)_latest.zip" -OutFile $zip; $baixou = $true; break } catch { Info "versao $n indisponivel, tentando outra" }
  }
  if (-not $baixou) { Falha 'Nao consegui baixar as ferramentas do Android. Confira a internet.' }
  $tmp = Join-Path $env:TEMP 'cmdtools-extract'; Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
  Expand-Archive $zip -DestinationPath $tmp -Force
  Remove-Item (Join-Path $Sdk 'cmdline-tools\latest') -Recurse -Force -ErrorAction SilentlyContinue
  Move-Item (Join-Path $tmp 'cmdline-tools') (Join-Path $Sdk 'cmdline-tools\latest')
}
$env:ANDROID_HOME = $Sdk; $env:ANDROID_SDK_ROOT = $Sdk
Info 'Aceitando licencas e baixando a plataforma Android (demora)...'
$yes = ('y' + "`n") * 40
$yes | & $sdkm --sdk_root="$Sdk" --licenses | Out-Null
& $sdkm --sdk_root="$Sdk" 'platform-tools' 'platforms;android-37' | Out-Host
if ($LASTEXITCODE -ne 0) { Info 'aviso: o sdkmanager reclamou; o Gradle tenta completar sozinho no passo 6' }
Ok "Android SDK em $Sdk"

# 4) Bibliotecas do app ------------------------------------------------------
Passo 4 'Bibliotecas do app'
npm install --no-audit --no-fund | Out-Host
if ($LASTEXITCODE -ne 0) { Falha 'npm install falhou.' }
Ok 'Bibliotecas prontas'

# 5) Projeto Android com icone, abertura e notificacoes ----------------------
Passo 5 'Montando o app Android'
if (-not (Test-Path 'android')) {
  npx cap add android | Out-Host; if ($LASTEXITCODE -ne 0) { Falha 'Nao consegui criar o projeto Android.' }
  node scripts/setup-android.mjs | Out-Host
  npx capacitor-assets generate --android --iconBackgroundColor '#2B2F9E' --iconBackgroundColorDark '#2B2F9E' --splashBackgroundColor '#111B45' --splashBackgroundColorDark '#111B45' | Out-Host
}
npx cap sync android | Out-Host
if ($LASTEXITCODE -ne 0) { Falha 'Nao consegui copiar o app para o projeto Android.' }
Set-Content -Path 'android\local.properties' -Value ("sdk.dir=" + ($Sdk -replace '\\','\\'))
Ok 'Projeto Android pronto'

# 6) Gerar o arquivo de instalacao (.apk) ------------------------------------
Passo 6 'Gerando o Checklist.apk (a 1a vez demora bastante)'
Push-Location android
& .\gradlew.bat assembleDebug --no-daemon | Out-Host
$code = $LASTEXITCODE
Pop-Location
$apk = 'android\app\build\outputs\apk\debug\app-debug.apk'
if ($code -ne 0 -or -not (Test-Path $apk)) { Falha 'A geracao do APK falhou.' }
$desk = [Environment]::GetFolderPath('Desktop')
Copy-Item $apk (Join-Path $desk 'Checklist.apk') -Force
Copy-Item $apk (Join-Path $Raiz 'Checklist.apk') -Force
Ok "Checklist.apk salvo na Area de Trabalho"

# 7) Instalar no celular (se estiver no cabo) --------------------------------
Passo 7 'Instalando no celular'
$adb = Join-Path $Sdk 'platform-tools\adb.exe'
$instalou = $false
if (Test-Path $adb) {
  $lista = (& $adb devices) | Select-String "`tdevice$"
  if ($lista) {
    & $adb install -r $apk | Out-Host
    if ($LASTEXITCODE -eq 0) { $instalou = $true; & $adb shell monkey -p com.checklistpet.app -c android.intent.category.LAUNCHER 1 | Out-Null }
  }
}
Write-Host ""
Write-Host "=============================================" -ForegroundColor Green
Write-Host "   PRONTO!" -ForegroundColor Green
if ($instalou) {
  Write-Host "   O app foi instalado e aberto no seu celular." -ForegroundColor Green
} else {
  Write-Host "   O arquivo Checklist.apk esta na sua Area de Trabalho." -ForegroundColor Green
  Write-Host "   Mande ele para o celular (WhatsApp como Documento, Google Drive ou cabo)," -ForegroundColor Green
  Write-Host "   abra no celular e toque em Instalar." -ForegroundColor Green
}
Write-Host "=============================================" -ForegroundColor Green
Stop-Transcript | Out-Null
