
package com.example.budgetbuddy.ai

import com.example.budgetbuddy.data.ExpenseRepository
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

class AgentToolExecutor(
    private val repository: ExpenseRepository
) {

    suspend fun execute(
        toolName: String,
        arguments: JSONObject
    ): JSONObject {

        return when (toolName) {

            "get_total_expenses" -> {
                getTotalExpenses(arguments)
            }

            "get_expenses_by_category" -> {
                getExpensesByCategory(arguments)
            }

            "get_transactions" -> {
                getTransactions(arguments)
            }

            else -> {
                JSONObject()
                    .put("success", false)
                    .put("error", "Unknown tool: $toolName")
            }
        }
    }

    private suspend fun getTotalExpenses(
        arguments: JSONObject
    ): JSONObject {

        val period = arguments.optString("period", "all_time")

        val expenses = getFilteredExpenses(period)

        val total = expenses.sumOf { it.amount }

        return JSONObject()
            .put("success", true)
            .put("tool", "get_total_expenses")
            .put("period", period)
            .put("total", total)
            .put("currency", "EGP")
            .put("expensesCount", expenses.size)
    }

    private suspend fun getExpensesByCategory(
        arguments: JSONObject
    ): JSONObject {

        val period = arguments.optString("period", "all_time")

        val expenses = getFilteredExpenses(period)

        val categoryTotals = expenses
            .groupBy { it.category.ifBlank { "Uncategorized" } }
            .mapValues { (_, items) ->
                items.sumOf { it.amount }
            }

        val categories = JSONArray()

        categoryTotals.forEach { (category, total) ->

            categories.put(
                JSONObject()
                    .put("category", category)
                    .put("total", total)
            )
        }

        return JSONObject()
            .put("success", true)
            .put("tool", "get_expenses_by_category")
            .put("period", period)
            .put("currency", "EGP")
            .put("categories", categories)
    }

    // Get individual transactions
    private suspend fun getTransactions(
        arguments: JSONObject
    ): JSONObject {

        val period = arguments.optString("period", "all_time")

        val expenses = getFilteredExpenses(period)

        val transactions = JSONArray()

        expenses.forEach { expense ->

            transactions.put(
                JSONObject()
                    .put("id", expense.id)
                    .put("title", expense.title)
                    .put("category", expense.category)
                    .put("amount", expense.amount)
                    .put("paidBy", expense.paidBy)
                    .put("date", expense.date)
                    .put("groupId", expense.groupId)
                    .put("splitAmong", expense.splitAmong)
            )
        }

        return JSONObject()
            .put("success", true)
            .put("tool", "get_transactions")
            .put("period", period)
            .put("currency", "EGP")
            .put("transactionsCount", transactions.length())
            .put("transactions", transactions)
    }

    private suspend fun getFilteredExpenses(
        period: String
    ) = run {

        val allExpenses = repository.getAllExpenses()

        val now = Calendar.getInstance()

        when (period) {

            "all_time" -> allExpenses

            "this_month" -> {
                allExpenses.filter { expense ->

                    val date = parseExpenseDate(expense.date)
                        ?: return@filter false

                    val calendar = Calendar.getInstance()
                    calendar.time = date

                    calendar.get(Calendar.MONTH) ==
                            now.get(Calendar.MONTH) &&
                            calendar.get(Calendar.YEAR) ==
                            now.get(Calendar.YEAR)
                }
            }

            "last_month" -> {
                val lastMonth = Calendar.getInstance()
                lastMonth.add(Calendar.MONTH, -1)

                allExpenses.filter { expense ->

                    val date = parseExpenseDate(expense.date)
                        ?: return@filter false

                    val calendar = Calendar.getInstance()
                    calendar.time = date

                    calendar.get(Calendar.MONTH) ==
                            lastMonth.get(Calendar.MONTH) &&
                            calendar.get(Calendar.YEAR) ==
                            lastMonth.get(Calendar.YEAR)
                }
            }

            else -> throw IllegalArgumentException(
                "Unsupported period: $period"
            )
        }
    }

    private fun parseExpenseDate(value: String): Date? {

        val formats = listOf(
            "dd/MM/yyyy",
            "d/M/yyyy",
            "MMMM d, yyyy"
        )

        for (pattern in formats) {

            try {

                val formatter = SimpleDateFormat(
                    pattern,
                    Locale.ENGLISH
                )

                formatter.isLenient = false

                val position = java.text.ParsePosition(0)
                val date = formatter.parse(value, position)

                if (date != null && position.index == value.length) {
                    return date
                }

            } catch (_: Exception) {
                // Try the next date format.
            }
        }

        return null
    }
}
