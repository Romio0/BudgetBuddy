package com.example.budgetbuddy

import com.example.budgetbuddy.utils.ProfileValidator
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ProfileValidatorTest {

    @Test
    fun validEmails_areAccepted() {
        assertTrue(ProfileValidator.isValidEmail("amira@gmail.com"))
        assertTrue(ProfileValidator.isValidEmail("  first.last+tag@mail.example.org  "))
    }

    @Test
    fun invalidEmails_areRejected() {
        assertFalse(ProfileValidator.isValidEmail(""))
        assertFalse(ProfileValidator.isValidEmail("amira"))
        assertFalse(ProfileValidator.isValidEmail("amira@"))
        assertFalse(ProfileValidator.isValidEmail("amira@gmail"))
        assertFalse(ProfileValidator.isValidEmail("a b@gmail.com"))
    }

    @Test
    fun normalizePhone_addsEgyptCountryCode() {
        assertEquals("+201001234567", ProfileValidator.normalizePhone("1001234567"))
        assertEquals("+201001234567", ProfileValidator.normalizePhone("01001234567"))
        assertEquals("+201001234567", ProfileValidator.normalizePhone(" 0100 123-4567 "))
    }

    @Test
    fun normalizePhone_keepsExistingCountryCode() {
        assertEquals("+201001234567", ProfileValidator.normalizePhone("+201001234567"))
        assertEquals("+14155550123", ProfileValidator.normalizePhone("+1 415 555 0123"))
    }

    @Test
    fun isValidPhone_checksLengthAndDigits() {
        assertTrue(ProfileValidator.isValidPhone("+201001234567"))
        assertFalse(ProfileValidator.isValidPhone("+2010"))
        assertFalse(ProfileValidator.isValidPhone("+20100abc4567"))
        assertFalse(ProfileValidator.isValidPhone("201001234567"))
    }
}
