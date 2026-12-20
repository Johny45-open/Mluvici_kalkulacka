package com.example.mluvici_kalkulacka

import android.app.Activity

/**
 * Továrna pro github flavor: jediná implementace aktualizačního poskytovatele.
 *
 * Play flavor má ve své zdrojové sadě vlastní [createUpdaterProvider], který
 * vrací null – `AppUpdaterHelper` se do play buildu vůbec nekompiluje.
 */
fun createUpdaterProvider(activity: Activity): UpdaterProvider? =
    AppUpdaterHelper(activity)
