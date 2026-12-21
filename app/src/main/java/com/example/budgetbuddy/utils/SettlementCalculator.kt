package com.example.budgetbuddy.utils

const val SETTLEMENT_CATEGORY = "Settlement"

data class Payment(val from: String, val to: String, val amount: Double)

object SettlementCalculator {

    fun calculatePayments(balances: Map<String, Double>): List<Payment> {
        val debts = balances.filterValues { it < -0.01 }.mapValues { -it.value }.toMutableMap()
        val credits = balances.filterValues { it > 0.01 }.toMutableMap()
        val payments = mutableListOf<Payment>()

        while (debts.isNotEmpty() && credits.isNotEmpty()) {
            val (from, debt) = debts.entries.first()
            val (to, credit) = credits.entries.first()
            val amount = minOf(debt, credit)
            payments.add(Payment(from, to, amount))

            if (debt - amount > 0.01) debts[from] = debt - amount else debts.remove(from)
            if (credit - amount > 0.01) credits[to] = credit - amount else credits.remove(to)
        }
        return payments
    }
}
