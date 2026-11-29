// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Smart Crops by Agri Lynk';

  @override
  String get scanCrop => 'Scan crop';

  @override
  String get fieldCalendar => 'Field Calendar';

  @override
  String get scanQueuedOffline =>
      'Saved. We\'ll analyze this when you\'re back online.';

  @override
  String cropsNeedAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count crops need attention',
      one: '1 crop needs attention',
    );
    return '$_temp0';
  }

  @override
  String cropsSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count crops selected',
      one: '1 crop selected',
      zero: 'No crops selected',
    );
    return '$_temp0';
  }

  @override
  String get skip => 'Skip';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get getStarted => 'Get started';

  @override
  String get onboardingTitle1 => 'Protect your harvest';

  @override
  String get onboardingBody1 =>
      'Smart Crops helps you detect crop problems early so you can protect your harvest.';

  @override
  String get onboardingTitle2 => 'Scan and know';

  @override
  String get onboardingBody2 =>
      'Take a photo of your crop and get an instant diagnosis with clear next steps.';

  @override
  String get onboardingTitle3 => 'Plan with the weather';

  @override
  String get onboardingBody3 =>
      'Your Field Calendar adjusts tasks based on the forecast so you never waste effort.';

  @override
  String get navHome => 'Home';

  @override
  String get navCrops => 'Crops';

  @override
  String get navScan => 'Scan';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navProfile => 'Profile';

  @override
  String get locationPickerTitle => 'Your location';

  @override
  String get locationUseCurrent => 'Use my current location';

  @override
  String get locationFinding => 'Finding your location…';

  @override
  String get locationProvinceLabel => 'Province';

  @override
  String get locationChooseArea => 'City or municipality';

  @override
  String get locationChooseBarangay => 'Barangay';

  @override
  String get locationSearchHint => 'Search';

  @override
  String get locationChangeArea => 'Change city or municipality';

  @override
  String locationFoundChooseBarangay(String area) {
    return 'We found $area. Now choose your barangay.';
  }

  @override
  String get locationPermissionOff =>
      'Location permission is off. You can choose your location below.';

  @override
  String get locationServiceOff =>
      'Your phone\'s location is off. Turn it on, or choose your location below.';

  @override
  String get locationOutsideProvince =>
      'We only cover Davao del Sur for now. Choose your location below.';

  @override
  String get locationUnavailable =>
      'We couldn\'t get your location. Choose it below.';

  @override
  String get locationChoose => 'Choose your location';

  @override
  String get avatarChange => 'Change photo';

  @override
  String get avatarTake => 'Take a photo';

  @override
  String get avatarChoose => 'Choose from gallery';

  @override
  String get avatarUploadFailed =>
      'We couldn\'t upload your photo. Please try again.';

  @override
  String get avatarUpdated => 'Photo updated.';

  @override
  String get fieldRequired => 'This field is required';

  @override
  String get profileSetupStep1Title => 'About You';

  @override
  String get profileSetupStep1Subtitle =>
      'Tell us about yourself and your farm';

  @override
  String get fullName => 'Full Name';

  @override
  String get farmName => 'Farm Name';

  @override
  String get location => 'Location';

  @override
  String get phoneNumber => 'Phone Number (optional)';

  @override
  String get profileSetupStep2Title => 'Your Main Crops';

  @override
  String get profileSetupStep2Subtitle =>
      'Select the crops you grow so we can personalize your care';

  @override
  String get searchCrops => 'Search crops';

  @override
  String get profileSetupStep3Title => 'Permissions';

  @override
  String get profileSetupStep3Subtitle =>
      'Allow access so we can give you the best experience';

  @override
  String get cameraPermission => 'Camera';

  @override
  String get cameraPermissionDescription => 'Required to scan your crops';

  @override
  String get locationPermission => 'Location';

  @override
  String get locationPermissionDescription =>
      'Used for local weather and advisories';

  @override
  String get notificationsPermission => 'Notifications';

  @override
  String get notificationsPermissionDescription =>
      'Get alerts for weather risks and scan results';

  @override
  String get allow => 'Allow';

  @override
  String get notNow => 'Not now';

  @override
  String get completeSetup => 'Complete Setup';

  @override
  String get homeFieldBriefing => 'Today\'s Field Briefing';

  @override
  String get homePriorityAction => 'Priority Action';

  @override
  String get homeScanCta => 'Scan a Crop';

  @override
  String get homeCarePlan => 'This week\'s care';

  @override
  String get homeRecentScans => 'Recent diagnoses';

  @override
  String get homeEmptyFarm =>
      'Your field office is ready. Take your first scan to start your crop\'s health record.';

  @override
  String get homeMonitoring => 'All clear. We\'ll keep monitoring your crops.';

  @override
  String get cropsTitle => 'My Crops';

  @override
  String get cropsAddCrop => 'Add a Crop';

  @override
  String get cropsEmpty =>
      'No crops yet. Add your first crop to get personalized care.';

  @override
  String get cropDetailCareGuide => 'Care Guide';

  @override
  String get cropDetailGrowingConditions => 'Growing Conditions';

  @override
  String get cropDetailGrowthTimeline => 'Growth Timeline';

  @override
  String get scanCaptureTitle => 'Scan a crop';

  @override
  String get scanCaptureGuidance =>
      'Fill the frame with one leaf. Avoid shadows.';

  @override
  String get scanReviewTitle => 'Review Your Photo';

  @override
  String get scanReviewRetake => 'Retake';

  @override
  String get scanReviewAnalyze => 'Analyze';

  @override
  String get scanAnalyzing => 'Analyzing your crop...';

  @override
  String get scanResultTitle => 'Scan Result';

  @override
  String get scanResultConfidence => 'Confidence';

  @override
  String get scanResultSeverity => 'Severity';

  @override
  String get scanResultDiagnosis => 'Diagnosis';

  @override
  String get scanResultTreatmentSteps => 'What to do now';

  @override
  String get scanResultAddToCalendar => 'Add to Field Calendar';

  @override
  String get scanResultSetReminder => 'Set Reminder';

  @override
  String get scanResultShare => 'Share';

  @override
  String get scanResultLowConfidenceRetake => 'Retake in better light';

  @override
  String get calendarTitle => 'Field Calendar';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarWeek => 'This Week';

  @override
  String get calendarMonth => 'Month';

  @override
  String get calendarTaskCompleted => 'Completed';

  @override
  String get calendarWeatherAdjusted => 'Weather-adjusted';

  @override
  String get advisoriesTitle => 'Advisories';

  @override
  String get advisoriesEmpty =>
      'No advisories yet. We\'ll tell you when something needs attention.';

  @override
  String get carePlanTitle => 'Care Plan';

  @override
  String get carePlanToday => 'Today';

  @override
  String get carePlanThisWeek => 'This Week';

  @override
  String get carePlanPreventive => 'Preventive';

  @override
  String get carePlanEmpty =>
      'Your plan will appear after your first scan or when your crops need care.';

  @override
  String get healthLogTitle => 'Health Log';

  @override
  String get healthLogEmpty =>
      'No scans yet. Your first diagnosis starts here.';

  @override
  String get profileTitle => 'Farmer Profile';

  @override
  String get profileEdit => 'Edit Profile';

  @override
  String get profileCrops => 'Main Crops';

  @override
  String get profileLanguage => 'Language';

  @override
  String get profileNotifications => 'Notifications';

  @override
  String get profileAgripro => 'Agri Pro';

  @override
  String get profileCooperative => 'Cooperative Hub';

  @override
  String get profilePrivacy => 'Privacy and Data';

  @override
  String get profileHelp => 'Help and Support';

  @override
  String get profileAbout => 'About';

  @override
  String get profileSignout => 'Sign Out';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTagalog => 'Tagalog';

  @override
  String get languageCebuano => 'Cebuano';

  @override
  String get notificationsScanResults => 'Scan Results';

  @override
  String get notificationsWeatherAdvisories => 'Weather Advisories';

  @override
  String get notificationsCalendarReminders => 'Calendar Reminders';

  @override
  String get notificationsCooperativeAdvisories => 'Cooperative Advisories';

  @override
  String get notificationsQuietHours => 'Quiet Hours';

  @override
  String get agriProTitle => 'Agri Pro';

  @override
  String get agriProHeadline => 'Protect more of what you grow.';

  @override
  String get agriProFreeSummary => 'Free plan: 5 scans/week, basic calendar.';

  @override
  String get agriProProSummary =>
      'Agri Pro: unlimited scans, priority analysis, health trends, weather-adjusted reminders, offline pack.';

  @override
  String get agriProMonthly => 'Monthly';

  @override
  String get agriProSeasonal => 'Seasonal (6 months)';

  @override
  String get agriProStart => 'Start Agri Pro';

  @override
  String get agriProNotNow => 'Not now';

  @override
  String get shopTitle => 'Agri Shop';

  @override
  String get shopPartnerOffer => 'Partner offer';

  @override
  String get shopEmpty =>
      'No matching products for this diagnosis. Your care plan still works without them.';

  @override
  String get cooperativeTitle => 'Cooperative Hub';

  @override
  String get cooperativeJoin => 'Join a Cooperative';

  @override
  String get cooperativeInviteCode => 'Invite Code';

  @override
  String get cooperativeMembers => 'Members';

  @override
  String get cooperativeBroadcasts => 'Broadcasts';

  @override
  String get cooperativeOutbreakSummary => 'Outbreak Summary';

  @override
  String get severityHealthy => 'Healthy';

  @override
  String get severityWatch => 'Watch';

  @override
  String get severityAtRisk => 'At Risk';

  @override
  String get confidenceHigh => 'High';

  @override
  String get confidenceMedium => 'Medium';

  @override
  String get confidenceLow => 'Low';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork =>
      'No connection. Check your internet and try again.';

  @override
  String get errorPermission => 'Permission denied. Please enable in settings.';

  @override
  String get retry => 'Try Again';

  @override
  String get offlineBanner => 'You\'re offline. Showing cached data.';

  @override
  String get offlineScanQueued =>
      'Saved. We\'ll analyze this when you\'re back online.';

  @override
  String get viewAll => 'View all';

  @override
  String get homeScanCTA => 'Scan a crop';

  @override
  String get calendarSetReminder => 'Set Reminder';

  @override
  String get homeCriticalWeatherTitle => 'Critical weather';

  @override
  String get homeCriticalWeatherBody =>
      'Storm or high-wind conditions expected. Secure your crops and structures.';

  @override
  String get homeOverdueTaskTitle => 'Overdue tasks';

  @override
  String get homeOverdueTaskBody =>
      'You have tasks past their scheduled date. Open the Field Calendar to catch up.';

  @override
  String get homeAtRiskDiagnosisTitle => 'Crop needs attention';

  @override
  String get homeAtRiskDiagnosisBody =>
      'A recent scan found a problem that needs action. Review the Health Log.';

  @override
  String get homeRoutineCareTitle => 'Care needed';

  @override
  String get homeRoutineCareBody => 'You have care tasks waiting this week.';

  @override
  String get homeEmptyFarmTitle => 'Your field office is ready';

  @override
  String get homeMonitorTitle => 'All clear';

  @override
  String get cropsScanThisCrop => 'Scan this crop';

  @override
  String get cropsLastScan => 'Last scan';

  @override
  String get cropsNoScans => 'Not scanned yet';

  @override
  String get cropsGrowingConditions => 'Growing conditions';

  @override
  String get cropsInOptimal => 'Within optimal range';

  @override
  String get cropsTapToScan => 'Tap a crop to scan it';

  @override
  String get cropDetailNotAvailable => 'Not available';

  @override
  String get cropDetailYourScans => 'Your scans for this crop';

  @override
  String get cropDetailUpcomingTasks => 'Upcoming tasks';

  @override
  String get cropDetailOpenCalendar => 'Open calendar';

  @override
  String get calendarViewToday => 'Today';

  @override
  String get calendarViewWeek => 'This week';

  @override
  String get calendarViewMonth => 'Month';

  @override
  String get calendarEmpty => 'No tasks yet. Your plan will appear here.';

  @override
  String get calendarCompleteTask => 'Mark done';

  @override
  String get calendarOverdue => 'Overdue';

  @override
  String get calendarUpcoming => 'Upcoming';

  @override
  String get advisoriesMarkAllRead => 'Mark all as read';

  @override
  String get advisoriesMarkRead => 'Mark read';

  @override
  String get advisoriesSource => 'Source';

  @override
  String get advisoriesUnread => 'Unread';

  @override
  String get healthLogScans => 'Scans';

  @override
  String get healthLogHealthy => 'Healthy';

  @override
  String get healthLogAtRisk => 'Need attention';

  @override
  String get healthLogFilterAll => 'All';

  @override
  String get healthLogConfidence => 'Confidence';

  @override
  String get carePlanNoItems => 'No care items due. Your crops look good.';

  @override
  String get carePlanItemReason => 'Why now';

  @override
  String get carePlanOpenTask => 'Open in Field Calendar';

  @override
  String get profileSignOutConfirm => 'Sign out?';

  @override
  String get profileSignOutConfirmBody =>
      'You will need to sign in again to see your crops.';

  @override
  String get profileSignOutAction => 'Sign out';

  @override
  String get profileCancel => 'Cancel';

  @override
  String get profileManageCrops => 'Manage';

  @override
  String get profileName => 'Farmer';

  @override
  String get languageSheetTitle => 'Language';

  @override
  String get languageApply => 'Apply';

  @override
  String get profileSave => 'Save changes';

  @override
  String get profileUpdated => 'Changes saved.';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authCreateAccount => 'Create Account';

  @override
  String get authSignUpPrompt => 'Don\'t have an account? Sign up';

  @override
  String get authSignInPrompt => 'Already have an account? Sign in';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authContinueGoogle => 'Continue with Google';

  @override
  String get authContinueFacebook => 'Continue with Facebook';

  @override
  String get authContinuePhone => 'Continue with Phone (OTP)';

  @override
  String get authUseEmail => 'Use email instead';

  @override
  String get authUsePhone => 'Use phone instead';

  @override
  String get authTagline => 'Know what your crops need.';

  @override
  String get authBrandName => 'Smart Crops';

  @override
  String get authBrandByline => 'by Agri Lynk';

  @override
  String get authEmail => 'Email Address';

  @override
  String get authPassword => 'Password';

  @override
  String get authFullNameRequired => 'Please enter your full name';

  @override
  String get authFarmNameRequired => 'Please enter farm name';

  @override
  String get authLocationRequired => 'Please enter location';

  @override
  String get authEmailInvalid => 'Please enter a valid email';

  @override
  String get authPasswordMinLength => 'Password must be at least 6 characters';

  @override
  String get authPhoneLabel => 'Mobile Number / Phone (Optional)';

  @override
  String get authOtpMobile => 'Mobile number';

  @override
  String get authOtpCode => 'Enter the 6-digit code';

  @override
  String get authSendOtp => 'Continue';

  @override
  String get authVerifyOtp => 'Verify code';

  @override
  String get authOtpTitle => 'Sign in or create your account';

  @override
  String get authOtpSent => 'OTP sent to your mobile number!';

  @override
  String get authCancel => 'Cancel';

  @override
  String get authRequired => 'Required';

  @override
  String get authGoogleError => 'Google Sign-In failed. Please try again.';

  @override
  String get authFacebookError => 'Facebook Sign-In failed. Please try again.';

  @override
  String get homeWeatherUpdated => 'Updated';

  @override
  String get homeOfflineBanner => 'You\'re offline. Showing cached weather.';

  @override
  String get calendarHighPriority => 'High priority';

  @override
  String get calendarAddTask => 'Add Task';

  @override
  String get taskEditTitle => 'Edit Task';

  @override
  String get taskTitleLabel => 'Task title';

  @override
  String get taskTitleRequired => 'Enter a task title';

  @override
  String get taskCategoryLabel => 'Category';

  @override
  String get taskCropLabel => 'Related crop (optional)';

  @override
  String get taskNoCrop => 'No crop';

  @override
  String get taskPriorityLabel => 'Priority';

  @override
  String get taskPriorityNormal => 'Normal';

  @override
  String get taskPriorityHigh => 'High';

  @override
  String get taskDateLabel => 'Due';

  @override
  String get taskSave => 'Save task';

  @override
  String get taskSaved => 'Task saved';

  @override
  String get taskSaveError => 'Could not save the task. Please try again.';

  @override
  String get taskDetailTitle => 'Task';

  @override
  String get taskDetailEdit => 'Edit task';

  @override
  String get taskDetailDelete => 'Delete task';

  @override
  String get taskDeleteConfirmTitle => 'Delete this task?';

  @override
  String get taskDeleteConfirmBody =>
      'This removes the task from your field calendar.';

  @override
  String get taskDeleteAction => 'Delete';

  @override
  String get taskDeleteCancel => 'Cancel';

  @override
  String get taskDeleted => 'Task deleted';

  @override
  String get taskScheduledFor => 'Due';

  @override
  String get taskWhyThisDate => 'Why this date';

  @override
  String get taskReasonWeather => 'Postponed because of rain in the forecast.';

  @override
  String get taskReasonOverdue => 'This task is overdue.';

  @override
  String get taskReasonScan => 'Suggested based on your latest scan.';

  @override
  String get taskReasonRoutine => 'Scheduled routine care.';

  @override
  String get taskRelatedScan => 'Related scan';

  @override
  String get carePlanSuggested => 'Suggested for you';

  @override
  String get carePlanAddToCalendar => 'Add to calendar';

  @override
  String get carePlanAdded => 'Added to your field calendar';

  @override
  String get carePlanReasonWeather => 'Weather';

  @override
  String get carePlanReasonOverdue => 'Overdue';

  @override
  String get carePlanReasonScan => 'From scan';

  @override
  String get carePlanReasonRoutine => 'Routine';

  @override
  String get scanResultAddedToCalendar => 'Added to your field calendar';

  @override
  String get viewCalendar => 'View calendar';

  @override
  String carePlanSuggestionTitle(String crop, String diagnosis) {
    return 'Recheck $crop after $diagnosis';
  }

  @override
  String get agriProFreePlanSummary => '5 scans/week, basic calendar.';

  @override
  String get agriProFeatureUnlimited => 'Unlimited scans';

  @override
  String get agriProFeaturePriority => 'Priority analysis';

  @override
  String get agriProFeatureTrends => 'Health trends';

  @override
  String get agriProFeatureWeather => 'Weather-adjusted reminders';

  @override
  String get agriProFeatureOffline => 'Offline pack';

  @override
  String get agriProPlanMonthly => 'Monthly';

  @override
  String get agriProPlanSeasonal => 'Seasonal';

  @override
  String get agriProPlanSeasonTagline =>
      'One season, six months of unlimited scans.';

  @override
  String get agriProPlanMonthlyTagline => 'Try Agri Pro month by month.';

  @override
  String get agriProPriceMonthly => '₱99/month';

  @override
  String get agriProPriceSeasonal => '₱499/6 months';

  @override
  String get agriProPerDay => '₱3 a day';

  @override
  String get agriProSavePercent => 'Save 16%';

  @override
  String get agriProPlanRenewsMonthly => 'Renews each month at ₱99.';

  @override
  String get agriProPlanRenewsSeasonal => 'Renews every 6 months at ₱499.';

  @override
  String get agriProCancelAnytime => 'Cancel anytime.';

  @override
  String get agriProPaymentNote =>
      'Prices include VAT. Billing is handled by Google Play or the App Store.';

  @override
  String get startAgriPro => 'Start Agri Pro';

  @override
  String get agriProManageTitle => 'Manage Agri Pro';

  @override
  String get agriProManageCurrentPlan => 'Current plan';

  @override
  String get agriProManageRenewal => 'Renews';

  @override
  String get agriProManageBilling => 'Billing';

  @override
  String get agriProManageBilledBy => 'Managed by your app store.';

  @override
  String get agriProManageCancelHow =>
      'To cancel, open Google Play › Subscriptions › Smart Crops, or the App Store › Subscriptions. Access continues until the end of the paid period.';

  @override
  String get agriProRestore => 'Restore purchase';

  @override
  String get agriProPurchaseRestored => 'Purchase restored.';

  @override
  String get billingNotConfigured =>
      'Agri Pro purchases are not available yet. They will open when the store listing is live.';

  @override
  String get agriProPurchaseFailed => 'Purchase failed. Please try again.';

  @override
  String get agriProUnlocked => 'Agri Pro unlocked.';

  @override
  String get agriProPlanActive => 'Agri Pro — Active';

  @override
  String get agriProPlanFree => 'Free';

  @override
  String get agriProManageUpgradeTitle => 'You\'re on the Free plan';

  @override
  String get agriProManageFreeSummary => 'Upgrade for unlimited scans.';

  @override
  String get agriProManageProSummary =>
      'You have unlimited scans and priority analysis.';

  @override
  String get agriProManageUpgradeCta => 'See Agri Pro plans';

  @override
  String get agriProRenewalNever => 'Until you cancel';

  @override
  String agriProQuotaContext(int used, int limit) {
    return 'You\'ve used $used of $limit free scans this week. Agri Pro removes the limit.';
  }

  @override
  String get shopSearchHint => 'Search products, merchants, or diagnoses';

  @override
  String get shopAll => 'All';

  @override
  String get shopCategoryOrganic => 'Organic';

  @override
  String get shopCategoryFungicide => 'Fungicide';

  @override
  String get shopCategoryFertilizer => 'Fertilizer';

  @override
  String get shopCategoryPestControl => 'Pest control';

  @override
  String get shopPartnerDisclosureTitle => 'Partner disclosure';

  @override
  String get shopPartnerDisclosureBody =>
      'Agri Lynk may receive a commission on purchases made through partner links, at no extra cost to you. Agri Lynk only shows products that match your recent crop diagnosis. Always follow the product label, and when unsure, consult an extension officer.';

  @override
  String get shopContinueToMerchant => 'Continue to merchant';

  @override
  String get shopGoToMerchant => 'Go to merchant';

  @override
  String get shopWhyMatchesHeader => 'Why this product';

  @override
  String shopCommonlyFor(String disease) {
    return 'Commonly used in Philippine farms for $disease.';
  }

  @override
  String get shopSafetyCopy =>
      'Always follow the product label. When unsure, consult an extension officer before applying.';

  @override
  String get shopSeeProductsFor => 'See products for this diagnosis';

  @override
  String get shopCouldNotLoad => 'Couldn\'t load products';

  @override
  String get shopEmptyAll => 'Products will appear here as partners are added.';

  @override
  String get shopProfileSubtitle =>
      'Partner products matched to your diagnosis';

  @override
  String get scanDemoBannerTitle => 'Preliminary result';

  @override
  String get scanDemoBannerBody =>
      'The AI service was busy, so this is a preliminary result. Please confirm with your agricultural technician before treating.';

  @override
  String get scanDetailCause => 'Why it happens';

  @override
  String get scanDetailSymptoms => 'What you will see';

  @override
  String get scanDetailPrevention => 'How to prevent it';

  @override
  String get scanDetailExpertNote => 'When to call an expert';

  @override
  String get cropCareTagline => 'Smart Scan. Healthy Crops.';

  @override
  String get cropCareGoodMorning => 'Good morning,';

  @override
  String get cropCareFarmerExclaim => 'Farmer!';

  @override
  String get cropCareKeepCropsHealthy => 'Let\'s keep your crops healthy.';

  @override
  String get cropCareScanDetectProtect => 'Scan. Detect. Protect.';

  @override
  String get cropCareScanYourCrop => 'Scan Your Crop';

  @override
  String get cropCareQuickAccess => 'Quick Access';

  @override
  String get cropCareHome => 'Home';

  @override
  String get cropCareScan => 'Scan';

  @override
  String get cropCareHistory => 'History';

  @override
  String get cropCareProfile => 'Profile';

  @override
  String get cropCareCrops => 'Crops';

  @override
  String get cropCareSupport => 'Support';

  @override
  String get cropCareSettings => 'Settings';

  @override
  String get cropCareNotifications => 'Notifications';

  @override
  String get cropCareAdvisoriesAndReminders => 'Advisories and scan reminders';

  @override
  String get cropCareLanguage => 'Language';

  @override
  String get cropCareEnglish => 'English';

  @override
  String get cropCareScanCropTitle => 'Scan Crop';

  @override
  String get cropCareFillFrameHint => 'Fill the frame with the affected leaf';

  @override
  String get cropCareImport => 'Import';

  @override
  String get cropCareFlash => 'Flash';

  @override
  String get cropCareHoldSteady =>
      'Hold steady. A clear photo gives a more useful diagnosis.';

  @override
  String get cropCareScanResult => 'Scan Result';

  @override
  String get cropCareHealthy => 'Healthy';

  @override
  String get cropCareNoDiseaseDetected => 'No disease detected';

  @override
  String get cropCareScannedToday => 'scanned today';

  @override
  String get cropCareConfidence => 'confidence';

  @override
  String get cropCareWhatNext => 'What to do next';

  @override
  String get cropCareKeepWateringMorning => 'Keep watering in the morning';

  @override
  String get cropCareCheckSoilBeforeIrrigation =>
      'Check the soil before the next irrigation.';

  @override
  String get cropCareWatchNewSpots => 'Watch for new spots';

  @override
  String get cropCareScanAgainWeek =>
      'Scan again in seven days or earlier if leaves change.';

  @override
  String get cropCareSaveToHealthLog => 'Save to Health Log';

  @override
  String get cropCareScanAgain => 'Scan again';

  @override
  String get cropCareScanHistory => 'Scan History';

  @override
  String get cropCareNeedsAttention => 'Needs attention';

  @override
  String get cropCareToday => 'Today';

  @override
  String cropCareDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get cropCareLastWeek => 'Last week';

  @override
  String get cropCareLeafSpots => 'leaf spots';

  @override
  String get cropCareFarm => 'Farm';

  @override
  String get cropCareFarmer => 'Farmer';

  @override
  String get cropCareMainCrops => 'Main crops';

  @override
  String cropCareCropCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count crops',
      one: '1 crop',
    );
    return '$_temp0';
  }

  @override
  String get cropCareYourCrops => 'Your Crops';

  @override
  String get cropCareNoRecentDisease => 'No disease detected in recent scans.';

  @override
  String get cropCareKeepSoilHealthy => 'Keep your soil healthy';

  @override
  String get cropCareHealthySoilBody => 'Healthy soil leads to stronger crops.';

  @override
  String get authTrustEyebrow => 'Smart Crops by Agri Lynk';

  @override
  String get authTrustTitle => 'Welcome to your field office.';

  @override
  String get authTrustBody => 'Your farm data stays private.';

  @override
  String get advisoriesCriticalLabel => 'Critical advisory';

  @override
  String get agriProComparePlan => 'Plan';

  @override
  String get agriProComparePrice => 'Price';

  @override
  String get agriProCompareIncludes => 'What\'s included';

  @override
  String get agriProPriceFree => '₱0';

  @override
  String get authPromiseBody =>
      'Scan a leaf, get a diagnosis and a care plan, in Tagalog, Cebuano or English.';

  @override
  String get authPhoneHelper => 'We\'ll text you a 6-digit code.';

  @override
  String get authPhoneInvalid =>
      'Enter an 11-digit mobile number that starts with 09.';

  @override
  String authCodeSentTo(String phone) {
    return 'Sent by SMS to $phone';
  }

  @override
  String get authChangeNumber => 'Change number';

  @override
  String authResendIn(int seconds) {
    return 'Resend code in ${seconds}s';
  }

  @override
  String get authResendCode => 'Resend code';

  @override
  String get authErrorBadCode =>
      'That code is wrong or has expired. Check the SMS or resend a new one.';

  @override
  String authErrorTooManyWait(int seconds) {
    return 'Too many attempts. Try again in ${seconds}s.';
  }

  @override
  String get authErrorTooMany =>
      'Too many attempts. Wait a minute, then try again.';

  @override
  String get authErrorUnreachable =>
      'We couldn\'t send a code to this number. Check it and try again.';

  @override
  String get authErrorOffline =>
      'No connection. Check your mobile data and try again.';

  @override
  String get authErrorGeneric => 'Something went wrong. Try again.';

  @override
  String get authOtherWays => 'Other ways to sign in';

  @override
  String get authBack => 'Back';

  @override
  String onboardingProgress(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onboardingExampleForecast => 'Rain tomorrow';

  @override
  String get onboardingExampleTask => 'Spraying moved to Thursday';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String homeHumidity(int value) {
    return 'Humidity $value%';
  }

  @override
  String get homeYesterday => 'Yesterday';

  @override
  String get homeScanPromptBody =>
      'Spot problems early. Point your camera at one leaf.';

  @override
  String get scanWhichCrop => 'Which crop is this?';

  @override
  String get scanTakePhoto => 'Take photo';

  @override
  String get scanUploadPhoto => 'Upload';

  @override
  String get scanTipOneLeaf => 'One leaf';

  @override
  String get scanTipFillFrame => 'Fill the frame';

  @override
  String get scanTipNoShadows => 'No shadows';

  @override
  String scanQuotaLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count free scans left this week',
      one: '1 free scan left this week',
      zero: 'No free scans left this week',
    );
    return '$_temp0';
  }

  @override
  String get scanQuotaUnlimited => 'Unlimited scans with Pro';

  @override
  String get scanNoCrops => 'Add your Main Crops to start scanning.';

  @override
  String get scanAddCrops => 'Add crops';

  @override
  String get scanReviewQuestion => 'Is the leaf clear?';

  @override
  String get scanReviewHint =>
      'Spots should be sharp and the leaf should fill most of the photo.';

  @override
  String get scanAnalyzeFailed =>
      'We couldn\'t analyze this photo. Check your connection and try again.';

  @override
  String get scanResultLearnMore => 'Learn more';

  @override
  String scanFollowUpTitle(String crop, String diagnosis) {
    return 'Recheck $crop: $diagnosis';
  }

  @override
  String get scanResultLowConfidenceTitle => 'Not sure about this one';

  @override
  String get scanResultLowConfidenceBody =>
      'The photo wasn\'t clear enough for a confident answer. Retake it in daylight, close to one leaf.';

  @override
  String get scanInconclusiveTitle => 'Not sure yet';

  @override
  String get scanInconclusiveBody =>
      'This photo was not clear enough to name a problem. Retake it in good light, close to the affected leaf, or ask your agricultural technologist.';

  @override
  String get scanInconclusiveBadge => 'Not sure yet';

  @override
  String get scanResultScanAnother => 'Scan another crop';
}
