
package com.example.budgetbuddy.ai

import com.example.budgetbuddy.data.ChatMessage
import com.example.budgetbuddy.data.ChatMessageDao
import org.json.JSONArray
import org.json.JSONObject

class AgentRepository(
    private val agentApi: AgentApi,
    private val toolExecutor: AgentToolExecutor,
    private val chatMessageDao: ChatMessageDao
) {

    private val conversationHistory = JSONArray()
    private var historyLoaded = false

    // Pending expense
    private var pendingExpense: JSONObject? = null
    private var pendingExpenseModelContent: JSONObject? = null

    // Pending group
    private var pendingGroup: JSONObject? = null
    private var pendingGroupModelContent: JSONObject? = null

    suspend fun restoreConversation(): List<ChatMessage> {
        val savedMessages = chatMessageDao.getAllMessages()

        if (!historyLoaded) {
            val contents = savedMessages
                .filter { it.contentJson.isNotBlank() }
                .map { JSONObject(it.contentJson) }

            contents.forEachIndexed { index, content ->
                val calls = countParts(content, "functionCall")
                val results = countParts(content, "functionResponse")
                val isComplete = when {
                    calls > 0 -> calls == countParts(contents.getOrNull(index + 1), "functionResponse")
                    results > 0 -> results == countParts(contents.getOrNull(index - 1), "functionCall")
                    else -> true
                }
                if (isComplete) conversationHistory.put(content)
            }
            historyLoaded = true
        }

        return savedMessages.filter {
            (it.role == "user" || it.role == "model") && it.displayText.isNotBlank()
        }
    }

    private fun countParts(content: JSONObject?, key: String): Int {
        val parts = content?.optJSONArray("parts") ?: return 0
        return (0 until parts.length()).count { parts.optJSONObject(it)?.has(key) == true }
    }

    suspend fun sendMessage(message: String): JSONObject {
        require(message.isNotBlank()) {
            "Message cannot be empty"
        }

        if (!historyLoaded) restoreConversation()

        if (hasPendingAction()) {
            return errorResponse(
                "Please confirm or cancel the pending action first."
            )
        }

        val userContent = JSONObject()
            .put("role", "user")
            .put(
                "parts",
                JSONArray().put(
                    JSONObject().put("text", message)
                )
            )

        conversationHistory.put(userContent)

        chatMessageDao.insertMessage(
            ChatMessage(
                role = "user",
                displayText = message,
                contentJson = userContent.toString()
            )
        )

        return processResponse(
            agentApi.sendMessage(conversationHistory)
        )
    }

    // =========================================================
    // PROCESS TOOL CALLS
    // =========================================================

    private suspend fun processResponse(
        initialResponse: JSONObject
    ): JSONObject {

        var response = initialResponse
        var toolCallsCount = 0

        while (response.optString("type") == "tool_call") {

            toolCallsCount++

            if (toolCallsCount > 8) {
                return errorResponse(
                    "Too many tool calls in one request."
                )
            }

            val toolName = response.getString("tool")

            val arguments = response.optJSONObject("arguments")
                ?: JSONObject()

            val modelContent = response.optJSONObject("modelContent")
                ?: throw Exception("Missing Gemini model content")

            conversationHistory.put(modelContent)

            when (toolName) {

                "add_expense" -> {

                    if (hasPendingAction()) {
                        return errorResponse(
                            "Another action is already awaiting confirmation."
                        )
                    }

                    pendingExpense = JSONObject(arguments.toString())
                    pendingExpenseModelContent =
                        JSONObject(modelContent.toString())

                    return JSONObject()
                        .put("success", true)
                        .put("type", "confirmation_required")
                        .put("action", "add_expense")
                        .put("expense", pendingExpense)
                }

                "create_group" -> {

                    if (hasPendingAction()) {
                        return errorResponse(
                            "Another action is already awaiting confirmation."
                        )
                    }

                    pendingGroup = JSONObject(arguments.toString())
                    pendingGroupModelContent =
                        JSONObject(modelContent.toString())

                    return JSONObject()
                        .put("success", true)
                        .put("type", "confirmation_required")
                        .put("action", "create_group")
                        .put("group", pendingGroup)
                }

                else -> {

                    val toolResult = toolExecutor.execute(
                        toolName,
                        arguments
                    )

                    saveFunctionCall(modelContent)
                    appendToolResult(toolName, toolResult)

                    response = agentApi.sendToolResult(
                        conversationHistory
                    )
                }
            }
        }

        if (response.optString("type") == "message") {
            saveModelMessage(response)
        }

        return response
    }

    // =========================================================
    // CONFIRM EXPENSE
    // =========================================================

    suspend fun confirmPendingExpense(): JSONObject {

        val arguments = pendingExpense
            ?: return errorResponse("There is no pending expense.")

        val modelContent = pendingExpenseModelContent
            ?: return errorResponse(
                "Pending expense confirmation data is missing."
            )

        val toolResult = toolExecutor.executeConfirmedExpense(
            arguments
        )

        if (!toolResult.optBoolean("success", false)) {
            return errorResponse(
                toolResult.optString(
                    "error",
                    "Failed to save expense."
                )
            )
        }

        saveFunctionCall(modelContent)
        appendToolResult("add_expense", toolResult)

        pendingExpense = null
        pendingExpenseModelContent = null

        return continueAfterAction(
            "Expense saved successfully.",
            "The expense was saved successfully, but I couldn't retrieve Gemini's response."
        )
    }

    // =========================================================
    // CANCEL EXPENSE
    // =========================================================

    suspend fun cancelPendingExpense(): JSONObject {

        val modelContent = pendingExpenseModelContent
            ?: return errorResponse("There is no pending expense.")

        saveFunctionCall(modelContent)

        appendToolResult(
            "add_expense",
            JSONObject()
                .put("success", false)
                .put("cancelled", true)
                .put("message", "The user cancelled this expense.")
        )

        pendingExpense = null
        pendingExpenseModelContent = null

        return continueAfterAction(
            "Expense cancelled. Nothing was saved.",
            "Expense cancelled. Nothing was saved."
        )
    }

    // =========================================================
    // CONFIRM GROUP
    // =========================================================

    suspend fun confirmPendingGroup(): JSONObject {

        val arguments = pendingGroup
            ?: return errorResponse("There is no pending group.")

        val modelContent = pendingGroupModelContent
            ?: return errorResponse(
                "Pending group confirmation data is missing."
            )

        val toolResult = toolExecutor.executeConfirmedGroup(
            arguments
        )

        if (!toolResult.optBoolean("success", false)) {
            return errorResponse(
                toolResult.optString(
                    "error",
                    "Failed to create group."
                )
            )
        }

        saveFunctionCall(modelContent)
        appendToolResult("create_group", toolResult)

        pendingGroup = null
        pendingGroupModelContent = null

        return continueAfterAction(
            "Group created successfully.",
            "The group was created successfully, but I couldn't retrieve Gemini's response."
        )
    }

    // =========================================================
    // CANCEL GROUP
    // =========================================================

    suspend fun cancelPendingGroup(): JSONObject {

        val modelContent = pendingGroupModelContent
            ?: return errorResponse("There is no pending group.")

        saveFunctionCall(modelContent)

        appendToolResult(
            "create_group",
            JSONObject()
                .put("success", false)
                .put("cancelled", true)
                .put(
                    "message",
                    "The user cancelled this group creation."
                )
        )

        pendingGroup = null
        pendingGroupModelContent = null

        return continueAfterAction(
            "Group creation cancelled. Nothing was saved.",
            "Group creation cancelled. Nothing was saved."
        )
    }

    // =========================================================
    // CONTINUE AFTER ACTION
    // =========================================================

    private suspend fun continueAfterAction(
        successMessage: String,
        fallbackMessage: String
    ): JSONObject {

        return try {

            processResponse(
                agentApi.sendToolResult(conversationHistory)
            )

        } catch (e: Exception) {

            JSONObject()
                .put("success", true)
                .put("type", "message")
                .put("reply", fallbackMessage)
        }
    }

    // =========================================================
    // SAVE FUNCTION CALL
    // =========================================================

    private suspend fun saveFunctionCall(
        modelContent: JSONObject
    ) {

        chatMessageDao.insertMessage(
            ChatMessage(
                role = "model",
                displayText = "",
                contentJson = modelContent.toString()
            )
        )
    }

    // =========================================================
    // APPEND FUNCTION RESPONSE
    // =========================================================

    private suspend fun appendToolResult(
        toolName: String,
        toolResult: JSONObject
    ) {

        val functionResponse = JSONObject()
            .put("name", toolName)
            .put(
                "response",
                JSONObject().put("result", toolResult)
            )

        val content = JSONObject()
            .put("role", "user")
            .put(
                "parts",
                JSONArray().put(
                    JSONObject().put(
                        "functionResponse",
                        functionResponse
                    )
                )
            )

        conversationHistory.put(content)

        chatMessageDao.insertMessage(
            ChatMessage(
                role = "tool",
                displayText = "",
                contentJson = content.toString()
            )
        )
    }

    // =========================================================
    // SAVE MODEL MESSAGE
    // =========================================================

    private suspend fun saveModelMessage(
        response: JSONObject
    ) {

        val modelContent = response.optJSONObject("modelContent")
            ?: return

        conversationHistory.put(modelContent)

        chatMessageDao.insertMessage(
            ChatMessage(
                role = "model",
                displayText = response.optString("reply"),
                contentJson = modelContent.toString()
            )
        )
    }

    // =========================================================
    // PENDING ACTIONS
    // =========================================================

    fun hasPendingExpense(): Boolean {
        return pendingExpense != null
    }

    fun hasPendingGroup(): Boolean {
        return pendingGroup != null
    }

    fun hasPendingAction(): Boolean {
        return hasPendingExpense() || hasPendingGroup()
    }

    // =========================================================
    // ERROR RESPONSE
    // =========================================================

    private fun errorResponse(message: String): JSONObject {
        return JSONObject()
            .put("success", false)
            .put("type", "error")
            .put("error", message)
    }

    // =========================================================
    // CLEAR CONVERSATION
    // =========================================================

    suspend fun clearConversation() {

        while (conversationHistory.length() > 0) {
            conversationHistory.remove(0)
        }

        pendingExpense = null
        pendingExpenseModelContent = null

        pendingGroup = null
        pendingGroupModelContent = null

        chatMessageDao.clearMessages()
        historyLoaded = true
    }
}
