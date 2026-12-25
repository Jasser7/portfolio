import '../models/models.dart';

/// Sample group, clearly labelled «بيانات مثال» in the UI.
List<Member> seedMembers() => [
      Member(id: 'm1', name: 'أحمد (مثال)'),
      Member(id: 'm2', name: 'سارة (مثال)'),
      Member(id: 'm3', name: 'عمر (مثال)'),
      Member(id: 'm4', name: 'منى (مثال)'),
    ];

List<GroupExpense> seedExpenses(DateTime now) => [
      GroupExpense(
        id: 'e1',
        title: 'عشا (مثال)',
        amount: 800,
        payerId: 'm1',
        participantIds: ['m1', 'm2', 'm3', 'm4'],
        date: now.subtract(const Duration(days: 2)),
        isSample: true,
      ),
      GroupExpense(
        id: 'e2',
        title: 'تاكسي (مثال)',
        amount: 150,
        payerId: 'm2',
        participantIds: ['m1', 'm2', 'm3'],
        date: now.subtract(const Duration(days: 1)),
        isSample: true,
      ),
      GroupExpense(
        id: 'e3',
        title: 'قهوة وحلويات (مثال)',
        amount: 240,
        payerId: 'm3',
        participantIds: ['m1', 'm2', 'm3', 'm4'],
        date: now,
        isSample: true,
      ),
    ];
