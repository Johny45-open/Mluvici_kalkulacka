package com.example.mluvici_kalkulacka

import android.app.Activity

/**
 * Továrna pro playstore flavor: **žádný** aktualizační poskytovatel.
 *
 * Play varianta záměrně neobsahuje vlastní instalátor APK:
 *  - `createUpdaterProvider` vrací null, takže se v `MainActivity`
 *    neregistruje kanál `app_updater`,
 *  - třída `AppUpdaterHelper` (PackageInstaller) není ve flavor zdrojové
 *    sadě, tudíž se do buildu vůbec nekompiluje,
 *  - oprávnění `REQUEST_INSTALL_PACKAGES` je jen v `src/github/`.
 *
 * Aktualizace v této variantě zajišťuje výhradně Google Play.
 */
fun createUpdaterProvider(@Suppress("UNUSED_PARAMETER") activity: Activity): UpdaterProvider? =
    null
