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
  String get bootstrapUnsupportedBuild =>
      'یہ بلڈ ریلیز کے لیے تیار نہیں ہے۔ ڈیولپمنٹ بلڈ استعمال کریں۔';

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

  @override
  String get getStarted => 'شروع کریں';

  @override
  String get signInTitle => 'حق ساتھی میں خوش آمدید';

  @override
  String get signInDescription =>
      'گوگل یا فیس بک کے ساتھ جاری رکھیں۔ اگر آپ کا اکاؤنٹ نہیں ہے تو شہری اکاؤنٹ بنایا جا سکتا ہے۔ سائن ان کے بعد آپ کے اکاؤنٹ کی رسائی چیک کی جائے گی۔';

  @override
  String get registrationMode => 'اکاؤنٹ بنائیں';

  @override
  String get signInMode => 'سائن ان';

  @override
  String get chooseRegistration => 'شامل ہونے کا طریقہ منتخب کریں';

  @override
  String get citizenChoice => 'شہری';

  @override
  String get lawyerChoice => 'وکیل';

  @override
  String get citizenChoiceHelp =>
      'قانونی معلومات حاصل کریں اور وکلا سے رابطہ کریں۔';

  @override
  String get lawyerChoiceHelp => 'بطور وکیل درخواست دینے میں دلچسپی ظاہر کریں۔';

  @override
  String get abandonedProvider =>
      'آپ کا انتخاب ختم کر دیا گیا ہے۔ براؤزر اب بھی کھلا ہو سکتا ہے۔ دوبارہ سائن ان سے پہلے اسے بند کریں۔ دیر سے واپسی پر دوبارہ انتخاب ضروری ہو سکتا ہے۔';

  @override
  String get browserClosed => 'میں نے براؤزر بند کر دیا ہے';

  @override
  String get chooseAgain =>
      'واپسی کو آپ کے تازہ انتخاب سے یقینی طور پر نہیں ملایا جا سکا۔ اس اکاؤنٹ کے لیے دوبارہ انتخاب کریں۔';

  @override
  String get chooseRegistrationAgain => 'رجسٹریشن کی دلچسپی منتخب کریں';

  @override
  String get confirmRegistration => 'اپنے انتخاب کی تصدیق کریں';

  @override
  String get confirmCitizen => 'آپ نے بطور شہری شامل ہونا منتخب کیا۔';

  @override
  String get confirmLawyer => 'آپ نے بطور وکیل درخواست دینا منتخب کیا۔';

  @override
  String get registrationAuthority =>
      'آپ کے موجودہ اکاؤنٹ اور درخواست کی حیثیت رسائی کا تعین کرتی ہے۔ وکیل کی درخواست کا علیحدہ فارم ابھی دستیاب نہیں۔ منتظم کی منظوری ضروری ہے؛ یہاں کوئی درخواست جمع نہیں ہوتی۔';

  @override
  String get serverCitizen => 'موجودہ اکاؤنٹ: شہری';

  @override
  String get serverLawyer => 'موجودہ اکاؤنٹ: وکیل';

  @override
  String get serverAdmin => 'موجودہ اکاؤنٹ: منتظم';

  @override
  String get applicationPending => 'وکیل کی درخواست: جائزہ زیر التوا';

  @override
  String get applicationRejected =>
      'وکیل کی درخواست: مسترد؛ درستگی اور دوبارہ جمع کرانے کے لیے آئندہ درخواست فارم درکار ہوگا۔';

  @override
  String get confirmChoice => 'تصدیق کریں اور جاری رکھیں';

  @override
  String get discardChoice => 'انتخاب ختم کریں';

  @override
  String get signInGoogle => 'گوگل کے ساتھ جاری رکھیں';

  @override
  String get signInFacebook => 'فیس بک کے ساتھ جاری رکھیں';

  @override
  String get openingProvider => 'سائن ان کھل رہا ہے…';

  @override
  String get waitingProvider =>
      'براؤزر میں سائن ان مکمل کریں، پھر حق ساتھی پر واپس آئیں۔ اگر آپ نے منسوخ کیا ہے تو دوبارہ کوشش کریں۔';

  @override
  String get returnToSignIn => 'سائن ان پر واپس جائیں';

  @override
  String get retry => 'دوبارہ کوشش کریں';

  @override
  String get signOut => 'سائن آؤٹ';

  @override
  String get checkingAccount => 'آپ کا اکاؤنٹ چیک کیا جا رہا ہے…';

  @override
  String get accountError =>
      'اکاؤنٹ چیک نہیں ہو سکا۔ کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get accountRestricted =>
      'اس وقت اس اکاؤنٹ کے لیے ورک اسپیس دستیاب نہیں ہے۔';

  @override
  String get accountInactive =>
      'یہ اکاؤنٹ غیر فعال ہے۔ سائن آؤٹ کریں یا بعد میں دوبارہ کوشش کریں۔';

  @override
  String get lawyerSuspended =>
      'یہ وکیل اکاؤنٹ معطل ہے۔ بحالی کے لیے منتظم کا جائزہ ضروری ہے۔';

  @override
  String get accountReady =>
      'آپ سائن ان ہیں۔ آپ کا ورک اسپیس ابھی دستیاب نہیں ہے۔';

  @override
  String get consentTitle => 'رازداری اور تحفظ';

  @override
  String get consentEnglishNotice =>
      'ڈیولپمنٹ کے لیے یہ رضامندی صرف انگریزی میں دستیاب ہے۔ اردو متن کا جائزہ باقی ہے۔';

  @override
  String get consentUnavailable =>
      'مطلوبہ رضامندی کا متن اس ایپ میں دستیاب نہیں۔ بعد میں دوبارہ کوشش کریں۔';

  @override
  String get consentAccept => 'قبول کریں اور جاری رکھیں';

  @override
  String get consentDecline => 'قبول نہ کریں';

  @override
  String get consentDeclined =>
      'موجودہ رضامندی قبول کرنے تک متعلقہ سہولیات دستیاب نہیں ہوں گی۔';

  @override
  String get consentReview => 'رضامندی پڑھیں';

  @override
  String get consentFailure =>
      'آپ کی رضامندی محفوظ نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get consentSaving => 'آپ کا انتخاب محفوظ کیا جا رہا ہے…';
}
