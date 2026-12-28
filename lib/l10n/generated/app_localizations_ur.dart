// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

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
  String get getStarted => 'سائن ان کریں یا اکاؤنٹ بنائیں';

  @override
  String get signInTitle => 'حق ساتھی میں خوش آمدید';

  @override
  String get signInDescription =>
      'گوگل کے ساتھ جاری رکھیں۔ وکیل کی درخواست منظور ہونے تک نیا اکاؤنٹ شہری اکاؤنٹ ہوتا ہے۔';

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
  String get lawyerChoiceHelp =>
      'بطور وکیل فہرست میں شامل ہونے کی درخواست دیں۔';

  @override
  String get serverCitizen => 'موجودہ اکاؤنٹ: شہری';

  @override
  String get signInGoogle => 'گوگل کے ساتھ جاری رکھیں';

  @override
  String get openingProvider => 'سائن ان کھل رہا ہے…';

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
      'یہ اکاؤنٹ ابھی وکیل کے کام کے لیے استعمال نہیں ہو سکتا۔ سائن آؤٹ کریں یا بعد میں دوبارہ کوشش کریں۔';

  @override
  String get accountInactive =>
      'یہ اکاؤنٹ غیر فعال ہے۔ سائن آؤٹ کریں یا بعد میں دوبارہ کوشش کریں۔';

  @override
  String get lawyerSuspended =>
      'یہ وکیل اکاؤنٹ معطل ہے۔ اسے صرف منتظم دوبارہ کھول سکتا ہے۔';

  @override
  String get accountReady => 'آپ سائن ان ہیں۔';

  @override
  String get consentTitle => 'رازداری اور تحفظ';

  @override
  String get consentEnglishNotice =>
      'رازداری کا متن فی الحال صرف انگریزی میں ہے۔ اردو متن کا جائزہ باقی ہے۔';

  @override
  String get consentUnavailable =>
      'ایپ کا یہ ورژن رازداری کا موجودہ متن نہیں دکھا سکتا۔ ایپ اپ ڈیٹ کر کے دوبارہ کوشش کریں۔';

  @override
  String get consentAccept => 'قبول کریں اور جاری رکھیں';

  @override
  String get consentDecline => 'قبول نہ کریں';

  @override
  String get consentDeclined =>
      'اپنا اکاؤنٹ استعمال کرنے کے لیے رازداری کا متن قبول کریں۔ آپ اسے کسی بھی وقت دوبارہ پڑھ سکتے ہیں۔';

  @override
  String get consentReview => 'رازداری کا متن پڑھیں';

  @override
  String get consentFailure =>
      'آپ کا جواب محفوظ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get consentSaving => 'آپ کا جواب محفوظ کیا جا رہا ہے…';

  @override
  String get alreadyRegistered => 'پہلے سے رجسٹرڈ ہیں؟ سائن ان کریں';

  @override
  String get newHere => 'نئے ہیں؟ اکاؤنٹ بنائیں';

  @override
  String get askRights => 'حقوق جانیں';

  @override
  String get emergencyGuide => 'ایمرجنسی گائیڈ';

  @override
  String get offlineNotice =>
      'آپ آف لائن ہیں۔ حقوق اور ایمرجنسی گائیڈ انٹرنیٹ کے بغیر کام کرتے ہیں۔';

  @override
  String get deleteAccount => 'میرا اکاؤنٹ حذف کریں';

  @override
  String get deleteAccountCitizen =>
      'اس سے آپ کا اکاؤنٹ، پروفائل، فون نمبر، درخواستیں اور نوٹسز، اور رازداری کی عبارت کی منظوری کا ریکارڈ حذف ہو جاتا ہے۔ وکیل اپنے مقدمے کا ریکارڈ رکھتا ہے، لیکن آپ کے اکاؤنٹ سے تعلق کے بغیر۔ جن وکلا نے آپ کی درخواستیں قبول کی تھیں انہیں بتایا جاتا ہے کہ آپ کا اکاؤنٹ فعال نہیں۔ آپ کی کی گئی رپورٹیں آپ کے نام کے بغیر 2 سال تک رہتی ہیں۔ اگر آپ کا اکاؤنٹ معطل ہے یا کسی نے آپ کو بلاک کیا ہے تو آپ کے گوگل سائن ان سے بنا ایک کوڈ، معطلی کی وجہ کے ساتھ، 2 سال تک رہتا ہے۔ یہ صرف اس لیے ہے کہ دوبارہ سائن اپ کرنے پر آپ کو پہچانا جا سکے۔';

  @override
  String get deleteAccountLawyer =>
      'اس سے آپ کا اکاؤنٹ، عوامی پروفائل، لائسنس کی تفصیلات، اور نجی مقدمات، نوٹس اور فیس حذف ہو جاتے ہیں۔ جو اپڈیٹس آپ نے مؤکلوں کے ساتھ شیئر کیں وہ ان کے پاس رہتی ہیں۔ جن لوگوں کی درخواستیں آپ نے قبول کی تھیں انہیں بتایا جاتا ہے کہ آپ دستیاب نہیں۔ رپورٹیں اور ایڈمن کے اقدامات آپ کے نام کے بغیر 2 سال تک رہتے ہیں۔ اگر آپ معطل ہیں تو آپ کا لائسنس نمبر اور وجہ بھی 2 سال تک رہتے ہیں۔ اگر کسی نے آپ کو بلاک کیا ہے تو آپ کے گوگل سائن ان سے بنا ایک کوڈ 2 سال تک رہتا ہے۔ یہ صرف اس لیے ہے کہ دوبارہ سائن اپ کرنے پر آپ کو پہچانا جا سکے۔';

  @override
  String get deleteAccountAdmin =>
      'اس سے آپ کا اکاؤنٹ حذف ہو جاتا ہے۔ آپ کے ایڈمن اقدامات کا ریکارڈ آپ کے نام کے بغیر 2 سال تک رہتا ہے۔';

  @override
  String get deleteAccountContinue => 'جاری رکھیں';

  @override
  String get deleteAccountFinal => 'اسے واپس نہیں کیا جا سکتا۔';

  @override
  String get deleteAccountFinalYes => 'ہمیشہ کے لیے حذف کریں';

  @override
  String get deleteAccountKeep => 'میرا اکاؤنٹ رہنے دیں';

  @override
  String get deleteAccountDone => 'آپ کا اکاؤنٹ حذف کر دیا گیا۔';

  @override
  String get deleteAccountLastAdmin =>
      'آپ واحد ایڈمن ہیں۔ اپنا اکاؤنٹ حذف کرنے سے پہلے کوئی اور ایڈمن شامل کریں۔';

  @override
  String get deleteAccountNotAvailable =>
      'حذف کرنے کی سہولت ابھی دستیاب نہیں۔ آپ کا اکاؤنٹ حذف نہیں ہوا۔';

  @override
  String get deleteAccountUnconfirmed =>
      'ہم تصدیق نہیں کر سکے کہ آپ کا اکاؤنٹ حذف ہوا۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String formerSuspension(String date, String council, String reason) {
    return 'اس لائسنس نمبر والا ایک حذف شدہ اکاؤنٹ $date کو معطل کیا گیا تھا ($council)۔ وجہ: $reason';
  }

  @override
  String get notGovernment =>
      'حق ساتھی سرکاری ایپ نہیں ہے۔ یہ قانونی معلومات دیتی ہے، قانونی مشورہ نہیں۔';

  @override
  String get officialConstitution => 'سرکاری آئین کی فائل';

  @override
  String get helplineSources => 'ہیلپ لائن کے ذرائع';

  @override
  String get privacyPolicy => 'رازداری کی پالیسی';

  @override
  String get policyDraft => 'قانونی جائزے کے لیے مسودہ۔ یہ حتمی نہیں ہے۔';

  @override
  String get emergencyFamilyMessage =>
      'حق ساتھی الرٹ: پولیس نے مجھے روکا یا گرفتار کیا ہے۔ براہ کرم میری خبر لیں اور وکیل تک پہنچنے میں میری مدد کریں۔';

  @override
  String get accountAge =>
      'اکاؤنٹ 18 سال یا اس سے زیادہ عمر کے لوگوں کے لیے ہے۔ حقوق کے سوال اور ہنگامی رہنمائی ہر کوئی پڑھ سکتا ہے۔';

  @override
  String get termsTitle => 'استعمال کی شرائط';

  @override
  String get termsDraft => 'مسودہ۔ ابھی کسی وکیل نے اس کا جائزہ نہیں لیا۔';

  @override
  String get termsAccept => 'استعمال کی شرائط قبول کریں';

  @override
  String get consentAlsoTerms =>
      '”قبول کریں اور جاری رکھیں“ دبانے سے آپ نیچے دی گئی استعمال کی شرائط بھی قبول کرتے ہیں۔';

  @override
  String get block => 'بلاک کریں';

  @override
  String get blockTitle => 'اس شخص کو بلاک کریں؟';

  @override
  String get blockWhatItDoes =>
      'ان کے ساتھ کھلی درخواستیں اور فون نمبر کی شیئرنگ ختم ہو جائے گی، اور آپ دونوں ایک دوسرے کو کچھ نیا نہیں بھیج سکیں گے۔ پہلے شیئر ہوئی اپڈیٹس پڑھی جا سکتی ہیں۔ انہیں نہیں بتایا جاتا۔ آپ ترتیبات میں اَن بلاک کر سکتے ہیں۔';

  @override
  String get blockConfirm => 'اس شخص کو بلاک کریں';

  @override
  String get blockDone =>
      'بلاک کر دیا گیا۔ آپ ترتیبات میں اَن بلاک کر سکتے ہیں۔';

  @override
  String get blockFailed =>
      'تصدیق نہیں ہو سکی کہ بلاک ہوا۔ ترتیبات میں بلاک کیے گئے لوگ دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get blockedPeople => 'بلاک کیے گئے لوگ';

  @override
  String get blockedNobody => 'آپ نے کسی کو بلاک نہیں کیا۔';

  @override
  String get blockedNoName => 'بغیر نام کا شخص';

  @override
  String get blockedPeopleError => 'فہرست لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get unblock => 'اَن بلاک کریں';

  @override
  String get unblockFailed =>
      'تصدیق نہیں ہو سکی کہ اَن بلاک ہوا۔ فہرست دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get reportPerson => 'اس شخص کی رپورٹ کریں';

  @override
  String get reportPersonWho =>
      'رپورٹ ایڈمن پڑھتا ہے۔ دوسرا شخص اسے نہیں دیکھتا۔';

  @override
  String get reportPersonReason => 'مسئلہ کیا ہے؟';

  @override
  String get reportPersonDetails => 'تفصیل (اختیاری)';

  @override
  String get reportPersonNeedsReason => 'بتائیں کہ مسئلہ کیا ہے۔';

  @override
  String get reportPersonSend => 'رپورٹ بھیجیں';

  @override
  String get reportPersonSent => 'رپورٹ ایڈمن کو بھیج دی گئی۔';

  @override
  String get reportPersonAlready =>
      'آپ اس شخص کی رپورٹ پہلے ہی کر چکے ہیں۔ ایڈمن نے ابھی فیصلہ نہیں کیا۔';

  @override
  String get reportPersonRefused => 'رپورٹ قبول نہیں ہوئی۔ کچھ نہیں بھیجا گیا۔';

  @override
  String get reportPersonFailed =>
      'تصدیق نہیں ہو سکی کہ رپورٹ بھیجی گئی۔ دوبارہ کوشش کریں۔';

  @override
  String get citizenReportsTitle => 'شہریوں کے بارے میں رپورٹیں';

  @override
  String get citizenReportsNone => 'شہریوں کے بارے میں کوئی کھلی رپورٹ نہیں۔';

  @override
  String get citizenReportsError =>
      'یہ رپورٹیں لوڈ نہیں ہو سکیں۔ دوبارہ کوشش کریں۔';

  @override
  String citizenReportedBy(String name) {
    return 'رپورٹ کرنے والے: $name';
  }

  @override
  String citizenSuspendedName(String name) {
    return 'معطل: $name';
  }

  @override
  String get citizenSuspend => 'اکاؤنٹ معطل کریں';

  @override
  String get citizenSuspendConfirm => 'معطلی کی تصدیق کریں';

  @override
  String get citizenSuspendWhat =>
      'اکاؤنٹ بند ہو جائے گا اور فون نمبر کی شیئرنگ رک جائے گی۔ جن درخواستوں کا جواب نہیں آیا وہ منسوخ ہو جائیں گی۔ قبول شدہ درخواستیں اور مقدمات باقی رہیں گے، اور ان وکلا کو بتایا جائے گا کہ اکاؤنٹ فعال نہیں، وجہ نہیں۔ معطل شخص آپ کی لکھی وجہ پڑھتا ہے۔';

  @override
  String get citizenSuspendWarning =>
      'اپنی وجہ میں رپورٹ کرنے والے کا نام نہ لکھیں۔';

  @override
  String get citizenDismiss => 'رپورٹ خارج کریں';

  @override
  String get citizenConfirm => 'تصدیق کریں';

  @override
  String get citizenReinstate => 'اکاؤنٹ بحال کریں';

  @override
  String get citizenReinstateConfirm => 'بحالی کی تصدیق کریں';

  @override
  String get citizenReason => 'وجہ';

  @override
  String get citizenReasonNeeded => 'وجہ لکھیں۔';

  @override
  String get citizenActionFailed =>
      'تصدیق نہیں ہو سکی کہ کام ہوا۔ دوبارہ کوشش سے پہلے فہرست دیکھیں۔';

  @override
  String get refusedBlocked =>
      'یہ آپ کے اور اس شخص کے درمیان نہ بھیجا جا سکتا ہے نہ شیئر ہو سکتا ہے۔';

  @override
  String get refusedTerms =>
      'پہلے استعمال کی شرائط قبول کریں۔ انہیں دیکھنے کے لیے سائن آؤٹ کر کے دوبارہ سائن ان کریں۔';

  @override
  String get refusedLimit => 'آپ حد تک پہنچ چکے ہیں۔ کل دوبارہ کوشش کریں۔';

  @override
  String get profileNameLocked =>
      'محفوظ نہیں ہوا۔ لائسنس کی درخواست کے بعد نام تبدیل نہیں ہو سکتا۔ اپنا نام واپس لکھ کر دوبارہ محفوظ کریں۔';

  @override
  String get lawyerGone => 'یہ وکیل اس وقت حق ساتھی میں دستیاب نہیں۔';

  @override
  String get lawyerGoneEnd =>
      'آپ یہ درخواست ختم کر کے کسی اور وکیل سے پوچھ سکتے ہیں۔';

  @override
  String get personGone => 'اس شخص کا اکاؤنٹ اس وقت فعال نہیں۔';

  @override
  String get goneEndWhat => 'یہ عمل واپس نہیں ہو سکتا۔';

  @override
  String get goneEndFailed =>
      'تصدیق نہیں ہو سکی کہ درخواست ختم ہوئی یا نہیں۔ دیکھنے کے لیے نیچے کھینچیں۔';

  @override
  String get noticeLawyerGone =>
      'جس وکیل نے آپ کی درخواست قبول کی تھی وہ اس وقت حق ساتھی میں دستیاب نہیں۔';

  @override
  String get noticePersonGone =>
      'ایک شخص جن کی درخواست آپ نے قبول کی تھی، ان کا اکاؤنٹ اس وقت فعال نہیں۔';

  @override
  String get blockNobody => 'یہاں اس وقت بلاک کرنے کے لیے کوئی نہیں۔';

  @override
  String get goneEndKeeps =>
      'جو اپڈیٹس آپ کے ساتھ شیئر ہوئیں وہ پڑھی جا سکیں گی۔';

  @override
  String get adminChoice => 'منتظم';

  @override
  String get whyTitle => 'حق ساتھی کیوں';

  @override
  String get whyRights => 'آسان اردو اور انگریزی میں اپنے آئینی حقوق جانیں';

  @override
  String get whyEmergency => 'ایک ٹیپ میں ہنگامی رہنمائی اور خاندان کو اطلاع';

  @override
  String get whyLawyers =>
      'آپ کے قریب تصدیق شدہ وکلا، مفت مقدمات کے اختیار کے ساتھ';

  @override
  String get phoneAfterAccept =>
      'آپ کا فون نمبر وکیل کو صرف اس وقت دیا جاتا ہے جب وہ آپ کی درخواست قبول کر لے۔';

  @override
  String get alreadySignIn => 'پہلے سے رجسٹرڈ ہیں؟ [سائن ان کریں]';

  @override
  String get agreeByContinuing =>
      'جاری رکھنے سے آپ [شرائط] اور [رازداری کی پالیسی] سے اتفاق کرتے ہیں۔';

  @override
  String get consentStep => '2 / 2';

  @override
  String get consentInfoTitle => 'صرف قانونی معلومات';

  @override
  String get consentInfoBody =>
      'آئین کے آرٹیکل اور مختصر خلاصے، عدالتی فیصلے نہیں۔';

  @override
  String get consentLawyersTitle => 'بار سے تصدیق شدہ وکلا';

  @override
  String get consentLawyersBody =>
      'تلاش میں آنے سے پہلے ہر لائسنس دیکھا جاتا ہے۔';

  @override
  String get consentLocationTitle => 'مقام محفوظ نہیں ہوتا';

  @override
  String get consentLocationBody => 'قریبی وکلا کی ترتیب آپ کے فون پر';

  @override
  String get consentEnter => 'سمجھ لیا، داخل ہوں';

  @override
  String get consentReadBoth =>
      'داخل ہونے سے آپ مکمل [رازداری کا متن] اور [استعمال کی شرائط] قبول کرتے ہیں۔';

  @override
  String get consentReadPrivacy =>
      'داخل ہونے سے آپ مکمل [رازداری کا متن] قبول کرتے ہیں۔';

  @override
  String get consentReadTerms =>
      'داخل ہونے سے آپ [استعمال کی شرائط] قبول کرتے ہیں۔';

  @override
  String get rightsHint => 'بتائیں کیا ہوا';

  @override
  String get rightsSpeak => 'بولیں';

  @override
  String get rightsFind => 'میرے حقوق دکھائیں';

  @override
  String get rightsEmergency => 'ایمرجنسی: پولیس نے کسی کو روکا یا گرفتار کیا';

  @override
  String get rightsEmergencyOpens =>
      'حقوق، خاندان کو الرٹ اور ہیلپ لائنز کھولیں ←';

  @override
  String get rightsConstitution => 'آئینِ پاکستان';

  @override
  String get rightsReviewed => 'جائزہ شدہ خلاصہ';

  @override
  String get rightsNotReviewed => 'ابھی جائزہ نہیں ہوا';

  @override
  String get rightsReadMore => 'مزید پڑھیں';

  @override
  String get rightsBrowse => 'آرٹیکل کے مطابق دیکھیں';

  @override
  String get rightsAskFirst => 'پہلے لکھیں یا بولیں کہ کیا ہوا۔';

  @override
  String get rightsNoSpeech =>
      'یہ فون آواز کو تحریر میں نہیں بدل سکتا۔ لکھ کر بتائیں کہ کیا ہوا، یا اپنے کی بورڈ کا مائیک استعمال کریں۔';

  @override
  String get rightsNoMatch => 'کوئی آرٹیکل نہیں ملا';

  @override
  String get rightsNoMatchHelp =>
      'مختصر لفظ لکھیں، جیسے \"گرفتاری\" یا \"پولیس\"، یا نیچے سے کوئی آرٹیکل چنیں۔';

  @override
  String rightsArticleTitle(String number, String title) {
    return 'آرٹیکل $number · $title';
  }

  @override
  String get offlineBanner =>
      'آپ آف لائن ہیں۔ حقوق اور ایمرجنسی گائیڈ پھر بھی کام کرتے ہیں۔ وکیل کی تلاش کے لیے انٹرنیٹ چاہیے۔';

  @override
  String get offlineChip => 'آف لائن';

  @override
  String get offlineStored => 'محفوظ';

  @override
  String get offlineReviewed => 'آف لائن دستیاب · جائزہ شدہ خلاصہ';

  @override
  String get offlineNotReviewed => 'آف لائن دستیاب · ابھی جائزہ نہیں ہوا';

  @override
  String get offlineFindLawyer => 'وکیل تلاش کریں (انٹرنیٹ چاہیے)';

  @override
  String get offlineSync =>
      'انٹرنیٹ آنے پر آپ کا تاریخچہ اور درخواستیں خود تازہ ہو جائیں گی۔';

  @override
  String get offlineWorks => 'انٹرنیٹ کے بغیر چلتا ہے';

  @override
  String get offlineWorksArticles => 'آرٹیکل 8 سے 28، آسان خلاصوں کے ساتھ';

  @override
  String get offlineWorksGuide => 'ایمرجنسی گائیڈ اور خاندان کو الرٹ';

  @override
  String get offlineWorksHistory => 'آپ کا محفوظ تاریخچہ';

  @override
  String get offlineNeeds => 'انٹرنیٹ چاہیے';

  @override
  String get offlineNeedsLawyers => 'وکیل کی تلاش اور درخواستیں';

  @override
  String get offlineNeedsUpdates => 'آپ کے مقدمے کی تازہ صورتحال';

  @override
  String get guideSmsTitle => 'خاندان کو لوکیشن کے ساتھ SMS';

  @override
  String guideContact(String phone) {
    return 'ایمرجنسی رابطہ: $phone';
  }

  @override
  String get guideSendWithPlace => 'تیار SMS اور لوکیشن کھولیں';

  @override
  String get guideSend => 'تیار SMS کھولیں';

  @override
  String get guideLocating => 'آپ کی لوکیشن معلوم کی جا رہی ہے…';

  @override
  String get guideNoPlaceOff =>
      'SMS میں لوکیشن نہیں ہے، کیونکہ اس فون پر لوکیشن بند ہے۔';

  @override
  String get guideNoPlaceDenied =>
      'SMS میں لوکیشن نہیں ہے، کیونکہ ایپ کو اس کی اجازت نہیں۔';

  @override
  String get guideNoPlaceFound =>
      'SMS میں لوکیشن نہیں ہے، کیونکہ فون اسے وقت پر معلوم نہ کر سکا۔';

  @override
  String get guideFamilyNumber => 'گھر والے کا فون نمبر';

  @override
  String get guideSaveContact =>
      'کوئی ایمرجنسی رابطہ محفوظ نہیں۔ [میرا پروفائل میں محفوظ کریں]';

  @override
  String get guideHelplines => 'تصدیق شدہ قانونی امداد کی ہیلپ لائنز';

  @override
  String guideCall(String number) {
    return '$number پر کال';
  }

  @override
  String get guideDraft =>
      'یہ اقدامات مسودہ ہیں، ان کا ابھی قانونی جائزہ نہیں ہوا۔';

  @override
  String get guideRights => 'آپ کے حقوق';

  @override
  String get guideAvoid => 'ان کاموں سے بچیں';

  @override
  String emergencyFamilyPlace(String link) {
    return 'میں یہاں ہوں: $link';
  }
}
