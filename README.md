# Mluvící kalkulačka

Flutter aplikace – kalkulačka s plnou podporou odečítačů obrazovky
(NVDA na Windows, TalkBack na Androidu).

---

## Distribuce

Aplikace se staví ve dvou variantách (flavorech) se **stejným**
`applicationId`:

> **Mezikrok migrace (dočasně):** GitHub varianta nyní nese původní
> `com.example.mluvici_kalkulacka`, aby existující instalace přijaly
> aktualizaci se ZIP zálohou. Po vytvoření zálohy se `applicationId`
> vrátí na cílový `cz.johny45.mluvici_kalkulacka` (shodný s Google Play
> Console). Mezikrokové AAB **nepatří do Play Console** – Play ho stejně
> odmítne (jiný název balíčku, než je listing).

| Varianta | `DIST_CHANNEL` | Artefakt | Aktualizace |
|---|---|---|---|
| `github` | `github` | `app-github-release.apk` | vlastní aktualizátor přes GitHub Releases |
| `playstore` | `playstore` | `app-playstore-release.aab` | přes Google Play |

Play varianta **nesmí** obsahovat `REQUEST_INSTALL_PACKAGES`, stahování APK
z GitHubu, `PackageInstaller` ani žádný aktivní updater. Zdrojově je oddělena
v `android/app/src/github/` vs. `android/app/src/playstore/`; zbytek kódu je
společný.

### Sestavení lokálně

```bash
flutter build apk --release --flavor github --dart-define=DIST_CHANNEL=github
flutter build appbundle --release --flavor playstore --dart-define=DIST_CHANNEL=playstore
```

`--flavor` je **povinný**. Bez něj Flutter staví obě varianty najednou a
build záměrně selže (Play varianta nemá lokálně samostatný upload klíč).
Lokálně tedy vždycky `--flavor github` pro APK, nebo `--flavor playstore`
až po nastavení `android/key-upload.properties`.

Bezpečný výchozí stav kanálu je `disabled` – bez `--dart-define` aplikace
žádné aktualizace nenabízí. Odporující stav Dart ↔ `BuildConfig` se
řeší jako `disabled` a uživateli se to oznámí.

### CI (`.github/workflows/flutter_release.yml`)

Workflow se spouští na tagu přesně tvaru `vX.Y.Z` (**tři díly**, dvoudílný
tag typu `v27.3` selže). Z tagu se počítá
`versionCode = X*1000000 + Y*1000 + Z`.

Povinná tajemství (chybějící = selhání buildu):

| Tajemství | Účel |
|---|---|
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | produkční klíč pro APK (GitHub varianta) |
| `EXPECTED_CERT_SHA256` | očekávaný SHA-256 otisk produkčního klíče |
| `ANDROID_UPLOAD_KEYSTORE_BASE64`, `ANDROID_UPLOAD_KEYSTORE_PASSWORD`, `ANDROID_UPLOAD_KEY_ALIAS`, `ANDROID_UPLOAD_KEY_PASSWORD` | **samostatný** upload klíč pro AAB |
| `EXPECTED_UPLOAD_CERT_SHA256` | očekávaný SHA-256 otisk upload klíče |

Kontroly před a po sestavení:

- `dart run tool/verify_dist_config.dart` – soulad Gradle flavor ↔
  `BuildConfig.DIST_CHANNEL` ↔ Dart `--dart-define` (fail-closed),
- `apksigner verify` + porovnání otisku u APK,
- `tool/verify_play_bundle.sh <aab> <očekávaný otisk>` u AAB
  (`jarsigner -verify` bez `-strict` + `keytool -printcert -jarfile`).

AAB se na GitHub release nedává (patří do Play Console), je jako artefakt
běhu CI.

---

## Záloha a obnova dat

Tlačítka **Zálohovat data** a **Obnovit data** jsou v nastavení v sekci
*Záloha a obnova dat*. Obnova vyžaduje potvrzení.

### Formát

Export je ZIP archiv `kalkulacka_zaloha.zip` se třemi soubory:

- `manifest.json` – verze formátu, čas vytvoření, verze aplikace,
- `prefs.json` – data `SharedPreferences`, **jen klíče z allowlistu**,
- `stats_sets_v2.json` – statistické soubory (volitelně).

Import umí přečíst i starší export ve formátu jednoho JSON objektu
(zpětná kompatibilita); i ten prochází stejným allowlistem.

### Co se do zálohy nedostane

Allowlist `kBackupAllowedPrefsKeys` v `lib/backup_archive.dart` určuje, které
klíče se exportují a obnovují. Výslovně zakázané jsou v
`kBackupNeverExportPrefsKeys` – momentálně `devPinCode` (přístupový PIN do
režimu vývojáře, jde o tajemství).

Úplnost allowlistu hlídá test `test/backup_archive_test.dart`: projde všechny
soubory v `lib/`, najde v nich klíče `SharedPreferences` a porovná je
s oběma seznamy. Nový klíč v kódu tak bez rozhodnutí neprojde.

### Bezpečnostní vlastnosti importu (fail-closed)

- limit velikosti vstupu i celkové rozbalené velikosti (ochrana proti ZIP bombě),
- jen povolené názvy souborů – žádné `..`, `/`, `\` ani podadresáře (path traversal),
- žádné duplicitní názvy souborů,
- jen klíče z allowlistu – cizí klíče se přeskočí,
- jen přípustné typy hodnot (jinak chyba, ne tichý převod),
- odmítnutí novější verze formátu,
- **transakční zápis**: nejdřív snapshot, při chybě rollback – původní data
  zůstanou zachována, žádná odinstalace není potřeba.

---

## Testy

```bash
flutter analyze   # projekt má předexistující nálezy, kritériem jsou nálezy v nových souborech
flutter test
```

---

## Užitečné odkazy

- [Flutter documentation](https://docs.flutter.dev/)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter cookbook](https://docs.flutter.dev/cookbook)
