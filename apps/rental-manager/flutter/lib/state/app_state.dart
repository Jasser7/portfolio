import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

/// حالة إدارة الإيجارات: وحدات ومستأجرون وعقود ودفعات وصيانة.
class AppState extends ChangeNotifier {
  static const _key = "rental_manager_v1";

  List<RentalUnit> units = [];
  List<Tenant> tenants = [];
  List<Contract> contracts = [];
  List<RentPayment> payments = [];
  List<MaintenanceRequest> maintenance = [];
  bool loaded = false;

  RentalUnit? unitById(String id) {
    for (final u in units) {
      if (u.id == id) return u;
    }
    return null;
  }

  Tenant? tenantById(String id) {
    for (final t in tenants) {
      if (t.id == id) return t;
    }
    return null;
  }

  Contract? contractById(String id) {
    for (final c in contracts) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// العقد الساري على وحدة النهاردة، أو null.
  Contract? activeContractFor(String unitId, DateTime today) {
    for (final c in contracts) {
      if (c.unitId == unitId &&
          c.status == ContractStatus.active &&
          c.covers(today)) {
        return c;
      }
    }
    return null;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      _seed();
      await _persist();
    } else {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      units = _list(j["units"], RentalUnit.fromJson);
      tenants = _list(j["tenants"], Tenant.fromJson);
      contracts = _list(j["contracts"], Contract.fromJson);
      payments = _list(j["payments"], RentPayment.fromJson);
      maintenance = _list(j["maintenance"], MaintenanceRequest.fromJson);
    }
    loaded = true;
    notifyListeners();
  }

  List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) fromJson) {
    if (raw == null) return [];
    return (raw as List<dynamic>)
        .map((e) => fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        "units": units.map((e) => e.toJson()).toList(),
        "tenants": tenants.map((e) => e.toJson()).toList(),
        "contracts": contracts.map((e) => e.toJson()).toList(),
        "payments": payments.map((e) => e.toJson()).toList(),
        "maintenance": maintenance.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void addUnit(RentalUnit u) {
    units = [...units, u];
    _changed();
  }

  void setUnitStatus(String id, UnitStatus status) {
    units = [
      for (final u in units)
        if (u.id == id) u.copyWith(status: status) else u,
    ];
    _changed();
  }

  void addTenant(Tenant t) {
    tenants = [...tenants, t];
    _changed();
  }

  /// إضافة عقد — بيرجع العقد المتعارض لو الوحدة مؤجرة في نفس الفترة،
  /// وبيعلّم الوحدة كمؤجرة عند النجاح.
  Contract? addContract(Contract c) {
    final conflict = findContractConflict(contracts, c);
    if (conflict != null) return conflict;
    contracts = [...contracts, c];
    units = [
      for (final u in units)
        if (u.id == c.unitId) u.copyWith(status: UnitStatus.occupied) else u,
    ];
    _changed();
    return null;
  }

  void endContract(String id) {
    final contract = contractById(id);
    contracts = [
      for (final c in contracts)
        if (c.id == id) c.copyWith(status: ContractStatus.ended) else c,
    ];
    if (contract != null) {
      units = [
        for (final u in units)
          if (u.id == contract.unitId)
            u.copyWith(status: UnitStatus.available)
          else
            u,
      ];
    }
    _changed();
  }

  void deleteContract(String id) {
    contracts = contracts.where((c) => c.id != id).toList();
    payments = payments.where((p) => p.contractId != id).toList();
    _changed();
  }

  void addPayment(RentPayment p) {
    payments = [...payments, p];
    _changed();
  }

  void deletePayment(String id) {
    payments = payments.where((p) => p.id != id).toList();
    _changed();
  }

  void addMaintenance(MaintenanceRequest m) {
    maintenance = [...maintenance, m];
    _changed();
  }

  void setMaintenanceStatus(String id, MaintenanceStatus status) {
    maintenance = [
      for (final m in maintenance)
        if (m.id == id) m.copyWith(status: status) else m,
    ];
    _changed();
  }

  void deleteMaintenance(String id) {
    maintenance = maintenance.where((m) => m.id != id).toList();
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime monthsAgo(int n) => DateTime(now.year, now.month - n, 1);
    DateTime monthsAhead(int n) => DateTime(now.year, now.month + n, 28);
    units = const [
      RentalUnit(
          id: "u1",
          name: "شقة 101 (مثال)",
          address: "عمارة النيل، مدينة نصر",
          monthlyRent: 8000,
          status: UnitStatus.occupied),
      RentalUnit(
          id: "u2",
          name: "شقة 102 (مثال)",
          address: "عمارة النيل، مدينة نصر",
          monthlyRent: 6500,
          status: UnitStatus.occupied),
      RentalUnit(
          id: "u3",
          name: "محل أرضي (مثال)",
          address: "شارع التسعين، التجمع",
          monthlyRent: 20000,
          status: UnitStatus.occupied),
      RentalUnit(
          id: "u4",
          name: "شقة 201 (مثال)",
          address: "عمارة النيل، مدينة نصر",
          monthlyRent: 7000),
      RentalUnit(
          id: "u5",
          name: "شقة 202 (مثال)",
          address: "عمارة النيل، مدينة نصر",
          monthlyRent: 7500,
          status: UnitStatus.maintenance),
    ];
    tenants = const [
      Tenant(id: "t1", name: "محمود حسن (مثال)", phone: "01000000001"),
      Tenant(id: "t2", name: "هالة سمير (مثال)", phone: "01000000002"),
      Tenant(id: "t3", name: "كافيه الريف (مثال)", phone: "01000000003"),
    ];
    contracts = [
      // بدأ من 4 شهور ودفع شهرين بس — عليه متأخرات.
      Contract(
        id: "k1",
        unitId: "u1",
        tenantId: "t1",
        startDate: monthsAgo(3),
        endDate: monthsAhead(8),
        monthlyRent: 8000,
        deposit: 16000,
      ),
      Contract(
        id: "k2",
        unitId: "u2",
        tenantId: "t2",
        startDate: monthsAgo(1),
        endDate: monthsAhead(10),
        monthlyRent: 6500,
        deposit: 13000,
      ),
      Contract(
        id: "k3",
        unitId: "u3",
        tenantId: "t3",
        startDate: monthsAgo(6),
        endDate: today.add(const Duration(days: 20)),
        monthlyRent: 20000,
        deposit: 60000,
      ),
    ];
    payments = [
      RentPayment(id: "p1", contractId: "k1", amount: 8000, date: monthsAgo(3)),
      RentPayment(id: "p2", contractId: "k1", amount: 8000, date: monthsAgo(2)),
      RentPayment(id: "p3", contractId: "k2", amount: 6500, date: monthsAgo(1)),
      RentPayment(
          id: "p4",
          contractId: "k2",
          amount: 6500,
          date: DateTime(now.year, now.month, 2)),
      for (var i = 6; i >= 0; i--)
        RentPayment(
            id: "pk3-$i", contractId: "k3", amount: 20000, date: monthsAgo(i)),
    ];
    maintenance = [
      MaintenanceRequest(
        id: "m1",
        unitId: "u5",
        title: "دهان وتجديد سباكة (مثال)",
        cost: 12000,
        date: today.subtract(const Duration(days: 5)),
        status: MaintenanceStatus.inProgress,
      ),
      MaintenanceRequest(
        id: "m2",
        unitId: "u1",
        title: "تسريب حنفية المطبخ (مثال)",
        cost: 450,
        date: today.subtract(const Duration(days: 1)),
      ),
    ];
  }
}
