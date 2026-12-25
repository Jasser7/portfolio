![مكتبتي](docs/banner.svg)

# مكتبتي — Maktabaty Books

تطبيق Flutter عربي (RTL) لإدارة مكتبتك الشخصية: كتب بالمؤلف وعدد الصفحات والتصنيف، حالة قراءة (أريد قراءته / أقرأه الآن / انتهيت منه)، تقدم بالصفحة الحالية مع نسبة مئوية، تقييم بالنجوم وملاحظات لكل كتاب، بحث وفلترة، وإحصائيات قراءة — مع بيانات تجريبية من كتب عربية حقيقية.

An Arabic-first Flutter personal library: books with author, pages and genre, reading status, page-based progress with percentage, star ratings and per-book notes, search and filters, plus reading statistics — seeded with real Arabic books and persisted locally.

## ✨ المميزات

- **مكتبة شخصية**: عنوان ومؤلف وعدد صفحات وتصنيف لكل كتاب، مع إضافة وحذف.
- **حالة القراءة**: أريد قراءته / أقرأه الآن / انتهيت منه، وتتحدث تلقائيًا مع تقدم الصفحات.
- **تقدم القراءة**: الصفحة الحالية بمنزلق أو إدخال مباشر، نسبة مئوية وصفحات متبقية.
- **تقييم بالنجوم** و**ملاحظات** خاصة بكل كتاب.
- **بحث وفلترة** بالعنوان أو المؤلف، وبالحالة والتصنيف.
- **إحصائيات**: إجمالي الكتب والمنتهية والصفحات المقروءة ومتوسط التقييم ونسبة الإنهاء.
- **بيانات جاهزة**: ١٠ كتب عربية حقيقية (محفوظ، الطيب صالح، رضوى عاشور، كنفاني وغيرهم).
- **حفظ محلي** بـ `shared_preferences` (JSON) — البيانات والوضع الليلي بيضلوا بعد قفل التطبيق.
- **وضع ليلي** قابل للتبديل، وواجهة عربية كاملة باتجاه RTL وتصميم Material 3.
- من غير صور خارجية أو إنترنت؛ الأيقونات Material فقط، والتطبيق بيشتغل أوفلاين.

## 📸 صور من التطبيق

> معاينة للتصميم (design previews) — رسومات SVG توضح شكل الشاشات الرئيسية،
> وليست لقطات شاشة فعلية؛ التطبيق لم يُشغَّل بعد على جهاز.

| الشاشة الرئيسية | شاشة أخرى |
| --- | --- |
| ![معاينة 1](docs/preview-1.svg) | ![معاينة 2](docs/preview-2.svg) |

## 🛠 التقنيات المستخدمة

- **Flutter** + **Dart** (Material 3)
- **shared_preferences** للحفظ المحلي بصيغة JSON
- إدارة حالة بـ `ChangeNotifier` من غير مكتبات خارجية إضافية
- دعم العربية واتجاه RTL عبر `flutter_localizations`

## ▶️ التشغيل

```bash
flutter pub get
flutter run
```

لتشغيل الاختبارات:

```bash
flutter test
```

> لو مجلدات المنصات (`android/` و`ios/`) مش موجودة في نسختك، ولّدها مرة
> واحدة بالأمر اللي تحت؛ بيضيف ملفات المنصات من غير ما يمس كود `lib/`:
>
> ```bash
> flutter create --project-name maktabaty_books .
> ```

## 📁 هيكل المشروع

```
lib/
├── main.dart
├── models/models.dart
├── data/seed.dart
├── state/app_state.dart
├── screens/ (books, book_detail, stats)
└── widgets/ (common, book_card)
test/logic_test.dart
docs/ (banner.svg, preview-1.svg, preview-2.svg)
```

## 🌐 ديمو ويب

`demo/index.html` — ديمو عربي RTL شغال في المتصفح بالوظيفة الأساسية
(كتب، تقدم صفحات، حالة، تقييم، بحث، إحصائيات) مع حفظ `localStorage`.
افتحه مباشرة في المتصفح.

> `docs/preview.svg` معاينة تصميم توضيحية إضافية — ليست لقطة شاشة فعلية.
