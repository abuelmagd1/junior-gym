import 'app_strings.dart';

/// Egyptian colloquial Arabic (مصري عامي) — the app's PRIMARY language.
/// Deliberately not Modern Standard Arabic: this is a day-to-day tool for
/// gym staff, and the tone should read the way they'd actually talk to
/// each other at the front desk, not like a government form.
class AppStringsAr extends AppStrings {
  @override
  String get navHome => 'الرئيسية';
  @override
  String get navMen => 'رجالة';
  @override
  String get navWomen => 'ستات';
  @override
  String get navSearch => 'بحث';
  @override
  String get navSettings => 'الإعدادات';

  @override
  String get brandOverline => 'جونيور جيم';
  @override
  String get dashboardTitle => 'الرئيسية';
  @override
  String get addMember => 'ضيف عضو';
  @override
  String get statMen => 'رجالة';
  @override
  String get statWomen => 'ستات';
  @override
  String get statMembers => 'الأعضاء';
  @override
  String get statActive => 'نشط';
  @override
  String get statExpiring => 'قرّب يخلص';
  @override
  String get statExpired => 'خلص';
  @override
  String get statTotal => 'الإجمالي';
  @override
  String get expiringSoonSection => 'قرّبوا يخلصوا';
  @override
  String get viewAll => 'شوف الكل';
  @override
  String get nothingUrgentTitle => 'مفيش حاجة مستعجلة';
  @override
  String get nothingUrgentMessage => 'مفيش اشتراكات قرّبت تخلص دلوقتي.';
  @override
  String get recentlyAddedSection => 'اتضافوا قريب';

  @override
  String get male => 'ذكر';
  @override
  String get female => 'أنثى';
  @override
  String get maleMember => 'عضو';
  @override
  String get femaleMember => 'عضوة';

  @override
  String get durationOneMonth => 'شهر';
  @override
  String get durationThreeMonths => '3 شهور';
  @override
  String get durationSixMonths => '6 شهور';
  @override
  String get durationOneYear => 'سنة';

  @override
  String get statusActive => 'نشط';
  @override
  String get statusExpiringSoon => 'قرّب يخلص';
  @override
  String get statusExpired => 'خلص';
  @override
  String get statusNone => 'مفيش اشتراك';

  @override
  String get addMemberTitle => 'ضيف عضو';
  @override
  String get editMemberTitle => 'عدّل بيانات العضو';
  @override
  String get fullNameLabel => 'الاسم بالكامل';
  @override
  String get fullNameHint => 'مثلاً: أحمد مصطفى';
  @override
  String get fullNameValidator => 'اكتب اسم العضو بالكامل';
  @override
  String get whatsAppNumberLabel => 'رقم الواتساب';
  @override
  String get whatsAppNumberHint => '01001234567'; // +الكود بس لأرقام الدول التانية
  @override
  String get whatsAppRequiredValidator => 'اكتب رقم واتساب';
  @override
  String get whatsAppCountryCodeValidator =>
      'لو الرقم من برّه مصر، ابدأ بـ + وكود الدولة، زي +966';
  @override
  String get whatsAppInvalidValidator => 'اكتب رقم صحيح';
  @override
  String get genderLabel => 'النوع';
  @override
  String get subscriptionStartDateLabel => 'تاريخ بداية الاشتراك';
  @override
  String get subscriptionDurationLabel => 'مدة الاشتراك';
  @override
  String get endsOnLabel => 'هيخلص في';
  @override
  String get saveMemberButton => 'احفظ العضو';
  @override
  String get saveChangesButton => 'احفظ التعديل';
  @override
  String memberAddedSuccess(String name) => 'اتضاف $name بنجاح';
  @override
  String get changesSavedSuccess => 'اتحفظ التعديل';
  @override
  String get saveMemberError => 'معرفناش نحفظ بيانات العضو. جرّب تاني.';
  @override
  String get saveChangesError => 'معرفناش نحفظ التعديل. جرّب تاني.';
  @override
  String get nameExistsTitle => 'الاسم موجود قبل كده';
  @override
  String nameExistsMessage(String name) =>
      'فيه عضو اسمه "$name" متسجل قبل كده. عايز تضيفه برضو؟';
  @override
  String get cancel => 'إلغاء';
  @override
  String get addAnyway => 'ضيفه على أي حال';

  @override
  String get memberDetailsTitle => 'بيانات العضو';
  @override
  String get whatsAppNumberInfoLabel => 'رقم الواتساب';
  @override
  String get subscriptionStartInfoLabel => 'بداية الاشتراك';
  @override
  String get subscriptionEndInfoLabel => 'نهاية الاشتراك';
  @override
  String get durationInfoLabel => 'المدة';
  @override
  String get remainingInfoLabel => 'الباقي';
  @override
  String get renewButton => 'جدّد';
  @override
  String get historyButton => 'السجل';
  @override
  String get editTooltip => 'تعديل';
  @override
  String get deleteTooltip => 'حذف';
  @override
  String get notAuthorizedForMember => 'معندكش صلاحية تشوف بيانات العضو ده.';
  @override
  String get deleteMemberTitle => 'تمسح العضو ده؟';
  @override
  String deleteMemberMessage(String name) =>
      'هيتمسح $name وسجل اشتراكاته من كل حتة. سوبر جونيور يقدر يرجّعه تاني — البيانات مش بتتمسح نهائي.';
  @override
  String get delete => 'حذف';
  @override
  String get deleteMemberError => 'معرفناش نمسح العضو ده. جرّب تاني.';
  @override
  String memberDeletedSuccess(String name) => 'اتمسح $name';

  @override
  String get renewSubscriptionTitle => 'تجديد الاشتراك';
  @override
  String get renewalStartDateLabel => 'تاريخ بداية التجديد';
  @override
  String get summaryLabel => 'الملخص';
  @override
  String get currentLabel => 'الحالي';
  @override
  String get newLabel => 'الجديد';
  @override
  String get noPreviousPeriod => 'مفيش فترة قبل كده';
  @override
  String get confirmRenewalButton => 'أكّد التجديد';
  @override
  String get renewalSuccess => 'اتجدد الاشتراك';
  @override
  String get renewalDuplicateError => 'الاشتراك ده اتجدد قبل كده — حدّث الصفحة وجرّب تاني.';
  @override
  String get renewalGenericError => 'معرفناش نجدد الاشتراك. جرّب تاني.';

  @override
  String memberCount(int count) => '$count عضو';
  @override
  String get noMembersYetTitle => 'مفيش أعضاء لسه';
  @override
  String get noMembersYetMessage => 'الأعضاء اللي هتضيفهم هيظهروا هنا.';
  @override
  String get notAvailableTitle => 'مش متاح';
  @override
  String get notAvailableMessage => 'الحساب بتاعك معندوش صلاحية يدخل القسم ده.';

  @override
  String get subscriptionHistoryTitle => 'سجل الاشتراكات';
  @override
  String get currentSectionLabel => 'الحالي';
  @override
  String get pastPeriodsSectionLabel => 'فترات قبل كده';
  @override
  String get noHistoryTitle => 'مفيش اشتراكات لسه';
  @override
  String get noHistoryMessage => 'العضو ده مفيهوش سجل اشتراكات.';

  @override
  String get searchTitle => 'بحث';
  @override
  String get searchHint => 'دوّر بالاسم أو رقم الواتساب…';
  @override
  String get findMemberTitle => 'دوّر على عضو';
  @override
  String get findMemberMessage => 'ابدأ اكتب الاسم عشان يظهرلك على طول.';
  @override
  String get noResultsTitle => 'مفيش حد بالاسم ده';
  @override
  String get noResultsMessage => 'جرّب تكتب الاسم بطريقة تانية أو أقصر.';

  @override
  String get expiringSoonTitle => 'قرّبوا يخلصوا';
  @override
  String get expiredTitle => 'خلصوا';
  @override
  String get noExpiredTitle => 'مفيش حد خلص اشتراكه';
  @override
  String get noExpiredMessage => 'كل الأعضاء إما نشطين أو قرّبوا يخلصوا بس.';

  @override
  String get settingsTitle => 'الإعدادات';
  @override
  String get subscriptionsSectionLabel => 'الاشتراكات';
  @override
  String get expirationWarningLabel => 'مدة التنبيه قبل الانتهاء';
  @override
  String get expirationWarningDescription =>
      'حدد كام يوم قبل ما الاشتراك يخلص يتحط عليه "قرّب يخلص".';
  @override
  String daysLabel(int days) => _daysPhrase(days);
  @override
  String get appearanceSectionLabel => 'المظهر';
  @override
  String get darkThemeLabel => 'الوضع الداكن';
  @override
  String get languageSectionLabel => 'اللغة';
  @override
  String get languageLabel => 'English';
  @override
  String get administrationSectionLabel => 'الإدارة';
  @override
  String get manageUsersButton => 'إدارة المستخدمين';
  @override
  String get accountSectionLabel => 'الحساب';
  @override
  String get logOutButton => 'تسجيل الخروج';
  @override
  String get logOutConfirmTitle => 'تسجل خروج؟';
  @override
  String get logOutConfirmMessage => 'هتحتاج تسجل دخول تاني عشان توصل لبيانات الأعضاء.';

  @override
  String get manageUsersTitle => 'إدارة المستخدمين';
  @override
  String get addUserButton => 'ضيف مستخدم';
  @override
  String get noUsersTitle => 'مفيش مستخدمين';
  @override
  String get noUsersMessage => 'ضيف أول حساب موظف بالزرار تحت.';
  @override
  String get youSuffix => '(انت)';
  @override
  String get disabledBadge => 'متوقف';
  @override
  String get roleJunior => 'جونيور';
  @override
  String get roleSuperJunior => 'سوبر جونيور';
  @override
  String get reEnableTooltip => 'رجّع تفعيل الحساب';
  @override
  String get disableTooltip => 'وقف الحساب';
  @override
  String get removeOwnAccessTitle => 'تشيل صلاحيات الإدارة من حسابك؟';
  @override
  String get removeOwnAccessMessage =>
      'هتحوّل حسابك لـ جونيور. هيتسجل خروجك على طول عشان التطبيق يفتح بالصلاحيات الجديدة.';
  @override
  String get disableOwnAccountTitle => 'توقف حسابك بنفسك؟';
  @override
  String get disableOwnAccountMessage =>
      'هيتسجل خروجك على طول ومش هتقدر تدخل تاني لحد ما سوبر جونيور تاني يرجّعلك التفعيل.';
  @override
  String get confirm => 'تأكيد';
  @override
  String get roleUpdatedSuccess => 'اتغيّر الدور';
  @override
  String get lastSuperJuniorError =>
      'لازم يفضل حساب سوبر جونيور واحد على الأقل شغّال.';

  /// Egyptian-Arabic day counts: 1 -> يوم, 2 -> يومين, 3-10 -> أيام,
  /// 11+ -> يوم (singular again).
  String _daysPhrase(int days) {
    if (days == 1) return 'يوم';
    if (days == 2) return 'يومين';
    if (days >= 3 && days <= 10) return '$days أيام';
    return '$days يوم';
  }

  @override
  String get noSubscriptionText => 'مفيش اشتراك';
  @override
  String get expiresTodayText => 'بينتهي النهاردة';
  @override
  String daysRemainingText(int days) => 'فاضل ${_daysPhrase(days)}';
  @override
  String expiredDaysAgoText(int days) => 'انتهى من ${_daysPhrase(days)}';

  @override
  String get retryButton => 'جرّب تاني';
  @override
  String get serverUnreachableMessage =>
      'مش قادرين نوصّل للسيرفر. اتأكد من الإنترنت وجرّب تاني.';
  @override
  String get signInNetworkError =>
      'مش قادرين نتصل. اتأكد من الإنترنت وجرّب تاني.';
  @override
  String get signInRateLimitedError => 'محاولات كتير. استنى شوية وجرّب تاني.';
  @override
  String get accountNotProvisionedError =>
      'الحساب ده لسه متجهّزش. اطلب من سوبر جونيور يكمّل إعداده.';

  @override
  String get accountActionsTooltip => 'إجراءات الحساب';
  @override
  String get changeEmailAction => 'تغيير الإيميل';
  @override
  String get setPasswordAction => 'تعيين باسورد جديد';
  @override
  String get deleteAccountAction => 'مسح الحساب نهائيًا';
  @override
  String get newEmailLabel => 'الإيميل الجديد';
  @override
  String get emailChangedSuccess => 'اتغيّر الإيميل';
  @override
  String get newPasswordLabel => 'الباسورد الجديد';
  @override
  String get generatePasswordTooltip => 'ولّد باسورد قوي';
  @override
  String get copyTooltip => 'نسخ';
  @override
  String get passwordUpdatedTitle => 'اتغيّر الباسورد';
  @override
  String get passwordUpdatedMessage =>
      'ابعت الباسورد الجديد للموظف. مش هينفع تشوفه تاني، بس تقدر تعيّن واحد جديد في أي وقت.';
  @override
  String get doneButton => 'تمام';
  @override
  String get deleteAccountTitle => 'تمسح الحساب نهائيًا؟';
  @override
  String deleteAccountMessage(String name, String email) =>
      'ده هيمسح $name ($email) نهائيًا. تسجيل الدخول هيقف فورًا ومفيش رجوع. الأعضاء والاشتراكات اللي ضافها هتفضل موجودة.';
  @override
  String get deleteAccountConfirmLabel => 'اكتب الإيميل للتأكيد';
  @override
  String get deleteAccountButton => 'امسح نهائيًا';
  @override
  String get accountDeletedSuccess => 'اتمسح الحساب';

  @override
  String get loadErrorMessage => 'مقدرناش نحمّل البيانات. اتأكد من الإنترنت وجرّب تاني.';
  @override
  String get refreshFailedBanner => 'بنعرض آخر بيانات اتحمّلت - مقدرناش نحدّث.';
  @override
  String get genderRequiredValidator => 'اختار نوع العضو.';
  @override
  String get phoneExistsTitle => 'الرقم متسجّل قبل كده';
  @override
  String phoneExistsMessage(String existingName) =>
      'رقم الواتساب ده بتاع $existingName. تضيف برضه؟';
  @override
  String get daysLeftCaption => 'أيام متبقية';
  @override
  String get daysAgoCaption => 'أيام مضت';

  @override
  String get clearTooltip => 'مسح';
  @override
  String get showPasswordTooltip => 'إظهار الباسورد';
  @override
  String get hidePasswordTooltip => 'إخفاء الباسورد';

  @override
  String get editSubscriptionAction => 'تعديل الاشتراك';
  @override
  String get deleteSubscriptionAction => 'مسح الاشتراك';
  @override
  String get subscriptionUpdatedSuccess => 'اتعدّل الاشتراك';
  @override
  String get subscriptionDeletedSuccess => 'اتمسح الاشتراك';
  @override
  String get deleteSubscriptionTitle => 'تمسح الاشتراك ده؟';
  @override
  String deleteSubscriptionMessage(String period) =>
      'فترة $period هتتشال من السجل. ولو هي الأحدث، الفترة اللي قبلها هتبقى هي الحالية.';
  @override
  String get deletedMembersButton => 'الأعضاء المحذوفين';
  @override
  String get noDeletedMembersTitle => 'مفيش أعضاء محذوفين';
  @override
  String get noDeletedMembersMessage =>
      'الأعضاء اللي بتمسحهم هيظهروا هنا وتقدر ترجّعهم.';
  @override
  String get restoreAction => 'استرجاع';
  @override
  String memberRestoredSuccess(String name) => 'اتسترجع $name';
  @override
  String get purgeAction => 'مسح نهائي';
  @override
  String get purgeMemberTitle => 'تمسح نهائيًا؟';
  @override
  String purgeMemberMessage(String name) =>
      'هيتمسح $name وكل سجل اشتراكاته نهائيًا ومفيش رجوع.';
  @override
  String get memberPurgedSuccess => 'اتمسح العضو نهائيًا';
  @override
  String deletedOnLabel(String date) => 'اتمسح في $date';
  @override
  String savedAsLabel(String number) => 'هيتسجّل كـ $number';
  @override
  String get accountDisabledSuccess => 'اتوقف الحساب';
  @override
  String get accountEnabledSuccess => 'اترجّع تفعيل الحساب';
  @override
  String get addUserSheetTitle => 'ضيف مستخدم';
  @override
  String get emailLabel => 'الإيميل';
  @override
  String get temporaryPasswordLabel => 'باسورد مؤقت';
  @override
  String get roleLabel => 'الدور';
  @override
  String get createAccountButton => 'اعمل الحساب';
  @override
  String get emailValidator => 'اكتب إيميل صحيح';
  @override
  String get passwordValidator => '8 حروف على الأقل';

  @override
  String get signInTitle => 'تسجيل الدخول';
  @override
  String get passwordLabel => 'الباسورد';
  @override
  String get signInButton => 'دخول';
  @override
  String get accountDisabledError => 'الحساب ده متوقف. كلّم مسؤول الجيم.';
  @override
  String get incorrectCredentialsError => 'الإيميل أو الباسورد غلط.';

  @override
  String get contactOnWhatsApp => 'كلّمه على واتساب';
  @override
  String get whatsAppLaunchError => 'معرفناش نفتح واتساب. اتأكد من الرقم أو إن واتساب متثبت على الجهاز.';

  @override
  String get navStatistics => 'الإحصائيات';
  @override
  String get statisticsTitle => 'الإحصائيات';
  @override
  String get periodToday => 'النهاردة';
  @override
  String get periodLast7Days => 'آخر 7 أيام';
  @override
  String get periodThisMonth => 'الشهر ده';
  @override
  String get periodCustom => 'فترة تانية';
  @override
  String get fromDateLabel => 'من';
  @override
  String get toDateLabel => 'لحد';
  @override
  String periodShownLabel(String range) => 'الفترة المعروضة: $range';
  @override
  String get comparedToPreviousPeriod => 'مقارنة تلقائية بنفس مدة الفترة اللي فاتت';
  @override
  String get statNewMembers => 'أعضاء جداد';
  @override
  String get statNewSubscriptions => 'اشتراكات جديدة/متجددة';
  @override
  String get statActiveNow => 'نشط دلوقتي';
  @override
  String get statExpiringNow => 'قرّب يخلص دلوقتي';
  @override
  String get statExpiredNow => 'خلص دلوقتي';
  @override
  String get popularDurationsSection => 'أكتر مدة مطلوبة';
  @override
  String get noDataInPeriod => 'مفيش بيانات في الفترة دي';
  @override
  String get genderBreakdownSection => 'رجالة و ستات';
  @override
  String get newMembersInPeriodSection => 'الأعضاء الجداد في الفترة دي';
  @override
  String get periodMemberSearchHint => 'دوّر بالاسم…';
  @override
  String get noMatchingMembers => 'مفيش حد بالاسم ده';
  @override
  String get exportCsvButton => 'صدّر تقرير';
  @override
  String get csvExportedSuccess => 'اتصدّر التقرير';
  @override
  String get csvExportError => 'معرفناش نصدّر التقرير. جرّب تاني.';
  @override
  String orderCountLabel(int count) => '$count';
}


