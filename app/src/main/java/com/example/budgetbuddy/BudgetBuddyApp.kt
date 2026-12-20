package com.example.budgetbuddy

import android.app.Application
import androidx.appcompat.app.AppCompatDelegate
import com.example.budgetbuddy.utils.ProfileSettings

/** Re-applies the theme chosen on the Profile screen every time the app process starts. */
class BudgetBuddyApp : Application() {

    override fun onCreate() {
        super.onCreate()
        ProfileSettings(this).getDarkMode()?.let { enabled ->
            AppCompatDelegate.setDefaultNightMode(
                if (enabled) AppCompatDelegate.MODE_NIGHT_YES else AppCompatDelegate.MODE_NIGHT_NO
            )
        }
    }
}
