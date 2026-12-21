package com.example.budgetbuddy.ui

import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.StyleSpan
import android.view.Gravity
import android.view.View
import android.view.inputmethod.EditorInfo
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatActivity
import androidx.lifecycle.lifecycleScope
import androidx.core.view.WindowCompat
import com.example.budgetbuddy.R
import com.example.budgetbuddy.ai.AgentApi
import com.example.budgetbuddy.ai.AgentRepository
import com.example.budgetbuddy.ai.AgentToolExecutor
import com.example.budgetbuddy.data.AppDatabase
import com.example.budgetbuddy.data.ExpenseRepository
import com.example.budgetbuddy.utils.PrefsManager
import kotlinx.coroutines.launch

private data class TransactionCardData(
    val title: String,
    val category: String,
    val amount: String,
    val date: String,
    val paidBy: String
)

class AiAssistantActivity : AppCompatActivity() {

    private lateinit var agentRepository: AgentRepository
    private lateinit var messagesContainer: LinearLayout
    private lateinit var chatScroll: ScrollView
    private lateinit var etMessage: EditText
    private lateinit var btnSend: TextView
    private lateinit var btnClearChat: TextView
    private lateinit var tvTyping: TextView
    private lateinit var welcomeCard: LinearLayout
    private lateinit var suggestionsTitle: View

    private var isSending = false
    private var isRestoring = true
    private var isAwaitingConfirmation = false

    private val green = Color.rgb(18, 78, 64)
    private val darkGreen = Color.rgb(10, 65, 48)
    private val textColor = Color.rgb(31, 41, 55)
    private val mutedColor = Color.rgb(100, 116, 139)
    private val cardColor = Color.WHITE

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        WindowCompat.setDecorFitsSystemWindows(window, true)

        window.statusBarColor = Color.rgb(18, 78, 64)
        window.navigationBarColor = Color.WHITE

        WindowCompat.getInsetsController(
            window,
            window.decorView
        ).apply {
            isAppearanceLightStatusBars = false
            isAppearanceLightNavigationBars = true
        }

        setContentView(R.layout.activity_ai_assistant)

        val database = AppDatabase.getInstance(this)
        val expenseRepository = ExpenseRepository(database)
        val toolExecutor = AgentToolExecutor(
            expenseRepository,
            PrefsManager(this).getUserId()
        )

        agentRepository = AgentRepository(
            AgentApi(),
            toolExecutor,
            database.chatMessageDao()
        )

        messagesContainer = findViewById(R.id.messagesContainer)
        chatScroll = findViewById(R.id.chatScroll)
        etMessage = findViewById(R.id.etMessage)
        btnSend = findViewById(R.id.btnSend)
        btnClearChat = findViewById(R.id.btnClearChat)
        tvTyping = findViewById(R.id.tvTyping)
        welcomeCard = findViewById(R.id.welcomeCard)
        suggestionsTitle = findViewById(R.id.tvSuggestionsTitle)

        btnSend.isEnabled = false
        etMessage.isEnabled = false

        findViewById<TextView>(R.id.btnBack).setOnClickListener {
            finish()
        }

        btnClearChat.setOnClickListener {
            showClearConversationDialog()
        }

        btnSend.setOnClickListener {
            sendCurrentMessage()
        }

        findViewById<Button>(R.id.btnPromptTotal).setOnClickListener {
            sendPrompt("How much did I spend this month?")
        }

        findViewById<Button>(R.id.btnPromptCategory).setOnClickListener {
            sendPrompt("Show my expenses by category this month.")
        }

        findViewById<Button>(R.id.btnPromptAll).setOnClickListener {
            sendPrompt("What is my total spending across all time?")
        }

        etMessage.setOnEditorActionListener { _, actionId, _ ->
            if (actionId == EditorInfo.IME_ACTION_SEND) {
                sendCurrentMessage()
                true
            } else {
                false
            }
        }

        restoreChatHistory()
    }

    // --------------------------------------------------
    // Restore Chat History
    // --------------------------------------------------

    private fun restoreChatHistory() {

        lifecycleScope.launch {

            try {
                val savedMessages = agentRepository.restoreConversation()

                if (savedMessages.isNotEmpty()) {
                    showWelcome(false)

                    savedMessages.forEach { message ->
                        when (message.role) {
                            "user" -> addMessage(
                                message.displayText,
                                isUser = true
                            )

                            "model" -> addMessage(
                                message.displayText,
                                isUser = false
                            )
                        }
                    }

                    scrollToBottom()
                }

            } catch (error: Exception) {

                Toast.makeText(
                    this@AiAssistantActivity,
                    "Failed to restore conversation: ${error.message}",
                    Toast.LENGTH_LONG
                ).show()

            } finally {
                isRestoring = false
                btnSend.isEnabled = true
                etMessage.isEnabled = true
            }
        }
    }

    // --------------------------------------------------
    // Clear Conversation
    // --------------------------------------------------

    private fun showClearConversationDialog() {

        if (isRestoring || isSending || isAwaitingConfirmation) {
            Toast.makeText(
                this,
                "Please wait until the current operation finishes.",
                Toast.LENGTH_SHORT
            ).show()
            return
        }

        AlertDialog.Builder(this)
            .setTitle("Clear Conversation?")
            .setMessage(
                "This will delete all messages in this conversation. " +
                        "Your expenses and groups will not be affected."
            )
            .setNegativeButton("Cancel", null)
            .setPositiveButton("Clear Chat") { _, _ ->
                clearConversation()
            }
            .show()
    }

    private fun clearConversation() {

        if (isSending || isRestoring || isAwaitingConfirmation) return

        btnClearChat.isEnabled = false

        lifecycleScope.launch {
            try {
                agentRepository.clearConversation()

                messagesContainer.removeAllViews()
                showWelcome(true)
                etMessage.text.clear()

                Toast.makeText(
                    this@AiAssistantActivity,
                    "Conversation cleared",
                    Toast.LENGTH_SHORT
                ).show()

                scrollToBottom()

            } catch (error: Exception) {

                Toast.makeText(
                    this@AiAssistantActivity,
                    "Could not clear conversation: ${error.message}",
                    Toast.LENGTH_LONG
                ).show()

            } finally {
                btnClearChat.isEnabled = true
            }
        }
    }

    private fun showWelcome(show: Boolean) {
        welcomeCard.visibility = if (show) View.VISIBLE else View.GONE
        suggestionsTitle.visibility = if (show) View.VISIBLE else View.GONE
    }

    // --------------------------------------------------
    // Send Message
    // --------------------------------------------------

    private fun sendPrompt(prompt: String) {
        if (isRestoring || isSending || isAwaitingConfirmation) return

        etMessage.setText(prompt)
        sendCurrentMessage()
    }

    private fun sendCurrentMessage() {

        if (isAwaitingConfirmation) return
        if (isSending || isRestoring) return

        val message = etMessage.text.toString().trim()

        if (message.isBlank()) {
            etMessage.error = "Write a message first"
            return
        }

        etMessage.text.clear()
        showWelcome(false)
        addMessage(message, isUser = true)
        setLoading(true)

        lifecycleScope.launch {
            try {
                val response = agentRepository.sendMessage(message)
                handleAgentResponse(response)

            } catch (error: Exception) {

                addMessage(
                    "I couldn't connect right now. Please check your internet connection and try again.\n\nDetails: ${error.message ?: "Unknown error"}",
                    isUser = false
                )

            } finally {
                setLoading(false)
            }
        }
    }

    // --------------------------------------------------
    // Handle Agent Response
    // --------------------------------------------------

    private fun handleAgentResponse(response: org.json.JSONObject) {

        when (response.optString("type")) {

            "confirmation_required" -> {

                isAwaitingConfirmation = true

                when (response.optString("action")) {

                    "create_group" -> {

                        val group = response.optJSONObject("group")

                        if (group == null) {
                            isAwaitingConfirmation = false
                            addMessage(
                                "I couldn't prepare the group confirmation.",
                                isUser = false
                            )
                            return
                        }

                        addMessage(
                            "Please review this group before I create it.",
                            isUser = false
                        )

                        addGroupConfirmationCard(group)
                    }

                    "add_expense", "" -> {

                        val expense = response.optJSONObject("expense")

                        if (expense == null) {
                            isAwaitingConfirmation = false
                            addMessage(
                                "I couldn't prepare the expense confirmation.",
                                isUser = false
                            )
                            return
                        }

                        addMessage(
                            "Please review this expense before I save it.",
                            isUser = false
                        )

                        addConfirmationCard(expense)
                    }

                    else -> {
                        isAwaitingConfirmation = false
                        addMessage(
                            "I received an unsupported confirmation request.",
                            isUser = false
                        )
                    }
                }
            }

            "message" -> {
                val reply = response.optString("reply")

                addMessage(
                    reply.ifBlank { "I received an empty response." },
                    isUser = false
                )
            }

            else -> {
                addMessage(
                    response.optString(
                        "error",
                        "I couldn't process that request."
                    ),
                    isUser = false
                )
            }
        }

        scrollToBottom()
    }

    // --------------------------------------------------
    // Expense Confirmation Card
    // --------------------------------------------------

    private fun addConfirmationCard(expense: org.json.JSONObject) {

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(16), dp(16), dp(16))
            background = roundedDrawable(
                Color.rgb(232, 244, 237),
                18
            )
            elevation = dp(3).toFloat()
        }

        card.addView(
            TextView(this).apply {
                text = "Confirm New Expense"
                textSize = 17f
                setTextColor(darkGreen)
                setTypeface(null, Typeface.BOLD)
            }
        )

        val details = listOf(
            "Title" to expense.optString("title"),
            "Category" to expense.optString("category"),
            "Amount" to "${expense.optString("amount")} EGP",
            "Date" to expense.optString("date"),
            "Paid by" to expense.optString("paidBy"),
            "Split among" to expense.optJSONArray("splitAmong")
                ?.let { array ->
                    (0 until array.length()).joinToString(", ") {
                        array.optString(it)
                    }
                }.orEmpty()
        )

        details.forEach { (label, value) ->

            card.addView(
                TextView(this).apply {
                    text = "$label: $value"
                    textSize = 14f
                    setTextColor(textColor)
                    setPadding(0, dp(8), 0, 0)
                }
            )
        }

        val buttonsRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            setPadding(0, dp(18), 0, 0)
        }

        val cancelButton = Button(this).apply {
            text = "Cancel"
            isAllCaps = false
            textSize = 13f
            setTextColor(darkGreen)
            background = roundedDrawable(Color.WHITE, 12)
        }

        val confirmButton = Button(this).apply {
            text = "Confirm Expense"
            isAllCaps = false
            textSize = 13f
            setTextColor(Color.WHITE)
            background = roundedDrawable(green, 12)
        }

        buttonsRow.addView(
            cancelButton,
            LinearLayout.LayoutParams(0, dp(48), 1f).apply {
                marginEnd = dp(8)
            }
        )

        buttonsRow.addView(
            confirmButton,
            LinearLayout.LayoutParams(0, dp(48), 1.4f)
        )

        card.addView(buttonsRow)

        addAssistantCardToChat(card)

        confirmButton.setOnClickListener {

            if (isSending || !isAwaitingConfirmation) return@setOnClickListener

            confirmButton.isEnabled = false
            cancelButton.isEnabled = false

            confirmPendingExpense()
        }

        cancelButton.setOnClickListener {

            if (isSending || !isAwaitingConfirmation) return@setOnClickListener

            confirmButton.isEnabled = false
            cancelButton.isEnabled = false

            cancelPendingExpense()
        }

        scrollToBottom()
    }

    // --------------------------------------------------
    // Group Confirmation Card
    // --------------------------------------------------

    private fun addGroupConfirmationCard(group: org.json.JSONObject) {

        val membersArray = group.optJSONArray("members")

        val members = membersArray?.let { array ->
            (0 until array.length())
                .map { array.optString(it) }
                .filter { it.isNotBlank() }
        }.orEmpty()

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(16), dp(16), dp(16))
            background = roundedDrawable(
                Color.rgb(232, 244, 237),
                18
            )
            elevation = dp(3).toFloat()
        }

        card.addView(
            TextView(this).apply {
                text = "Confirm New Group"
                textSize = 17f
                setTextColor(darkGreen)
                setTypeface(null, Typeface.BOLD)
            }
        )

        val details = listOf(
            "Group name" to group.optString("groupName"),
            "Members" to if (members.isEmpty()) {
                "No members added"
            } else {
                members.joinToString(", ")
            }
        )

        details.forEach { (label, value) ->

            card.addView(
                TextView(this).apply {
                    text = "$label: $value"
                    textSize = 14f
                    setTextColor(textColor)
                    setPadding(0, dp(8), 0, 0)
                }
            )
        }

        val buttonsRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            setPadding(0, dp(18), 0, 0)
        }

        val cancelButton = Button(this).apply {
            text = "Cancel"
            isAllCaps = false
            textSize = 13f
            setTextColor(darkGreen)
            background = roundedDrawable(Color.WHITE, 12)
        }

        val confirmButton = Button(this).apply {
            text = "Confirm Group"
            isAllCaps = false
            textSize = 13f
            setTextColor(Color.WHITE)
            background = roundedDrawable(green, 12)
        }

        buttonsRow.addView(
            cancelButton,
            LinearLayout.LayoutParams(0, dp(48), 1f).apply {
                marginEnd = dp(8)
            }
        )

        buttonsRow.addView(
            confirmButton,
            LinearLayout.LayoutParams(0, dp(48), 1.4f)
        )

        card.addView(buttonsRow)

        addAssistantCardToChat(card)

        confirmButton.setOnClickListener {

            if (isSending || !isAwaitingConfirmation) {
                return@setOnClickListener
            }

            confirmButton.isEnabled = false
            cancelButton.isEnabled = false

            confirmPendingGroup()
        }

        cancelButton.setOnClickListener {

            if (isSending || !isAwaitingConfirmation) {
                return@setOnClickListener
            }

            confirmButton.isEnabled = false
            cancelButton.isEnabled = false

            cancelPendingGroup()
        }

        scrollToBottom()
    }

    // --------------------------------------------------
    // Add Confirmation Card To Chat
    // --------------------------------------------------

    private fun addAssistantCardToChat(card: View) {

        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.START
            setPadding(0, dp(7), 0, dp(7))
        }

        val avatar = TextView(this).apply {
            text = "✦"
            textSize = 17f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            background = roundedDrawable(green, 16)
        }

        row.addView(
            avatar,
            LinearLayout.LayoutParams(dp(32), dp(32)).apply {
                marginEnd = dp(8)
                topMargin = dp(3)
            }
        )

        row.addView(
            card,
            LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f
            )
        )

        messagesContainer.addView(
            row,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )
    }

    // --------------------------------------------------
    // Confirm / Cancel Group
    // --------------------------------------------------

    private fun confirmPendingGroup() {

        setLoading(true)

        lifecycleScope.launch {
            try {

                val response = agentRepository.confirmPendingGroup()
                isAwaitingConfirmation = false

                when (response.optString("type")) {

                    "message" -> {
                        addMessage(
                            response.optString("reply").ifBlank {
                                "Group created successfully."
                            },
                            isUser = false
                        )
                    }

                    "error" -> {
                        addMessage(
                            "The group could not be created: " +
                                    response.optString("error", "Unknown error"),
                            isUser = false
                        )
                    }

                    else -> {
                        addMessage(
                            "The group creation operation finished. " +
                                    "Please check your groups.",
                            isUser = false
                        )
                    }
                }

            } catch (error: Exception) {

                isAwaitingConfirmation = false

                addMessage(
                    "An unexpected error occurred: ${error.message}. " +
                            "Please check your groups before retrying.",
                    isUser = false
                )

            } finally {
                setLoading(false)
            }
        }
    }

    private fun cancelPendingGroup() {

        setLoading(true)

        lifecycleScope.launch {
            try {

                val response = agentRepository.cancelPendingGroup()
                isAwaitingConfirmation = false

                if (response.optString("type") == "message") {

                    addMessage(
                        response.optString("reply").ifBlank {
                            "Group creation cancelled. Nothing was saved."
                        },
                        isUser = false
                    )

                } else {

                    addMessage(
                        "Group creation cancelled. Nothing was saved.",
                        isUser = false
                    )
                }

            } catch (error: Exception) {

                addMessage(
                    "Could not cancel group creation: ${error.message}",
                    isUser = false
                )

            } finally {
                isAwaitingConfirmation = false
                setLoading(false)
            }
        }
    }

    // --------------------------------------------------
    // Confirm / Cancel Expense
    // --------------------------------------------------

    private fun confirmPendingExpense() {

        setLoading(true)

        lifecycleScope.launch {
            try {

                val response = agentRepository.confirmPendingExpense()
                isAwaitingConfirmation = false

                when (response.optString("type")) {

                    "message" -> {
                        addMessage(
                            response.optString("reply"),
                            isUser = false
                        )
                    }

                    "error" -> {
                        addMessage(
                            "The expense could not be saved: " +
                                    response.optString(
                                        "error",
                                        "Unknown error"
                                    ),
                            isUser = false
                        )
                    }

                    else -> {
                        addMessage(
                            "The expense operation finished. " +
                                    "Please check your transactions.",
                            isUser = false
                        )
                    }
                }

            } catch (error: Exception) {

                isAwaitingConfirmation = false

                addMessage(
                    "An unexpected error occurred: ${error.message}. " +
                            "Please check your transactions before retrying.",
                    isUser = false
                )

            } finally {
                setLoading(false)
            }
        }
    }

    private fun cancelPendingExpense() {

        setLoading(true)

        lifecycleScope.launch {
            try {

                val response = agentRepository.cancelPendingExpense()
                isAwaitingConfirmation = false

                if (response.optString("type") == "message") {

                    addMessage(
                        response.optString("reply"),
                        isUser = false
                    )

                } else {

                    addMessage(
                        "Expense cancelled. Nothing was saved.",
                        isUser = false
                    )
                }

            } catch (error: Exception) {

                addMessage(
                    "Could not cancel the expense: ${error.message}",
                    isUser = false
                )

            } finally {
                isAwaitingConfirmation = false
                setLoading(false)
            }
        }
    }

    // --------------------------------------------------
    // Loading State
    // --------------------------------------------------

    private fun setLoading(loading: Boolean) {

        isSending = loading

        btnSend.isEnabled = !loading && !isAwaitingConfirmation
        btnSend.alpha = if (loading) 0.55f else 1f

        btnClearChat.isEnabled = !loading && !isAwaitingConfirmation
        btnClearChat.alpha =
            if (loading || isAwaitingConfirmation) 0.55f else 1f

        tvTyping.visibility =
            if (loading) View.VISIBLE else View.GONE

        etMessage.isEnabled = !loading && !isAwaitingConfirmation

        scrollToBottom()
    }

    // --------------------------------------------------
    // Add Message
    // --------------------------------------------------

    private fun addMessage(message: String, isUser: Boolean) {

        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = if (isUser) Gravity.END else Gravity.START
            setPadding(0, dp(7), 0, dp(7))
        }

        if (!isUser) {

            val avatar = TextView(this).apply {
                text = "✦"
                textSize = 17f
                gravity = Gravity.CENTER
                setTextColor(Color.WHITE)
                background = roundedDrawable(green, 16)
                elevation = dp(2).toFloat()
            }

            row.addView(
                avatar,
                LinearLayout.LayoutParams(dp(32), dp(32)).apply {
                    marginEnd = dp(8)
                    topMargin = dp(3)
                }
            )
        }

        val content = if (isUser) {
            createTextBubble(message, true)
        } else {
            createAssistantContent(message)
        }

        val contentParams = if (isUser) {

            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                marginStart = dp(48)
            }

        } else {

            LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f
            ).apply {
                marginEnd = dp(4)
            }
        }

        row.addView(content, contentParams)

        messagesContainer.addView(
            row,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        scrollToBottom()
    }

    private fun createTextBubble(
        message: String,
        isUser: Boolean
    ): View {

        return TextView(this).apply {

            text = if (isUser) message else formatMessage(message)

            textSize = 14f

            setTextColor(
                if (isUser) Color.WHITE else textColor
            )

            setPadding(dp(15), dp(12), dp(15), dp(12))

            background = roundedDrawable(
                if (isUser) green else cardColor,
                18
            )

            elevation = if (isUser) 0f else dp(2).toFloat()

            maxWidth =
                (resources.displayMetrics.widthPixels * 0.78f).toInt()

            setLineSpacing(dp(4).toFloat(), 1.04f)
            includeFontPadding = true
            gravity = Gravity.START
        }
    }

    // --------------------------------------------------
    // Assistant Content
    // --------------------------------------------------

    private fun createAssistantContent(message: String): View {

        val transactionResult = parseTransactions(message)

        if (transactionResult.second.isNotEmpty()) {
            return createTransactionMessage(
                transactionResult.first,
                transactionResult.second,
                transactionResult.third
            )
        }

        return createTextBubble(message, false)
    }

    // --------------------------------------------------
    // Parse Transactions
    // --------------------------------------------------

    private fun parseTransactions(
        message: String
    ): Triple<String, List<TransactionCardData>, String> {

        val numberedPattern = Regex(
            "(?m)^\\s*\\d+[.)]\\s*"
        )

        val matches = numberedPattern.findAll(message).toList()

        if (matches.isEmpty()) {
            return Triple(message, emptyList(), "")
        }

        val transactions = mutableListOf<TransactionCardData>()

        val prefix =
            message.substring(0, matches.first().range.first).trim()

        var suffix = ""

        for (index in matches.indices) {

            val start = matches[index].range.last + 1

            val end = if (index < matches.lastIndex) {
                matches[index + 1].range.first
            } else {
                message.length
            }

            val block = message.substring(start, end).trim()

            val lines = block.lines()
                .map { it.trim() }
                .filter { it.isNotBlank() }

            if (lines.isEmpty()) continue

            val title = lines.first()
                .replace(Regex("\\*\\*"), "")
                .trim()

            val category = extractField(block, "Category")
            val amount = extractField(block, "Amount")
            val date = extractField(block, "Date")
            val paidBy = extractField(block, "Paid by")

            if (
                title.isNotBlank() &&
                category.isNotBlank() &&
                amount.isNotBlank()
            ) {

                transactions.add(
                    TransactionCardData(
                        title = title,
                        category = category,
                        amount = amount,
                        date = date,
                        paidBy = paidBy
                    )
                )
            }

            if (index == matches.lastIndex) {

                val remainingLines = lines.drop(1).filterNot {
                    it.startsWith("- Category:", true) ||
                            it.startsWith("- Amount:", true) ||
                            it.startsWith("- Date:", true) ||
                            it.startsWith("- Paid by:", true)
                }

                suffix = remainingLines.joinToString("\n").trim()
            }
        }

        if (transactions.isEmpty()) {
            return Triple(message, emptyList(), "")
        }

        return Triple(prefix, transactions, suffix)
    }

    private fun extractField(
        block: String,
        fieldName: String
    ): String {

        val pattern = Regex(
            "(?im)^\\s*[-•]\\s*${Regex.escape(fieldName)}:\\s*(.+)$"
        )

        return pattern.find(block)
            ?.groupValues
            ?.getOrNull(1)
            ?.trim()
            .orEmpty()
    }

    // --------------------------------------------------
    // Transaction Message
    // --------------------------------------------------

    private fun createTransactionMessage(
        introduction: String,
        transactions: List<TransactionCardData>,
        summary: String
    ): View {

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(13), dp(13), dp(13), dp(13))
            background = roundedDrawable(Color.WHITE, 19)
            elevation = dp(2).toFloat()
        }

        if (introduction.isNotBlank()) {

            container.addView(
                TextView(this).apply {
                    text = formatMessage(introduction)
                    textSize = 14f
                    setTextColor(textColor)
                    setLineSpacing(dp(3).toFloat(), 1.05f)
                }
            )
        }

        transactions.forEachIndexed { index, transaction ->

            val card = createTransactionCard(transaction)

            val params = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                topMargin = dp(
                    if (index == 0 && introduction.isBlank()) 0 else 10
                )
            }

            container.addView(card, params)
        }

        if (summary.isNotBlank()) {

            val summaryView = TextView(this).apply {
                text = formatMessage(summary)
                textSize = 13f
                setTextColor(textColor)
                setLineSpacing(dp(3).toFloat(), 1.05f)
                setPadding(0, dp(13), 0, 0)
            }

            container.addView(summaryView)
        }

        return container
    }

    // --------------------------------------------------
    // Transaction Card
    // --------------------------------------------------

    private fun createTransactionCard(
        transaction: TransactionCardData
    ): View {

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(10), dp(10), dp(10), dp(10))

            background = roundedDrawable(
                Color.rgb(247, 250, 248),
                15
            )
        }

        val icon = TextView(this).apply {
            text = categoryIcon(transaction.category)
            textSize = 19f
            gravity = Gravity.CENTER
            setTextColor(green)

            background = roundedDrawable(
                Color.rgb(224, 241, 231),
                50
            )
        }

        card.addView(
            icon,
            LinearLayout.LayoutParams(dp(39), dp(39)).apply {
                marginEnd = dp(10)
            }
        )

        val details = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
        }

        details.addView(
            TextView(this).apply {
                text = transaction.title
                textSize = 14f
                setTextColor(textColor)
                setTypeface(null, Typeface.BOLD)
                setLineSpacing(dp(2).toFloat(), 1.02f)
            }
        )

        details.addView(
            TextView(this).apply {
                text = transaction.category
                textSize = 12f
                setTextColor(mutedColor)
                setPadding(0, dp(2), 0, 0)
            }
        )

        if (transaction.date.isNotBlank()) {

            details.addView(
                TextView(this).apply {
                    text = "▦  ${transaction.date}"
                    textSize = 11f
                    setTextColor(mutedColor)
                    setPadding(0, dp(4), 0, 0)
                }
            )
        }

        if (transaction.paidBy.isNotBlank()) {

            details.addView(
                TextView(this).apply {
                    text = "Paid by ${transaction.paidBy}"
                    textSize = 11f
                    setTextColor(mutedColor)
                    setPadding(0, dp(3), 0, 0)
                }
            )
        }

        card.addView(
            details,
            LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f
            )
        )

        card.addView(
            TextView(this).apply {
                text = transaction.amount
                textSize = 14f
                setTextColor(darkGreen)
                setTypeface(null, Typeface.BOLD)
                gravity = Gravity.END
            }
        )

        return card
    }

    // --------------------------------------------------
    // Category Icon
    // --------------------------------------------------

    private fun categoryIcon(category: String): String {

        return when {
            category.contains("transport", true) -> "🚗"
            category.contains("food", true) -> "🍴"
            category.contains("dining", true) -> "🍴"
            category.contains("shopping", true) -> "▣"
            category.contains("housing", true) -> "⌂"
            category.contains("health", true) -> "✚"
            category.contains("education", true) -> "▤"
            category.contains("entertainment", true) -> "♫"
            else -> "◈"
        }
    }

    // --------------------------------------------------
    // Format Message
    // --------------------------------------------------

    private fun formatMessage(message: String): CharSequence {

        val formatted = message
            .replace(Regex("(?m)^\\s*-\\s+"), "   • ")
            .replace(Regex("(?m)^\\s*\\*\\s+"), "   • ")

        val result = SpannableStringBuilder()
        val boldPattern = Regex("\\*\\*(.+?)\\*\\*")

        var lastIndex = 0

        boldPattern.findAll(formatted).forEach { match ->

            result.append(
                formatted.substring(lastIndex, match.range.first)
            )

            val start = result.length
            result.append(match.groupValues[1])
            val end = result.length

            result.setSpan(
                StyleSpan(Typeface.BOLD),
                start,
                end,
                Spanned.SPAN_EXCLUSIVE_EXCLUSIVE
            )

            lastIndex = match.range.last + 1
        }

        result.append(formatted.substring(lastIndex))

        return result
    }

    // --------------------------------------------------
    // UI Helpers
    // --------------------------------------------------

    private fun roundedDrawable(
        color: Int,
        radiusDp: Int
    ): GradientDrawable {

        return GradientDrawable().apply {
            setColor(color)
            cornerRadius = dp(radiusDp).toFloat()
        }
    }

    private fun scrollToBottom() {

        chatScroll.post {
            chatScroll.fullScroll(ScrollView.FOCUS_DOWN)
        }
    }

    private fun dp(value: Int): Int {
        return (value * resources.displayMetrics.density).toInt()
    }
}