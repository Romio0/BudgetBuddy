package com.example.budgetbuddy

import com.example.budgetbuddy.ai.AgentToolExecutor
import com.example.budgetbuddy.data.ExpenseItem
import com.example.budgetbuddy.data.ExpenseRepository
import com.example.budgetbuddy.data.Member
import com.example.budgetbuddy.data.SharedGroup
import kotlinx.coroutines.runBlocking
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.mockito.kotlin.any
import org.mockito.kotlin.argumentCaptor
import org.mockito.kotlin.mock
import org.mockito.kotlin.never
import org.mockito.kotlin.verify
import org.mockito.kotlin.whenever

class AgentToolExecutorTest {

    private lateinit var repository: ExpenseRepository
    private lateinit var executor: AgentToolExecutor

    private val group = SharedGroup(id = "g1", groupName = "Trip", groupCode = "BUD-123")

    private val expenseArguments = JSONObject()
        .put("groupId", "g1")
        .put("title", "Dinner")
        .put("category", "Food")
        .put("amount", 90)
        .put("date", "1/4/2026")
        .put("paidBy", "Alice")
        .put("splitAmong", JSONArray(listOf("Alice", "Bob")))

    @Before
    fun setUp() {
        repository = mock()
        executor = AgentToolExecutor(repository, "user1")
    }

    @Test
    fun testAddExpenseNeedsConfirmation() = runBlocking<Unit> {
        val result = executor.execute("add_expense", expenseArguments)

        assertFalse(result.getBoolean("success"))
        verify(repository, never()).addExpense(any())
    }

    @Test
    fun testConfirmedExpenseIsSaved() = runBlocking<Unit> {
        whenever(repository.getGroupById("g1")).thenReturn(group)
        whenever(repository.getMembersForGroup("g1")).thenReturn(
            listOf(
                Member(groupId = "g1", memberName = "Alice"),
                Member(groupId = "g1", memberName = "Bob")
            )
        )

        executor.executeConfirmedExpense(expenseArguments)

        val captor = argumentCaptor<ExpenseItem>()
        verify(repository).addExpense(captor.capture())
        assertEquals(90.0, captor.firstValue.amount, 0.01)
        assertEquals("Alice", captor.firstValue.paidBy)
        assertEquals(listOf("Alice", "Bob"), captor.firstValue.getSplitList())
    }

    @Test
    fun testCreatedGroupIsLinkedToUser() = runBlocking<Unit> {
        whenever(repository.createGroupWithMembers("Trip", listOf("Alice", "Bob")))
            .thenReturn(group)

        executor.executeConfirmedGroup(
            JSONObject()
                .put("groupName", "Trip")
                .put("members", JSONArray(listOf("Alice", "Bob")))
        )

        verify(repository).linkGroupToUser("user1", "BUD-123")
    }
}
