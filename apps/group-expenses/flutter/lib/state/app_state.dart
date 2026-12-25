import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  static const _membersKey = 'group_members_v1';
  static const _expensesKey = 'group_expenses_v1';
  static const _darkKey = 'dark_mode';

  List<Member> members = [];
  List<GroupExpense> expenses = [];
  bool darkMode = true;

  String memberName(String id) =>
      members.where((m) => m.id == id).firstOrNull?.name ?? 'عضو محذوف';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    darkMode = prefs.getBool(_darkKey) ?? true;
    final rawMembers = prefs.getString(_membersKey);
    final rawExpenses = prefs.getString(_expensesKey);
    if (rawMembers == null || rawExpenses == null) {
      members = seedMembers();
      expenses = seedExpenses(DateTime.now());
      await _save();
    } else {
      members = (jsonDecode(rawMembers) as List)
          .map((e) => Member.fromJson(e as Map<String, dynamic>))
          .toList();
      expenses = (jsonDecode(rawExpenses) as List)
          .map((e) => GroupExpense.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _membersKey, jsonEncode(members.map((m) => m.toJson()).toList()));
    await prefs.setString(
        _expensesKey, jsonEncode(expenses.map((e) => e.toJson()).toList()));
  }

  void addMember(String name) {
    members = [
      ...members,
      Member(id: DateTime.now().microsecondsSinceEpoch.toString(), name: name),
    ];
    _save();
    notifyListeners();
  }

  /// Removing a member also removes expenses they paid and drops them from
  /// participant lists, so balances stay consistent.
  void deleteMember(String id) {
    members = members.where((m) => m.id != id).toList();
    expenses = expenses
        .where((e) => e.payerId != id)
        .map((e) => GroupExpense(
              id: e.id,
              title: e.title,
              amount: e.amount,
              payerId: e.payerId,
              participantIds: e.participantIds.where((p) => p != id).toList(),
              date: e.date,
              isSample: e.isSample,
            ))
        .where((e) => e.participantIds.isNotEmpty)
        .toList();
    _save();
    notifyListeners();
  }

  void addExpense(GroupExpense e) {
    expenses = [e, ...expenses];
    _save();
    notifyListeners();
  }

  void deleteExpense(String id) {
    expenses = expenses.where((e) => e.id != id).toList();
    _save();
    notifyListeners();
  }

  void toggleDark(bool value) async {
    darkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkKey, value);
    notifyListeners();
  }
}
