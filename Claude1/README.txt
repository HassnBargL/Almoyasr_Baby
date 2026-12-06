التشغيل:
1) فك الضغط وافتح الترمنال داخل المجلد simple_ledger
2) flutter create --platforms=android,ios --org com.example .
   (ينشئ مجلدي android و ios ولا يمس ملفات lib و pubspec)
3) flutter pub get
4) flutter run

مهم (الإعلان المتحرك):
- في android/app/src/main/AndroidManifest.xml أضف قبل وسم <application>:
    <uses-permission android:name="android.permission.INTERNET"/>
  (بدونها لن يقرأ الإعلان ملف التحكم في نسخة release)
- للتحكم عن بعد: ضع ملف JSON على استضافتك وضع رابطه في kPromoConfigUrl داخل lib/promo_banner.dart

النسخ الاحتياطي: من القائمة (⋮) أعلى الشاشة الرئيسية: تصدير / استيراد.
الملف JSON يمكن نقله لأي موبايل آخر عليه التطبيق واستيراده.

تصدير Excel: من زر "نسخة احتياطية" ثم "تصدير إلى Excel" (ملف CSV يفتح في Excel).
