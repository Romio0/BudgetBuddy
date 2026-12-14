package com.example.budgetbuddy

import com.example.budgetbuddy.data.ExpenseItem
import com.example.budgetbuddy.utils.SplitCalculator
import org.junit.Assert.*
import org.junit.Test

class SplitCalculatorTest {

    @Test
    fun testEqualSplit() {
        val members = listOf("Alice", "Bob", "Charlie")
        val expenses = listOf(
            ExpenseItem(
                groupId = "g1",
                title = "Dinner",
                category = "Food",
                amount = 90.0,
                paidBy = "Alice",
                splitAmong = "Alice, Bob, Charlie",
                date = "2026-04-01"
            )
        )

        val result = SplitCalculator.calculateGroupBalances(members, expenses)

        assertEquals(60.0, result["Alice"]!!, 0.01)
        assertEquals(-30.0, result["Bob"]!!, 0.01)
        assertEquals(-30.0, result["Charlie"]!!, 0.01)
    }

    @Test
    fun testEmptyExpenses() {
        val members = listOf("Alice", "Bob")

        val result = SplitCalculator.calculateGroupBalances(members, emptyList())

        assertEquals(0.0, result["Alice"]!!, 0.01)
        assertEquals(0.0, result["Bob"]!!, 0.01)
    }

    @Test
    fun testGetSplitList() {
        val expense = ExpenseItem(
            groupId = "g1",
            title = "Coffee",
            category = "Food",
            amount = 50.0,
            paidBy = "Alice",
            splitAmong = " Alice , Bob ",
            date = "2026-04-01"
        )

        val result = expense.getSplitList()

        assertEquals(listOf("Alice", "Bob"), result)
    }
}
