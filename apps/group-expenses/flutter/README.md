# مصاريف جماعية — Group Expenses

تطبيق Flutter عربي (RTL) لتقسيم المصروفات بين صحابك أو أهلك من غير خناقة الحسابات: أعضاء، وكل مصروف بمين دفع ومين مشارك فيه، والتطبيق يحسب رصيد كل واحد ويقترح تسويات بأقل عدد تحويلات ممكن.

An Arabic-first Flutter group expense splitter: members, expenses with payer and participants, per-member balances, and greedy settlements that clear everyone in the fewest transfers — persisted locally.

## ✨ المميزات

- **أعضاء** تضيفهم وتحذفهم، وحذف العضو بينضّف مصروفاته من الحسابات عشان الأرصدة تفضل صح.
- **مصروفات** بالعنوان والمبلغ ومين دفع ومين مشارك، والتقسيم بالتساوي على المشاركين مع نصيب الفرد ظاهر.
- **أرصدة واضحة**: كل عضو ليه كام أو عليه كام، ومجموع الأرصدة دايمًا صفر.
- **تسويات مقترحة بأقل تحويلات**: خوارزمية بتقابل أكبر مديون بأكبر دائن، فالكل يخلص في تحويلات أقل من عدد الأعضاء.
- **بيانات مثال موسومة**: مجموعة ومصروفات تجريبية عليها علامة «بيانات مثال».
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
> flutter create --project-name group_expenses .
> ```

## 📁 هيكل المشروع

```
lib/
├── main.dart
├── models/models.dart
├── data/seed.dart
├── state/app_state.dart
├── screens/ (expenses, balances, members)
├── widgets/common.dart
└── theme/app_theme.dart
test/logic_test.dart
demo/index.html        # ديمو ويب عربي RTL
docs/preview.svg       # معاينة تصميم (ليست لقطة شاشة)
```
