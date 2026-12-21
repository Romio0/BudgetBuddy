
package com.example.budgetbuddy.ai

import com.example.budgetbuddy.data.ExpenseItem
import com.example.budgetbuddy.data.ExpenseRepository
import com.example.budgetbuddy.utils.SETTLEMENT_CATEGORY
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

class AgentToolExecutor(
    private val repository: ExpenseRepository,
    private val userId: String
) {

    suspend fun execute(
        toolName: String,
        arguments: JSONObject
    ): JSONObject {

        return try {
            when (toolName) {

                // Existing read tools
                "get_total_expenses" ->
                    getTotalExpenses(arguments)

                "get_expenses_by_category" ->
                    getExpensesByCategory(arguments)

                "get_transactions" ->
                    getTransactions(arguments)

                // New agentic tools
                "get_groups" ->
                    getGroups()

                "get_group_members" ->
                    getGroupMembers(arguments)

                "add_expense" ->
                    JSONObject()
                        .put("success", false)
                        .put("error", "Expense requires explicit user confirmation.")

                "create_group" ->
                    JSONObject()
                        .put("success", false)
                        .put(
                            "error",
                            "Group creation requires explicit user confirmation."
                        )
                else -> JSONObject()
                    .put("success", false)
                    .put("error", "Unknown tool: $toolName")
            }
        } catch (e: Exception) {
            JSONObject()
                .put("success", false)
                .put("error", e.message ?: "Tool execution failed")
        }
    }

    // =========================================================
    // GET TOTAL EXPENSES
    // =========================================================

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

    // =========================================================
    // GET EXPENSES BY CATEGORY
    // =========================================================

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

    // =========================================================
    // GET TRANSACTIONS
    // =========================================================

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

    // =========================================================
    // NEW TOOL 1: GET ALL GROUPS
    // =========================================================

    private suspend fun getGroups(): JSONObject {

        val groups = repository.getAllGroups()
        val result = JSONArray()

        groups.forEach { group ->
            result.put(
                JSONObject()
                    .put("groupId", group.id)
                    .put("groupName", group.groupName)
            )
        }

        return JSONObject()
            .put("success", true)
            .put("groupsCount", result.length())
            .put("groups", result)
    }

    // =========================================================
    // NEW TOOL 2: GET MEMBERS OF A GROUP
    // =========================================================

    private suspend fun getGroupMembers(
        arguments: JSONObject
    ): JSONObject {

        val groupId = arguments.optString("groupId").trim()

        if (groupId.isBlank()) {
            throw IllegalArgumentException("Group ID is required")
        }

        val group = repository.getGroupById(groupId)
            ?: throw IllegalArgumentException("Group not found")

        val members = repository.getMembersForGroup(groupId)
        val result = JSONArray()

        members.forEach { member ->
            result.put(
                JSONObject()
                    .put("memberName", member.memberName)
                    .put("memberId", member.id)
            )
        }

        return JSONObject()
            .put("success", true)
            .put("groupId", group.id)
            .put("groupName", group.groupName)
            .put("membersCount", result.length())
            .put("members", result)
    }

    // =========================================================
    // NEW TOOL 3: ADD EXPENSE
    // =========================================================

    private suspend fun addExpense(
        arguments: JSONObject
    ): JSONObject {

        val groupId = arguments.optString("groupId").trim()
        val title = arguments.optString("title").trim()
        val category = arguments.optString("category").trim()
        val amount = arguments.optDouble("amount", Double.NaN)
        val paidBy = arguments.optString("paidBy").trim()
        val dateInput = arguments.optString("date").trim()

        if (groupId.isBlank()) {
            throw IllegalArgumentException("Group ID is required")
        }

        if (title.isBlank()) {
            throw IllegalArgumentException("Expense title is required")
        }

        if (category.isBlank()) {
            throw IllegalArgumentException("Expense category is required")
        }

        if (!amount.isFinite() || amount <= 0.0) {
            throw IllegalArgumentException("Invalid expense amount")
        }

        if (paidBy.isBlank()) {
            throw IllegalArgumentException("Payer is required")
        }

        // Verify that the group exists
        val group = repository.getGroupById(groupId)
            ?: throw IllegalArgumentException("Selected group does not exist")

        // Verify group members
        val groupMembers = repository.getMembersForGroup(groupId)
        val memberNames = groupMembers.map { it.memberName }

        if (memberNames.isEmpty()) {
            throw IllegalArgumentException("This group has no members")
        }

        if (paidBy !in memberNames) {
            throw IllegalArgumentException(
                "The selected payer is not a member of this group"
            )
        }

        // Read split participants
        val splitArray = arguments.optJSONArray("splitAmong")
            ?: throw IllegalArgumentException("Split participants are required")

        val splitMembers = mutableListOf<String>()

        for (i in 0 until splitArray.length()) {
            val memberName = splitArray.optString(i).trim()

            if (memberName.isNotBlank()) {
                splitMembers.add(memberName)
            }
        }

        val uniqueSplitMembers = splitMembers.distinct()

        if (uniqueSplitMembers.isEmpty()) {
            throw IllegalArgumentException(
                "At least one split participant is required"
            )
        }

        // Make sure every participant belongs to the selected group
        val invalidMembers = uniqueSplitMembers.filter {
            it !in memberNames
        }

        if (invalidMembers.isNotEmpty()) {
            throw IllegalArgumentException(
                "Invalid group members: ${invalidMembers.joinToString()}"
            )
        }

        // Default to today's date if no date was provided
        val expenseDate = if (dateInput.isBlank()) {
            val calendar = Calendar.getInstance()

            "${calendar.get(Calendar.DAY_OF_MONTH)}/" +
                    "${calendar.get(Calendar.MONTH) + 1}/" +
                    "${calendar.get(Calendar.YEAR)}"
        } else {
            dateInput
        }

        val expense = ExpenseItem(
            groupId = groupId,
            title = title,
            category = category,
            amount = amount,
            paidBy = paidBy,
            splitAmong = uniqueSplitMembers.joinToString(","),
            date = expenseDate
        )

        // Save to Room and sync using the existing repository
        repository.addExpense(expense)

        return JSONObject()
            .put("success", true)
            .put("tool", "add_expense")
            .put("message", "Expense saved successfully")
            .put("expenseId", expense.id)
            .put("groupName", group.groupName)
            .put("title", expense.title)
            .put("category", expense.category)
            .put("amount", expense.amount)
            .put("currency", "EGP")
            .put("paidBy", expense.paidBy)
            .put("splitAmong", expense.splitAmong)
            .put("date", expense.date)
    }

    // =========================================================
    // FILTER EXPENSES BY PERIOD
    // =========================================================

    private suspend fun getFilteredExpenses(
        period: String
    ) = run {

        val allExpenses = repository.getAllExpenses().filter { it.category != SETTLEMENT_CATEGORY }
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
        }

        return null
    }

    suspend fun executeConfirmedExpense(
        arguments: JSONObject
    ): JSONObject {
        return addExpense(arguments)
    }

    suspend fun executeConfirmedGroup(
        arguments: JSONObject
    ): JSONObject {
        return createGroup(arguments)
    }



    // =========================================================
// CREATE GROUP
// =========================================================

    private suspend fun createGroup(
        arguments: JSONObject
    ): JSONObject {

        val groupName = arguments.optString("groupName").trim()

        if (groupName.isBlank()) {
            throw IllegalArgumentException("Group name is required")
        }

        if (groupName.length > 50) {
            throw IllegalArgumentException(
                "Group name must not exceed 50 characters"
            )
        }

        val membersArray = arguments.optJSONArray("members")
            ?: JSONArray()

        val members = mutableListOf<String>()

        for (i in 0 until membersArray.length()) {
            val name = membersArray.optString(i).trim()

            if (name.isNotBlank()) {
                members.add(name)
            }
        }

        val uniqueMembers = members.distinctBy {
            it.lowercase(Locale.ROOT)
        }

        val group = repository.createGroupWithMembers(
            groupName = groupName,
            members = uniqueMembers
        )
        repository.linkGroupToUser(userId, group.groupCode)

        return JSONObject()
            .put("success", true)
            .put("tool", "create_group")
            .put("groupId", group.id)
            .put("groupName", group.groupName)
            .put("groupCode", group.groupCode)
            .put("members", JSONArray(uniqueMembers))
            .put("message", "Group created successfully")
    }
}
