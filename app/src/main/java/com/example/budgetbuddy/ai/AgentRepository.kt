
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

    // Restore previous conversation from Room
    suspend fun restoreConversation(): List<ChatMessage> {

        val savedMessages = chatMessageDao.getAllMessages()

        if (!historyLoaded) {
            for (message in savedMessages) {
                if (message.contentJson.isNotBlank()) {
                    conversationHistory.put(
                        JSONObject(message.contentJson)
                    )
                }
            }

            historyLoaded = true
        }

        return savedMessages.filter {
            it.role == "user" || it.role == "model"
        }
    }

    suspend fun sendMessage(message: String): JSONObject {

        require(message.isNotBlank()) {
            "Message cannot be empty"
        }

        if (!historyLoaded) {
            restoreConversation()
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

        val response = agentApi.sendMessage(conversationHistory)

        return when (response.optString("type")) {

            "message" -> {

                saveModelMessage(response)

                response
            }

            "tool_call" -> {

                executeToolCall(response)
            }

            else -> {
                JSONObject()
                    .put("success", false)
                    .put("error", "Unknown response type")
            }
        }
    }

    private suspend fun executeToolCall(
        response: JSONObject
    ): JSONObject {

        val toolName = response.getString("tool")

        val arguments = response.optJSONObject("arguments")
            ?: JSONObject()

        val modelContent = response.optJSONObject("modelContent")
            ?: throw Exception("Missing Gemini model content")

        // Save Gemini function call
        conversationHistory.put(modelContent)

        chatMessageDao.insertMessage(
            ChatMessage(
                role = "tool",
                displayText = "",
                contentJson = modelContent.toString()
            )
        )

        // Execute tool locally
        val toolResult = toolExecutor.execute(
            toolName,
            arguments
        )

        val functionResponse = JSONObject()
            .put("name", toolName)
            .put(
                "response",
                JSONObject().put("result", toolResult)
            )

        val functionResponseContent = JSONObject()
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

        // Save function response in history
        conversationHistory.put(functionResponseContent)

        chatMessageDao.insertMessage(
            ChatMessage(
                role = "tool",
                displayText = "",
                contentJson = functionResponseContent.toString()
            )
        )

        val finalResponse = agentApi.sendToolResult(
            conversationHistory
        )

        if (finalResponse.optString("type") == "message") {
            saveModelMessage(finalResponse)
        }

        return finalResponse
    }

    private suspend fun saveModelMessage(response: JSONObject) {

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

    suspend fun clearConversation() {

        while (conversationHistory.length() > 0) {
            conversationHistory.remove(0)
        }

        chatMessageDao.clearMessages()
        historyLoaded = true
    }
}

