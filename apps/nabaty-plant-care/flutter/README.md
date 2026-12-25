![Nabaty Plant Care](docs/banner.svg)

# نباتي — Nabaty Plant Care

An Arabic-first (RTL) houseplant care app: track each plant's watering and fertilizing schedule computed from the last-done date plus its interval, see what needs care today, mark plants watered/fertilized in one tap, and keep a full care history — all offline with local persistence.

## ✨ المميزات

- **جداول ري وتسميد محسوبة تلقائيًا**: تاريخ آخر ري/تسميد + الفترة = الموعد الجاي، مع تنبيه للمتأخر.
- **قائمة «عناية النهاردة»**: النباتات اللي محتاجة ري أو تسميد دلوقتي في مكان واحد.
- **أزرار سريعة** «سقيتها» و«سمّدتها» بتحدّث الموعد الجاي وتسجل في السجل فورًا.
- **سجل عناية كامل** بكل مرات الري والتسميد وتواريخها.
- **إضافة وتعديل وحذف** نباتات بالنوع والمكان وفترات الري والتسميد وملاحظات.
- **بحث وفلترة** بالاسم والنوع والمكان أو «محتاجة ري/تسميد»، وبيانات تجريبية لنباتات منزلية شائعة بأسماء عربية (مونستيرا، نعناع، ريحان، بوتس...).
- **واجهة عربية كاملة RTL** بتصميم Material 3، مع **وضع ليلي** بيتحفظ على الجهاز.
- **حفظ محلي** بـ `shared_preferences` (JSON) — البيانات بتفضل موجودة بعد قفل التطبيق، والتطبيق بيشتغل أوفلاين بالكامل من غير أي صور خارجية.

## 📸 صور من التطبيق

> معاينة للتصميم (design previews) — رسومات توضيحية لشكل الشاشات، مش لقطات من تشغيل فعلي.

| الشاشة الرئيسية | شاشة ثانية |
|---|---|
| ![معاينة ١](docs/preview-1.svg) | ![معاينة ٢](docs/preview-2.svg) |

## 🛠 التقنيات المستخدمة

- **Flutter** + **Dart** (Material 3)
- **shared_preferences** للحفظ المحلي بصيغة JSON
- إدارة حالة بـ `ChangeNotifier` من غير مكتبات خارجية إضافية
- أيقونات Material فقط، من غير صور خارجية

## ▶️ التشغيل

```bash
flutter pub get
flutter run
```

لتشغيل الاختبارات:

```bash
flutter test
```

> لو مجلدات المنصات (`android/` و`ios/`) مش موجودة في نسختك، ولّدها مرة واحدة
> بـ `flutter create .` — الأمر ده بيضيف ملفات المنصات من غير ما يمس كود `lib/`.

## 📁 هيكل المشروع

```
lib/
  main.dart
  models/models.dart      # Plant, CareLogEntry + schedule logic
  data/seed.dart          # common houseplants seed data
  state/app_state.dart    # ChangeNotifier + shared_preferences JSON
  screens/                # today, plants, history
  widgets/common.dart
  theme/app_theme.dart    # leaf green / cream
test/logic_test.dart
```

## 🌐 ديمو ويب

`demo/index.html` — ديمو عربي RTL شغال في المتصفح بالوظيفة الأساسية
(ري/تسميد مجدول، عناية اليوم، سجل، بحث) مع حفظ `localStorage`.
افتحه مباشرة في المتصفح.

> `docs/preview.svg` معاينة تصميم توضيحية إضافية — ليست لقطة شاشة فعلية.
