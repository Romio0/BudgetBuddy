package com.example.budgetbuddy.utils

/** Input rules for the editable fields on the Profile screen. */
object ProfileValidator {

    private val EMAIL_REGEX = Regex("^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$")
    private val PHONE_REGEX = Regex("^\\+\\d{8,15}$")

    fun isValidEmail(value: String): Boolean = EMAIL_REGEX.matches(value.trim())

    /**
     * Same convention as sign up: numbers without a country code are Egyptian (+20).
     * Spaces and dashes are dropped, and a local leading 0 is removed before the prefix.
     */
    fun normalizePhone(raw: String): String {
        val cleaned = raw.trim().replace(" ", "").replace("-", "")
        if (cleaned.startsWith("+")) return cleaned
        return "+20" + cleaned.removePrefix("0")
    }

    fun isValidPhone(normalized: String): Boolean = PHONE_REGEX.matches(normalized)
}
