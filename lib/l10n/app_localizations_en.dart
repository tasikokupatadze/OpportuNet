// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navCommunity => 'Community';

  @override
  String get navAskAi => 'Ask AI';

  @override
  String get navProfile => 'Profile';

  @override
  String get academicCalendar => 'Academic calendar';

  @override
  String get resendVerification => 'Send the email again';

  @override
  String get verificationSent =>
      'Email sent. Check your inbox, and your spam folder too.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get ok => 'OK';

  @override
  String get profileLoadFailed =>
      'Couldn\'t load your profile. Check your connection and try again.';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get profileSaveFailed => 'Couldn\'t save your profile. Try again.';

  @override
  String get profileImageFailed => 'Couldn\'t upload the profile picture.';

  @override
  String get notAddedYet => 'Not added yet';

  @override
  String get yourProfile => 'Your profile';

  @override
  String get aboutMePrompt => 'Tap edit below to add something about yourself.';

  @override
  String get savedPosts => 'Saved posts';

  @override
  String get openCollection => 'Open collection';

  @override
  String get logOut => 'Log out';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountBody =>
      'This permanently deletes your profile, photo, posts, comments, likes, saved opportunities and AI chats. Replies other students left on your posts are deleted too.';

  @override
  String get deleteAccountPassword =>
      'Enter your password to confirm it\'s you.';

  @override
  String get deleteAccountGoogle => 'You\'ll confirm with your Google account.';

  @override
  String get deleteAccountOtherGoogle =>
      'That\'s a different Google account. Choose the one you use for OpportuNet.';

  @override
  String get deleteAccountConfirmTitle => 'Delete your account?';

  @override
  String get deleteAccountConfirmBody => 'This can\'t be undone.';

  @override
  String get deleteAccountButton => 'Delete forever';

  @override
  String get accountDeleted => 'Your account was deleted.';

  @override
  String get deleteAccountFailed =>
      'Your account isn\'t fully deleted yet. Check your connection and try again.';

  @override
  String get leaveAccount => 'Leave account';

  @override
  String get logoutFailed =>
      'Could not finish logging out. Check your connection and try again.';

  @override
  String get profileDetails => 'Profile details';

  @override
  String get name => 'Name';

  @override
  String get enterName => 'Enter your name';

  @override
  String get surname => 'Surname';

  @override
  String get enterSurname => 'Enter your surname';

  @override
  String get age => 'Age';

  @override
  String get enterAge => 'Enter your age';

  @override
  String get aboutMe => 'About me';

  @override
  String get aboutMeHint => 'Tell people something about yourself';

  @override
  String get appearance => 'Appearance';

  @override
  String get appearanceSubtitle => 'Switch between light and dark mode';

  @override
  String get language => 'Language';

  @override
  String get languageSubtitle => 'Choose the app\'s language';

  @override
  String get catOlympiads => 'Olympiads';

  @override
  String get catVolunteering => 'Volunteering';

  @override
  String get catExchange => 'Exchange';

  @override
  String get catCamps => 'Camps';

  @override
  String get catScholarships => 'Scholarships & Grants';

  @override
  String get sortNewest => 'Newest';

  @override
  String get sortDeadline => 'Deadline';

  @override
  String get sortTitle => 'A–Z';

  @override
  String get sortFreeFirst => 'Free first';

  @override
  String get loadOpportunitiesFailed =>
      'Couldn\'t load opportunities. Check your connection and try again.';

  @override
  String get searchOpportunities => 'Search opportunities';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get filtersAndLayout => 'Filters and layout';

  @override
  String get all => 'All';

  @override
  String get opportunities => 'Opportunities';

  @override
  String get addOpportunity => 'Add opportunity';

  @override
  String get sortOpportunities => 'Sort opportunities';

  @override
  String get roadmaps => 'Roadmaps';

  @override
  String get schoolsInGeorgia => 'Schools in Georgia';

  @override
  String get nothingMatches => 'Nothing matches your filters';

  @override
  String get noOpportunitiesYet => 'No opportunities yet';

  @override
  String get clearAll => 'Clear all';

  @override
  String get filters => 'Filters';

  @override
  String get layout => 'Layout';

  @override
  String get autoGrid => 'Auto grid';

  @override
  String get singleColumn => 'Single column';

  @override
  String get sortBy => 'Sort by';

  @override
  String get olympiadSubject => 'Olympiad subject';

  @override
  String get cost => 'Cost';

  @override
  String get costAny => 'Any';

  @override
  String get free => 'Free';

  @override
  String get paid => 'Paid';

  @override
  String get myAge => 'My age';

  @override
  String get anyAge => 'Any age';

  @override
  String get reset => 'Reset';

  @override
  String get showResults => 'Show results';

  @override
  String get costNotSpecified => 'Cost not specified';

  @override
  String get untitledOpportunity => 'Untitled opportunity';

  @override
  String get closesToday => 'Closes today';

  @override
  String get closesTomorrow => 'Closes tomorrow';

  @override
  String get sponsored => 'Sponsored';

  @override
  String get sponsoredNotice =>
      'The organizer paid to show this first. If you got it as an alert, we matched it to the age and interests on your profile.';

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get sponsoredAlertsTitle => 'Sponsored opportunities';

  @override
  String get sponsoredAlertsBody =>
      'Get alerts about paid listings that match the age and interests on your profile, at most one a day. We don\'t tell organizers who gets them. You can turn this off here at any time.';

  @override
  String get sponsoredAlertsAge =>
      'Available from age 16. Check the age on your profile.';

  @override
  String sponsoredUntil(String date) {
    return 'Sponsored until $date';
  }

  @override
  String get statAlerts => 'Alerts sent';

  @override
  String get shareResults => 'Share results';

  @override
  String get subjectMaths => 'Maths';

  @override
  String get subjectPhysics => 'Physics';

  @override
  String get subjectChemistry => 'Chemistry';

  @override
  String get subjectBiology => 'Biology';

  @override
  String get subjectRobotics => 'Robotics';

  @override
  String get subjectInformatics => 'Informatics';

  @override
  String get subjectProgramming => 'Programming';

  @override
  String get subjectAstrophysics => 'Astrophysics';

  @override
  String get subjectLinguistics => 'Linguistics';

  @override
  String get subjectEnglish => 'English';

  @override
  String get subjectEconomics => 'Economics';

  @override
  String get subjectOther => 'Other';

  @override
  String get deleteChatTitle => 'Delete this chat?';

  @override
  String get deleteChatBody =>
      'Its messages will be removed. This can\'t be undone.';

  @override
  String get chatDeleted => 'Chat deleted';

  @override
  String get chatDeleteFailed => 'Couldn\'t delete the chat. Try again.';

  @override
  String get loadMessagesFailed =>
      'Couldn\'t load your messages. Check your connection and try again.';

  @override
  String get chatHistory => 'Chat history';

  @override
  String get deleteThisChat => 'Delete this chat';

  @override
  String get newChat => 'New chat';

  @override
  String get askSomething => 'Ask something…';

  @override
  String get send => 'Send';

  @override
  String get recentChats => 'Recent chats';

  @override
  String get chatsEmpty => 'Your chats will show up here.';

  @override
  String get deleteChat => 'Delete chat';

  @override
  String get thinking => 'Thinking…';

  @override
  String get noAnswer =>
      'Couldn\'t get an answer. Check your connection and ask again.';

  @override
  String get aiDailyLimit =>
      'You\'ve used all of today\'s AI questions. Please come back tomorrow.';

  @override
  String get aiNotSent =>
      'Not sent: sharing data with Ask AI is turned off in Settings.';

  @override
  String get starterSummer =>
      'Which summer programs should I apply to this year?';

  @override
  String get starterScholarships =>
      'Which scholarships cover full tuition abroad?';

  @override
  String get starterSat => 'How do I prepare for the SAT from Georgia?';

  @override
  String get aiEmptyTitle => 'Ask about studying abroad';

  @override
  String get aiEmptyBody => 'Deadlines, essays, scholarships, tests.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get fillAllFields => 'Fill in all fields.';

  @override
  String get verifyEmailFirst => 'Please verify your email before logging in.';

  @override
  String get wrongEmailOrPassword => 'Incorrect email or password.';

  @override
  String get wrongPassword => 'Incorrect password.';

  @override
  String get invalidEmail => 'Please enter a valid email.';

  @override
  String get tooManyAttempts => 'Too many attempts. Please try again later.';

  @override
  String get emailLoginFirst =>
      'Please log in using your email and password first.';

  @override
  String get loginFailed => 'Login failed. Please try again.';

  @override
  String get somethingWentWrong => 'Something went wrong. Please try again.';

  @override
  String get logIn => 'Log in';

  @override
  String get or => 'OR';

  @override
  String get linkGoogleNeedsEmail =>
      'Log in with email/password first to link Google.';

  @override
  String get googleCancelled => 'Google sign-in was cancelled.';

  @override
  String get googleCouldNotFinish =>
      'Google sign-in could not finish. Please try again.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get noAccount => 'Don\'t have an account? ';

  @override
  String get signUp => 'Sign up';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get agreePrefix => 'I agree to the ';

  @override
  String get terms => 'Terms & Conditions';

  @override
  String get and => ' and ';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get passwordRule =>
      'Password must contain at least 8 characters, one letter and one number.';

  @override
  String get passwordsDontMatch => 'Passwords do not match.';

  @override
  String get mustAcceptTerms => 'You must accept the terms and privacy policy.';

  @override
  String get verifyEmailTitle => 'Verify your email';

  @override
  String get verifyEmailBody =>
      'We sent a verification link to your email address. Please verify your email before logging in.';

  @override
  String get registrationFailed => 'Registration failed. Please try again.';

  @override
  String get emailInUse => 'This email is already registered.';

  @override
  String get strongerPassword => 'Please choose a stronger password.';

  @override
  String get accountPartlyCreated =>
      'Your account could not be fully created. Please try again.';

  @override
  String get createAccount => 'Create account';

  @override
  String get haveAccount => 'Already have an account? ';

  @override
  String opportunityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opportunities',
      one: '1 opportunity',
    );
    return '$_temp0';
  }

  @override
  String yearsOld(int age) {
    return '$age years';
  }

  @override
  String deadlineClosed(String date) {
    return 'Closed · $date';
  }

  @override
  String closesInDays(int days, String date) {
    return 'Closes in $days days · $date';
  }

  @override
  String deadlineOn(String date) {
    return 'Deadline · $date';
  }

  @override
  String googleCouldNotFinishCode(String code) {
    return 'Google sign-in could not finish ($code). Please try again.';
  }

  @override
  String googleFailed(String code, String details) {
    return 'Google sign-in failed ($code): $details';
  }

  @override
  String get editProfile => 'Edit profile';

  @override
  String get posts => 'Posts';

  @override
  String get saved => 'Saved';

  @override
  String get settings => 'Settings';

  @override
  String get save => 'Save';

  @override
  String get catMath => 'Math';

  @override
  String get catCoding => 'Coding';

  @override
  String get catArts => 'Arts';

  @override
  String get catLanguages => 'Languages';

  @override
  String get catCareer => 'Career';

  @override
  String get catGeneral => 'General';

  @override
  String get loadPostsFailed =>
      'Couldn\'t load posts. Check your connection and try again.';

  @override
  String get noMatchingPosts => 'No matching posts';

  @override
  String get noSavedPostsHere => 'No saved posts here';

  @override
  String get noPostsYet => 'No posts yet';

  @override
  String get tryDifferentSearch => 'Try a different search or category.';

  @override
  String get saveWithBookmark =>
      'Save posts with the bookmark button, or choose All.';

  @override
  String get beFirst => 'Be the first to start a conversation.';

  @override
  String get newPost => 'New post';

  @override
  String get searchPostsOrPeople => 'Search posts or people';

  @override
  String get sortPopular => 'Popular';

  @override
  String get invalidUserProfile =>
      'This post doesn\'t have a valid user profile.';

  @override
  String get deletePostTitle => 'Delete post?';

  @override
  String get deletePostBody =>
      'Are you sure you want to permanently delete this post?';

  @override
  String get postDeleted => 'Post deleted';

  @override
  String get postDeleteFailed => 'Couldn\'t delete the post. Try again.';

  @override
  String get viewProfile => 'View profile';

  @override
  String get removedFromSaved => 'Removed from saved posts';

  @override
  String get savedConfirm => 'Saved';

  @override
  String get agoNow => 'now';

  @override
  String get seeMore => 'See more';

  @override
  String get seeLess => 'See less';

  @override
  String get commentAddFailed => 'Couldn\'t add your comment. Try again.';

  @override
  String get editComment => 'Edit comment';

  @override
  String get writeComment => 'Write your comment...';

  @override
  String get commentEditFailed => 'Couldn\'t edit your comment. Try again.';

  @override
  String get deleteCommentTitle => 'Delete comment?';

  @override
  String get deleteCommentBody =>
      'Are you sure you want to delete this comment?';

  @override
  String get commentDeleteFailed => 'Couldn\'t delete your comment. Try again.';

  @override
  String get comments => 'Comments';

  @override
  String get loadCommentsFailed => 'Couldn\'t load comments.';

  @override
  String get noCommentsYet => 'No comments yet';

  @override
  String get user => 'User';

  @override
  String get edit => 'Edit';

  @override
  String get addComment => 'Add a comment...';

  @override
  String get sendComment => 'Send comment';

  @override
  String get writeSomethingFirst => 'Write something before posting';

  @override
  String get profileNotFound =>
      'Your profile could not be found. Please log out and log in again.';

  @override
  String get postFailed => 'Couldn\'t publish your post. Try again.';

  @override
  String get shareSomething => 'Share something';

  @override
  String get postCategory => 'Post category';

  @override
  String get writeSomething => 'Write something...';

  @override
  String get post => 'Post';

  @override
  String get loadSavedFailed => 'Could not load saved posts.';

  @override
  String get noSavedPostsYet =>
      'No saved posts yet. Tap the bookmark on a post to save it.';

  @override
  String get userNotFound => 'User not found';

  @override
  String get userProfile => 'User profile';

  @override
  String get communityMember => 'Community member';

  @override
  String get notAdded => 'Not added';

  @override
  String get noAboutSection => 'This user has not added an about section yet.';

  @override
  String get notSpecified => 'Not specified';

  @override
  String get description => 'Description';

  @override
  String get ageRequirements => 'Age requirements';

  @override
  String get visitWebsite => 'Visit website';

  @override
  String get requiredFields => 'Please fill in all required fields.';

  @override
  String get selectImage => 'Please select an image.';

  @override
  String get imageUploadFailed => 'Image upload failed.';

  @override
  String get activityPublished => 'Opportunity published';

  @override
  String get publishFailed => 'Couldn\'t publish. Try again.';

  @override
  String get fillWithAi => 'Fill with AI';

  @override
  String get pastePostHere => 'Paste the post\'s text here';

  @override
  String get fillForm => 'Fill form';

  @override
  String get couldntReadPost =>
      'Couldn\'t read that post. Try again or fill it in yourself.';

  @override
  String get formFilled =>
      'Form filled. Check every field against the post before publishing.';

  @override
  String get addActivityImage => 'Add image';

  @override
  String get readingPost => 'Reading the post…';

  @override
  String get fillWithAiFromPost => 'Fill with AI from a post';

  @override
  String get activityTitle => 'Title';

  @override
  String get category => 'Category';

  @override
  String get website => 'Website';

  @override
  String get selectSubjects => 'Select subjects';

  @override
  String get done => 'Done';

  @override
  String get subjects => 'Subjects';

  @override
  String get chooseSubjects => 'Choose subjects';

  @override
  String get deadlineOptional => 'Deadline (optional)';

  @override
  String get removeDeadline => 'Remove deadline';

  @override
  String get noDeadline => 'No deadline';

  @override
  String get publishActivity => 'Publish';

  @override
  String get addEvent => 'Add event';

  @override
  String get eventTitle => 'Event title';

  @override
  String get enterEventTitle => 'Enter an event title';

  @override
  String get evCompetitions => 'Competitions';

  @override
  String get evTests => 'Tests';

  @override
  String get evDecisions => 'Decisions';

  @override
  String get addEventFailed => 'Could not add the event. Please try again.';

  @override
  String get add => 'Add';

  @override
  String get loadCalendarFailed => 'Could not load calendar events.';

  @override
  String get noEventsToday => 'No events for this day';

  @override
  String get grade9 => '9th';

  @override
  String get grade10 => '10th';

  @override
  String get grade11 => '11th';

  @override
  String get grade12 => '12th';

  @override
  String get privateSchools => 'Private schools';

  @override
  String get publicSchools => 'Public schools';

  @override
  String get summer => 'Summer';

  @override
  String get couldntOpenSchool =>
      'Couldn\'t open this school\'s website. Please try again.';

  @override
  String get notificationCantOpen => 'This notification cannot be opened.';

  @override
  String get markReadFailedView =>
      'Could not mark this notification as read. You can still view the update.';

  @override
  String get eventUnavailable => 'This calendar event is no longer available.';

  @override
  String get eventOpenFailed =>
      'Could not open this event. Check your connection and try again.';

  @override
  String get markAllReadFailed =>
      'Could not mark notifications as read. Please try again.';

  @override
  String get newUpdate => 'New update';

  @override
  String get checkConnection => 'Check your connection and try again.';

  @override
  String get loadPostFailed => 'Could not load this post.';

  @override
  String get postUnavailable => 'This post is no longer available.';

  @override
  String get latestUpdates => 'Latest updates';

  @override
  String get markingRead => 'Marking as read…';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get updatesWaiting => 'Your updates are waiting';

  @override
  String get signInForUpdates =>
      'Sign in to see new posts and academic calendar updates.';

  @override
  String get updatesLoadFailed => 'Couldn\'t load your updates';

  @override
  String get gettingUpdates => 'Getting your updates';

  @override
  String get notificationsAppearHere =>
      'Your latest notifications will appear here.';

  @override
  String get noNotificationsYet => 'No notifications yet';

  @override
  String get notificationsEmptyBody =>
      'New posts and calendar events will appear here. Check back soon.';

  @override
  String get showingRecent => 'Showing recent notifications';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationsSubtitle =>
      'New posts and academic calendar updates, all in one place.';

  @override
  String get alertsTitle => 'Phone and browser alerts';

  @override
  String get alertsEnabled => 'Enabled on this device';

  @override
  String get stayUpToDate => 'Stay up to date';

  @override
  String get alertsEnabledBody =>
      'Alerts for new posts and calendar events are enabled for this account on this device.';

  @override
  String get alertsOffBody =>
      'Get an alert for new posts and calendar events, a daily summary of new opportunities, and deadline reminders for the ones you save.';

  @override
  String get updatingAlerts => 'Updating alerts…';

  @override
  String get turnOffAlerts => 'Turn off on this device';

  @override
  String get enableAlerts => 'Enable alerts';

  @override
  String get unreadNotification => 'Unread notification';

  @override
  String get readNotification => 'Read notification';

  @override
  String get communityPost => 'Community post';

  @override
  String get opening => 'Opening…';

  @override
  String get notificationsLoadFailed =>
      'Could not load notifications. Open to retry.';

  @override
  String get enterEmail => 'Please enter your email address';

  @override
  String get resetLinkSent =>
      'If an account exists for this email, you will receive a password reset link.';

  @override
  String get checkInternet => 'Check your internet connection.';

  @override
  String get requestFailed =>
      'Unable to process your request. Please try again.';

  @override
  String get resetPassword => 'Reset password';

  @override
  String noCategoryPosts(String category) {
    return 'No $category posts yet';
  }

  @override
  String agoMinutes(int n) {
    return '${n}m';
  }

  @override
  String agoHours(int n) {
    return '${n}h';
  }

  @override
  String agoDays(int n) {
    return '${n}d';
  }

  @override
  String dueOn(String date) {
    return 'Due on $date';
  }

  @override
  String visitSchoolWebsite(String name) {
    return 'Visit $name website';
  }

  @override
  String unreadCount(int count) {
    return '$count unread';
  }

  @override
  String notificationsUnreadLabel(int count) {
    return 'Notifications: $count unread recent updates';
  }

  @override
  String get saveOpportunity => 'Save opportunity';

  @override
  String get unsaveOpportunity => 'Remove from saved';

  @override
  String get removedFromSavedOpportunities => 'Removed from saved';

  @override
  String get savedWithReminder =>
      'Saved. You\'ll get a reminder 7 days and 1 day before the deadline.';

  @override
  String get saveFailed => 'Couldn\'t update your saved list. Try again.';

  @override
  String get opportunityUnavailable =>
      'This opportunity is no longer available.';

  @override
  String get opportunityOpenFailed =>
      'Couldn\'t open this opportunity. Check your connection and try again.';

  @override
  String get savedAlertsOff =>
      'Saved. Deadline reminders need alerts turned on for this device.';

  @override
  String get turnOn => 'Turn on';

  @override
  String get sortForYou => 'For you';

  @override
  String get forYouEmptyProfile =>
      'Add your age and interests to your profile to see the opportunities that fit you first.';

  @override
  String get interests => 'Interests';

  @override
  String get usageStats => 'Usage stats';

  @override
  String get loadStatsFailed =>
      'Couldn\'t load the stats. Check your connection and try again.';

  @override
  String get last7Days => 'Last 7 days';

  @override
  String get last30Days => 'Last 30 days';

  @override
  String get statViews => 'Views';

  @override
  String get statSaves => 'Saves';

  @override
  String get statShares => 'Shares';

  @override
  String get topOpportunities => 'Top opportunities';

  @override
  String get noStatsYet => 'No activity in this period yet.';

  @override
  String get statsUpdatedDaily =>
      'Each student counts once per opportunity per day. Stats update once a day, so today\'s activity appears tomorrow.';

  @override
  String get reviewQueue => 'Review queue';

  @override
  String get noPendingOpportunities =>
      'Nothing to review. New drafts from your sources arrive every morning.';

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Reject';

  @override
  String get reviewFailed =>
      'Couldn\'t update this draft. Check your connection and try again.';

  @override
  String get needTitleCategory =>
      'Add a title and a category before approving.';

  @override
  String get titleField => 'Title';

  @override
  String fromSource(String name) {
    return 'From $name';
  }

  @override
  String get opportunitySources => 'Sources';

  @override
  String get addSource => 'Add source';

  @override
  String get feedUrl => 'Feed URL';

  @override
  String get invalidFeedUrl => 'Enter a full feed link starting with https://';

  @override
  String get sourcesHelp =>
      'Every morning OpportuNet reads these feeds (RSS, or a WordPress site\'s /feed), drafts new opportunities with AI and puts them in the review queue. Nothing is published without your approval.';

  @override
  String sourceError(String error) {
    return 'Last check failed: $error';
  }

  @override
  String get share => 'Share';

  @override
  String shareFoundOn(String url) {
    return 'Found on OpportuNet: $url';
  }

  @override
  String get report => 'Report';

  @override
  String get reportReasonTitle => 'Why are you reporting this?';

  @override
  String get reasonSpam => 'Spam or scam';

  @override
  String get reasonHarassment => 'Bullying or harassment';

  @override
  String get reasonInappropriate => 'Inappropriate content';

  @override
  String get reasonOther => 'Something else';

  @override
  String get reasonBlocked => 'Author was blocked';

  @override
  String get reportSent => 'Thanks. Our team will review this report.';

  @override
  String get reportFailed =>
      'Couldn\'t send the report. Check your connection and try again.';

  @override
  String get blockUser => 'Block user';

  @override
  String get unblock => 'Unblock';

  @override
  String get blockUserBody =>
      'You won\'t see this person\'s posts, comments or alerts, and our team will be told. You can unblock them in your profile settings.';

  @override
  String get block => 'Block';

  @override
  String get userBlocked => 'User blocked';

  @override
  String get blockFailed =>
      'Couldn\'t update your blocked users. Check your connection and try again.';

  @override
  String get blockedUsers => 'Blocked users';

  @override
  String get noBlockedUsers => 'You haven\'t blocked anyone.';

  @override
  String get reports => 'Reports';

  @override
  String get noReports => 'No open reports.';

  @override
  String get reportedContentGone => 'This content was already deleted.';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get contentNotAllowed =>
      'This contains language that isn\'t allowed on OpportuNet. Please change it and try again.';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get appleFailed => 'Couldn\'t sign in with Apple. Please try again.';

  @override
  String get appleEmailInUse =>
      'This email already has an OpportuNet account. Log in with your password or Google instead.';

  @override
  String get deleteAccountApple => 'You\'ll confirm with your Apple ID.';

  @override
  String get appleCancelled => 'Apple sign-in was cancelled.';

  @override
  String get continueAgreePrefix => 'By continuing, you agree to the ';

  @override
  String get aiConsentTitle => 'Before you use Ask AI';

  @override
  String get aiConsentBody =>
      'To answer you, OpportuNet sends your question, recent messages from this chat, and the age and interests in your profile to Anthropic, the company that makes the Claude AI model. Please don\'t share anything you want to keep private.';

  @override
  String get allow => 'Allow';

  @override
  String get notNow => 'Not now';

  @override
  String get continueWithoutAccount => 'Continue without an account';

  @override
  String get logInOrSignUp => 'Log in or sign up';

  @override
  String get guestCommunity =>
      'Log in to read posts and join the conversation.';

  @override
  String get guestAskAi => 'Log in to ask AI about opportunities.';

  @override
  String get guestProfile =>
      'Log in to set up your profile, save opportunities and get reminders.';

  @override
  String get guestSave =>
      'Log in to save opportunities and get deadline reminders.';

  @override
  String get helpAndContact => 'Help and contact';

  @override
  String get aiSharing => 'Share data with Ask AI';

  @override
  String get aiSharingSubtitle =>
      'Your questions, age and interests go to Anthropic. Turn this off to stop sharing.';

  @override
  String get communityRulesTitle => 'Community rules';

  @override
  String get communityRulesBody =>
      'Be kind. Bullying, hate, threats, sexual content and spam are not allowed. We remove them, and people who post them can lose their account. You can report a post, comment or profile from its menu.';

  @override
  String get agree => 'I agree';

  @override
  String get interestsHint =>
      'Shown on your profile and used to pick opportunities for you.';

  @override
  String get addInterests => 'Add interests';

  @override
  String get guestForYou =>
      'Log in to see opportunities picked for your age and interests.';

  @override
  String get invalidWebsite => 'Enter a web address, like https://example.org.';
}
