import '../core/api_client.dart';
import '../core/api_response.dart';
import '../models/expense.dart';

class ExpenseService {
  final ApiClient api;
  ExpenseService(this.api);

  Future<ExpenseMonth> month(String month, {String q = ''}) async =>
      ExpenseMonth.fromJson((await api.get('expenses.php', query: {'m': month, 'q': q})).map);

  Future<Expense> detail(int id) async =>
      Expense.fromJson(J.map((await api.get('expenses.php', query: {'id': id})).map['expense']));

  Future<Saved<Expense>> create(ExpenseInput input) async {
    final r = await api.post('expenses.php', data: input.toJson());
    return Saved(Expense.fromJson(J.map(r.map['expense'])), r.message);
  }

  Future<Saved<Expense>> update(int id, ExpenseInput input) async {
    final r = await api.put('expenses.php', query: {'id': id}, data: input.toJson());
    return Saved(Expense.fromJson(J.map(r.map['expense'])), r.message);
  }

  Future<String> delete(int id) async =>
      (await api.delete('expenses.php', query: {'id': id})).message;
}
