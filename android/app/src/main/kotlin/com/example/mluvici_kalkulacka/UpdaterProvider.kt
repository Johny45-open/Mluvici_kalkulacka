package com.example.mluvici_kalkulacka

import io.flutter.plugin.common.MethodChannel

/**
 * Rozhraní aktualizačního poskytovatele podle distribučního kanálu.
 *
 * Je v `src/main`, ale konkrétní implementace (a tovární funkce
 * [createUpdaterProvider]) jsou ve flavor zdrojových sadách:
 *
 *  - `src/github`: [AppUpdaterHelper] – stažení a instalace APK,
 *  - `src/playstore`: žádná implementace (`createUpdaterProvider` vrací null),
 *    kanál `app_updater` se vůbec neregistruje.
 *
 * Díky tomu Play build fyzicky neobsahuje `AppUpdaterHelper`, `PackageInstaller`
 * volání ani `REQUEST_INSTALL_PACKAGES`.
 */
interface UpdaterProvider {
    fun canRequestPackageInstalls(): Boolean

    fun openUnknownSourcesSettings()

    fun getSupportedAbis(): List<String>

    fun getAvailableCacheBytes(): Long

    fun installApk(filePath: String, result: MethodChannel.Result)
}
