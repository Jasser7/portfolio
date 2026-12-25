/// Domain models for مصاريف جماعية. Pure Dart so balances and settlement
/// logic can be unit-tested without pumping the app.

class Member {
  final String id;
  String name;
  Member({required this.id, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
  factory Member.fromJson(Map<String, dynamic> j) =>
      Member(id: j['id'] as String, name: j['name'] as String);
}

class GroupExpense {
  final String id;
  String title;
  double amount; // EGP, paid in full by [payerId]
  String payerId;
  List<String> participantIds; // who shares the cost (usually incl. payer)
  DateTime date;
  bool isSample;

  GroupExpense({
    required this.id,
    required this.title,
    required this.amount,
    required this.payerId,
    required this.participantIds,
    required this.date,
    this.isSample = false,
  });

  /// Each participant's equal share.
  double get share =>
      participantIds.isEmpty ? 0 : amount / participantIds.length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'payerId': payerId,
        'participantIds': participantIds,
        'date': date.toIso8601String(),
        'isSample': isSample,
      };

  factory GroupExpense.fromJson(Map<String, dynamic> j) => GroupExpense(
        id: j['id'] as String,
        title: j['title'] as String,
        amount: (j['amount'] as num).toDouble(),
        payerId: j['payerId'] as String,
        participantIds: (j['participantIds'] as List).cast<String>(),
        date: DateTime.parse(j['date'] as String),
        isSample: (j['isSample'] as bool?) ?? false,
      );
}

/// Net balance per member: positive = the group owes them,
/// negative = they owe the group. Balances always sum to ~0.
Map<String, double> computeBalances(
    List<Member> members, List<GroupExpense> expenses) {
  final balances = {for (final m in members) m.id: 0.0};
  for (final e in expenses) {
    if (!balances.containsKey(e.payerId) || e.participantIds.isEmpty) {
      continue;
    }
    balances[e.payerId] = balances[e.payerId]! + e.amount;
    for (final pid in e.participantIds) {
      if (balances.containsKey(pid)) {
        balances[pid] = balances[pid]! - e.share;
      }
    }
  }
  return balances;
}

class Settlement {
  final String fromId; // debtor pays
  final String toId; // creditor receives
  final double amount;
  const Settlement(this.fromId, this.toId, this.amount);
}

/// Greedy settlement: repeatedly match the biggest debtor with the biggest
/// creditor, which settles everyone in at most (members - 1) transfers.
List<Settlement> computeSettlements(Map<String, double> balances) {
  const epsilon = 0.01;
  final debtors = <MapEntry<String, double>>[];
  final creditors = <MapEntry<String, double>>[];
  balances.forEach((id, balance) {
    if (balance < -epsilon) debtors.add(MapEntry(id, -balance));
    if (balance > epsilon) creditors.add(MapEntry(id, balance));
  });
  debtors.sort((a, b) => b.value.compareTo(a.value));
  creditors.sort((a, b) => b.value.compareTo(a.value));

  final result = <Settlement>[];
  var i = 0;
  var j = 0;
  var debtLeft = debtors.isEmpty ? 0.0 : debtors[0].value;
  var creditLeft = creditors.isEmpty ? 0.0 : creditors[0].value;
  while (i < debtors.length && j < creditors.length) {
    final amount = debtLeft < creditLeft ? debtLeft : creditLeft;
    if (amount > epsilon) {
      result.add(Settlement(debtors[i].key, creditors[j].key, amount));
    }
    debtLeft -= amount;
    creditLeft -= amount;
    if (debtLeft <= epsilon) {
      i++;
      if (i < debtors.length) debtLeft = debtors[i].value;
    }
    if (creditLeft <= epsilon) {
      j++;
      if (j < creditors.length) creditLeft = creditors[j].value;
    }
  }
  return result;
}

double totalSpent(List<GroupExpense> expenses) =>
    expenses.fold(0.0, (sum, e) => sum + e.amount);

String formatMoney(double v) =>
    '${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)} ج.م';

String formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
