package com.example.budgetbuddy.ui

import android.content.ActivityNotFoundException
import android.content.DialogInterface
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.text.InputType
import android.view.View
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.TextView
import android.widget.Toast
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.app.AppCompatDelegate
import androidx.core.content.ContextCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.lifecycle.lifecycleScope
import com.example.budgetbuddy.BuildConfig
import com.example.budgetbuddy.R
import com.example.budgetbuddy.data.AppDatabase
import com.example.budgetbuddy.data.ProfileRepository
import com.example.budgetbuddy.utils.PrefsManager
import com.example.budgetbuddy.utils.ProfileSettings
import com.example.budgetbuddy.utils.ProfileValidator
import com.google.android.material.materialswitch.MaterialSwitch
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream

class ProfileActivity : AppCompatActivity() {

    private lateinit var prefs: PrefsManager
    private lateinit var settings: ProfileSettings
    private val profileRepository = ProfileRepository()

    private lateinit var tvName: TextView
    private lateinit var tvInitial: TextView
    private lateinit var ivPhoto: ImageView

    private lateinit var rowEmail: View
    private lateinit var rowPhone: View
    private lateinit var rowCurrency: View
    private lateinit var rowLanguage: View

    private val pickFromGallery =
        registerForActivityResult(ActivityResultContracts.GetContent()) { uri ->
            if (uri != null) onGalleryPhotoPicked(uri)
        }

    private val takePhoto =
        registerForActivityResult(ActivityResultContracts.TakePicturePreview()) { bitmap ->
            if (bitmap != null) onNewPhoto(bitmap)
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContentView(R.layout.activity_profile)

        // The header is always dark teal, so the status bar icons stay light in both themes.
        WindowCompat.getInsetsController(window, window.decorView).isAppearanceLightStatusBars = false

        val topBar = findViewById<View>(R.id.profileTopBar)
        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.main)) { v, insets ->
            val systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars())
            v.setPadding(systemBars.left, 0, systemBars.right, systemBars.bottom)
            topBar.setPadding(topBar.paddingLeft, systemBars.top, topBar.paddingRight, 0)
            insets
        }

        prefs = PrefsManager(this)
        settings = ProfileSettings(this)

        tvName = findViewById(R.id.tvProfileName)
        tvInitial = findViewById(R.id.tvProfileInitial)
        ivPhoto = findViewById(R.id.ivProfilePhoto)
        ivPhoto.clipToOutline = true

        findViewById<View>(R.id.btnProfileBack).setOnClickListener { finish() }
        findViewById<View>(R.id.flProfileAvatar).setOnClickListener { showPhotoDialog() }

        setupAccountRows()
        setupPreferenceRows()
        setupSupportRows()

        findViewById<View>(R.id.btnLogout).setOnClickListener { confirmLogout() }
        findViewById<View>(R.id.btnDeleteAccount).setOnClickListener { confirmDeleteAccount() }

        refreshHeader()
    }

    // ---------------------------------------------------------------------------------------
    //  Header (name + avatar)
    // ---------------------------------------------------------------------------------------

    private fun refreshHeader() {
        val name = prefs.getUserName().ifBlank { getString(R.string.profile_not_set) }
        tvName.text = name
        tvInitial.text = name.firstOrNull()?.uppercase() ?: "U"

        val photo = prefs.getProfileImage()
        if (photo.isNotEmpty()) {
            ivPhoto.visibility = View.VISIBLE
            ivPhoto.setImageURI(null) // force a reload when the file changed
            ivPhoto.setImageURI(Uri.parse(photo))
            tvInitial.visibility = View.GONE
        } else {
            ivPhoto.visibility = View.GONE
            tvInitial.visibility = View.VISIBLE
        }
    }

    private fun showPhotoDialog() {
        AlertDialog.Builder(this)
            .setTitle(R.string.profile_photo_title)
            .setItems(
                arrayOf(
                    getString(R.string.profile_photo_gallery),
                    getString(R.string.profile_photo_camera)
                )
            ) { _, which ->
                if (which == 0) pickFromGallery.launch("image/*") else takePhoto.launch(null)
            }
            .show()
    }

    private fun onGalleryPhotoPicked(uri: Uri) {
        lifecycleScope.launch {
            val bitmap = withContext(Dispatchers.IO) { decodeScaled(uri) }
            if (bitmap == null) {
                Toast.makeText(this@ProfileActivity, R.string.profile_photo_failed, Toast.LENGTH_SHORT).show()
            } else {
                onNewPhoto(bitmap)
            }
        }
    }

    private fun onNewPhoto(bitmap: Bitmap) {
        lifecycleScope.launch {
            val newUri = withContext(Dispatchers.IO) { saveBitmapToInternalStorage(bitmap) }
            val oldUri = prefs.getProfileImage()
            prefs.saveProfileImage(newUri)
            deletePhotoFile(oldUri)
            refreshHeader()
        }
    }

    /** Decodes at most ~512px so large camera photos don't blow up memory. */
    private fun decodeScaled(uri: Uri, maxSize: Int = 512): Bitmap? = try {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, bounds) }

        var sample = 1
        while (bounds.outWidth / (sample * 2) >= maxSize && bounds.outHeight / (sample * 2) >= maxSize) {
            sample *= 2
        }

        val options = BitmapFactory.Options().apply { inSampleSize = sample }
        contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, options) }
    } catch (_: Exception) {
        null
    }

    /**
     * Every photo gets its own file name. MainActivity shows the avatar with setImageURI, which
     * skips reloading when the URI is unchanged, so overwriting one file would leave it stale.
     */
    private fun saveBitmapToInternalStorage(bitmap: Bitmap): String {
        val file = File(filesDir, "profile_photo_${System.currentTimeMillis()}.jpg")
        FileOutputStream(file).use { out ->
            bitmap.compress(Bitmap.CompressFormat.JPEG, 90, out)
        }
        return Uri.fromFile(file).toString()
    }

    private fun deletePhotoFile(uriString: String) {
        if (uriString.isEmpty()) return
        val path = Uri.parse(uriString).path ?: return
        val file = File(path)
        if (file.parentFile == filesDir) file.delete()
    }

    // ---------------------------------------------------------------------------------------
    //  Account details
    // ---------------------------------------------------------------------------------------

    private fun setupAccountRows() {
        val rowName = findViewById<View>(R.id.rowName)
        rowEmail = findViewById(R.id.rowEmail)
        rowPhone = findViewById(R.id.rowPhone)

        bindInfoRow(rowName, R.drawable.ic_profile_person, R.string.profile_label_name) {
            AlertDialog.Builder(this)
                .setTitle(R.string.profile_name_locked_title)
                .setMessage(R.string.profile_name_locked_message)
                .setPositiveButton(R.string.profile_ok, null)
                .show()
        }
        setInfoValue(rowName, prefs.getUserName())

        bindInfoRow(rowEmail, R.drawable.ic_profile_mail, R.string.profile_label_email) {
            showEditDialog(
                titleRes = R.string.profile_edit_email_title,
                hintRes = R.string.profile_edit_email_hint,
                inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS,
                current = settings.email,
                errorRes = R.string.profile_error_email,
                transform = { raw ->
                    val value = raw.trim()
                    // Empty clears the email; otherwise it has to look like one.
                    if (value.isEmpty() || ProfileValidator.isValidEmail(value)) value else null
                }
            ) { email ->
                settings.email = email
                profileRepository.updateEmail(prefs.getUserId(), email)
                setInfoValue(rowEmail, email)
                Toast.makeText(this, R.string.profile_saved, Toast.LENGTH_SHORT).show()
            }
        }
        setInfoValue(rowEmail, settings.email)

        bindInfoRow(rowPhone, R.drawable.ic_profile_phone, R.string.profile_label_phone) {
            showEditDialog(
                titleRes = R.string.profile_edit_phone_title,
                hintRes = R.string.profile_edit_phone_hint,
                inputType = InputType.TYPE_CLASS_PHONE,
                current = prefs.getUserPhone(),
                errorRes = R.string.profile_error_phone,
                transform = { raw ->
                    val normalized = ProfileValidator.normalizePhone(raw)
                    if (raw.isNotBlank() && ProfileValidator.isValidPhone(normalized)) normalized else null
                }
            ) { phone ->
                prefs.saveUserSession(prefs.getUserId(), prefs.getUserName(), phone)
                profileRepository.updatePhone(prefs.getUserId(), phone)
                setInfoValue(rowPhone, phone)
                Toast.makeText(this, R.string.profile_saved, Toast.LENGTH_SHORT).show()
            }
        }
        setInfoValue(rowPhone, prefs.getUserPhone())
    }

    private fun bindInfoRow(row: View, iconRes: Int, labelRes: Int, onClick: () -> Unit) {
        row.findViewById<ImageView>(R.id.rowIcon).setImageResource(iconRes)
        row.findViewById<TextView>(R.id.rowLabel).setText(labelRes)
        row.setOnClickListener { onClick() }
    }

    private fun setInfoValue(row: View, value: String) {
        row.findViewById<TextView>(R.id.rowValue).text =
            value.ifBlank { getString(R.string.profile_not_set) }
    }

    /**
     * [transform] turns what the user typed into the value to save, or null when it is invalid.
     * The dialog stays open and shows [errorRes] until the input is accepted.
     */
    private fun showEditDialog(
        titleRes: Int,
        hintRes: Int,
        inputType: Int,
        current: String,
        errorRes: Int,
        transform: (String) -> String?,
        onSave: (String) -> Unit
    ) {
        val input = EditText(this).apply {
            this.inputType = inputType
            hint = getString(hintRes)
            setText(current)
            setSelection(text.length)
            setSingleLine()
        }

        val horizontalPadding = (20 * resources.displayMetrics.density).toInt()
        val container = FrameLayout(this).apply {
            setPadding(horizontalPadding, horizontalPadding / 2, horizontalPadding, 0)
            addView(input)
        }

        val dialog = AlertDialog.Builder(this)
            .setTitle(titleRes)
            .setView(container)
            .setPositiveButton(R.string.profile_save, null)
            .setNegativeButton(R.string.profile_cancel, null)
            .create()

        // Set the click listener after show() so an invalid value doesn't dismiss the dialog.
        dialog.setOnShowListener {
            dialog.getButton(DialogInterface.BUTTON_POSITIVE).setOnClickListener {
                val result = transform(input.text.toString())
                if (result == null) {
                    input.error = getString(errorRes)
                } else {
                    onSave(result)
                    dialog.dismiss()
                }
            }
        }
        dialog.show()
    }

    // ---------------------------------------------------------------------------------------
    //  Preferences
    // ---------------------------------------------------------------------------------------

    private fun setupPreferenceRows() {
        rowCurrency = findViewById(R.id.rowCurrency)
        rowLanguage = findViewById(R.id.rowLanguage)
        val rowNotifications = findViewById<View>(R.id.rowNotifications)

        bindPrefRow(rowCurrency, R.drawable.ic_profile_currency, R.string.profile_currency, settings.currency) {
            showChoiceDialog(
                R.string.profile_currency,
                ProfileSettings.CURRENCIES,
                settings.currency
            ) { selected ->
                settings.currency = selected
                setPrefValue(rowCurrency, selected)
            }
        }

        bindPrefRow(rowLanguage, R.drawable.ic_profile_language, R.string.profile_language, settings.language) {
            showChoiceDialog(
                R.string.profile_language,
                ProfileSettings.LANGUAGES,
                settings.language
            ) { selected ->
                settings.language = selected
                setPrefValue(rowLanguage, selected)
            }
        }

        bindPrefRow(rowNotifications, R.drawable.ic_profile_notifications, R.string.profile_notifications, null) {
            openNotificationSettings()
        }

        setupDarkModeSwitch()
    }

    private fun setupDarkModeSwitch() {
        val switchDarkMode = findViewById<MaterialSwitch>(R.id.switchDarkMode)

        val nightMask = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
        switchDarkMode.isChecked = nightMask == Configuration.UI_MODE_NIGHT_YES

        // Changing the default night mode recreates this activity with the new theme.
        switchDarkMode.setOnCheckedChangeListener { _, enabled ->
            settings.setDarkMode(enabled)
            AppCompatDelegate.setDefaultNightMode(
                if (enabled) AppCompatDelegate.MODE_NIGHT_YES else AppCompatDelegate.MODE_NIGHT_NO
            )
        }
        findViewById<View>(R.id.rowDarkMode).setOnClickListener { switchDarkMode.toggle() }
    }

    private fun bindPrefRow(row: View, iconRes: Int, titleRes: Int, value: String?, onClick: () -> Unit) {
        row.findViewById<ImageView>(R.id.prefIcon).setImageResource(iconRes)
        row.findViewById<TextView>(R.id.prefTitle).setText(titleRes)
        if (value != null) setPrefValue(row, value)
        row.setOnClickListener { onClick() }
    }

    private fun setPrefValue(row: View, value: String) {
        row.findViewById<TextView>(R.id.prefValue).apply {
            text = value
            visibility = View.VISIBLE
        }
    }

    private fun showChoiceDialog(
        titleRes: Int,
        options: List<String>,
        current: String,
        onSelected: (String) -> Unit
    ) {
        val checkedIndex = options.indexOf(current).coerceAtLeast(0)
        AlertDialog.Builder(this)
            .setTitle(titleRes)
            .setSingleChoiceItems(options.toTypedArray(), checkedIndex) { dialog, which ->
                onSelected(options[which])
                dialog.dismiss()
            }
            .setNegativeButton(R.string.profile_cancel, null)
            .show()
    }

    private fun openNotificationSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null))
        }
        try {
            startActivity(intent)
        } catch (_: ActivityNotFoundException) {
            Toast.makeText(this, R.string.profile_notifications_unavailable, Toast.LENGTH_SHORT).show()
        }
    }

    // ---------------------------------------------------------------------------------------
    //  Support
    // ---------------------------------------------------------------------------------------

    private fun setupSupportRows() {
        bindPrefRow(findViewById(R.id.rowHelp), R.drawable.ic_profile_help, R.string.profile_help_faqs, null) {
            AlertDialog.Builder(this)
                .setTitle(R.string.profile_faq_title)
                .setMessage(R.string.profile_faq_body)
                .setPositiveButton(R.string.profile_ok, null)
                .show()
        }

        bindPrefRow(findViewById(R.id.rowContact), R.drawable.ic_profile_chat, R.string.profile_contact_support, null) {
            contactSupport()
        }

        bindPrefRow(findViewById(R.id.rowAbout), R.drawable.ic_profile_info, R.string.profile_about_app, null) {
            AlertDialog.Builder(this)
                .setTitle(R.string.profile_about_title)
                .setMessage(getString(R.string.profile_about_body, BuildConfig.VERSION_NAME))
                .setPositiveButton(R.string.profile_ok, null)
                .show()
        }
    }

    private fun contactSupport() {
        val supportEmail = getString(R.string.profile_support_email)
        val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:")).apply {
            putExtra(Intent.EXTRA_EMAIL, arrayOf(supportEmail))
            putExtra(Intent.EXTRA_SUBJECT, getString(R.string.profile_support_subject))
        }
        try {
            startActivity(intent)
        } catch (_: ActivityNotFoundException) {
            Toast.makeText(
                this,
                getString(R.string.profile_support_no_mail_app, supportEmail),
                Toast.LENGTH_LONG
            ).show()
        }
    }

    // ---------------------------------------------------------------------------------------
    //  Logout & delete account
    // ---------------------------------------------------------------------------------------

    private fun confirmLogout() {
        AlertDialog.Builder(this)
            .setTitle(R.string.profile_logout_title)
            .setMessage(R.string.profile_logout_message)
            .setPositiveButton(R.string.profile_logout) { _, _ ->
                prefs.logout()
                settings.clearUserData()
                goToLogin()
            }
            .setNegativeButton(R.string.profile_cancel, null)
            .show()
    }

    private fun confirmDeleteAccount() {
        val dialog = AlertDialog.Builder(this)
            .setTitle(R.string.profile_delete_title)
            .setMessage(R.string.profile_delete_message)
            .setPositiveButton(R.string.profile_delete_confirm) { _, _ -> deleteAccount() }
            .setNegativeButton(R.string.profile_cancel, null)
            .create()
        dialog.setOnShowListener {
            dialog.getButton(DialogInterface.BUTTON_POSITIVE)
                .setTextColor(ContextCompat.getColor(this, R.color.profile_logout))
        }
        dialog.show()
    }

    private fun deleteAccount() {
        val progress = AlertDialog.Builder(this)
            .setMessage(R.string.profile_delete_deleting)
            .setCancelable(false)
            .show()

        lifecycleScope.launch {
            val deletedFromCloud = profileRepository.deleteAccount(prefs.getUserId())
            if (!deletedFromCloud) {
                progress.dismiss()
                Toast.makeText(this@ProfileActivity, R.string.profile_delete_failed, Toast.LENGTH_LONG).show()
                return@launch
            }

            // The cloud account is gone, so finish the local clean-up even if the screen is closed.
            withContext(NonCancellable + Dispatchers.IO) {
                AppDatabase.getInstance(applicationContext).clearAllTables()
                deletePhotoFile(prefs.getProfileImage())
                prefs.logout()
                settings.clearUserData()
            }
            progress.dismiss()
            goToLogin()
        }
    }

    private fun goToLogin() {
        startActivity(
            Intent(this, LoginActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
            }
        )
        finish()
    }
}
