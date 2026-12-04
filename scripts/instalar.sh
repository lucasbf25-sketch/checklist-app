#!/usr/bin/env bash
# Instalador do app Checklist (Mac e Linux)
# Faz tudo sozinho: instala o que falta, gera o app Android (.apk) e, se o celular estiver no cabo, instala nele.
set -uo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
cd "$RAIZ"
exec > >(tee "$RAIZ/instalador.log") 2>&1

roxo=$'\e[35m'; verde=$'\e[32m'; verm=$'\e[31m'; cinza=$'\e[90m'; fim=$'\e[0m'
passo(){ echo; echo "${roxo}[$1/7] $2${fim}"; }
ok(){ echo "${verde}   OK  $1${fim}"; }
info(){ echo "${cinza}   ... $1${fim}"; }
falha(){ echo; echo "${verm}   NAO DEU CERTO: $1${fim}"; echo "   Mande o arquivo instalador.log (nesta pasta) para o Claude que ele te ajuda."; exit 1; }
SO="$(uname -s)"

echo "${roxo}============================================="
echo "   Instalador do Checklist - pode levar uns 15-30 min na 1a vez"
echo "   Deixe esta janela aberta ate aparecer PRONTO."
echo "=============================================${fim}"

# 1) Node.js
passo 1 "Node.js"
node_ok(){ command -v node >/dev/null && [ "$(node -v | sed 's/v//;s/\..*//')" -ge 24 ]; }
if ! node_ok; then
  if [ "$SO" = Darwin ] && command -v brew >/dev/null; then info "Instalando Node.js..."; brew install node || true
  else falha "Instale o Node.js (versao LTS) em https://nodejs.org e rode o instalador de novo."; fi
  node_ok || falha "Instale o Node.js 24 ou mais novo em https://nodejs.org"
fi
ok "Node.js $(node -v)"

# 2) Java 21
passo 2 "Java 21"
acha_java(){
  if [ "$SO" = Darwin ]; then /usr/libexec/java_home -v 21 2>/dev/null && return
    for d in /opt/homebrew/opt/openjdk@21 /usr/local/opt/openjdk@21; do [ -d "$d" ] && { echo "$d/libexec/openjdk.jdk/Contents/Home"; return; }; done
  else for d in /usr/lib/jvm/*21*; do [ -d "$d" ] && { echo "$d"; return; }; done; fi
}
JH="$(acha_java || true)"
if [ -z "$JH" ]; then
  if [ "$SO" = Darwin ] && command -v brew >/dev/null; then info "Instalando Java 21..."; brew install openjdk@21 || true; JH="$(acha_java || true)"; fi
  [ -n "$JH" ] || falha "Instale o Java 21 (https://adoptium.net) e rode de novo."
fi
export JAVA_HOME="$JH"; export PATH="$JAVA_HOME/bin:$PATH"
ok "Java em $JAVA_HOME"

# 3) Pecas do Android
passo 3 "Pecas do Android"
if [ "$SO" = Darwin ]; then SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"; PLAT=mac; else SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"; PLAT=linux; fi
SDKM="$SDK/cmdline-tools/latest/bin/sdkmanager"
if [ ! -x "$SDKM" ]; then
  info "Baixando ferramentas do Android..."
  mkdir -p "$SDK/cmdline-tools"; ZIP="$(mktemp -d)/tools.zip"; baixou=0
  for n in 13114758 12266719 11076708; do
    curl -fsSL "https://dl.google.com/android/repository/commandlinetools-$PLAT-${n}_latest.zip" -o "$ZIP" && { baixou=1; break; }
    info "versao $n indisponivel, tentando outra"
  done
  [ $baixou = 1 ] || falha "Nao consegui baixar as ferramentas do Android. Confira a internet."
  TMP="$(mktemp -d)"; unzip -q "$ZIP" -d "$TMP"; rm -rf "$SDK/cmdline-tools/latest"; mv "$TMP/cmdline-tools" "$SDK/cmdline-tools/latest"
fi
export ANDROID_HOME="$SDK" ANDROID_SDK_ROOT="$SDK"
info "Aceitando licencas e baixando a plataforma Android (demora)..."
yes | "$SDKM" --sdk_root="$SDK" --licenses >/dev/null 2>&1 || true
"$SDKM" --sdk_root="$SDK" "platform-tools" "platforms;android-37" || info "aviso: o sdkmanager reclamou; o Gradle tenta completar sozinho no passo 6"
ok "Android SDK em $SDK"

# 4) Bibliotecas
passo 4 "Bibliotecas do app"
npm install --no-audit --no-fund || falha "npm install falhou."
ok "Bibliotecas prontas"

# 5) Projeto Android
passo 5 "Montando o app Android"
if [ ! -d android ]; then
  npx cap add android || falha "Nao consegui criar o projeto Android."
  node scripts/setup-android.mjs
  npx capacitor-assets generate --android --iconBackgroundColor '#2B2F9E' --iconBackgroundColorDark '#2B2F9E' --splashBackgroundColor '#111B45' --splashBackgroundColorDark '#111B45'
fi
npx cap sync android || falha "Nao consegui copiar o app para o projeto Android."
echo "sdk.dir=$SDK" > android/local.properties
ok "Projeto Android pronto"

# 6) APK
passo 6 "Gerando o Checklist.apk (a 1a vez demora bastante)"
( cd android && chmod +x gradlew && ./gradlew assembleDebug --no-daemon ) || falha "A geracao do APK falhou."
APK="android/app/build/outputs/apk/debug/app-debug.apk"
[ -f "$APK" ] || falha "A geracao do APK falhou."
DESK="$HOME/Desktop"; [ -d "$DESK" ] || DESK="$HOME/Área de Trabalho"; [ -d "$DESK" ] || DESK="$RAIZ"
cp "$APK" "$DESK/Checklist.apk"; cp "$APK" "$RAIZ/Checklist.apk"
ok "Checklist.apk salvo em $DESK"

# 7) Celular
passo 7 "Instalando no celular"
ADB="$SDK/platform-tools/adb"; instalou=0
if [ -x "$ADB" ] && "$ADB" devices | grep -q $'\tdevice$'; then
  "$ADB" install -r "$APK" && { instalou=1; "$ADB" shell monkey -p com.checklistpet.app -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
fi
echo; echo "${verde}============================================="
echo "   PRONTO!"
if [ $instalou = 1 ]; then echo "   O app foi instalado e aberto no seu celular."
else echo "   O arquivo Checklist.apk esta em: $DESK"
     echo "   Mande ele para o celular (WhatsApp como Documento, Google Drive ou cabo),"
     echo "   abra no celular e toque em Instalar."; fi
echo "=============================================${fim}"
