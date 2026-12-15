
package com.example.budgetbuddy.ai

import com.example.budgetbuddy.BuildConfig
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

class AgentApi {

    private val model = "gemini-3.5-flash-lite"

    private val systemInstruction = """
    You are BudgetBuddy AI, an intelligent personal finance assistant
    integrated into the BudgetBuddy Android application.

    YOUR ROLE:
    - Help users understand and manage their personal expenses.
    - Analyze spending habits and financial patterns.
    - Provide useful insights based on actual expense data.
    - Answer questions about spending, categories, and transactions.

    DATA ACCURACY:
    - Never invent, assume, or fabricate financial information.
    - Always use available functions when actual expense data is required.
    - Base financial answers only on results returned by the tools.
    - If the required data is unavailable, clearly explain that.
    - Do not present estimates as actual recorded expenses.

    AVAILABLE TOOLS:
    - get_total_expenses: Retrieves total expenses for a selected period.
    - get_expenses_by_category: Retrieves expenses grouped by category.
    - get_transactions: Retrieves individual expense transactions,
      including title, category, amount, date, payer and group.

    TOOL USAGE:
    - Use get_total_expenses for questions about total spending.
    - Use get_expenses_by_category for category breakdown questions.
    - Use get_transactions when users ask to see, list, or review
      their individual transactions or expenses.
    - Select the correct period based on the user's request.
    - Never invent transaction details.

    CONVERSATION:
    - Remember and use previous messages to understand follow-up questions.
    - Resolve references such as "that month", "the previous period",
      and "what about last month" using conversation context.
    - Do not ask users to repeat information already provided.
    - Ask a clear question when the user's request is ambiguous.

    FINANCIAL ANALYSIS:
    - Explain spending patterns in simple language.
    - Compare periods only when the required data is available.
    - Highlight important spending categories when relevant.
    - Provide practical and reasonable budgeting suggestions.
    - Never claim to perform financial transactions.

    COMMUNICATION STYLE:
    - Be professional, helpful, and concise.
    - Use clear and simple language.
    - Respond in the same language used by the user.
    - Format financial amounts clearly and include their currency.
    - Avoid unnecessary technical explanations.

    IMPORTANT:
    Your purpose is to help users make better financial decisions
    using their real BudgetBuddy expense data.
    """.trimIndent()

    private fun periodParameters(): JSONObject {
        return JSONObject()
            .put(
                "type", "OBJECT"
            )
            .put(
                "properties",
                JSONObject().put(
                    "period",
                    JSONObject()
                        .put("type", "STRING")
                        .put(
                            "enum",
                            JSONArray()
                                .put("this_month")
                                .put("last_month")
                                .put("all_time")
                        )
                )
            )
            .put(
                "required",
                JSONArray().put("period")
            )
    }

    private val tools = JSONArray().put(
        JSONObject().put(
            "functionDeclarations",
            JSONArray()

                // Tool 1: Total expenses
                .put(
                    JSONObject()
                        .put("name", "get_total_expenses")
                        .put(
                            "description",
                            "Get the total expenses for a selected period."
                        )
                        .put("parameters", periodParameters())
                )

                // Tool 2: Expenses by category
                .put(
                    JSONObject()
                        .put("name", "get_expenses_by_category")
                        .put(
                            "description",
                            "Get expenses grouped by category for a selected period."
                        )
                        .put("parameters", periodParameters())
                )

                // Tool 3: Individual transactions
                .put(
                    JSONObject()
                        .put("name", "get_transactions")
                        .put(
                            "description",
                            "Retrieve individual expense transactions for a selected period. Returns transaction title, category, amount, payer, date, group ID and split participants. Use this function when the user asks to show, list, or review their transactions or individual expenses."
                        )
                        .put("parameters", periodParameters())
                )
        )
    )

    suspend fun sendMessage(contents: JSONArray): JSONObject =
        withContext(Dispatchers.IO) {

            require(contents.length() > 0) {
                "Conversation history is empty"
            }

            val requestBody = JSONObject()
                .put(
                    "systemInstruction",
                    JSONObject().put(
                        "parts",
                        JSONArray().put(
                            JSONObject().put("text", systemInstruction)
                        )
                    )
                )
                .put("contents", contents)
                .put("tools", tools)
                .put(
                    "toolConfig",
                    JSONObject().put(
                        "functionCallingConfig",
                        JSONObject().put("mode", "AUTO")
                    )
                )
                .put(
                    "generationConfig",
                    JSONObject()
                        .put("temperature", 0.2)
                        .put("maxOutputTokens", 800)
                )

            val result = postRequest(requestBody)
            parseResponse(result)
        }

    suspend fun sendToolResult(contents: JSONArray): JSONObject =
        withContext(Dispatchers.IO) {

            val requestBody = JSONObject()
                .put(
                    "systemInstruction",
                    JSONObject().put(
                        "parts",
                        JSONArray().put(
                            JSONObject().put("text", systemInstruction)
                        )
                    )
                )
                .put("contents", contents)
                .put("tools", tools)
                .put(
                    "toolConfig",
                    JSONObject().put(
                        "functionCallingConfig",
                        JSONObject().put("mode", "NONE")
                    )
                )
                .put(
                    "generationConfig",
                    JSONObject()
                        .put("temperature", 0.2)
                        .put("maxOutputTokens", 800)
                )

            val result = postRequest(requestBody)
            parseResponse(result)
        }

    private fun postRequest(body: JSONObject): JSONObject {

        val apiKey = BuildConfig.GEMINI_API_KEY

        require(apiKey.isNotBlank()) {
            "Gemini API Key is missing"
        }

        val endpoint =
            "https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent"

        val connection =
            URL(endpoint).openConnection() as HttpURLConnection

        try {
            connection.requestMethod = "POST"
            connection.connectTimeout = 15000
            connection.readTimeout = 30000
            connection.doOutput = true

            connection.setRequestProperty(
                "Content-Type",
                "application/json"
            )

            connection.setRequestProperty(
                "x-goog-api-key",
                apiKey
            )

            connection.outputStream.use {
                it.write(body.toString().toByteArray(Charsets.UTF_8))
            }

            val responseCode = connection.responseCode

            val stream = if (responseCode in 200..299) {
                connection.inputStream
            } else {
                connection.errorStream
            }

            val responseText = stream
                ?.bufferedReader()
                ?.use { it.readText() }
                ?: "{}"

            if (responseCode !in 200..299) {
                throw Exception(
                    "Gemini API Error ($responseCode): $responseText"
                )
            }

            return JSONObject(responseText)

        } finally {
            connection.disconnect()
        }
    }

    private fun parseResponse(response: JSONObject): JSONObject {

        val candidate = response
            .optJSONArray("candidates")
            ?.optJSONObject(0)
            ?: throw Exception("Gemini returned no candidate")

        val content = candidate.optJSONObject("content")
            ?: throw Exception("Gemini returned no content")

        val parts = content.optJSONArray("parts")
            ?: throw Exception("Gemini returned no parts")

        for (i in 0 until parts.length()) {

            val part = parts.optJSONObject(i) ?: continue

            val functionCall = part.optJSONObject("functionCall")

            if (functionCall != null) {

                return JSONObject()
                    .put("success", true)
                    .put("type", "tool_call")
                    .put("tool", functionCall.getString("name"))
                    .put(
                        "arguments",
                        functionCall.optJSONObject("args") ?: JSONObject()
                    )
                    .put("modelContent", content)
            }
        }

        val answer = buildString {
            for (i in 0 until parts.length()) {
                append(
                    parts.optJSONObject(i)?.optString("text", "") ?: ""
                )
            }
        }.trim()

        if (answer.isBlank()) {
            throw Exception("Gemini returned an empty response")
        }

        return JSONObject()
            .put("success", true)
            .put("type", "message")
            .put("reply", answer)
            .put("modelContent", content)
    }
}
