import 'package:flutter/material.dart';

/// Hand-rolled localization (no `flutter gen-l10n` build step) so this
/// works without running the Flutter toolchain to generate code. One
/// getter per user-facing string in the app — see [AppStringsEn] and
/// [AppStringsAr] for the two implementations. Access via
/// `AppStrings.of(context)` from any widget.
///
/// Adding a new screen? Add its strings here first, in both subclasses,
/// then reference `AppStrings.of(context).yourNewKey` — never a bare
/// string literal — so the app can never silently regress to English-only
/// in one corner while the rest is Arabic.
abstract class AppStrings {
  static AppStrings of(BuildContext context) {
    return Localizations.of<AppStrings>(context, AppStrings)!;
  }

  // Navigation
  String get navHome;
  String get navMen;
  String get navWomen;
  String get navSearch;
  String get navSettings;

  // Home dashboard
  String get brandOverline;
  String get dashboardTitle;
  String get addMember;
  String get statMen;
  String get statWomen;
  String get statMembers;
  String get statActive;
  String get statExpiring;
  String get statExpired;
  String get statTotal;
  String get expiringSoonSection;
  String get viewAll;
  String get nothingUrgentTitle;
  String get nothingUrgentMessage;
  String get recentlyAddedSection;

  // Gender
  String get male;
  String get female;
  String get maleMember;
  String get femaleMember;

  // Subscription durations
  String get durationOneMonth;
  String get durationThreeMonths;
  String get durationSixMonths;
  String get durationOneYear;

  // Status
  String get statusActive;
  String get statusExpiringSoon;
  String get statusExpired;
  String get statusNone;

  // Add / Edit Member
  String get addMemberTitle;
  String get editMemberTitle;
  String get fullNameLabel;
  String get fullNameHint;
  String get fullNameValidator;
  String get whatsAppNumberLabel;
  String get whatsAppNumberHint;
  String get whatsAppRequiredValidator;
  String get whatsAppCountryCodeValidator;
  String get whatsAppInvalidValidator;
  String get genderLabel;
  String get subscriptionStartDateLabel;
  String get subscriptionDurationLabel;
  String get endsOnLabel;
  String get saveMemberButton;
  String get saveChangesButton;
  String memberAddedSuccess(String name);
  String get changesSavedSuccess;
  String get saveMemberError;
  String get saveChangesError;
  String get nameExistsTitle;
  String nameExistsMessage(String name);
  String get cancel;
  String get addAnyway;

  // Member Details
  String get memberDetailsTitle;
  String get whatsAppNumberInfoLabel;
  String get subscriptionStartInfoLabel;
  String get subscriptionEndInfoLabel;
  String get durationInfoLabel;
  String get remainingInfoLabel;
  String get renewButton;
  String get historyButton;
  String get editTooltip;
  String get deleteTooltip;
  String get notAuthorizedForMember;
  String get deleteMemberTitle;
  String deleteMemberMessage(String name);
  String get delete;
  String get deleteMemberError;
  String memberDeletedSuccess(String name);

  // Renew Subscription
  String get renewSubscriptionTitle;
  String get renewalStartDateLabel;
  String get summaryLabel;
  String get currentLabel;
  String get newLabel;
  String get noPreviousPeriod;
  String get confirmRenewalButton;
  String get renewalSuccess;
  String get renewalDuplicateError;
  String get renewalGenericError;

  // Members list (Men/Women)
  String memberCount(int count);
  String get noMembersYetTitle;
  String get noMembersYetMessage;
  String get notAvailableTitle;
  String get notAvailableMessage;

  // Subscription History
  String get subscriptionHistoryTitle;
  String get currentSectionLabel;
  String get pastPeriodsSectionLabel;
  String get noHistoryTitle;
  String get noHistoryMessage;

  // Search
  String get searchTitle;
  String get searchHint;
  String get findMemberTitle;
  String get findMemberMessage;
  String get noResultsTitle;
  String get noResultsMessage;

  // Expiring / Expired screens
  String get expiringSoonTitle;
  String get expiredTitle;
  String get noExpiredTitle;
  String get noExpiredMessage;

  // Settings
  String get settingsTitle;
  String get subscriptionsSectionLabel;
  String get expirationWarningLabel;
  String get expirationWarningDescription;
  String daysLabel(int days);
  String get appearanceSectionLabel;
  String get darkThemeLabel;
  String get languageSectionLabel;
  String get languageLabel;
  String get administrationSectionLabel;
  String get manageUsersButton;
  String get accountSectionLabel;
  String get logOutButton;
  String get logOutConfirmTitle;
  String get logOutConfirmMessage;

  // Manage Users
  String get manageUsersTitle;
  String get addUserButton;
  String get noUsersTitle;
  String get noUsersMessage;
  String get youSuffix;
  String get disabledBadge;
  String get roleJunior;
  String get roleSuperJunior;
  String get reEnableTooltip;
  String get disableTooltip;
  String get removeOwnAccessTitle;
  String get removeOwnAccessMessage;
  String get disableOwnAccountTitle;
  String get disableOwnAccountMessage;
  String get confirm;
  String get roleUpdatedSuccess;
  String get lastSuperJuniorError;

  // Subscription countdown text (SubscriptionCalculator.remainingDaysText)
  String get noSubscriptionText;
  String get expiresTodayText;
  String daysRemainingText(int days);
  String expiredDaysAgoText(int days);

  // Startup / sign-in resiliency
  String get retryButton;
  String get serverUnreachableMessage;
  String get signInNetworkError;
  String get signInRateLimitedError;
  String get accountNotProvisionedError;

  // Account administration (Manage users)
  String get accountActionsTooltip;
  String get changeEmailAction;
  String get setPasswordAction;
  String get deleteAccountAction;
  String get newEmailLabel;
  String get emailChangedSuccess;
  String get newPasswordLabel;
  String get generatePasswordTooltip;
  String get copyTooltip;
  String get passwordUpdatedTitle;
  String get passwordUpdatedMessage;
  String get doneButton;
  String get deleteAccountTitle;
  String deleteAccountMessage(String name, String email);
  String get deleteAccountConfirmLabel;
  String get deleteAccountButton;
  String get accountDeletedSuccess;

  // Shared load/refresh states, duplicate warnings, captions
  String get loadErrorMessage;
  String get refreshFailedBanner;
  String get genderRequiredValidator;
  String get phoneExistsTitle;
  String phoneExistsMessage(String existingName);
  String get daysLeftCaption;
  String get daysAgoCaption;
  String get clearTooltip;
  String get showPasswordTooltip;
  String get hidePasswordTooltip;

  // Super Junior: edit / delete subscriptions, deleted members
  String get editSubscriptionAction;
  String get deleteSubscriptionAction;
  String get subscriptionUpdatedSuccess;
  String get subscriptionDeletedSuccess;
  String get deleteSubscriptionTitle;
  String deleteSubscriptionMessage(String period);
  String get deletedMembersButton;
  String get noDeletedMembersTitle;
  String get noDeletedMembersMessage;
  String get restoreAction;
  String memberRestoredSuccess(String name);
  String get purgeAction;
  String get purgeMemberTitle;
  String purgeMemberMessage(String name);
  String get memberPurgedSuccess;
  String deletedOnLabel(String date);
  String savedAsLabel(String number);
  String get accountDisabledSuccess;
  String get accountEnabledSuccess;
  String get addUserSheetTitle;
  String get emailLabel;
  String get temporaryPasswordLabel;
  String get roleLabel;
  String get createAccountButton;
  String get emailValidator;
  String get passwordValidator;

  // Login
  String get signInTitle;
  String get passwordLabel;
  String get signInButton;
  String get accountDisabledError;
  String get incorrectCredentialsError;

  // WhatsApp
  String get contactOnWhatsApp;
  String get whatsAppLaunchError;

  // Statistics
  String get navStatistics;
  String get statisticsTitle;
  String get periodToday;
  String get periodLast7Days;
  String get periodThisMonth;
  String get periodCustom;
  String get fromDateLabel;
  String get toDateLabel;
  String periodShownLabel(String range);
  String get comparedToPreviousPeriod;
  String get statNewMembers;
  String get statNewSubscriptions;
  String get statActiveNow;
  String get statExpiringNow;
  String get statExpiredNow;
  String get popularDurationsSection;
  String get noDataInPeriod;
  String get genderBreakdownSection;
  String get newMembersInPeriodSection;
  String get periodMemberSearchHint;
  String get noMatchingMembers;
  String get exportCsvButton;
  String get csvExportedSuccess;
  String get csvExportError;
  String orderCountLabel(int count);
}


