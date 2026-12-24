// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get deleteQuestionHistory => 'سوالات کی تاریخ حذف کریں';

  @override
  String get deleteQuestionHistoryConfirmation =>
      'اپنے محفوظ سوالات حذف کریں؟ مشاورت کی درخواستیں اور مشترکہ مقدمات حذف نہیں ہوں گے۔ اس عمل کو واپس نہیں لیا جا سکتا۔';

  @override
  String get questionHistoryDeleted =>
      'محفوظ سوالات حذف کر دیے گئے ہیں۔ حذف کرنے کے دوران شامل کیے گئے سوالات باقی رہ سکتے ہیں۔';

  @override
  String get questionHistoryUnconfirmed =>
      'حذف ہونے کی تصدیق نہیں ہو سکی۔ ممکن ہے تاریخ پہلے ہی خالی ہو یا رسائی بدل گئی ہو۔ اپنا اکاؤنٹ چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get settingsTitle => 'ترتیبات';

  @override
  String get settingsLanguage => 'زبان';

  @override
  String get settingsTextSize => 'متن کا سائز';

  @override
  String get settingsTextNormal => 'معمول';

  @override
  String get settingsTextLarge => 'بڑا';

  @override
  String get settingsDarkMode => 'ڈارک موڈ';

  @override
  String get localCityTitle => 'شہر کے مقام کا پیش نظارہ';

  @override
  String get localCityNotice =>
      'صرف مقامی پیش نظارہ۔ ماخذ سے جانچے گئے چار شہر عارضی ہیں؛ فاصلہ دستیاب نہیں اور آپ کی تلاش تبدیل نہیں ہوتی۔';

  @override
  String get localCityInput => 'شہر کا درست نام (انگریزی یا اردو)';

  @override
  String get localCityCheck => 'شہر مقامی طور پر دیکھیں';

  @override
  String get localCityLoading => 'جانچ جاری ہے…';

  @override
  String get localCityUnavailable =>
      'کوئی عارضی شہر نہیں ملا۔ فاصلہ دستیاب نہیں۔';

  @override
  String get localCityError =>
      'شہروں کا مقامی ریکارڈ نہیں کھل سکا۔ دوبارہ کوشش کریں؛ فاصلہ دستیاب نہیں۔';

  @override
  String get localCityAmbiguous =>
      'اس نام کے کئی مقامات ہیں۔ عارضی شہر واضح طور پر منتخب کریں۔';

  @override
  String get localCitySelected =>
      'پیش نظارے کے لیے عارضی شہر منتخب ہے۔ فاصلہ دستیاب نہیں۔';

  @override
  String get localCityAttribution =>
      'شہری معلومات: GeoNames (geonames.org)، CC BY 4.0 (creativecommons.org/licenses/by/4.0/)۔ ترمیم: پاکستانی مقامات اور نام منتخب کیے گئے؛ تخمینی اور آزادانہ طور پر غیر تصدیق شدہ۔';

  @override
  String get directoryExperienceFilter => 'کام کا تجربہ';

  @override
  String get directoryExperienceUnderOne => 'ایک سال سے کم';

  @override
  String get directoryExperienceOneToFour => '۱ تا ۴ سال';

  @override
  String get directoryExperienceFiveToNine => '۵ تا ۹ سال';

  @override
  String get directoryExperienceTenToFourteen => '۱۰ تا ۱۴ سال';

  @override
  String get directoryExperienceFifteenToNineteen => '۱۵ تا ۱۹ سال';

  @override
  String get directoryExperienceTwentyPlus => '۲۰ یا زیادہ سال';

  @override
  String get directoryPashto => 'پشتو';

  @override
  String get directoryFreeOnly => 'صرف مفت مقدمات';

  @override
  String get portfolioExperienceLabel => 'تجربہ';

  @override
  String portfolioYearsValue(int years) {
    return '$years سال';
  }

  @override
  String get portfolioConsultationLabel => 'مشاورت';

  @override
  String portfolioFeeValue(String amount) {
    return '$amount روپے';
  }

  @override
  String get directoryFilterTitle => 'فلٹر کریں';

  @override
  String get directoryFilterApply => 'فلٹر لگائیں';

  @override
  String get citizenNavRights => 'حقوق';

  @override
  String get citizenNavEmergency => 'ہنگامی';

  @override
  String get citizenNavLawyers => 'وکلاء';

  @override
  String get citizenNavHistory => 'تاریخچہ';

  @override
  String get portfolioOpen => 'پروفائل';

  @override
  String get portfolioTitle => 'وکیل کا پروفائل';

  @override
  String get portfolioVerified => 'تصدیق شدہ';

  @override
  String get portfolioAvailable => 'دستیاب';

  @override
  String get portfolioNotAvailable => 'درخواستیں قبول نہیں کر رہے';

  @override
  String get portfolioLoading => 'وکیل کا پروفائل لوڈ ہو رہا ہے…';

  @override
  String get portfolioError =>
      'وکیل کا پروفائل لوڈ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get portfolioUnavailable => 'اس وکیل کا پروفائل اب دستیاب نہیں ہے۔';

  @override
  String get portfolioAbout => 'تعارف';

  @override
  String get portfolioCourtsLanguages => 'عدالتیں اور زبانیں';

  @override
  String get portfolioEducation => 'تعلیم';

  @override
  String get portfolioHighlights => 'وکیل کی فراہم کردہ مقدمات کی جھلکیاں';

  @override
  String get portfolioOffice => 'دفتر';

  @override
  String get portfolioDirections => 'راستہ دیکھیں';

  @override
  String get portfolioDirectionsError =>
      'دفتر کا مقام کسی نقشے کی ایپ میں نہیں کھل سکا۔';

  @override
  String get portfolioNoPin => 'دفتر کا مقام شیئر نہیں کیا گیا۔';

  @override
  String get portfolioPhonePrivacy =>
      'فون نمبر صرف درخواست قبول ہونے اور نمبر کے مالک کی واضح اجازت کے بعد دستیاب ہوتا ہے۔';

  @override
  String get directoryTitle => 'وکیل تلاش کریں';

  @override
  String get directorySearch => 'وکیل کے نام سے تلاش کریں';

  @override
  String get directoryCity => 'شہر (اختیاری)';

  @override
  String get directoryMaximumFee => 'زیادہ سے زیادہ مشاورتی فیس (روپے)';

  @override
  String get directoryInvalidFee =>
      'روپوں میں صفر یا اس سے زیادہ پوری رقم درج کریں۔';

  @override
  String get directoryApply => 'تلاش کریں';

  @override
  String get directoryReset => 'فلٹرز ختم کریں';

  @override
  String get directoryIntro =>
      'ہنگامی صورت حال نہیں؟ آپ پھر بھی کسی بھی قانونی سوال پر وکیل سے بات کر سکتے ہیں۔';

  @override
  String get directoryLoading => 'وکیل تلاش کیے جا رہے ہیں…';

  @override
  String get directoryError =>
      'وکلاء لوڈ نہیں ہو سکے۔ اپنا انٹرنیٹ کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get directoryCategories => 'شعبے';

  @override
  String get directoryAll => 'تمام شعبے';

  @override
  String get directoryAvailable => 'دستیاب وکلاء';

  @override
  String get directoryEmpty =>
      'آپ کی تلاش کے مطابق کوئی دستیاب وکیل نہیں ملا۔ دوسرا شہر آزمائیں یا فلٹرز ختم کریں۔';

  @override
  String get directoryPrevious => 'پچھلا صفحہ';

  @override
  String get directoryNext => 'اگلا صفحہ';

  @override
  String get directoryUnnamed => 'نام فراہم نہیں کیا گیا';

  @override
  String directoryExperience(int years) {
    return 'تجربہ: $years سال';
  }

  @override
  String directoryFee(String amount) {
    return 'مشاورتی فیس: $amount روپے';
  }

  @override
  String get directoryProBono => 'مفت مقدمات قبول کرتے ہیں';

  @override
  String get directoryLanguages => 'زبانیں';

  @override
  String get directoryEnglish => 'انگریزی';

  @override
  String get directoryUrdu => 'اردو';

  @override
  String get adminReviewTitle => 'وکیل کی تصدیق';

  @override
  String get adminReviewLoading => 'درخواستیں لوڈ ہو رہی ہیں…';

  @override
  String get adminReviewError =>
      'درخواستیں لوڈ نہیں ہو سکیں۔ اپنی رسائی چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get adminReviewUncertain =>
      'فیصلے کی تصدیق نہیں ہو سکی۔ دوبارہ کوشش سے پہلے فہرست تازہ کریں۔';

  @override
  String get adminReviewEmpty => 'جائزے کے لیے کوئی درخواست موجود نہیں۔';

  @override
  String get adminReviewUnnamed => 'نام فراہم نہیں کیا گیا';

  @override
  String get adminReviewNameMissing =>
      'نام کے بغیر یہ درخواست منظور نہیں ہو سکتی۔ اسے وجہ کے ساتھ مسترد کریں تاکہ درخواست گزار نام شامل کر سکے۔';

  @override
  String get adminReviewSubmitted => 'جمع کرائی گئی';

  @override
  String get adminReviewCity => 'شہر';

  @override
  String get adminReviewApprove => 'منظور کریں اور پروفائل شائع کریں';

  @override
  String get adminReviewReject => 'وجہ کے ساتھ مسترد کریں';

  @override
  String get adminReviewReason => 'مسترد کرنے کی وجہ';

  @override
  String get adminReviewConfirm =>
      'تصدیق کریں کہ آپ نے جمع کرائے گئے لائسنس کی آزادانہ جانچ کی ہے۔ منظوری سے پروفائل شائع ہو جائے گا۔';

  @override
  String adminApplicationsPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count درخواستیں زیرِ جائزہ',
      one: '1 درخواست زیرِ جائزہ',
    );
    return '$_temp0';
  }

  @override
  String get lawyerApplicationTitle => 'وکیل کی درخواست';

  @override
  String get applicationIntro =>
      'منتظم کے جائزے کے لیے اپنا پورا نام، لائسنس نمبر اور بار کونسل جمع کرائیں۔ منظوری تک آپ شہری رہیں گے۔';

  @override
  String get applicationName => 'پورا نام';

  @override
  String get applicationNameNote =>
      'جائزے کے دوران یا منظوری کے بعد آپ یہ نام تبدیل نہیں کر سکتے۔';

  @override
  String get applicationNameRequired =>
      'اپنا پورا نام حروف میں، ایک ہی سطر پر لکھیں۔ زیادہ سے زیادہ 120 حروف۔';

  @override
  String get applicationLicense => 'جمع کردہ لائسنس نمبر';

  @override
  String get applicationCouncil => 'بار کونسل';

  @override
  String get applicationRequired => 'مقررہ حد میں ایک سطر پر معلومات درج کریں۔';

  @override
  String get applicationSend => 'درخواست جمع کریں';

  @override
  String get applicationResubmit => 'درخواست دوبارہ جمع کریں';

  @override
  String get applicationLoading => 'آپ کی درخواست لوڈ ہو رہی ہے…';

  @override
  String get applicationSaving => 'آپ کی درخواست جمع ہو رہی ہے…';

  @override
  String get applicationFailed =>
      'درخواست لوڈ نہیں ہو سکی۔ کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get applicationUncertain =>
      'درخواست جمع ہونے کی تصدیق نہیں ہو سکی۔ دوبارہ کوشش سے پہلے درخواست کی حیثیت چیک کریں۔';

  @override
  String get applicationReason => 'مسترد کرنے کی وجہ';

  @override
  String get applicationStatusPending =>
      'آپ کی درخواست منتظم کے جائزے کے لیے زیر التوا ہے۔';

  @override
  String get applicationStatusRejected =>
      'آپ کی درخواست مسترد ہو گئی۔ دوبارہ جمع کرانے سے پہلے معلومات درست کریں۔';

  @override
  String get myProfile => 'میرا پروفائل';

  @override
  String get profileTitle => 'پروفائل اور ترتیبات';

  @override
  String get profileSignedInGoogle => 'گوگل کے ذریعے سائن ان';

  @override
  String get profileSignedInFacebook => 'فیس بک کے ذریعے سائن ان';

  @override
  String get profileFamilyAlert => 'فیملی الرٹ';

  @override
  String get profilePhoneHelper =>
      'وکیل اسے درخواست قبول کرنے کے بعد بھی صرف تب دیکھ سکتا ہے جب آپ اسے شیئر کریں۔';

  @override
  String get profileStorageNote =>
      'محفوظ: آپ کی پروفائل، درخواستیں اور شکایات۔ محفوظ نہیں: آپ کے سوالات اور آپ کا مقام۔';

  @override
  String get profileArticleCountNote =>
      'ہم گنتے ہیں کہ کوئی آرٹیکل کتنی بار کھولا گیا، آپ کے نام اور آپ کے سوال کے بغیر۔';

  @override
  String get profileGoogle => 'گوگل اکاؤنٹ';

  @override
  String get profileFacebook => 'فیس بک اکاؤنٹ';

  @override
  String get profileName => 'نام';

  @override
  String get profilePhone => 'فون نمبر';

  @override
  String get profileCity => 'میرا شہر';

  @override
  String get profileEmergency => 'ہنگامی رابطہ نمبر';

  @override
  String get profilePrivacy =>
      'وکیل صرف آپ کی درخواست قبول کرنے کے بعد اور آپ کی اجازت سے آپ کا موجودہ فون نمبر دیکھ سکتا ہے۔ نمبر تبدیل کرنے پر نیا نمبر نظر آئے گا۔ ہنگامی رابطہ نمبر نجی رہتا ہے۔';

  @override
  String get profileOptional =>
      'تمام خانے اختیاری ہیں۔ معلومات ہٹانے کے لیے متعلقہ خانہ خالی کر دیں۔';

  @override
  String get profileTextError => 'ایک سطر میں زیادہ سے زیادہ 120 حروف لکھیں۔';

  @override
  String get profilePhoneError =>
      'کم از کم 3 ہندسے اور زیادہ سے زیادہ 32 حروف لکھیں۔ شروع میں + اور نمبر میں خالی جگہ، ڈیش اور قوسین استعمال کر سکتے ہیں۔';

  @override
  String get profileLoading => 'آپ کا پروفائل لوڈ ہو رہا ہے…';

  @override
  String get profileLoadFailure =>
      'آپ کا پروفائل لوڈ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get profileAccessFailure =>
      'پروفائل تک رسائی کی تصدیق نہیں ہو سکی۔ دوبارہ کوشش سے پہلے اپنا اکاؤنٹ اور رضامندی چیک کریں۔';

  @override
  String get profileSave => 'پروفائل محفوظ کریں';

  @override
  String get profileSaving => 'پروفائل محفوظ ہو رہا ہے…';

  @override
  String get profileSaved => 'پروفائل محفوظ ہو گیا۔';

  @override
  String get profileDetailsFailure =>
      'پروفائل میں تبدیلیاں محفوظ ہونے کی تصدیق نہیں ہو سکی۔ کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get profileContactsFailure =>
      'فون نمبروں میں تبدیلیاں محفوظ ہونے کی تصدیق نہیں ہو سکی۔ کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get profilePartial =>
      'نام اور شہر محفوظ ہو گئے۔ فون نمبروں میں تبدیلیاں محفوظ ہونے کی تصدیق نہیں ہو سکی۔';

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
      'آپ کے موجودہ اکاؤنٹ اور درخواست کی حیثیت رسائی کا تعین کرتی ہے۔ منتظم کی منظوری ضروری ہے؛ یہاں کوئی درخواست جمع نہیں ہوتی۔ درخواست دینے کے لیے الگ وکیل درخواست کھولیں۔';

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
      'وکیل کی درخواست: مسترد؛ درستگی اور دوبارہ جمع کرانے کے لیے اپنی درخواست کھولیں۔';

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
