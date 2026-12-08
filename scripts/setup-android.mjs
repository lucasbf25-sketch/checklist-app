// Prepara o projeto Android para os avisos de tarefas importantes.
// Rode uma vez, logo depois de "npx cap add android" (o script android:criar já faz isso).
import { readFileSync, writeFileSync, mkdirSync, copyFileSync, existsSync } from 'node:fs';

const manifest = 'android/app/src/main/AndroidManifest.xml';
if (!existsSync(manifest)) {
  console.error('Não achei a pasta android. Rode antes: npx cap add android');
  process.exit(1);
}

// 1) Permissões: mostrar notificações (Android 13+) e avisar no horário exato (Android 12+)
let xml = readFileSync(manifest, 'utf8');
const perms = [
  'android.permission.POST_NOTIFICATIONS',
  'android.permission.SCHEDULE_EXACT_ALARM',
];
for (const p of perms) {
  if (!xml.includes(p)) {
    xml = xml.replace('</manifest>', `    <uses-permission android:name="${p}" />\n</manifest>`);
    console.log('Permissão adicionada:', p);
  }
}
writeFileSync(manifest, xml);

// 2) Ícone pequeno (patinha) que aparece na barra de notificações
const drawable = 'android/app/src/main/res/drawable';
mkdirSync(drawable, { recursive: true });
copyFileSync('native/android/ic_stat_paw.xml', `${drawable}/ic_stat_paw.xml`);
console.log('Ícone de notificação copiado.');
// 3) Na nuvem: assinatura fixa, para as atualizações instalarem por cima da versão anterior
if (process.env.CHECKLIST_KEYSTORE) {
  const g = 'android/app/build.gradle';
  let gr = readFileSync(g, 'utf8');
  if (!gr.includes('CHECKLIST_KEYSTORE')) {
    gr = gr.replace(/android \{/, `android {
    signingConfigs {
        debug {
            storeFile file(System.getenv('CHECKLIST_KEYSTORE'))
            storePassword 'android'
            keyAlias 'androiddebugkey'
            keyPassword 'android'
        }
    }`);
    writeFileSync(g, gr);
    console.log('Assinatura fixa configurada.');
  }
}
console.log('Pronto! Agora rode: npm run android:abrir');
