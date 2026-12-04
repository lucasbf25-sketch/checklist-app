# Checklist — versão app para celular

## O jeito fácil (instalador)

**Windows:** dê dois cliques em **INSTALAR-WINDOWS.bat**
**Mac:** dê dois cliques em **INSTALAR-MAC.command** (se o Mac bloquear: botão direito → Abrir)

Ele faz tudo sozinho e, no fim, deixa o arquivo **Checklist.apk** na sua Área de Trabalho.
Mande esse arquivo para o celular (WhatsApp como *Documento*, Google Drive ou cabo), abra no celular e toque em **Instalar**.

Deu erro? Mande o arquivo **instalador.log** (que aparece nesta pasta) para o Claude.

---

## O jeito manual (para quem quiser entender cada passo)

Esta pasta transforma o Checklist num app de verdade (Android e iPhone) usando o **Capacitor**.
No app instalado, as **tarefas importantes avisam 1 hora e 30 minutos antes com notificação do celular — mesmo com o app fechado**.

```
checklist-app/
├─ www/                  ← o app (o mesmo do link do Claude)
├─ capacitor.config.json ← nome do app, id e ícone das notificações
├─ package.json          ← bibliotecas e atalhos de comando
├─ scripts/setup-android.mjs  ← liga as permissões de notificação no Android
└─ native/android/ic_stat_paw.xml  ← patinha que aparece na barra de notificações
```

---

## Antes de tudo (uma vez só)

1. **Node.js 24 ou mais novo** — baixe a versão LTS em https://nodejs.org
2. **Android Studio** (para Android, funciona em Windows, Mac ou Linux) — https://developer.android.com/studio
3. Para iPhone: um **Mac com Xcode** (App Store do Mac).

Abra o terminal **dentro desta pasta** e instale as bibliotecas:

```bash
npm install
```

---

## Android

```bash
npm run android:criar     # cria o projeto Android e liga as permissões de notificação
npm run android:abrir     # abre no Android Studio
```

No Android Studio:

1. Espere a barra de baixo terminar ("Gradle sync").
2. **Testar no seu celular:** no celular, ative *Opções do desenvolvedor → Depuração USB*, ligue no cabo e clique no ▶ verde.
3. **Gerar o arquivo para instalar (.apk):** menu *Build → Build App Bundle(s) / APK(s) → Build APK(s)*. O arquivo aparece em `android/app/build/outputs/apk/debug/`. Mande para o celular e instale.
4. **Publicar na Play Store:** *Build → Generate Signed App Bundle* e envie o `.aab` no Google Play Console.

Na primeira vez que você salvar uma tarefa importante com aviso, o app pede permissão para mostrar notificações — toque em **Permitir**.

Se os avisos chegarem com alguns minutos de atraso, abra no app **⚙️ Configurações → Avisos no horário exato** e libere a opção.

---

## iPhone (precisa de Mac)

```bash
npm run ios:criar
npm run ios:abrir         # abre no Xcode
```

No Xcode: selecione o projeto **App → Signing & Capabilities**, escolha seu Apple ID em *Team*, ligue o iPhone e clique no ▶.
Para publicar na App Store é preciso a conta Apple Developer.

---

## Ícone e tela de abertura

Já entram sozinhos quando você roda `npm run android:criar` ou `npm run ios:criar`.
Os originais ficam em `assets/`:

- `icon-only.png` — o ícone completo (iPhone e Androids antigos)
- `icon-foreground.png` + `icon-background.png` — o ícone adaptável do Android, que o celular recorta em círculo, quadrado arredondado etc.
- `splash.png` — a tela de abertura (fundo azul-marinho com o ícone no meio)

Quer trocar o ícone um dia? Substitua os arquivos de `assets/` (mesmos nomes, 1024×1024) e rode `npm run icones`.

## Quando eu (Claude) mudar o app

Substitua o `www/index.html` (e a pasta `www/img`, se mudar) pelos novos e rode:

```bash
npm run android:atualizar     # ou: npm run ios:atualizar
```

Depois é só rodar de novo pelo Android Studio / Xcode.

---

## Como os avisos funcionam no app

- Toda vez que você cria, edita, marca ou apaga uma tarefa, o app reagenda os avisos dos **próximos 30 dias** (até 60 avisos de uma vez).
- Tarefas que se repetem (ex.: "toda segunda às 9h") também avisam. Abra o app de vez em quando para ele agendar os dias seguintes.
- Marcou a tarefa como feita? O aviso dela é cancelado.
- Tocar na notificação abre o app direto no dia da tarefa.
- **Testar:** ⚙️ Configurações → **Testar aviso** → feche o app → a notificação chega em 10 segundos.

## Onde ficam seus dados no app

No app instalado, tudo fica guardado **no próprio celular**. Para levar suas listas do link do Claude para o app:
no link, ⚙️ Configurações → **Copiar backup**; no app, ⚙️ Configurações → **Restaurar** e cole.

## Créditos

Versículos: Bíblia Livre (BLIVRE), Copyright © Diego Santos, Mario Sérgio e Marco Teles.
Licença Creative Commons Atribuição 4.0 Brasil.
