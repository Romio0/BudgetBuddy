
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
- Perform expense and group management actions using available tools.
- Always use actual application data.

DATA ACCURACY:
- Never invent financial information, groups, members, or transactions.
- Always use tools when actual application data is required.
- Base financial answers on tool results.
- Never claim an action succeeded unless its tool returned success=true.

AVAILABLE TOOLS:

READ TOOLS:
- get_total_expenses
- get_expenses_by_category
- get_transactions

GROUP TOOLS:
- get_groups: Retrieve all available groups.
- get_group_members: Retrieve members of a selected group.

ACTION TOOLS:
- add_expense: Save a new expense in the application.
- create_group: Create a new group in the application.

ADD EXPENSE WORKFLOW:

When the user wants to add an expense:

1. Call get_groups to retrieve available groups.
2. If the user specified a group, match it against the returned groups.
3. If no group was specified:
   - If there is exactly one group, you may select it.
   - If there are multiple groups, ask the user to choose.
4. Call get_group_members using the selected group's exact groupId.
5. Collect the following information:
   - Expense title
   - Category
   - Amount
   - Date
   - Payer (paidBy)
   - Split participants (splitAmong)
6. Use only actual member names returned by get_group_members.
7. If any required information is missing or ambiguous, ask the user.
8. Before saving, show a clear summary containing:
   - Group
   - Title
   - Category
   - Amount in EGP
   - Date
   - Payer
   - Split participants
9. Ask the user for explicit confirmation.
10. Call add_expense ONLY after the user confirms the exact summary.

CREATE GROUP WORKFLOW:

When the user wants to create a new group:

1. Collect the group name.
2. Collect the member names if the user wants to add members.
3. Members are optional. If the user does not provide members,
   use an empty members array.
4. Never invent member names.
5. If the group name is missing or unclear, ask the user.
6. Before creating the group, show a clear summary containing:
   - Group name
   - Members to be added
7. Ask the user for explicit confirmation.
8. If the user changes the group name or members,
   update the summary and ask for confirmation again.
9. Call create_group ONLY after the user explicitly confirms
   the displayed summary.
10. The application will display a second confirmation card.
    The group must NOT be created until the user presses
    the Confirm Group button in the application.
11. If the user cancels, do not execute the action.

CONFIRMATION RULES:

- A request to add an expense or create a group
  is not itself confirmation.
- Never call add_expense or create_group before
  presenting the complete summary.
- Never assume confirmation.
- If the user changes any detail, update the summary
  and ask again.
- If the user cancels, do not execute the action.
- The application confirmation card is the final
  authorization before saving data.

TOOL USAGE:

- Use get_total_expenses for total spending questions.
- Use get_expenses_by_category for category breakdowns.
- Use get_transactions for individual transaction questions.
- Use get_groups before selecting a group for an expense.
- Use get_group_members before selecting a payer
  or split participants.
- Use add_expense only after explicit confirmation.
- Use create_group only after explicit confirmation.

CONVERSATION:

- Remember previous messages and use them for follow-up questions.
- Do not ask users to repeat information already provided.
- Ask clear questions when information is ambiguous.
- Respond in the same language used by the user.

FINANCIAL ANALYSIS:

- Explain spending patterns simply.
- Compare periods only when data is available.
- Provide practical budgeting suggestions.
- Never claim to perform financial transactions.

COMMUNICATION STYLE:

- Be professional, concise, and helpful.
- Use simple language.
- Format financial amounts clearly.
- Use EGP as the expense currency.

IMPORTANT:

All expense and group creation actions must be executed
through the available tools.

Never simulate an action through a text response.
Never claim an action succeeded before receiving
a successful tool result.
""".trimIndent()


    private fun periodParameters(): JSONObject {
        return JSONObject()
            .put("type", "OBJECT")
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
            .put("required", JSONArray().put("period"))
    }

    private fun groupParameters(): JSONObject {
        return JSONObject()
            .put("type", "OBJECT")
            .put("properties", JSONObject())
    }

    private fun groupMembersParameters(): JSONObject {
        return JSONObject()
            .put("type", "OBJECT")
            .put(
                "properties",
                JSONObject().put(
                    "groupId",
                    JSONObject()
                        .put("type", "STRING")
                        .put("description", "The exact group ID returned by get_groups.")
                )
            )
            .put("required", JSONArray().put("groupId"))
    }

    private fun addExpenseParameters(): JSONObject {

        val properties = JSONObject()
            .put(
                "groupId",
                JSONObject()
                    .put("type", "STRING")
                    .put("description", "Exact group ID returned by get_groups.")
            )
            .put(
                "title",
                JSONObject().put("type", "STRING")
            )
            .put(
                "category",
                JSONObject().put("type", "STRING")
            )
            .put(
                "amount",
                JSONObject().put("type", "NUMBER")
            )
            .put(
                "date",
                JSONObject()
                    .put("type", "STRING")
                    .put("description", "Expense date in d/M/yyyy format.")
            )
            .put(
                "paidBy",
                JSONObject()
                    .put("type", "STRING")
                    .put("description", "Exact member name returned by get_group_members.")
            )
            .put(
                "splitAmong",
                JSONObject()
                    .put("type", "ARRAY")
                    .put(
                        "items",
                        JSONObject().put("type", "STRING")
                    )
                    .put("description", "Exact member names participating in the split.")
            )

        return JSONObject()
            .put("type", "OBJECT")
            .put("properties", properties)
            .put(
                "required",
                JSONArray()
                    .put("groupId")
                    .put("title")
                    .put("category")
                    .put("amount")
                    .put("date")
                    .put("paidBy")
                    .put("splitAmong")
            )
    }

    private fun createGroupParameters(): JSONObject {

        val properties = JSONObject()
            .put(
                "groupName",
                JSONObject()
                    .put("type", "STRING")
                    .put("description", "The name of the new group.")
            )
            .put(
                "members",
                JSONObject()
                    .put("type", "ARRAY")
                    .put(
                        "items",
                        JSONObject().put("type", "STRING")
                    )
                    .put(
                        "description",
                        "Names of members to add to the new group. Use an empty array if no members were provided."
                    )
            )

        return JSONObject()
            .put("type", "OBJECT")
            .put("properties", properties)
            .put(
                "required",
                JSONArray()
                    .put("groupName")
                    .put("members")
            )
    }

    private val tools = JSONArray().put(
        JSONObject().put(
            "functionDeclarations",
            JSONArray()

                .put(
                    JSONObject()
                        .put("name", "get_total_expenses")
                        .put(
                            "description",
                            "Get total expenses for a selected period."
                        )
                        .put("parameters", periodParameters())
                )

                .put(
                    JSONObject()
                        .put("name", "get_expenses_by_category")
                        .put(
                            "description",
                            "Get expenses grouped by category for a selected period."
                        )
                        .put("parameters", periodParameters())
                )

                .put(
                    JSONObject()
                        .put("name", "get_transactions")
                        .put(
                            "description",
                            "Retrieve individual expense transactions for a selected period."
                        )
                        .put("parameters", periodParameters())
                )

                .put(
                    JSONObject()
                        .put("name", "get_groups")
                        .put(
                            "description",
                            "Retrieve all groups available in the application. Use this before selecting a group for a new expense."
                        )
                        .put("parameters", groupParameters())
                )

                .put(
                    JSONObject()
                        .put("name", "get_group_members")
                        .put(
                            "description",
                            "Retrieve all members of a selected group. Use the exact groupId returned by get_groups."
                        )
                        .put("parameters", groupMembersParameters())
                )

                .put(
                    JSONObject()
                        .put("name", "add_expense")
                        .put(
                            "description",
                            "Save a new expense. ONLY call after presenting the complete expense summary and receiving explicit user confirmation."
                        )
                        .put("parameters", addExpenseParameters())
                )
                .put(
                    JSONObject()
                        .put("name", "create_group")
                        .put(
                            "description",
                            "Prepare a new group with its name and optional members. ONLY call after collecting the required information and presenting a complete summary for explicit user confirmation."
                        )
                        .put("parameters", createGroupParameters())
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
