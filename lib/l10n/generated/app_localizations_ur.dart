// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get appTitle => 'حق ساتھی';

  @override
  String get bootstrapMissingConfig =>
      'ڈیولپمنٹ کی ترتیبات موجود نہیں ہیں۔ مقامی ترتیبات چیک کریں اور ایپ دوبارہ شروع کریں۔';

  @override
  String get bootstrapWrongProject =>
      'ایپ منظور شدہ ڈیولپمنٹ پروجیکٹ کے لیے ترتیب نہیں دی گئی۔ مقامی ترتیبات چیک کریں اور دوبارہ شروع کریں۔';

  @override
  String get bootstrapWrongKey =>
      'ڈیولپمنٹ کی پبلش ایبل کلید غلط ہے یا منظور شدہ کلید نہیں ہے۔ مقامی ترتیبات چیک کریں اور دوبارہ شروع کریں۔';

  @override
  String get bootstrapInitFailed =>
      'حق ساتھی اپنی ڈیولپمنٹ سروس شروع نہیں کر سکی۔ اپنا کنکشن چیک کریں اور ایپ دوبارہ شروع کریں۔';

  @override
  String get authInvalidCredentials =>
      'سائن ان نہیں ہو سکا۔ اپنی معلومات چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get authNetworkFailure =>
      'کنکشن دستیاب نہیں ہے۔ کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get authRateLimited =>
      'بہت زیادہ کوششیں ہوئیں۔ کچھ دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get authSessionExpired =>
      'آپ کا سیشن ختم ہو گیا ہے۔ دوبارہ سائن ان کریں۔';

  @override
  String get authProviderUnavailable =>
      'سائن ان سروس نہیں کھل سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get authUnexpectedFailure => 'عمل جاری نہیں ہو سکا۔ دوبارہ کوشش کریں۔';
}
