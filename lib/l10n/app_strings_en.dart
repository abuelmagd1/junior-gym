import 'app_strings.dart';

class AppStringsEn extends AppStrings {
  @override
  String get navHome => 'Home';
  @override
  String get navMen => 'Men';
  @override
  String get navWomen => 'Women';
  @override
  String get navSearch => 'Search';
  @override
  String get navSettings => 'Settings';

  @override
  String get brandOverline => 'JUNIOR GYM';
  @override
  String get dashboardTitle => 'Dashboard';
  @override
  String get addMember => 'Add Member';
  @override
  String get statMen => 'MEN';
  @override
  String get statWomen => 'WOMEN';
  @override
  String get statMembers => 'MEMBERS';
  @override
  String get statActive => 'ACTIVE';
  @override
  String get statExpiring => 'EXPIRING';
  @override
  String get statExpired => 'EXPIRED';
  @override
  String get statTotal => 'TOTAL';
  @override
  String get expiringSoonSection => 'Expiring Soon';
  @override
  String get viewAll => 'View all';
  @override
  String get nothingUrgentTitle => 'Nothing urgent';
  @override
  String get nothingUrgentMessage => 'No memberships are expiring soon.';
  @override
  String get recentlyAddedSection => 'Recently Added';

  @override
  String get male => 'Male';
  @override
  String get female => 'Female';
  @override
  String get maleMember => 'Male member';
  @override
  String get femaleMember => 'Female member';

  @override
  String get durationOneMonth => '1 Month';
  @override
  String get durationThreeMonths => '3 Months';
  @override
  String get durationSixMonths => '6 Months';
  @override
  String get durationOneYear => '1 Year';

  @override
  String get statusActive => 'Active';
  @override
  String get statusExpiringSoon => 'Expiring Soon';
  @override
  String get statusExpired => 'Expired';
  @override
  String get statusNone => 'No Subscription';

  @override
  String get addMemberTitle => 'Add Member';
  @override
  String get editMemberTitle => 'Edit Member';
  @override
  String get fullNameLabel => 'Full Name';
  @override
  String get fullNameHint => 'e.g. Ahmed Mostafa';
  @override
  String get fullNameValidator => "Enter the member's full name";
  @override
  String get whatsAppNumberLabel => 'WhatsApp Number';
  @override
  String get whatsAppNumberHint => '01001234567'; // +code only for other countries
  @override
  String get whatsAppRequiredValidator => 'Enter a WhatsApp number';
  @override
  String get whatsAppCountryCodeValidator =>
      'For a number outside Egypt, start with + and the country code, e.g. +966';
  @override
  String get whatsAppInvalidValidator => 'Enter a valid phone number';
  @override
  String get genderLabel => 'Gender';
  @override
  String get subscriptionStartDateLabel => 'Subscription Start Date';
  @override
  String get subscriptionDurationLabel => 'Subscription Duration';
  @override
  String get endsOnLabel => 'Ends on';
  @override
  String get saveMemberButton => 'Save Member';
  @override
  String get saveChangesButton => 'Save Changes';
  @override
  String memberAddedSuccess(String name) => '$name was added successfully';
  @override
  String get changesSavedSuccess => 'Changes saved';
  @override
  String get saveMemberError => "Couldn't save this member. Please try again.";
  @override
  String get saveChangesError => "Couldn't save changes. Please try again.";
  @override
  String get nameExistsTitle => 'Name already exists';
  @override
  String nameExistsMessage(String name) =>
      'A member named "$name" is already registered. Add anyway?';
  @override
  String get cancel => 'Cancel';
  @override
  String get addAnyway => 'Add anyway';

  @override
  String get memberDetailsTitle => 'Member Details';
  @override
  String get whatsAppNumberInfoLabel => 'WhatsApp Number';
  @override
  String get subscriptionStartInfoLabel => 'Subscription Start';
  @override
  String get subscriptionEndInfoLabel => 'Subscription End';
  @override
  String get durationInfoLabel => 'Duration';
  @override
  String get remainingInfoLabel => 'Remaining';
  @override
  String get renewButton => 'Renew';
  @override
  String get historyButton => 'History';
  @override
  String get editTooltip => 'Edit';
  @override
  String get deleteTooltip => 'Delete';
  @override
  String get notAuthorizedForMember => "You don't have access to this member.";
  @override
  String get deleteMemberTitle => 'Delete this member?';
  @override
  String deleteMemberMessage(String name) =>
      '$name and their subscription history will be removed from every list. This can be undone by a Super Junior — it does not permanently erase the record.';
  @override
  String get delete => 'Delete';
  @override
  String get deleteMemberError => "Couldn't delete this member. Please try again.";
  @override
  String memberDeletedSuccess(String name) => '$name was deleted';

  @override
  String get renewSubscriptionTitle => 'Renew Subscription';
  @override
  String get renewalStartDateLabel => 'Renewal Start Date';
  @override
  String get summaryLabel => 'SUMMARY';
  @override
  String get currentLabel => 'Current';
  @override
  String get newLabel => 'New';
  @override
  String get noPreviousPeriod => 'No previous period';
  @override
  String get confirmRenewalButton => 'Confirm Renewal';
  @override
  String get renewalSuccess => 'Subscription renewed';
  @override
  String get renewalDuplicateError =>
      'This subscription was already renewed — refresh and try again.';
  @override
  String get renewalGenericError => "Couldn't renew the subscription. Please try again.";

  @override
  String memberCount(int count) => '$count members';
  @override
  String get noMembersYetTitle => 'No members yet';
  @override
  String get noMembersYetMessage => 'Members you add will show up here.';
  @override
  String get notAvailableTitle => 'Not available';
  @override
  String get notAvailableMessage => "Your account doesn't have access to this section.";

  @override
  String get subscriptionHistoryTitle => 'Subscription History';
  @override
  String get currentSectionLabel => 'CURRENT';
  @override
  String get pastPeriodsSectionLabel => 'PAST PERIODS';
  @override
  String get noHistoryTitle => 'No subscriptions yet';
  @override
  String get noHistoryMessage => 'This member has no subscription history.';

  @override
  String get searchTitle => 'Search';
  @override
  String get searchHint => 'Search by name or WhatsApp number…';
  @override
  String get findMemberTitle => 'Find a member';
  @override
  String get findMemberMessage => 'Start typing a name to search instantly.';
  @override
  String get noResultsTitle => 'No members found';
  @override
  String get noResultsMessage => 'Try a different spelling or a shorter name.';

  @override
  String get expiringSoonTitle => 'Expiring Soon';
  @override
  String get expiredTitle => 'Expired';
  @override
  String get noExpiredTitle => 'No expired memberships';
  @override
  String get noExpiredMessage => 'Every member is currently active or expiring soon.';

  @override
  String get settingsTitle => 'Settings';
  @override
  String get subscriptionsSectionLabel => 'SUBSCRIPTIONS';
  @override
  String get expirationWarningLabel => 'Expiration warning period';
  @override
  String get expirationWarningDescription =>
      'Flag members as "Expiring Soon" this many days before their end date.';
  @override
  String daysLabel(int days) => days == 1 ? '1 day' : '$days days';
  @override
  String get appearanceSectionLabel => 'APPEARANCE';
  @override
  String get darkThemeLabel => 'Dark theme';
  @override
  String get languageSectionLabel => 'LANGUAGE';
  @override
  String get languageLabel => 'العربية (Arabic)';
  @override
  String get administrationSectionLabel => 'ADMINISTRATION';
  @override
  String get manageUsersButton => 'Manage Users';
  @override
  String get accountSectionLabel => 'ACCOUNT';
  @override
  String get logOutButton => 'Log out';
  @override
  String get logOutConfirmTitle => 'Log out?';
  @override
  String get logOutConfirmMessage => "You'll need to sign in again to access member data.";

  @override
  String get manageUsersTitle => 'Manage Users';
  @override
  String get addUserButton => 'Add User';
  @override
  String get noUsersTitle => 'No users found';
  @override
  String get noUsersMessage => 'Add your first staff account with the button below.';
  @override
  String get youSuffix => '(you)';
  @override
  String get disabledBadge => 'Disabled';
  @override
  String get roleJunior => 'Junior';
  @override
  String get roleSuperJunior => 'Super Junior';
  @override
  String get reEnableTooltip => 'Re-enable account';
  @override
  String get disableTooltip => 'Disable account';
  @override
  String get removeOwnAccessTitle => 'Remove your own admin access?';
  @override
  String get removeOwnAccessMessage =>
      "You're about to change your own account to Junior. You'll be signed out immediately so the app can reload with your new access level.";
  @override
  String get disableOwnAccountTitle => 'Disable your own account?';
  @override
  String get disableOwnAccountMessage =>
      "You'll be signed out immediately and unable to sign back in until another Super Junior re-enables it.";
  @override
  String get confirm => 'Confirm';
  @override
  String get roleUpdatedSuccess => 'Role updated';
  @override
  String get lastSuperJuniorError =>
      'At least one active Super Junior account must remain.';

  @override
  String get noSubscriptionText => 'No subscription';
  @override
  String get expiresTodayText => 'Expires today';
  @override
  String daysRemainingText(int days) =>
      days == 1 ? '1 day remaining' : '$days days remaining';
  @override
  String expiredDaysAgoText(int days) =>
      days == 1 ? 'Expired 1 day ago' : 'Expired $days days ago';

  @override
  String get retryButton => 'Retry';
  @override
  String get serverUnreachableMessage =>
      "Can't reach the server. Check your connection and try again.";
  @override
  String get signInNetworkError =>
      "Couldn't connect. Check your internet connection and try again.";
  @override
  String get signInRateLimitedError =>
      'Too many attempts. Please wait a moment and try again.';
  @override
  String get accountNotProvisionedError =>
      'This account has no access yet. Ask a Super Junior to finish setting it up.';

  @override
  String get accountActionsTooltip => 'Account actions';
  @override
  String get changeEmailAction => 'Change email';
  @override
  String get setPasswordAction => 'Set new password';
  @override
  String get deleteAccountAction => 'Delete account permanently';
  @override
  String get newEmailLabel => 'New email';
  @override
  String get emailChangedSuccess => 'Email updated';
  @override
  String get newPasswordLabel => 'New password';
  @override
  String get generatePasswordTooltip => 'Generate a strong password';
  @override
  String get copyTooltip => 'Copy';
  @override
  String get passwordUpdatedTitle => 'Password updated';
  @override
  String get passwordUpdatedMessage =>
      "Share the new password with the employee. It can't be viewed again - you can always set a new one.";
  @override
  String get doneButton => 'Done';
  @override
  String get deleteAccountTitle => 'Delete account permanently?';
  @override
  String deleteAccountMessage(String name, String email) =>
      "This permanently deletes $name ($email). Their login stops working immediately and can't be recovered. Members and subscriptions they added are kept.";
  @override
  String get deleteAccountConfirmLabel => 'Type the email to confirm';
  @override
  String get deleteAccountButton => 'Delete permanently';
  @override
  String get accountDeletedSuccess => 'Account deleted';

  @override
  String get loadErrorMessage =>
      "Couldn't load the data. Check your connection and try again.";
  @override
  String get refreshFailedBanner => "Showing saved data - couldn't refresh.";
  @override
  String get genderRequiredValidator => "Choose the member's gender.";
  @override
  String get phoneExistsTitle => 'Number already registered';
  @override
  String phoneExistsMessage(String existingName) =>
      'This WhatsApp number already belongs to $existingName. Add anyway?';
  @override
  String get daysLeftCaption => 'days left';
  @override
  String get daysAgoCaption => 'days ago';

  @override
  String get clearTooltip => 'Clear';
  @override
  String get showPasswordTooltip => 'Show password';
  @override
  String get hidePasswordTooltip => 'Hide password';

  @override
  String get editSubscriptionAction => 'Edit subscription';
  @override
  String get deleteSubscriptionAction => 'Delete subscription';
  @override
  String get subscriptionUpdatedSuccess => 'Subscription updated';
  @override
  String get subscriptionDeletedSuccess => 'Subscription deleted';
  @override
  String get deleteSubscriptionTitle => 'Delete this subscription?';
  @override
  String deleteSubscriptionMessage(String period) =>
      'The period $period will be removed from the history. If it is the latest one, the previous period becomes the current one.';
  @override
  String get deletedMembersButton => 'Deleted members';
  @override
  String get noDeletedMembersTitle => 'Nothing deleted';
  @override
  String get noDeletedMembersMessage =>
      'Members you delete will show up here so you can restore them.';
  @override
  String get restoreAction => 'Restore';
  @override
  String memberRestoredSuccess(String name) => '$name restored';
  @override
  String get purgeAction => 'Delete permanently';
  @override
  String get purgeMemberTitle => 'Delete permanently?';
  @override
  String purgeMemberMessage(String name) =>
      '$name and their entire subscription history will be erased and cannot be recovered.';
  @override
  String get memberPurgedSuccess => 'Member deleted permanently';
  @override
  String deletedOnLabel(String date) => 'Deleted on $date';
  @override
  String savedAsLabel(String number) => 'Saved as $number';
  @override
  String get accountDisabledSuccess => 'Account disabled';
  @override
  String get accountEnabledSuccess => 'Account re-enabled';
  @override
  String get addUserSheetTitle => 'Add User';
  @override
  String get emailLabel => 'Email';
  @override
  String get temporaryPasswordLabel => 'Temporary password';
  @override
  String get roleLabel => 'Role';
  @override
  String get createAccountButton => 'Create Account';
  @override
  String get emailValidator => 'Enter a valid email';
  @override
  String get passwordValidator => 'At least 8 characters';

  @override
  String get signInTitle => 'Sign in';
  @override
  String get passwordLabel => 'Password';
  @override
  String get signInButton => 'Sign in';
  @override
  String get accountDisabledError =>
      'This account has been disabled. Contact your gym administrator.';
  @override
  String get incorrectCredentialsError => 'Incorrect email or password.';

  @override
  String get contactOnWhatsApp => 'Contact on WhatsApp';
  @override
  String get whatsAppLaunchError => "Couldn't open WhatsApp. Check the number or that WhatsApp is installed.";

  @override
  String get navStatistics => 'Statistics';
  @override
  String get statisticsTitle => 'Statistics';
  @override
  String get periodToday => 'Today';
  @override
  String get periodLast7Days => 'Last 7 Days';
  @override
  String get periodThisMonth => 'This Month';
  @override
  String get periodCustom => 'Custom';
  @override
  String get fromDateLabel => 'From';
  @override
  String get toDateLabel => 'To';
  @override
  String periodShownLabel(String range) => 'Showing: $range';
  @override
  String get comparedToPreviousPeriod => 'Compared to the previous equivalent period';
  @override
  String get statNewMembers => 'New Members';
  @override
  String get statNewSubscriptions => 'New/Renewed';
  @override
  String get statActiveNow => 'Active Now';
  @override
  String get statExpiringNow => 'Expiring Now';
  @override
  String get statExpiredNow => 'Expired Now';
  @override
  String get popularDurationsSection => 'Popular Durations';
  @override
  String get noDataInPeriod => 'No data in this period';
  @override
  String get genderBreakdownSection => 'Men vs Women';
  @override
  String get newMembersInPeriodSection => 'New Members This Period';
  @override
  String get periodMemberSearchHint => 'Search by name…';
  @override
  String get noMatchingMembers => 'No matching members';
  @override
  String get exportCsvButton => 'Export CSV';
  @override
  String get csvExportedSuccess => 'Report exported';
  @override
  String get csvExportError => "Couldn't export the report. Please try again.";
  @override
  String orderCountLabel(int count) => '$count';
}


