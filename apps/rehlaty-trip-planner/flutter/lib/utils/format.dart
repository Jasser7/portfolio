// تنسيق الأرقام والتواريخ بالعربية من غير مكتبات خارجية.

const List<String> arabicMonths = [
  "يناير",
  "فبراير",
  "مارس",
  "أبريل",
  "مايو",
  "يونيو",
  "يوليو",
  "أغسطس",
  "سبتمبر",
  "أكتوبر",
  "نوفمبر",
  "ديسمبر",
];

const List<String> arabicWeekdays = [
  "الاثنين",
  "الثلاثاء",
  "الأربعاء",
  "الخميس",
  "الجمعة",
  "السبت",
  "الأحد",
];

/// 12345.5 -> "12,346" (تقريب لأقرب جنيه، مع فواصل آلاف)
String formatMoney(num value) {
  final rounded = value.round();
  final negative = rounded < 0;
  final digits = rounded.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(",");
    buffer.write(digits[i]);
  }
  return "${negative ? '-' : ''}$buffer";
}

String formatMoneyWithCurrency(num value) => "${formatMoney(value)} ج.م";

/// "5 ديسمبر 2026"
String formatDate(DateTime date) =>
    "${date.day} ${arabicMonths[date.month - 1]} ${date.year}";

/// "الجمعة 5 ديسمبر"
String formatDateWithWeekday(DateTime date) =>
    "${arabicWeekdays[date.weekday - 1]} ${date.day} "
    "${arabicMonths[date.month - 1]}";

/// عدد الأيام من النهاردة لحد تاريخ معين (سالب لو فات).
int daysUntil(DateTime date, {DateTime? from}) {
  final base = from ?? DateTime.now();
  final start = DateTime(base.year, base.month, base.day);
  final end = DateTime(date.year, date.month, date.day);
  return end.difference(start).inDays;
}

/// وصف العد التنازلي بالعربي: "النهاردة" / "بكرة" / "فاضل 12 يوم".
String countdownLabel(int days) {
  if (days < 0) return "انتهت من ${-days} يوم";
  if (days == 0) return "النهاردة!";
  if (days == 1) return "بكرة!";
  if (days == 2) return "فاضل يومين";
  return "فاضل $days يوم";
}
