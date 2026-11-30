// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Snapspend';

  @override
  String get welcomeTitle => 'Track spending without the typing';

  @override
  String get welcomeSubtitle =>
      'Scan receipts, type a quick note, and ask AI where your money goes.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get passwordHint => 'At least 8 characters';

  @override
  String get yourName => 'Your name';

  @override
  String get signIn => 'Sign in';

  @override
  String get createAccount => 'Create account';

  @override
  String get haveAccount => 'Already have an account? Sign in';

  @override
  String get noAccount => 'New here? Create an account';

  @override
  String get invalidEmail => 'Enter a valid email';

  @override
  String get shortPassword => 'Password must be at least 8 characters';

  @override
  String get navHome => 'Home';

  @override
  String get navExpenses => 'Expenses';

  @override
  String get navAskAi => 'Ask AI';

  @override
  String get navInsights => 'Insights';

  @override
  String get scanReceipt => 'Scan a receipt';

  @override
  String get goodMorning => 'Good morning';

  @override
  String get goodAfternoon => 'Good afternoon';

  @override
  String get goodEvening => 'Good evening';

  @override
  String get spentThisMonth => 'Spent this month';

  @override
  String lessThan(int percent, String month) {
    return '$percent% less than $month';
  }

  @override
  String moreThan(int percent, String month) {
    return '$percent% more than $month';
  }

  @override
  String alsoSpent(String amount) {
    return 'also $amount';
  }

  @override
  String get aiInsight => 'AI insight';

  @override
  String get byCategory => 'By category';

  @override
  String get seeAll => 'See all';

  @override
  String get recent => 'Recent';

  @override
  String get viewAll => 'View all';

  @override
  String get noExpensesTitle => 'No expenses yet';

  @override
  String get noExpensesBody =>
      'Scan a receipt or add one by hand — it takes a few seconds.';

  @override
  String get settings => 'Settings';

  @override
  String get search => 'Search';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get searchHint => 'Search by shop or note';

  @override
  String get filterAll => 'All';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String offlineBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses will sync when you are back online',
      one: '1 expense will sync when you are back online',
      zero: 'you can keep adding expenses',
    );
    return 'Offline · $_temp0';
  }

  @override
  String syncingBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Syncing $count expenses…',
      one: 'Syncing 1 expense…',
    );
    return '$_temp0';
  }

  @override
  String get waitingToSync => 'Waiting to sync';

  @override
  String get sourceReceipt => 'Scanned receipt';

  @override
  String get sourceAi => 'Added with AI';

  @override
  String get sourceManual => 'Added manually';

  @override
  String get expenseDeleted => 'Expense deleted';

  @override
  String get undo => 'Undo';

  @override
  String get nothingFound => 'Nothing found';

  @override
  String get addExpense => 'Add expense';

  @override
  String get newExpense => 'New expense';

  @override
  String get editExpense => 'Edit expense';

  @override
  String get amount => 'Amount';

  @override
  String get quickAddHint => 'Or just type: “lunch 45k yesterday”';

  @override
  String get quickAddDone => 'Filled in by AI — check and save';

  @override
  String get category => 'Category';

  @override
  String get newCategory => '+ New';

  @override
  String get noteOrShop => 'Note or shop';

  @override
  String get date => 'Date';

  @override
  String get cash => 'Cash';

  @override
  String get card => 'Card';

  @override
  String get saveExpense => 'Save expense';

  @override
  String get delete => 'Delete';

  @override
  String get deleteConfirm => 'Delete this expense?';

  @override
  String get cancel => 'Cancel';

  @override
  String get enterAmount => 'Enter an amount';

  @override
  String get newCategoryTitle => 'New category';

  @override
  String get categoryName => 'Name';

  @override
  String get create => 'Create';

  @override
  String get close => 'Close';

  @override
  String get scanTitle => 'Scan receipt';

  @override
  String get holdReceipt => 'Fit the whole receipt inside the frame';

  @override
  String get readingReceipt => 'Reading the receipt…';

  @override
  String get gallery => 'Choose from gallery';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get enterManually => 'Enter manually';

  @override
  String get toggleFlash => 'Toggle flash';

  @override
  String get cameraUnavailable =>
      'The camera isn\'t available here. Pick a photo of the receipt instead.';

  @override
  String get choosePhoto => 'Choose photo';

  @override
  String get scanHints => 'Gallery · Photo · Enter manually';

  @override
  String get reviewTitle => 'Review receipt';

  @override
  String get aiFilled =>
      'Filled in by AI. Check the highlighted lines before saving.';

  @override
  String get merchant => 'Merchant';

  @override
  String get currency => 'Currency';

  @override
  String get total => 'Total';

  @override
  String items(int count) {
    return 'Items ($count)';
  }

  @override
  String get checkThis => 'Hard to read — please check';

  @override
  String get retake => 'Retake';

  @override
  String get back => 'Back';

  @override
  String get askAiTitle => 'Ask AI';

  @override
  String get askAiSubtitle => 'Answers come from your own expenses';

  @override
  String get chatHint => 'Ask about your spending…';

  @override
  String checkedExpenses(int count, String range) {
    return 'Checked $count expenses · $range';
  }

  @override
  String get suggestionCompare => 'Compare with last month';

  @override
  String get suggestionBiggest => 'Biggest purchase this month';

  @override
  String get suggestionFood => 'How much did I spend on food?';

  @override
  String get chatEmpty =>
      'Ask anything about your spending — totals, trends, where to cut back.';

  @override
  String get send => 'Send';

  @override
  String get newChat => 'New chat';

  @override
  String get insightsTitle => 'Monthly insights';

  @override
  String get aiSummary => 'AI summary';

  @override
  String updatedAt(String time) {
    return 'updated $time';
  }

  @override
  String get spendingByWeek => 'Spending by week';

  @override
  String get thousandUzs => 'thousand UZS';

  @override
  String get whatStoodOut => 'What stood out';

  @override
  String get insightsEmpty =>
      'Add a few expenses and AI will sum up your month here.';

  @override
  String get refresh => 'Refresh';

  @override
  String get language => 'Language';

  @override
  String get systemLanguage => 'Same as phone';

  @override
  String get signOut => 'Sign out';

  @override
  String get account => 'Account';

  @override
  String get about => 'About';

  @override
  String get aboutText =>
      'Snapspend keeps your expenses on this phone first and syncs them when you\'re online.';

  @override
  String get errorNetwork => 'No connection to the server.';

  @override
  String get errorAiDisabled => 'AI features aren\'t set up on the server yet.';

  @override
  String get errorNotRecognized =>
      'Couldn\'t find an expense there. Try again or enter it by hand.';

  @override
  String get errorRateLimited => 'Too many AI requests. Wait a few seconds.';

  @override
  String get errorAiBusy => 'The AI is busy. Try again in a minute.';

  @override
  String get errorGeneric => 'Something went wrong. Try again.';

  @override
  String get errorEmailTaken => 'This email is already registered.';

  @override
  String get errorInvalidCredentials => 'Wrong email or password.';

  @override
  String get errorNameTaken => 'You already have a category with this name.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get uncategorized => 'Uncategorized';

  @override
  String get catGroceries => 'Groceries';

  @override
  String get catFood => 'Food';

  @override
  String get catTransport => 'Transport';

  @override
  String get catBills => 'Bills';

  @override
  String get catShopping => 'Shopping';

  @override
  String get catHealth => 'Health';

  @override
  String get catFun => 'Fun';

  @override
  String get catOther => 'Other';
}
