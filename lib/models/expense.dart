import '../core/api_response.dart';

class Expense {
  final int id;
  final String expenseDetails;
  final double amount;
  final String? expenseDate;
  final String? createdAt;
  final String? updatedAt;

  const Expense({
    required this.id,
    required this.expenseDetails,
    required this.amount,
    this.expenseDate,
    this.createdAt,
    this.updatedAt,
  });

  factory Expense.fromJson(Map<String, dynamic> m) => Expense(
        id: J.integer(m['id']),
        expenseDetails: J.str(m['expense_details']),
        amount: J.dbl(m['amount']),
        expenseDate: J.strOrNull(m['expense_date']),
        createdAt: J.strOrNull(m['created_at']),
        updatedAt: J.strOrNull(m['updated_at']),
      );
}

class ExpenseDay {
  final String date;
  final double total;
  final List<Expense> items;
  const ExpenseDay({required this.date, required this.total, required this.items});

  factory ExpenseDay.fromJson(Map<String, dynamic> m) => ExpenseDay(
        date: J.str(m['date']),
        total: J.dbl(m['total']),
        items: J.listOf(m['items'], Expense.fromJson),
      );
}

/// Response of `GET expenses.php?m=YYYY-MM`.
class ExpenseMonth {
  final String month;
  final String monthName;
  final String? prev;
  final String? next;
  final double total;
  final int count;
  final List<ExpenseDay> days;
  final List<Expense> items;

  const ExpenseMonth({
    required this.month,
    required this.monthName,
    this.prev,
    this.next,
    this.total = 0,
    this.count = 0,
    this.days = const [],
    this.items = const [],
  });

  factory ExpenseMonth.fromJson(Map<String, dynamic> m) {
    final items = J.listOf(m['items'], Expense.fromJson);
    var days = J.listOf(m['days'], ExpenseDay.fromJson);
    if (days.isEmpty && items.isNotEmpty) {
      final grouped = <String, List<Expense>>{};
      for (final e in items) {
        grouped.putIfAbsent(e.expenseDate ?? '', () => []).add(e);
      }
      days = grouped.entries
          .map((e) => ExpenseDay(
              date: e.key,
              total: e.value.fold(0.0, (s, x) => s + x.amount),
              items: e.value))
          .toList();
    }
    return ExpenseMonth(
      month: J.str(m['month']),
      monthName: J.str(m['month_name']),
      prev: J.strOrNull(m['prev']),
      next: J.strOrNull(m['next']),
      total: J.dbl(m['total']),
      count: J.integer(m['count'], items.length),
      days: days,
      items: items,
    );
  }
}

class ExpenseInput {
  final String expenseDetails;
  final double amount;
  final String expenseDate;

  const ExpenseInput({
    required this.expenseDetails,
    required this.amount,
    required this.expenseDate,
  });

  Map<String, dynamic> toJson() => {
        'expense_details': expenseDetails,
        'amount': amount,
        'expense_date': expenseDate,
      };
}
