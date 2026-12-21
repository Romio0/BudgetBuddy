import 'package:budget_buddy_flutter/models/expense_models.dart';
import 'package:flutter_test/flutter_test.dart';

ExpenseModel expense(double amount, String paidBy, List<String> splitAmong) {
  return ExpenseModel(
    id: '1',
    groupId: 'g1',
    groupCode: 'BUD-100',
    title: 'Dinner',
    category: 'Food & Dining',
    amount: amount,
    paidBy: paidBy,
    splitAmong: splitAmong,
    date: null,
    rawDate: '',
  );
}

void main() {
  test('splits an expense equally', () {
    final result = calculateBalances(
      ['Randa', 'Omar', 'Sara'],
      [
        expense(90, 'Randa', ['Randa', 'Omar', 'Sara'])
      ],
    );

    expect(result, {'Randa': 60.0, 'Omar': -30.0, 'Sara': -30.0});
  });

  test('ignores letter case in names', () {
    final result = calculateBalances(
      ['Randa', 'Omar'],
      [
        expense(50, 'randa', ['OMAR'])
      ],
    );

    expect(result, {'Randa': 50.0, 'Omar': -50.0});
  });

  test('returns zero balances without expenses', () {
    expect(calculateBalances(['Randa'], []), {'Randa': 0.0});
  });
}
