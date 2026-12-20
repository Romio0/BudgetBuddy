package com.example.budgetbuddy.utils

import android.content.Context
import android.content.SharedPreferences

/**
 * Device-level settings edited from the Profile screen.
 *
 * Kept in its own preferences file (separate from [PrefsManager]) so that logging out,
 * which clears the session, does not reset things like the chosen theme.
 */
class ProfileSettings(context: Context) {

    private val prefs: SharedPreferences =
        context.applicationContext.getSharedPreferences(FILE_NAME, Context.MODE_PRIVATE)

    var email: String
        get() = prefs.getString(KEY_EMAIL, "") ?: ""
        set(value) = prefs.edit().putString(KEY_EMAIL, value.trim()).apply()

    var currency: String
        get() = prefs.getString(KEY_CURRENCY, DEFAULT_CURRENCY) ?: DEFAULT_CURRENCY
        set(value) = prefs.edit().putString(KEY_CURRENCY, value).apply()

    var language: String
        get() = prefs.getString(KEY_LANGUAGE, DEFAULT_LANGUAGE) ?: DEFAULT_LANGUAGE
        set(value) = prefs.edit().putString(KEY_LANGUAGE, value).apply()

    /** null = the user never touched the toggle, so the app keeps following the system theme. */
    fun getDarkMode(): Boolean? =
        if (prefs.contains(KEY_DARK_MODE)) prefs.getBoolean(KEY_DARK_MODE, false) else null

    fun setDarkMode(enabled: Boolean) {
        prefs.edit().putBoolean(KEY_DARK_MODE, enabled).apply()
    }

    /** Removes data that belongs to the logged-in user (not device preferences). */
    fun clearUserData() {
        prefs.edit().remove(KEY_EMAIL).apply()
    }

    companion object {
        private const val FILE_NAME = "budget_buddy_profile_settings"
        private const val KEY_EMAIL = "email"
        private const val KEY_CURRENCY = "currency"
        private const val KEY_LANGUAGE = "language"
        private const val KEY_DARK_MODE = "dark_mode"

        const val DEFAULT_CURRENCY = "EGP"
        const val DEFAULT_LANGUAGE = "English"

        val CURRENCIES = listOf("EGP", "USD", "EUR", "SAR", "AED")
        val LANGUAGES = listOf("English", "العربية")
    }
}
