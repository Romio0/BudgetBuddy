package com.example.budgetbuddy

import android.content.Context
import android.content.SharedPreferences
import com.example.budgetbuddy.utils.PrefsManager
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.mockito.Mock
import org.mockito.Mockito.*
import org.mockito.MockitoAnnotations

class PrefsManagerTest {

    @Mock
    lateinit var mockContext: Context

    @Mock
    lateinit var mockPrefs: SharedPreferences

    @Mock
    lateinit var mockEditor: SharedPreferences.Editor

    private lateinit var prefsManager: PrefsManager

    @Before
    fun setUp() {
        // Initialize mocks before each test
        MockitoAnnotations.openMocks(this)

        `when`(mockContext.getSharedPreferences("budget_buddy_prefs", Context.MODE_PRIVATE))
            .thenReturn(mockPrefs)
        `when`(mockPrefs.edit()).thenReturn(mockEditor)
        `when`(mockEditor.putBoolean("is_logged_in", true)).thenReturn(mockEditor)
        `when`(mockEditor.putString("user_id", "1")).thenReturn(mockEditor)
        `when`(mockEditor.putString("user_name", "Mohamed")).thenReturn(mockEditor)
        `when`(mockEditor.putString("user_phone", "+201001234567")).thenReturn(mockEditor)
        `when`(mockEditor.clear()).thenReturn(mockEditor)

        // Inject the mock into PrefsManager
        prefsManager = PrefsManager(mockContext)
    }

    @Test
    fun testSaveUserSession() {
        // Act
        prefsManager.saveUserSession("1", "Mohamed", "+201001234567")

        // Verify that the mocked methods were called once
        verify(mockEditor, times(1)).putBoolean("is_logged_in", true)
        verify(mockEditor, times(1)).putString("user_id", "1")
        verify(mockEditor, times(1)).putString("user_name", "Mohamed")
        verify(mockEditor, times(1)).putString("user_phone", "+201001234567")
        verify(mockEditor, times(1)).apply()
    }

    @Test
    fun testGetUserNameAndIsLoggedIn() {
        // Arrange (set up mock behavior)
        `when`(mockPrefs.getBoolean("is_logged_in", false)).thenReturn(true)
        `when`(mockPrefs.getString("user_name", "")).thenReturn("Mohamed")

        // Act
        val loggedIn = prefsManager.isLoggedIn()
        val name = prefsManager.getUserName()

        // Assert
        assertTrue(loggedIn)
        assertEquals("Mohamed", name)

        // Verify that the mock methods were called exactly once
        verify(mockPrefs, times(1)).getBoolean("is_logged_in", false)
        verify(mockPrefs, times(1)).getString("user_name", "")
    }

    @Test
    fun testLogout() {
        // Act
        prefsManager.logout()

        // Verify
        verify(mockEditor, times(1)).clear()
        verify(mockEditor, times(1)).apply()
    }
}
