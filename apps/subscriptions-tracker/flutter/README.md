# اشتراكاتي — Subscriptions Tracker

تطبيق Flutter عربي (RTL) لتتبع كل اشتراكاتك في مكان واحد: السعر والدورة (شهرية/سنوية) وتاريخ التجديد والفئة، مع إجمالي شهري مكافئ وإجمالي سنوي، وتنبيه واضح للاشتراكات اللي قربت تتجدد قبل ما يتخصم منك.

An Arabic-first Flutter subscription tracker: price, monthly/yearly cycle, renewal date and category per subscription, with monthly-equivalent and yearly totals plus a near-renewal alert — persisted locally.

## ✨ المميزات

- **اشتراكات كاملة**: اسم وسعر ودورة شهرية/سنوية وتاريخ تجديد وفئة، مع إضافة وحذف وبحث بالاسم أو الفئة.
- **إجماليات حقيقية**: إجمالي شهري مكافئ (السنوي ÷ ١٢) وإجمالي سنوي (الشهري × ١٢) بيتحسبوا تلقائيًا.
- **تنبيه قرب التجديد**: أي اشتراك تجديده خلال أسبوع (أو فات) بيظهر بعلامة تحذير وبطاقة تنبيه فوق القائمة.
- **زر «اتجدد»** بيرحّل تاريخ التجديد دورة كاملة لقدام بعد ما الاشتراك يتجدد فعلًا.
- **بيانات مثال موسومة**: ٤ اشتراكات تجريبية عليها علامة «بيانات مثال» عشان تمسحها وتبدأ ببياناتك.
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
> flutter create --project-name subscriptions_tracker .
> ```

## 📁 هيكل المشروع

```
lib/
├── main.dart
├── models/models.dart
├── data/seed.dart
├── state/app_state.dart
├── screens/subscriptions_screen.dart
├── widgets/common.dart
└── theme/app_theme.dart
test/logic_test.dart
demo/index.html        # ديمو ويب عربي RTL
docs/preview.svg       # معاينة تصميم (ليست لقطة شاشة)
```
