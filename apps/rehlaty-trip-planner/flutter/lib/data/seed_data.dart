import "../models/itinerary_item.dart";
import "../models/packing_item.dart";
import "../models/trip.dart";
import "../models/trip_expense.dart";

const List<String> expenseCategories = [
  "إقامة",
  "مواصلات",
  "أكل وشرب",
  "أنشطة وجولات",
  "تسوق وهدايا",
  "أخرى",
];

const List<String> packingCategories = [
  "ملابس",
  "مستندات وفلوس",
  "إلكترونيات",
  "عناية شخصية",
  "أخرى",
];

DateTime _inDays(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day).add(Duration(days: days));
}

List<Trip> seedTrips() {
  return [
    Trip(
      id: "trip-1",
      title: "إجازة على البحر",
      destination: "الغردقة",
      startDate: _inDays(18),
      endDate: _inDays(22),
      budget: 14000,
      notes: "فندق على البحر، شامل الفطار. الحجز مؤكد.",
      bookingStatus: BookingStatus.fullyBooked,
      colorIndex: 0,
    ),
    Trip(
      id: "trip-2",
      title: "رحلة النيل والتاريخ",
      destination: "الأقصر وأسوان",
      startDate: _inDays(52),
      endDate: _inDays(57),
      budget: 20000,
      notes: "كروز نيلية 4 ليالي من الأقصر لأسوان.",
      bookingStatus: BookingStatus.partiallyBooked,
      colorIndex: 1,
    ),
    Trip(
      id: "trip-3",
      title: "ويك إند على الكورنيش",
      destination: "الإسكندرية",
      startDate: _inDays(-40),
      endDate: _inDays(-38),
      budget: 5000,
      notes: "رحلة قصيرة مع الأصحاب.",
      colorIndex: 2,
    ),
  ];
}

List<ItineraryItem> seedItinerary() {
  var counter = 0;
  ItineraryItem item(
      String tripId, int day, String time, String title, String place,
      [bool done = false]) {
    counter++;
    return ItineraryItem(
      id: "seed-itin-$counter",
      tripId: tripId,
      dayOffset: day,
      time: time,
      title: title,
      place: place,
      done: done,
    );
  }

  return [
    // الغردقة
    item("trip-1", 0, "07:00", "السفر بالعربية", "الطريق الصحراوي"),
    item("trip-1", 0, "13:00", "الوصول وتسجيل الدخول", "الفندق"),
    item("trip-1", 0, "16:00", "نزول البحر والاسترخاء", "شاطئ الفندق"),
    item("trip-1", 0, "20:00", "عشا سمك", "الممشى السياحي"),
    item("trip-1", 1, "09:00", "رحلة بحرية لجزيرة الجفتون", "المارينا"),
    item("trip-1", 1, "15:00", "سنوركلينج", "جزيرة الجفتون"),
    item("trip-1", 2, "10:00", "أكوا بارك", "مكادي باي"),
    item("trip-1", 2, "19:00", "تمشية وتسوق", "شارع شيراتون"),
    item("trip-1", 3, "06:00", "شروق الشمس على البحر", "شاطئ الفندق"),
    item("trip-1", 3, "11:00", "سفاري صحرا وعشا بدوي", "الصحراء الشرقية"),
    item("trip-1", 4, "10:00", "تسجيل المغادرة والعودة", "الفندق"),
    // الأقصر وأسوان
    item("trip-2", 0, "08:00", "معبد الكرنك", "الأقصر"),
    item("trip-2", 0, "16:00", "معبد الأقصر وطريق الكباش", "الأقصر"),
    item("trip-2", 1, "07:00", "وادي الملوك ومعبد حتشبسوت", "البر الغربي"),
    item("trip-2", 2, "09:00", "معبد إدفو", "إدفو"),
    item("trip-2", 3, "09:00", "معبد كوم أمبو", "كوم أمبو"),
    item("trip-2", 4, "08:00", "معبد فيلة والسد العالي", "أسوان"),
    item("trip-2", 4, "17:00", "فلوكة وقت الغروب", "النيل — أسوان"),
    item("trip-2", 5, "10:00", "القرية النوبية والسوق", "أسوان"),
    // الإسكندرية (خلصت)
    item("trip-3", 0, "12:00", "الوصول والغدا", "بحري", true),
    item("trip-3", 0, "17:00", "قلعة قايتباي", "الأنفوشي", true),
    item("trip-3", 1, "10:00", "مكتبة الإسكندرية", "الشاطبي", true),
    item("trip-3", 1, "19:00", "تمشية على الكورنيش", "الكورنيش", true),
    item("trip-3", 2, "11:00", "العودة", "محطة الرمل", true),
  ];
}

List<TripExpense> seedExpenses() {
  var counter = 0;
  TripExpense expense(String tripId, String title, double amount,
      String category, int daysFromNow) {
    counter++;
    return TripExpense(
      id: "seed-exp-$counter",
      tripId: tripId,
      title: title,
      amount: amount,
      category: category,
      date: _inDays(daysFromNow),
    );
  }

  return [
    expense("trip-1", "حجز الفندق (4 ليالي)", 7600, "إقامة", -6),
    expense("trip-1", "حجز رحلة الجفتون", 1100, "أنشطة وجولات", -3),
    expense("trip-1", "بنزين السفر (تقديري)", 900, "مواصلات", -1),
    expense("trip-2", "عربون الكروز", 6000, "إقامة", -10),
    expense("trip-2", "تذاكر قطار النوم", 2400, "مواصلات", -8),
    expense("trip-3", "فندق ليلتين", 2600, "إقامة", -42),
    expense("trip-3", "أكل وكافيهات", 1450, "أكل وشرب", -39),
    expense("trip-3", "مواصلات داخلية", 380, "مواصلات", -39),
    expense("trip-3", "هدايا", 520, "تسوق وهدايا", -38),
  ];
}

List<PackingItem> seedPacking() {
  var counter = 0;
  PackingItem item(String tripId, String title, String category,
      [bool packed = false]) {
    counter++;
    return PackingItem(
      id: "seed-pack-$counter",
      tripId: tripId,
      title: title,
      category: category,
      packed: packed,
    );
  }

  return [
    // الغردقة
    item("trip-1", "بطاقة الرقم القومي", "مستندات وفلوس", true),
    item("trip-1", "كاش وكارت بنكي", "مستندات وفلوس", true),
    item("trip-1", "مايوه وفوطة بحر", "ملابس"),
    item("trip-1", "تيشيرتات وشورتات", "ملابس"),
    item("trip-1", "كريم واقي شمس", "عناية شخصية"),
    item("trip-1", "نضارة شمس", "أخرى"),
    item("trip-1", "شاحن موبايل وباور بانك", "إلكترونيات"),
    item("trip-1", "أدوية أساسية", "عناية شخصية"),
    item("trip-1", "حذاء مريح للمشي", "ملابس"),
    // الأقصر وأسوان
    item("trip-2", "بطاقة الرقم القومي", "مستندات وفلوس"),
    item("trip-2", "هدوم قطنية خفيفة", "ملابس"),
    item("trip-2", "طاقية وكريم شمس", "عناية شخصية"),
    item("trip-2", "كاميرا وشاحن", "إلكترونيات"),
    item("trip-2", "ازازة مية قابلة لإعادة الملء", "أخرى"),
    // الإسكندرية
    item("trip-3", "بطاقة الرقم القومي", "مستندات وفلوس", true),
    item("trip-3", "جاكيت خفيف", "ملابس", true),
    item("trip-3", "شاحن موبايل", "إلكترونيات", true),
  ];
}
