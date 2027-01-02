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
  String get directoryExperienceOneToFour => '1 سے 5 سال';

  @override
  String get directoryExperienceFiveToNine => '5 سے 10 سال';

  @override
  String get directoryExperienceTenToFourteen => '10 سے 15 سال';

  @override
  String get directoryExperienceFifteenToNineteen => '15 سے 20 سال';

  @override
  String get directoryExperienceTwentyPlus => '20 سال یا زیادہ';

  @override
  String get directoryPashto => 'پشتو';

  @override
  String get directoryFreeOnly => 'صرف مفت مقدمات';

  @override
  String get portfolioExperienceLabel => 'تجربہ';

  @override
  String get portfolioConsultationLabel => 'مشاورت';

  @override
  String portfolioFeeValue(String amount) {
    return '$amount روپے';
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
  String get portfolioHighlights => 'مقدمات کی جھلکیاں';

  @override
  String get portfolioOffice => 'دفتر';

  @override
  String get portfolioDirections => 'راستہ دیکھیں';

  @override
  String get portfolioDirectionsError =>
      'دفتر کا مقام کسی نقشے کی ایپ میں نہیں کھل سکا۔';

  @override
  String get portfolioPhonePrivacy =>
      'فون نمبر تب نظر آئے گا جب وکیل آپ کی درخواست قبول کر کے اسے شیئر کریں گے۔';

  @override
  String get directoryTitle => 'وکیل تلاش کریں';

  @override
  String get directorySearch => 'وکیل کا نام لکھیں';

  @override
  String get directoryReset => 'صاف کریں';

  @override
  String get directoryIntro =>
      'ایمرجنسی نہیں؟ آپ پھر بھی کسی بھی قانونی سوال پر وکیل سے بات کر سکتے ہیں، اور مسئلہ بڑھنے سے پہلے پوچھ سکتے ہیں۔';

  @override
  String get directoryLoading => 'آپ کے قریب تصدیق شدہ وکلا تلاش ہو رہے ہیں…';

  @override
  String get directoryError =>
      'وکلاء لوڈ نہیں ہو سکے۔ اپنا انٹرنیٹ کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get directoryEmpty => 'کوئی وکیل نہیں ملا۔ فلٹر یا شہر بدلیں۔';

  @override
  String get directoryUnnamed => 'نام فراہم نہیں کیا گیا';

  @override
  String get directoryProBono => 'مفت مقدمات لیتے ہیں';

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
  String get adminReviewConfirm =>
      'تصدیق کریں کہ آپ نے جمع کرائے گئے لائسنس کی آزادانہ جانچ کی ہے۔ منظوری سے پروفائل شائع ہو جائے گا۔';

  @override
  String get lawyerApplicationTitle => 'وکیل کی درخواست';

  @override
  String get applicationIntro =>
      'وہ معلومات دیں جن سے منتظم آپ کا لائسنس چیک کر سکے۔ منظوری تک آپ شہری رہیں گے۔';

  @override
  String get applicationName => 'پورا نام';

  @override
  String get applicationNameNote =>
      'جائزے کے دوران یا منظوری کے بعد آپ یہ نام تبدیل نہیں کر سکتے۔';

  @override
  String get applicationNameRequired =>
      'اپنا پورا نام حروف میں، ایک ہی سطر پر لکھیں۔ زیادہ سے زیادہ 120 حروف۔';

  @override
  String get applicationLicense => 'لائسنس نمبر';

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
  String get profileSignedInGoogle => 'گوگل کے ذریعے سائن ان';

  @override
  String get profileSignedInFacebook => 'فیس بک کے ذریعے سائن ان';

  @override
  String get profileName => 'نام';

  @override
  String get profilePhone =>
      'فون (وکیل کے ساتھ صرف ان کے قبول کرنے کے بعد شیئر ہوتا ہے)';

  @override
  String get profileCity => 'میرا شہر';

  @override
  String get profileEmergency => 'ہنگامی رابطہ (فیملی الرٹ کے لیے)';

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
  String get signInDescription =>
      'گوگل کے ساتھ جاری رکھیں۔ وکیل کی درخواست منظور ہونے تک نیا اکاؤنٹ شہری اکاؤنٹ ہوتا ہے۔';

  @override
  String get citizenChoice => 'شہری';

  @override
  String get lawyerChoice => 'وکیل';

  @override
  String get serverCitizen => 'موجودہ اکاؤنٹ: شہری';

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
  String get consentFailure =>
      'آپ کا جواب محفوظ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get consentSaving => 'آپ کا جواب محفوظ کیا جا رہا ہے…';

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
      'اس سے آپ کا اکاؤنٹ، پروفائل، فون نمبر، درخواستیں اور نوٹسز، محفوظ سوالات اور ریٹنگز، وکیل کی درخواست اور اس کی تصویر، اور رازداری کی عبارت کی منظوری کا ریکارڈ حذف ہو جاتا ہے۔ وکیل اپنے مقدمے کا ریکارڈ رکھتا ہے، لیکن آپ کے اکاؤنٹ سے تعلق کے بغیر۔ جن وکلا نے آپ کی درخواستیں قبول کی تھیں انہیں بتایا جاتا ہے کہ آپ کا اکاؤنٹ فعال نہیں۔ آپ کی کی گئی رپورٹیں آپ کے نام کے بغیر 2 سال تک رہتی ہیں۔ اگر آپ کا اکاؤنٹ معطل ہے یا کسی نے آپ کو بلاک کیا ہے تو آپ کے سائن ان سے بنا ایک نشان، معطلی کی وجہ کے ساتھ، 2 سال تک رہتا ہے۔ یہ صرف اس لیے ہے کہ دوبارہ سائن اپ کرنے پر آپ کو پہچانا جا سکے۔';

  @override
  String get deleteAccountLawyer =>
      'اس سے آپ کا اکاؤنٹ، ریٹنگز سمیت عوامی پروفائل، لائسنس کی تفصیلات، بار کارڈ کی تصویر، صوتی پیغامات، اور نجی مقدمات، نوٹس اور فیس حذف ہو جاتے ہیں۔ جو اپڈیٹس آپ نے مؤکلوں کے ساتھ شیئر کیں وہ ان کے پاس رہتی ہیں، لیکن صوتی پیغامات نہیں۔ جن لوگوں کی درخواستیں آپ نے قبول کی تھیں انہیں بتایا جاتا ہے کہ آپ دستیاب نہیں۔ رپورٹیں اور ایڈمن کے اقدامات آپ کے نام کے بغیر 2 سال تک رہتے ہیں۔ اگر آپ معطل ہیں تو آپ کا لائسنس نمبر اور وجہ بھی 2 سال تک رہتے ہیں۔ اگر کسی نے آپ کو بلاک کیا ہے تو آپ کے سائن ان سے بنا ایک نشان 2 سال تک رہتا ہے۔ یہ صرف اس لیے ہے کہ دوبارہ سائن اپ کرنے پر آپ کو پہچانا جا سکے۔';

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
  String get formerSuspensionUnknown => 'پہلے کی معطلیاں چیک نہیں ہو سکیں۔';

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
  String get emergencyFamilyMessage =>
      'حق ساتھی الرٹ: پولیس نے مجھے روکا یا گرفتار کیا ہے۔ براہ کرم میری خبر لیں اور وکیل تک پہنچنے میں میری مدد کریں۔';

  @override
  String get termsTitle => 'استعمال کی شرائط';

  @override
  String get termsDraft => 'مسودہ۔ ابھی کسی وکیل نے اس کا جائزہ نہیں لیا۔';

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
  String get alreadySignIn => 'پہلے سے رجسٹرڈ ہیں؟ [سائن ان کریں]';

  @override
  String get agreeByContinuing =>
      'جاری رکھنے سے آپ [شرائط] اور\n[رازداری کی پالیسی] سے اتفاق کرتے ہیں۔';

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
  String get rightsHint => 'لکھیں یا بولیں، مثلاً: گرفتاری';

  @override
  String get rightsSpeak => 'بولیں';

  @override
  String get rightsFind => 'میرے حقوق دکھائیں';

  @override
  String get rightsEmergency => 'پولیس نے کسی کو روکا یا گرفتار کیا؟';

  @override
  String get rightsEmergencyOpens =>
      'حقوق، خاندان کو الرٹ اور ہیلپ لائنز کھولتا ہے';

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
      'مختصر لفظ لکھیں، جیسے \"گرفتاری\" یا \"پولیس\"، یا شیلف سے کوئی کتاب چنیں۔';

  @override
  String rightsArticleTitle(String number, String title) {
    return 'آرٹیکل $number · $title';
  }

  @override
  String get offlineBanner =>
      'حقوق اور ایمرجنسی گائیڈ پھر بھی کام کرتے ہیں۔ وکیل کی تلاش کے لیے انٹرنیٹ چاہیے۔';

  @override
  String get offlineChip => 'آف لائن';

  @override
  String get offlineStored => 'محفوظ';

  @override
  String get offlineReviewed => 'آف لائن دستیاب · جائزہ شدہ خلاصہ';

  @override
  String get offlineNotReviewed => 'آف لائن دستیاب · ابھی جائزہ نہیں ہوا';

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
  String get guideContact => 'ایمرجنسی رابطہ';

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

  @override
  String get directoryLoadingNote =>
      'عموماً چند سیکنڈ لگتے ہیں۔ انتظار کے دوران آپ اپنے حقوق پڑھ سکتے ہیں۔';

  @override
  String get directoryNobody => 'ابھی کوئی وکیل شامل نہیں ہوا۔';

  @override
  String get discoverCategories => 'اہم شعبے';

  @override
  String get discoverNearby => 'قریبی وکلا';

  @override
  String get discoverTop => 'نمایاں وکلا';

  @override
  String get discoverRights => 'حقوق';

  @override
  String get nearbyTitle => 'قریبی وکلا';

  @override
  String get nearbyMe => 'میرے قریب (جی پی ایس)';

  @override
  String get nearbyLocating => 'آپ کی جگہ تلاش ہو رہی ہے…';

  @override
  String nearbyCity(String city) {
    return 'شہر: $city';
  }

  @override
  String get nearbyAllCities => 'تمام شہر';

  @override
  String get nearbyChooseCity => 'شہر منتخب کریں';

  @override
  String get nearbyOtherCities => 'دوسرے شہروں کے وکلا';

  @override
  String get nearbyNote =>
      'معلوم نہیں کون سا وکیل چاہیے؟ شعبے سے دیکھیں یا [فیس، زبان اور فاصلے سے فلٹر کریں]۔';

  @override
  String get nearbyBrowse => 'شعبے دیکھیں';

  @override
  String get nearbyPopular => 'مقبول شعبے';

  @override
  String get nearbyMore => 'مزید دکھائیں';

  @override
  String get nearbyNoPlace =>
      'فون کو اپنی جگہ معلوم نہ ہو سکی۔ دوبارہ کوشش کریں یا شہر منتخب کریں۔';

  @override
  String distanceKm(String km) {
    return '$km کلومیٹر';
  }

  @override
  String distanceAbout(String km) {
    return 'تقریباً $km کلومیٹر';
  }

  @override
  String distanceAway(String distance) {
    return '$distance دور';
  }

  @override
  String yearsExperience(int years) {
    return '$years سال تجربہ';
  }

  @override
  String yearsShort(int years) {
    return '$years سال';
  }

  @override
  String get freeCases => 'مفت مقدمات';

  @override
  String get ratingNone => 'ابھی کوئی ریٹنگ نہیں';

  @override
  String ratingSpoken(String average, int count) {
    return '5 میں سے $average ستارے، $count ریٹنگز';
  }

  @override
  String get lawyerSendRequest => 'درخواست بھیجیں';

  @override
  String get lawyerReport => 'رپورٹ';

  @override
  String get filterDistance => 'فاصلہ';

  @override
  String get filterAny => 'کوئی بھی';

  @override
  String get filterFee => 'مشورے کی فیس';

  @override
  String filterFeeUpTo(String amount) {
    return '$amount روپے تک';
  }

  @override
  String get filterFeeAny => 'کوئی بھی فیس';

  @override
  String get filterRating => 'کم از کم ریٹنگ';

  @override
  String filterRatingFrom(String rating) {
    return '$rating+ ستارے';
  }

  @override
  String get filterCategory => 'شعبہ';

  @override
  String get filterLanguage => 'زبان';

  @override
  String get filterAvailable => 'ابھی دستیاب';

  @override
  String filterMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count وکیل ملے',
      zero: 'کوئی وکیل نہیں ملا',
    );
    return '$_temp0';
  }

  @override
  String get filterSaved => 'محفوظ فلٹر';

  @override
  String get filterSavedNone =>
      'آپ کے آخری لگائے ہوئے فلٹر یہاں، اسی فون پر، محفوظ رہتے ہیں۔';

  @override
  String get placeOffChip => 'GPS نہیں';

  @override
  String get placeOffTitle => 'لوکیشن\nبند ہے';

  @override
  String get placeOffText =>
      'وکلا دیکھنے کے لیے شہر منتخب کریں، یا فاصلے کی ترتیب کے لیے لوکیشن آن کریں۔ آپ کی لوکیشن کبھی محفوظ نہیں ہوتی۔';

  @override
  String get placeOffTurnOn => 'لوکیشن آن کریں';

  @override
  String get placeOffContinue => 'شہر کے ساتھ جاری رکھیں';

  @override
  String get placeOffNote =>
      'آپ کی درست لوکیشن صرف وکلا کو فاصلے سے ترتیب دینے کے لیے استعمال ہوتی ہے۔ یہ کبھی محفوظ نہیں ہوتی۔';

  @override
  String get placeOffHow => 'فاصلے کی ترتیب کیسے کام کرتی ہے';

  @override
  String get placeOffNearest => 'سب سے قریبی وکیل پہلے آتے ہیں';

  @override
  String get placeOffChange => 'آپ شہر کسی بھی وقت بدل سکتے ہیں';

  @override
  String get placeOffRights =>
      'لوکیشن بند کرنے سے حقوق پڑھنا کبھی بند نہیں ہوتا';

  @override
  String get filterAlsoBusy => 'غیر دستیاب بھی';

  @override
  String get discoverNoName => 'اس نام کا کوئی وکیل نہیں۔';

  @override
  String get portfolioAreas => 'کام کے شعبے';

  @override
  String get portfolioCases => 'مقدمات سنبھالے';

  @override
  String get feeFree => 'مفت';

  @override
  String get requestStep => 'مرحلہ 1 از 1';

  @override
  String get requestPurpose => 'مقصد';

  @override
  String get requestConsultation => 'صرف مشاورت';

  @override
  String get requestDescribe => 'اپنا سوال بیان کریں';

  @override
  String get requestRights => 'متعلقہ حقوق (اختیاری)';

  @override
  String get requestSharePhone =>
      'اگر وکیل قبول کریں تو میرا فون نمبر شیئر کریں';

  @override
  String get requestPhone => 'آپ کا فون نمبر';

  @override
  String get requestPhoneSaved => 'یہ میری پروفائل میں محفوظ ہوگا۔';

  @override
  String get requestPhoneWrong => 'فون نمبر صرف ہندسوں میں لکھیں۔';

  @override
  String get requestSeesShared =>
      'وکیل کو آپ کا نام، شہر، تحریر اور متعلقہ آرٹیکل نظر آئیں گے۔ آپ کا نمبر ان کے قبول کرنے تک پوشیدہ رہے گا۔';

  @override
  String get requestSeesHidden =>
      'وکیل کو آپ کا نام، شہر، تحریر اور متعلقہ آرٹیکل نظر آئیں گے۔ آپ کا نمبر پوشیدہ رہے گا، جب تک آپ بعد میں خود شیئر نہ کریں۔';

  @override
  String get requestNotAdvice => 'یہ معلومات ہیں، قانونی مشورہ نہیں۔';

  @override
  String get nextSteps => 'آگے کیا ہوگا';

  @override
  String get stepReceives => 'وکیل کو آپ کی درخواست مل جاتی ہے۔';

  @override
  String get stepAccepts =>
      'اگر وہ قبول کریں اور اپنا نمبر شیئر کریں تو آپ انہیں کال کر سکتے ہیں اور دستاویزات بھیج سکتے ہیں۔';

  @override
  String get stepDetails => 'پھر آپ کسی بھی وقت مزید تفصیل بھیج سکتے ہیں۔';

  @override
  String get stepReviews => 'وکیل آپ کی درخواست کا جائزہ لیتے ہیں۔';

  @override
  String get stepCalls =>
      'اگر وہ قبول کریں اور اپنا نمبر شیئر کریں تو آپ انہیں کال کر سکتے ہیں۔';

  @override
  String get stepDocuments =>
      'آپ دستاویزات واٹس ایپ یا ای میل سے بھیج سکتے ہیں۔';

  @override
  String get sentTitle => 'درخواست بھیج دی گئی';

  @override
  String get sentHeading => 'درخواست بھیج دی گئی';

  @override
  String get sentChip => 'بھیجی گئی';

  @override
  String sentText(String name) {
    return '$name اسے دیکھیں گے۔ آپ ہسٹری میں اس کی حیثیت دیکھ سکیں گے۔';
  }

  @override
  String get sentSomebody => 'وکیل';

  @override
  String get sentStatus => 'حیثیت';

  @override
  String get sentPhoneAccepted => 'قبول ہونے تک پوشیدہ';

  @override
  String get sentPhoneLater => 'آپ کے شیئر کرنے تک پوشیدہ';

  @override
  String get sentHistory => 'ہسٹری میں دیکھیں';

  @override
  String get sentBack => 'وکلا پر واپس جائیں';

  @override
  String get reportTitle => 'وکیل کی شکایت';

  @override
  String get reportToAdmin => 'منتظم کو';

  @override
  String get reportWhat => 'کیا ہوا؟';

  @override
  String get reportNote =>
      'آپ کی شکایت جائزے کے لیے منتظم کو جاتی ہے۔ شکایات منتظم کے کنسول کے شکایات والے حصے میں دیکھی جاتی ہیں۔';

  @override
  String get reportSend => 'منتظم کو بھیجیں';

  @override
  String get reportStepReviews => 'منتظم آپ کی شکایت کا جائزہ لیتا ہے۔';

  @override
  String get reportStepDecides =>
      'منتظم شکایت خارج کر سکتا ہے یا وکیل کو معطل کر سکتا ہے۔';

  @override
  String get reportStepFlags =>
      'ایک وکیل کی بار بار کی شکایات کو نمایاں کیا جاتا ہے۔';

  @override
  String get requestView => 'اپنی درخواست دیکھیں';

  @override
  String get requestOpen => 'اس وکیل کے پاس آپ کی ایک درخواست پہلے سے کھلی ہے۔';

  @override
  String get requestPhoneNotSaved =>
      'آپ کا فون نمبر محفوظ نہیں ہو سکا، اس لیے درخواست نہیں بھیجی گئی۔ دوبارہ کوشش کریں۔';

  @override
  String get historyTitle => 'میرے مقدمات اور تاریخچہ';

  @override
  String get historyNothing =>
      'ابھی یہاں کچھ نہیں۔ آپ کی درخواستیں، مقدمات اور محفوظ سوالات یہاں نظر آئیں گے۔';

  @override
  String get historyFailed => 'آپ کی درخواستیں اور مقدمات لوڈ نہیں ہو سکے۔';

  @override
  String get historyLatest => 'تازہ ترین اپڈیٹ:';

  @override
  String get historyUpdates => 'تمام اپڈیٹس';

  @override
  String get historyProgress => 'مقدمے کی پیش رفت';

  @override
  String get historyNotShared =>
      'وکیل نے یہ مقدمہ شیئر کرنا بند کر دیا ہے۔ آپ وہی دیکھ رہے ہیں جو پہلے شیئر ہوا تھا۔';

  @override
  String get historyNotListed => 'وکیل اس وقت فہرست میں نہیں';

  @override
  String get historyDates => 'آنے والی تاریخیں';

  @override
  String historyHearing(String title) {
    return 'سماعت · $title';
  }

  @override
  String get historyDocuments =>
      'اپنی دستاویزات وکیل کو واٹس ایپ یا ای میل سے بھیجیں۔ حق ساتھی انہیں محفوظ نہیں کرتا۔';

  @override
  String get historyHelp => 'مزید مدد چاہیے؟';

  @override
  String get historyHelpAsk => 'حقوق میں نیا سوال پوچھیں';

  @override
  String get historyHelpLawyer => 'وکلاء ٹیب میں دوسرا وکیل تلاش کریں';

  @override
  String get statusAccepted => 'قبول شدہ';

  @override
  String get statusDeclined => 'مسترد';

  @override
  String get statusCancelled => 'منسوخ';

  @override
  String get purposeEmergency => 'ایمرجنسی';

  @override
  String get purposeLegalIssue => 'قانونی مسئلہ';

  @override
  String get purposeConsultation => 'مشاورت';

  @override
  String get requestMine => 'میری درخواست';

  @override
  String get requestWaiting =>
      '3 دن سے کوئی جواب نہیں: آپ کسی اور وکیل سے پوچھ سکتے ہیں۔';

  @override
  String get requestFindOther => 'دوسرا وکیل تلاش کریں';

  @override
  String get requestCancel => 'درخواست منسوخ کریں';

  @override
  String get requestCancelTitle => 'یہ درخواست منسوخ کریں؟';

  @override
  String get requestCancelWhat =>
      'وکیل کو اطلاع دی جائے گی۔ یہ عمل واپس نہیں ہو سکتا۔';

  @override
  String get requestCancelKeep => 'رہنے دیں';

  @override
  String get requestCancelFailed =>
      'تصدیق نہیں ہو سکی کہ درخواست منسوخ ہوئی۔ دیکھنے کے لیے نیچے کھینچیں۔';

  @override
  String get callLawyer => 'وکیل کو کال کریں';

  @override
  String get callCitizen => 'کال کریں';

  @override
  String callFailed(String number) {
    return 'فون ایپ نہیں کھل سکی۔ $number خود ڈائل کریں۔';
  }

  @override
  String get whatsApp => 'واٹس ایپ';

  @override
  String get whatsAppFailed => 'واٹس ایپ نہیں کھل سکی۔';

  @override
  String get phoneLawyerHidden => 'وکیل نے ابھی اپنا فون نمبر شیئر نہیں کیا۔';

  @override
  String get phoneCitizenHidden => 'شہری نے ابھی اپنا فون نمبر شیئر نہیں کیا۔';

  @override
  String get phoneCannot =>
      'اس درخواست پر اس وقت فون نمبر شیئر نہیں کیے جا سکتے۔';

  @override
  String get phoneFailed => 'فون نمبر کی شیئرنگ لوڈ نہیں ہو سکی۔';

  @override
  String get phoneUnconfirmed =>
      'تصدیق نہیں ہو سکی کہ آپ کا نمبر شیئر ہے یا نہیں۔';

  @override
  String get phoneNotChanged => 'تبدیل نہیں ہوا۔ دوبارہ کوشش کریں۔';

  @override
  String get phoneShare => 'میرا فون نمبر شیئر کریں';

  @override
  String get phoneShareCitizen => 'میرا فون نمبر اس شہری کے ساتھ شیئر کریں';

  @override
  String get phoneStop => 'میرا فون نمبر شیئر کرنا بند کریں';

  @override
  String get phoneAdd => 'اپنا فون نمبر شامل کریں';

  @override
  String get phoneAddFirst =>
      'پہلے اپنے پروفائل میں [اپنا فون نمبر محفوظ کریں]۔';

  @override
  String get phoneShareTitle => 'اپنا فون نمبر شیئر کریں؟';

  @override
  String get phoneShareLawyerSees =>
      'صرف یہی وکیل اسے دیکھ سکتا ہے، اور صرف اس درخواست کے لیے۔ آپ اسے کسی بھی وقت بند کر سکتے ہیں، اور درخواست ختم ہونے پر یہ خود بند ہو جاتا ہے۔ ممکن ہے وکیل تب تک اسے محفوظ کر چکا ہو۔';

  @override
  String get phoneShareCitizenSees =>
      'صرف یہی شہری اسے دیکھ سکتا ہے، اور صرف اس درخواست کے لیے۔ آپ اسے کسی بھی وقت بند کر سکتے ہیں، اور درخواست ختم ہونے پر یہ خود بند ہو جاتا ہے۔ ممکن ہے شہری تب تک اسے محفوظ کر چکا ہو۔';

  @override
  String get phoneShareYes => 'شیئر کریں';

  @override
  String get endUnconfirmed => 'تصدیق نہیں ہو سکی کہ درخواست ختم ہوئی یا نہیں۔';

  @override
  String get endNotDone => 'ختم نہیں ہوئی۔ دوبارہ کوشش کریں۔';

  @override
  String get shareFile => 'پی ڈی ایف یا ایف آئی آر فون کے شیئر مینو سے بھیجیں';

  @override
  String get shareFileFailed => 'فائل شیئر نہیں ہو سکی۔';

  @override
  String get rateLawyer => 'اس وکیل کو ریٹنگ دیں';

  @override
  String get rateNote =>
      'آپ ہر وکیل کو ایک بار ریٹنگ دے سکتے ہیں۔ سب کو صرف اوسط نظر آتی ہے، آپ کا نام کبھی نہیں۔';

  @override
  String rateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars ستارے',
      one: '1 ستارہ',
    );
    return '$_temp0';
  }

  @override
  String get rateSend => 'ریٹنگ بھیجیں';

  @override
  String rateDone(int stars) {
    return 'شکریہ۔ آپ نے 5 میں سے $stars ستارے دیے۔';
  }

  @override
  String get rateAlready => 'آپ اس وکیل کو پہلے ہی ریٹنگ دے چکے ہیں۔';

  @override
  String get rateRefused =>
      'اس وکیل کو اس وقت ریٹنگ نہیں دی جا سکتی۔ کچھ محفوظ نہیں ہوا۔';

  @override
  String get rateFailed =>
      'آپ کی ریٹنگ کی تصدیق نہیں ہو سکی۔ اپنا انٹرنیٹ دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get questionSaved => 'محفوظ سوال';

  @override
  String get questionWaits => 'انٹرنیٹ آنے تک صرف اس فون پر ہے۔';

  @override
  String questionsAll(int count) {
    return 'تمام $count سوالات دکھائیں';
  }

  @override
  String get questionsFailed => 'آپ کے محفوظ سوالات لوڈ نہیں ہو سکے۔';

  @override
  String get profileChangeName => 'میرا نام تبدیل کریں';

  @override
  String get profileStored =>
      'محفوظ: آپ کے سوالات اور وکلا کو بھیجی گئی درخواستیں۔ محفوظ نہیں: آپ کا مقام۔';

  @override
  String get historyDelete => 'میرا تاریخچہ حذف کریں';

  @override
  String get historyDeleteTitle => 'اپنا تاریخچہ حذف کریں؟';

  @override
  String get historyDeleteWhat =>
      'اس سے آپ کے پوچھے گئے تمام سوالات آپ کے اکاؤنٹ اور اس فون سے حذف ہو جائیں گے۔ آپ کی درخواستیں اور مقدمات رہیں گے۔ یہ عمل واپس نہیں ہو سکتا۔';

  @override
  String get historyDeleteYes => 'حذف کریں';

  @override
  String get historyDeleted => 'آپ کے سوالات حذف کر دیے گئے۔';

  @override
  String get historyNotDeleted =>
      'آپ کے سوالات حذف نہیں ہو سکے۔ اپنا انٹرنیٹ دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get settingsMore => 'مزید ترتیبات';

  @override
  String get noticesTitle => 'اطلاعات';

  @override
  String noticesNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نئی',
      zero: 'کوئی نئی اطلاع نہیں',
    );
    return '$_temp0';
  }

  @override
  String get activityTitle => 'آپ کی سرگرمی';

  @override
  String activityCounts(int requests, int cases) {
    return 'درخواستیں: $requests · شیئر کیے گئے کیس: $cases';
  }

  @override
  String get applicationNone => 'ابھی درخواست نہیں دی';

  @override
  String get applicationPending => 'جائزہ زیر التوا';

  @override
  String get applicationRejected => 'مسترد';

  @override
  String get loading => 'لوڈ ہو رہا ہے…';

  @override
  String get notLoaded => 'لوڈ نہیں ہو سکا';

  @override
  String get voiceNoteForClient => 'موکل کے لیے صوتی پیغام';

  @override
  String get voiceNoteFromLawyer => 'آپ کے وکیل کا صوتی پیغام';

  @override
  String get voiceNoteAdd => 'موکل کے لیے صوتی پیغام ریکارڈ کریں، ایک منٹ تک';

  @override
  String get voiceNoteRecord => 'ریکارڈنگ شروع کریں';

  @override
  String get voiceNoteRecording => 'ریکارڈنگ جاری ہے';

  @override
  String get voiceNoteStop => 'ریکارڈنگ روکیں';

  @override
  String get voiceNotePlay => 'سنیں';

  @override
  String get voiceNoteStopPlaying => 'روکیں';

  @override
  String get voiceNoteRemove => 'ہٹائیں';

  @override
  String get voiceNoteShared => 'شیئر ہے';

  @override
  String get voiceNoteShare => 'موکل کے ساتھ شیئر کریں';

  @override
  String get voiceNoteMenuAdd => 'صوتی پیغام شامل کریں';

  @override
  String get voiceNoteMenuRemove => 'صوتی پیغام ہٹائیں';

  @override
  String get voiceNoteRemoveTitle => 'صوتی پیغام ہٹا دیں؟';

  @override
  String get voiceNoteRemoveWhat => 'موکل اسے مزید نہیں سن سکے گا۔';

  @override
  String get voiceNoteDenied =>
      'حق ساتھی کو مائیکروفون کی اجازت نہیں ہے۔ ریکارڈ کرنے کے لیے فون کی سیٹنگز میں اجازت دیں۔';

  @override
  String get voiceNoteNoRecording =>
      'فون ریکارڈ نہیں کر سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get voiceNoteNoSound =>
      'صوتی پیغام نہیں چل سکا۔ کنکشن دیکھ کر دوبارہ کوشش کریں۔';

  @override
  String get voiceNoteNotDone =>
      'کارروائی نہیں ہوئی۔ کنکشن دیکھ کر دوبارہ کوشش کریں۔';

  @override
  String get voiceNoteNotSaved =>
      'مقدمہ محفوظ ہو گیا، لیکن صوتی پیغام نہیں۔ اسے مقدمے کے مینو سے شامل کریں۔';

  @override
  String get dayToday => 'آج';

  @override
  String get dayTomorrow => 'کل';

  @override
  String get dayYesterday => 'گزشتہ کل';

  @override
  String get verifiedAdvocate => 'تصدیق شدہ وکیل';

  @override
  String requestsNewCount(int count) {
    return '$count نئی';
  }

  @override
  String requestsFilterNew(int count) {
    return 'نئی ($count)';
  }

  @override
  String requestsFilterAccepted(int count) {
    return 'قبول ($count)';
  }

  @override
  String requestsFilterDeclined(int count) {
    return 'مسترد ($count)';
  }

  @override
  String get requestsNew => 'نئی';

  @override
  String get requestsAccepted => 'قبول';

  @override
  String get requestsDeclined => 'مسترد';

  @override
  String get requestsGetMore => 'مزید درخواستیں حاصل کریں';

  @override
  String get requestsOpenNote =>
      'صورتحال اور شہری کے متعلقہ آرٹیکل دیکھنے کے لیے درخواست کھولیں۔';

  @override
  String get requestCitizen => 'شہری';

  @override
  String get casesTitle => 'میرے مقدمات';

  @override
  String get casesNew => 'نیا مقدمہ';

  @override
  String get casesNote =>
      'جن اپڈیٹس پر \"موکل کو دکھائی دے گی\" لکھا ہو وہ اس موکل کو ملتی ہیں جسے آپ نے اطلاع دی۔';

  @override
  String caseClient(String name) {
    return 'موکل: $name';
  }

  @override
  String get caseClose => 'مقدمہ بند کریں';

  @override
  String caseMoveTo(String stage) {
    return '$stage کے مرحلے میں لے جائیں';
  }

  @override
  String get caseUpdateTitle => 'فوری مقدمہ اپڈیٹ';

  @override
  String get caseUpdateHint =>
      'سماعت 12 دسمبر تک ملتوی · ایف آئی آر کی نقل لائیں';

  @override
  String get caseUpdateFor => 'مقدمہ';

  @override
  String get caseUpdateNotify => 'موکل کو خود بخود اطلاع دیں';

  @override
  String get caseReminderOn => 'ایک دن پہلے یاد دلائیں';

  @override
  String get caseReminderOff => 'یاد دہانی ہٹائیں';

  @override
  String get requestOpenIt => 'درخواست کھولیں';

  @override
  String get caseTitle => 'مقدمے کا عنوان';

  @override
  String get caseClientName => 'موکل کا نام';

  @override
  String get caseCourt => 'عدالت / مقام';

  @override
  String get caseType => 'مقدمے کی قسم';

  @override
  String get caseDate => 'تاریخ';

  @override
  String get caseTime => 'وقت';

  @override
  String get caseDateChoose => 'تاریخ چنیں';

  @override
  String get caseTimeChoose => 'وقت چنیں';

  @override
  String get caseRemind => 'یاد دہانی';

  @override
  String get caseRemindNone => 'کوئی نہیں';

  @override
  String get caseRemindDay => 'ایک دن پہلے';

  @override
  String get caseFee => 'فیس (روپے)';

  @override
  String get casePayment => 'ادائیگی';

  @override
  String get casePrivateNotes => 'نجی نوٹس (صرف آپ دیکھ سکتے ہیں)';

  @override
  String get caseNotify => 'موکل کو اطلاع دیں';

  @override
  String get caseNotifyNobody => 'کسی کو نہیں';

  @override
  String caseNotifyPerson(String name) {
    return '$name (قبول شدہ درخواست)';
  }

  @override
  String get caseNotifyClient => 'اس درخواست کا موکل';

  @override
  String get caseNotifyNoRequest =>
      'صرف وہ مقدمہ شیئر ہو سکتا ہے جو قبول شدہ درخواست سے بنایا جائے۔';

  @override
  String get caseNotifyVoice =>
      'چنیں کہ صوتی پیغام کون سنے گا، یا اسے ہٹا دیں۔';

  @override
  String get caseOnlyYou =>
      'یہ مقدمہ صرف آپ دیکھیں گے۔ موکل صرف ابھی چنا جا سکتا ہے، بعد میں نہیں۔';

  @override
  String caseClientSees(String name) {
    return 'صرف $name عنوان، تاریخ، عدالت، مرحلہ، شیئر شدہ اپڈیٹس اور صوتی پیغام دیکھ سکے گا۔ نجی نوٹس اور فیس آپ کے پاس رہتے ہیں۔';
  }

  @override
  String get caseSave => 'مقدمہ محفوظ کریں';

  @override
  String get casePaidNotSaved =>
      'مقدمہ محفوظ ہو گیا، لیکن ادائیگی درج نہیں ہوئی۔ مقدمے پر ادائیگی درج کریں۔';

  @override
  String get earningsMonth => 'مہینہ';

  @override
  String get earningsByArea => 'شعبے کے حساب سے مقدمات';

  @override
  String get earningsDonePending => 'مکمل اور باقی';

  @override
  String get earningsCompleted => 'مکمل';

  @override
  String get earningsPending => 'باقی';

  @override
  String get earningsTaken => 'اب تک لیے گئے مفت مقدمات';

  @override
  String casesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقدمات',
      one: '1 مقدمہ',
    );
    return '$_temp0';
  }

  @override
  String get earningsPayments => 'ادائیگیاں';

  @override
  String get earningsMore => 'اوسط فیس اور عدالتیں';

  @override
  String get earningsNote =>
      'حق ساتھی ادائیگیاں وصول نہیں کرتی۔ یہ صرف آپ کی درج شدہ فیس دکھاتی ہے۔';

  @override
  String get profileEdit => 'پروفائل میں ترمیم کریں';

  @override
  String get profileStopEditing => 'ترمیم بند کریں';

  @override
  String get profileSaveChanges => 'پروفائل کی تبدیلیاں محفوظ کریں';

  @override
  String get profileCourtsAreas => 'عدالتیں اور شعبہ ہائے قانون';

  @override
  String get profileChamber => 'چیمبر اور دفتری اوقات';

  @override
  String get profileOfficeHours => 'دفتری اوقات';

  @override
  String get profileHoursHelp =>
      'ہر دن کے لیے ایک سطر، مثلاً: پیر تا ہفتہ: صبح 10 سے شام 5 بجے';

  @override
  String get profileHighlightsHelp =>
      'ہر ایک کے لیے ایک سطر۔ موکل کا نام نہ لکھیں۔';

  @override
  String get profileCases => 'مقدمات';

  @override
  String get profileFee => 'فیس';

  @override
  String get adminConsole => 'ایڈمن کنسول';

  @override
  String get adminSuper => 'سپر ایڈمن';

  @override
  String get adminTabOverview => 'جائزہ';

  @override
  String get adminTabLawyers => 'وکلا';

  @override
  String get adminTabReports => 'رپورٹس';

  @override
  String get adminTabContent => 'مواد';

  @override
  String get adminFooter => 'تصدیق اور نگرانی';

  @override
  String get adminQuestions => 'پوچھے گئے سوالات';

  @override
  String get adminQuestionsTotal => 'کل';

  @override
  String get adminQuestionsWeek => 'اس ہفتے';

  @override
  String get adminSearched => 'سب سے زیادہ تلاش کیے گئے آرٹیکل (صرف تعداد)';

  @override
  String get adminSearchedNone =>
      'گزشتہ 30 دن میں کوئی آرٹیکل پانچ بار نہیں ملا۔';

  @override
  String adminArticle(String number, String title) {
    return 'آرٹیکل $number ($title)';
  }

  @override
  String get adminQueue => 'فہرست';

  @override
  String get adminVerifyTitle => 'وکیل کی تصدیق';

  @override
  String get adminPending => 'زیرِ جائزہ';

  @override
  String get adminLicenseNo => 'بار لائسنس نمبر';

  @override
  String get adminCitySpecialty => 'شہر اور شعبہ';

  @override
  String get adminEducation => 'تعلیم اور اندراج';

  @override
  String get adminNotGiven => 'درج نہیں';

  @override
  String get adminBarCard => 'بار کارڈ کی تصویر';

  @override
  String get adminBarCardNone => 'بار کارڈ کی تصویر نہیں';

  @override
  String get adminView => 'دیکھیں';

  @override
  String get adminBarCardFailed => 'تصویر لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get adminDecision => 'تصدیق کا فیصلہ';

  @override
  String get adminApprove => 'منظور کریں اور پروفائل شائع کریں';

  @override
  String get adminRejectHint => 'مسترد کرنے کی صورت میں وکیل کے لیے وجہ لکھیں…';

  @override
  String get adminReject => 'وجہ کے ساتھ مسترد کریں';

  @override
  String get adminRejectMissing => 'پہلے وجہ لکھیں۔ وکیل اسے پڑھے گا۔';

  @override
  String get adminChecklist => 'جائزے کی فہرست';

  @override
  String get adminCheckLicense => 'لائسنس نمبر دیا گیا ہے';

  @override
  String get adminCheckCouncil => 'بار کونسل کی فہرست میں نام ملا';

  @override
  String get adminCheckCity => 'عدالتیں اور شہر پروفائل کے مطابق ہیں';

  @override
  String get adminCheckEducation => 'تعلیم کی تفصیل مکمل ہے';

  @override
  String get adminCheckFirst =>
      'پہلے بار کونسل کی فہرست اور شہر دیکھیں، پھر دونوں پر نشان لگائیں۔';

  @override
  String get adminDecisions => 'حالیہ فیصلے';

  @override
  String get adminDecisionsNone => 'ابھی کوئی فیصلہ نہیں۔';

  @override
  String get adminApproved => 'منظور';

  @override
  String adminRejectedBecause(String reason) {
    return 'مسترد: $reason';
  }

  @override
  String adminOpenCount(int count) {
    return '$count کھلی';
  }

  @override
  String get adminReportedByCitizen => 'ایک شہری کی رپورٹ';

  @override
  String adminFlagged(int count) {
    return '$count لوگوں نے رپورٹ کی';
  }

  @override
  String get adminSummaryAudit => 'آرٹیکل کے خلاصوں کا جائزہ';

  @override
  String adminSummaryCount(int done, int all) {
    return '$all میں سے $done کا جائزہ ہوا';
  }

  @override
  String get adminSummaryNone => 'ابھی کوئی جائزہ لینے والا درج نہیں۔';

  @override
  String adminSummaryBy(String number, String name, String date) {
    return 'آرٹیکل $number: جائزہ $name، $date';
  }

  @override
  String get adminSummaryOpen => 'جائزہ درج کریں';

  @override
  String get adminActivityLog => 'ایڈمن کی حالیہ سرگرمی';

  @override
  String get adminRules => 'رپورٹس کے اصول';

  @override
  String get adminRuleFlag =>
      'تین یا زیادہ رپورٹس پر وکیل سرخ نشان کے ساتھ دکھایا جاتا ہے';

  @override
  String get adminRuleLog => 'ہر کارروائی آڈٹ لاگ میں لکھی جاتی ہے';

  @override
  String get adminClosed => 'بند رپورٹس';

  @override
  String get adminLogSummary => 'آڈٹ لاگ کا خلاصہ';

  @override
  String get adminApprovalsToday => 'آج کی منظوریاں';

  @override
  String get adminRejectionsToday => 'آج مسترد';

  @override
  String get adminSuspensionsWeek => 'اس ہفتے معطلیاں';

  @override
  String get adminHelplines => 'ہیلپ لائنز';

  @override
  String get adminHelplineAdd => 'ہیلپ لائن شامل کریں';

  @override
  String get adminHelplineEdit => 'ہیلپ لائن تبدیل کریں';

  @override
  String get adminHelplineRemove => 'ہٹائیں';

  @override
  String adminHelplineRemoveAsk(String name) {
    return '$name ہٹائیں؟ ایپ اسے ایمرجنسی گائیڈ پر نہیں دکھائے گی۔';
  }

  @override
  String get adminHelplineNameEn => 'انگریزی میں نام';

  @override
  String get adminHelplineNameUr => 'اردو میں نام';

  @override
  String get adminHelplinePhone => 'نمبر';

  @override
  String get adminHelplineArea => 'کہاں کے لیے ہے';

  @override
  String get adminHelplineSource => 'سرکاری صفحے کا پتہ';

  @override
  String get adminHelplineNoteEn => 'انگریزی میں نوٹ (اختیاری)';

  @override
  String get adminHelplineNoteUr => 'اردو میں نوٹ (اختیاری)';

  @override
  String get adminHelplineNotes =>
      'نوٹ دونوں زبانوں میں لکھیں یا کسی میں نہیں۔';

  @override
  String get adminFieldNeeded => 'یہ خانہ پُر کریں۔';

  @override
  String get adminPhoneWrong => 'صرف ہندسے، خالی جگہ اور ہائفن، مثلاً 1099۔';

  @override
  String get adminSourceWrong =>
      'سرکاری صفحے کا پتہ دیں۔ یہ https:// سے شروع ہوتا ہے';

  @override
  String get adminContentSave => 'محفوظ کریں';

  @override
  String get adminContentSaved =>
      'محفوظ ہو گیا۔ سب کو اگلی بار آن لائن ہونے پر نظر آئے گا۔';

  @override
  String get adminContentInvalid => 'سرور نے اسے قبول نہیں کیا۔ خانے دیکھیں۔';

  @override
  String get adminContentNotDone =>
      'تصدیق نہیں ہوئی۔ کنکشن دیکھیں، اور دوبارہ کوشش سے پہلے فہرست دیکھیں۔';

  @override
  String get adminContentFailed => 'مواد لوڈ نہیں ہو سکا۔';

  @override
  String get adminArticles => 'آرٹیکل کے خلاصے';

  @override
  String get adminArticlesNote =>
      'جائزہ صرف تب درج کریں جب کوئی وکیل اس آرٹیکل کے دونوں خلاصے پڑھ چکا ہو۔ ایپ پھر نام اور تاریخ دکھاتی ہے۔ خلاصہ بدلے تو جائزہ شمار نہیں ہوتا۔';

  @override
  String get adminNotReviewed => 'جائزہ نہیں ہوا';

  @override
  String get adminReviewed => 'جائزہ ہو چکا';

  @override
  String get adminReviewOld => 'اس جائزے کے بعد متن بدل گیا۔';

  @override
  String get adminReviewerName => 'جائزہ لینے والے کا نام';

  @override
  String get adminReviewedOn => 'جائزے کی تاریخ';

  @override
  String get adminReviewConfirmNeeded => 'پہلے اس کی تصدیق کریں۔';

  @override
  String get adminReviewRemove => 'جائزہ ہٹائیں';

  @override
  String get adminReviewSure => 'یہ شخص وکیل ہے اور دونوں خلاصے پڑھ چکا ہے۔';

  @override
  String get adminApplicationGone => 'یہ درخواست اب فیصلے کی منتظر نہیں۔';

  @override
  String get adminWaiting => 'فیصلے کی منتظر';

  @override
  String get adminNowApproved => 'منظور ہو گیا۔ پروفائل شائع ہو گیا۔';

  @override
  String get adminNowRejected => 'مسترد ہو گیا۔ وکیل آپ کی وجہ پڑھے گا۔';

  @override
  String get applicationArea => 'بنیادی شعبہ';

  @override
  String get applicationChoose => 'ایک منتخب کریں۔';

  @override
  String get applicationEducation => 'تعلیم';

  @override
  String get applicationEducationNote =>
      'مثال: ایل ایل بی، پشاور یونیورسٹی، 2014';

  @override
  String get applicationPhoto => 'بار کارڈ کی تصویر (اختیاری)';

  @override
  String get applicationPhotoNote =>
      'اسے صرف آپ اور حق ساتھی کے منتظمین دیکھ سکتے ہیں۔ یہ آپ کے اکاؤنٹ کے ساتھ حذف ہو جاتی ہے۔';

  @override
  String get applicationPhotoAdd => 'تصویر شامل کریں';

  @override
  String get applicationPhotoChange => 'دوسری تصویر منتخب کریں';

  @override
  String get applicationPhotoAdded => 'بار کارڈ شامل ہو گیا';

  @override
  String get applicationPhotoBefore => 'پچھلی درخواست کی تصویر برقرار ہے';

  @override
  String get applicationPhotoRemove => 'تصویر ہٹائیں';

  @override
  String get applicationPhotoUnreadable =>
      'یہ تصویر نہیں کھل سکی۔ کوئی دوسری منتخب کریں۔';

  @override
  String get applicationPhotoFailed =>
      'تصویر نہیں بھیجی جا سکی، اس لیے کچھ نہیں بھیجا گیا۔ دوبارہ کوشش کریں یا تصویر ہٹا دیں۔';

  @override
  String get applicationCity => 'شہر';

  @override
  String get deleteAccountFiles =>
      'کوئی صوتی پیغام یا بار کارڈ کی تصویر حذف نہیں ہو سکی، اس لیے آپ کا اکاؤنٹ حذف نہیں ہوا۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String get proBono => 'مفت مقدمات';

  @override
  String get consentBefore => 'داخل ہونے\nسے پہلے';

  @override
  String adminToReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count وکلا کا جائزہ باقی ہے',
      zero: 'کوئی وکیل منتظر نہیں',
    );
    return '$_temp0';
  }

  @override
  String get adminOpenQueue => 'فہرست کھولیں';

  @override
  String get adminRejectLabel => 'مسترد کریں تو وجہ لکھیں';

  @override
  String discoverCity(String city) {
    return 'شہر: $city۔ تبدیل کریں';
  }

  @override
  String requestTo(String name) {
    return '$name کے نام';
  }

  @override
  String get historyCases => 'آپ کے مقدمات';

  @override
  String get requestsYours => 'آپ کی درخواستیں';

  @override
  String get casesNoHearing => 'کوئی سماعت طے نہیں';

  @override
  String get caseUpdateWrite => 'اپڈیٹ لکھیں';

  @override
  String get rightsAsk => 'کیا ہوا؟';

  @override
  String get rightsQuestion => 'آپ کا سوال';

  @override
  String get rightsShelfEmpty =>
      'لکھیں یا بولیں کہ کیا ہوا۔ درست کتاب یہاں کھلے گی۔';

  @override
  String rightsBook(String number, String title) {
    return 'آرٹیکل $number، $title';
  }

  @override
  String get rightsAlso => 'یہ بھی دیکھیں:';

  @override
  String get rightsFullArticle => 'مکمل آرٹیکل';

  @override
  String rightsPage(int page, int count) {
    return '$count میں سے $page';
  }

  @override
  String get rightsNextPage => 'اگلا صفحہ';

  @override
  String get rightsPreviousPage => 'پچھلا صفحہ';

  @override
  String get offlineTitle => 'آپ آف لائن ہیں';

  @override
  String get authNotSetUp => 'ابھی دستیاب نہیں۔ گوگل استعمال کریں۔';

  @override
  String get authSmsNotSent =>
      'ایس ایم ایس نہیں بھیجا جا سکا۔ نمبر دیکھیں یا گوگل استعمال کریں۔';

  @override
  String get authWrongCode =>
      'یہ کوڈ غلط یا پرانا ہے۔ اسے دوبارہ دیکھیں یا نیا کوڈ منگوائیں۔';

  @override
  String get profileSignedInPhone => 'فون نمبر کے ذریعے سائن ان';

  @override
  String get signUpTitle => 'اپنے حقوق جانیں۔\nتصدیق شدہ وکیل تک پہنچیں۔';

  @override
  String get signUpOther => 'Know your rights. Reach a verified lawyer.';

  @override
  String get signUpName => 'پورا نام';

  @override
  String get signUpNameHint => 'آپ کا نام';

  @override
  String get signUpPhone => 'فون نمبر';

  @override
  String get signUpSend => 'کوڈ بھیجیں';

  @override
  String get signUpSendAgain => 'دوبارہ بھیجیں';

  @override
  String get signUpCode => 'تصدیقی کوڈ ⁨(OTP)⁩';

  @override
  String get signUpVerified => 'تصدیق ہو گئی ✓';

  @override
  String get signUpContinue => 'جاری رکھیں';

  @override
  String get signUpOr => 'یا';

  @override
  String get signUpGoogle => 'گوگل';

  @override
  String get signUpFacebook => 'فیس بک';

  @override
  String get signUpNameFirst => 'پہلے اپنا نام لکھیں۔';

  @override
  String get signUpPhoneFirst => 'پہلے اپنا فون نمبر لکھیں۔';

  @override
  String get signUpPhoneWrong => 'موبائل نمبر لکھیں، مثلاً 300 1234567۔';

  @override
  String get signUpSendFirst => 'پہلے “کوڈ بھیجیں” دبائیں۔';

  @override
  String get signUpCodeMissing => 'کوڈ کے 6 ہندسے لکھیں۔';

  @override
  String get signUpSent => 'کوڈ ایس ایم ایس کے ذریعے بھیج دیا گیا ہے۔';

  @override
  String get signUpChecking => 'کوڈ دیکھا جا رہا ہے…';

  @override
  String get signUpNew => 'نئے ہیں؟ [اکاؤنٹ بنائیں]';

  @override
  String get bellAdmin => 'منتظر درخواستیں اور رپورٹیں';

  @override
  String discoverAdvocate(String area) {
    return 'ایڈووکیٹ، $area';
  }

  @override
  String get profileSignedInEmail => 'ای میل کے ذریعے سائن ان';

  @override
  String get signUpEmail => 'ای میل';

  @override
  String get signUpPassword => 'پاس ورڈ';

  @override
  String get signUpPasswordHint => 'کم از کم 8 حروف';

  @override
  String get signUpShowPassword => 'پاس ورڈ دکھائیں';

  @override
  String get signUpHidePassword => 'پاس ورڈ چھپائیں';

  @override
  String get signUpEmailWrong => 'اپنی ای میل لکھیں، مثلاً ⁦name@example.com⁩۔';

  @override
  String get signUpPasswordFirst => 'اپنا پاس ورڈ لکھیں۔';

  @override
  String get signUpPasswordShort => 'پاس ورڈ میں کم از کم 8 حروف رکھیں۔';

  @override
  String get signUpEntering => 'سائن ان ہو رہا ہے…';

  @override
  String get authEmailTaken =>
      'اس ای میل کا اکاؤنٹ پہلے سے موجود ہے۔ سائن ان کریں۔';

  @override
  String get authWeakPassword => 'زیادہ مضبوط پاس ورڈ چنیں۔';

  @override
  String get authEmailNotConfirmed =>
      'یہ اکاؤنٹ ابھی فعال نہیں ہے۔ براہِ کرم بعد میں دوبارہ کوشش کریں۔';

  @override
  String get forgotPassword => 'پاس ورڈ بھول گئے؟';

  @override
  String get forgotTitle => 'نیا پاس ورڈ';

  @override
  String get forgotWhat =>
      'ہم آپ کی ای میل پر ایک کوڈ بھیجتے ہیں۔ اس سے آپ نیا پاس ورڈ چنتے ہیں۔';

  @override
  String get forgotSent =>
      'اگر اس ای میل کا اکاؤنٹ ہے تو کوڈ بھیج دیا گیا ہے۔ اسپیم فولڈر بھی دیکھیں۔';

  @override
  String get forgotCode => 'ای میل میں آیا کوڈ';

  @override
  String get forgotCodeMissing => 'ای میل میں آئے کوڈ کے تمام ہندسے لکھیں۔';

  @override
  String get forgotCodeWrong => 'یہ کوڈ غلط ہے۔ سب سے نئی ای میل کا کوڈ لکھیں۔';

  @override
  String get forgotCodeOld =>
      'یہ کوڈ پرانا ہو چکا ہے۔ نئے کوڈ کے لیے ”دوبارہ بھیجیں“ دبائیں۔';

  @override
  String get forgotNotSent =>
      'ای میل نہیں بھیجی جا سکی۔ براہِ کرم بعد میں دوبارہ کوشش کریں۔';

  @override
  String get forgotNew => 'نیا پاس ورڈ';

  @override
  String get forgotSave => 'پاس ورڈ محفوظ کریں';
}
