package com.example.budgetbuddy.utils

import com.example.budgetbuddy.data.ExpenseItem

object SplitCalculator {

    fun calculateGroupBalances(members: List<String>, expenses: List<ExpenseItem>): Map<String, Double> {
        val balances = members.associateWith { 0.0 }.toMutableMap()

        fun add(name: String, value: Double) {
            val key = balances.keys.find { it.equals(name, ignoreCase = true) } ?: name
            balances[key] = (balances[key] ?: 0.0) + value
        }

        for (expense in expenses) {
            val splitMembers = expense.getSplitList()
            if (splitMembers.isEmpty()) continue

            val share = expense.amount / splitMembers.size
            add(expense.paidBy, expense.amount)
            splitMembers.forEach { add(it, -share) }
        }
        return balances
    }

    fun calculateUserBalance(userName: String, expenses: List<ExpenseItem>): Double {
        if (userName.isBlank()) return 0.0
        return calculateGroupBalances(listOf(userName), expenses)[userName] ?: 0.0
    }
}
