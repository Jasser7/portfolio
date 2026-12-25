# صيانة بيتي — Home Maintenance

تطبيق Flutter عربي (RTL) لجدولة صيانة البيت المتكررة قبل ما تتحول لأعطال: كل مهمة بفترة تكرار بالأيام وآخر مرة اتعملت والموعد اللي جاي محسوب تلقائيًا، مع أولوية وتكلفة تقديرية وفلترة للمتأخر والقادم.

An Arabic-first Flutter home-maintenance scheduler: recurring tasks with interval in days, last-done and computed next-due dates, priority, estimated cost, overdue/upcoming filters, and one-tap completion that reschedules — persisted locally.

## ✨ المميزات

- **مهام متكررة** بفترة بالأيام (أسبوع/شهر/٣ شهور/سنة أو أي عدد) وآخر تنفيذ، والموعد القادم بيتحسب تلقائيًا.
- **إنجاز بضغطة** بيعيد جدولة المهمة من النهاردة، فمفيش حسابات يدوية.
- **فلترة** الكل / متأخر / قادم، والترتيب بالأقرب استحقاقًا ثم الأولوية.
- **أولوية وتكلفة تقديرية** لكل مهمة، مع إجمالي تكلفة سنوية تقديرية للبيت كله.
- **تنبيه بصري** للمتأخر واللي قرب يستحق خلال أسبوع، و**بيانات مثال موسومة** للبداية.
- **حفظ محلي** بـ `shared_preferences` (JSON) — البيانات والوضع الليلي بيضلوا بعد قفل التطبيق.
- **وضع ليلي** قابل للتبديل، وواجهة عربية كاملة باتجاه RTL وتصميم Material 3.
- من غير صور خارجية أو إنترنت؛ الأيقونات Material فقط، والتطبيق بيشتغل أوفلاين.
- **ديمو ويب** في `demo/index.html`: نفس الوظيفة الأساسية في المتصفح مع حفظ `localStorage`.

## 📸 معاينة التصميم

> معاينة للتصميم (design preview) — رسم SVG يوضح شكل الشاشة الرئيسية،
> وليست لقطة شاشة فعلية؛ التطبيق لم يُشغَّل بعد على جهاز.

![معاينة التصميم](docs/preview.svg)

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

لتجربة الديمو: افتح `demo/index.html` في المتصفح مباشرة.

> لو مجلدات المنصات (`android/` و`ios/`) مش موجودة في نسختك، ولّدها مرة
> واحدة بالأمر اللي تحت؛ بيضيف ملفات المنصات من غير ما يمس كود `lib/`:
>
> ```bash
> flutter create --project-name home_maintenance .
> ```

## 📁 هيكل المشروع

```
lib/
├── main.dart
├── models/models.dart
├── data/seed.dart
├── state/app_state.dart
├── screens/tasks_screen.dart
├── widgets/common.dart
└── theme/app_theme.dart
test/logic_test.dart
demo/index.html        # ديمو ويب عربي RTL
docs/preview.svg       # معاينة تصميم (ليست لقطة شاشة)
```
