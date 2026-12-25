import '../models/models.dart';

List<Plant> seedPlants() {
  final now = DateTime.now();
  DateTime daysAgo(int d) => DateTime(now.year, now.month, now.day - d);
  return [
    Plant(
        id: 'p1',
        name: 'مونستيرا الصالون',
        species: 'مونستيرا (Monstera deliciosa)',
        location: 'الصالون جنب الشباك',
        waterIntervalDays: 7,
        fertilizeIntervalDays: 30,
        lastWatered: daysAgo(7),
        lastFertilized: daysAgo(20),
        notes: 'بتحب نور غير مباشر ورطوبة'),
    Plant(
        id: 'p2',
        name: 'نعناع المطبخ',
        species: 'نعناع بلدي',
        location: 'شباك المطبخ',
        waterIntervalDays: 2,
        fertilizeIntervalDays: 21,
        lastWatered: daysAgo(1),
        lastFertilized: daysAgo(21)),
    Plant(
        id: 'p3',
        name: 'صبار البلكونة',
        species: 'صبار (Cactus)',
        location: 'البلكونة',
        waterIntervalDays: 14,
        fertilizeIntervalDays: 60,
        lastWatered: daysAgo(10),
        lastFertilized: daysAgo(45),
        notes: 'ري قليل جدًا في الشتا'),
    Plant(
        id: 'p4',
        name: 'ريحان المدخل',
        species: 'ريحان',
        location: 'المدخل',
        waterIntervalDays: 3,
        fertilizeIntervalDays: 21,
        lastWatered: daysAgo(3),
        lastFertilized: daysAgo(10)),
    Plant(
        id: 'p5',
        name: 'فيكس المكتب',
        species: 'فيكس ليراتا (Fiddle Leaf Fig)',
        location: 'جنب المكتب',
        waterIntervalDays: 7,
        fertilizeIntervalDays: 30,
        lastWatered: daysAgo(4),
        lastFertilized: daysAgo(30)),
    Plant(
        id: 'p6',
        name: 'بوتس غرفة النوم',
        species: 'بوتس (Pothos)',
        location: 'رف غرفة النوم',
        waterIntervalDays: 5,
        fertilizeIntervalDays: 30,
        lastWatered: daysAgo(2),
        lastFertilized: daysAgo(15)),
  ];
}

List<CareLogEntry> seedLog() {
  final now = DateTime.now();
  DateTime daysAgo(int d) => DateTime(now.year, now.month, now.day - d);
  return [
    CareLogEntry(
        id: 'l1',
        plantId: 'p2',
        plantName: 'نعناع المطبخ',
        type: 'ري',
        date: daysAgo(1)),
    CareLogEntry(
        id: 'l2',
        plantId: 'p6',
        plantName: 'بوتس غرفة النوم',
        type: 'ري',
        date: daysAgo(2)),
    CareLogEntry(
        id: 'l3',
        plantId: 'p5',
        plantName: 'فيكس المكتب',
        type: 'تسميد',
        date: daysAgo(30)),
  ];
}
