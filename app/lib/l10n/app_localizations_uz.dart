// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uzbek (`uz`).
class AppLocalizationsUz extends AppLocalizations {
  AppLocalizationsUz([String locale = 'uz']) : super(locale);

  @override
  String get appTitle => 'Snapspend';

  @override
  String get welcomeTitle => 'Xarajatlarni yozib o‘tirmasdan hisoblang';

  @override
  String get welcomeSubtitle =>
      'Chekni skanerlang, qisqa yozing va pulingiz qayerga ketayotganini AI\'dan so‘rang.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Parol';

  @override
  String get passwordHint => 'Kamida 8 ta belgi';

  @override
  String get yourName => 'Ismingiz';

  @override
  String get signIn => 'Kirish';

  @override
  String get createAccount => 'Ro‘yxatdan o‘tish';

  @override
  String get haveAccount => 'Akkauntingiz bormi? Kiring';

  @override
  String get noAccount => 'Yangimisiz? Ro‘yxatdan o‘ting';

  @override
  String get invalidEmail => 'To‘g‘ri email kiriting';

  @override
  String get shortPassword => 'Parol kamida 8 ta belgidan iborat bo‘lsin';

  @override
  String get navHome => 'Asosiy';

  @override
  String get navExpenses => 'Xarajatlar';

  @override
  String get navAskAi => 'AI chat';

  @override
  String get navInsights => 'Tahlil';

  @override
  String get scanReceipt => 'Chekni skanerlash';

  @override
  String get goodMorning => 'Xayrli tong';

  @override
  String get goodAfternoon => 'Xayrli kun';

  @override
  String get goodEvening => 'Xayrli kech';

  @override
  String get spentThisMonth => 'Shu oy sarflandi';

  @override
  String lessThan(int percent, String month) {
    return '${month}dan $percent% kam';
  }

  @override
  String moreThan(int percent, String month) {
    return '${month}dan $percent% ko‘p';
  }

  @override
  String alsoSpent(String amount) {
    return 'yana $amount';
  }

  @override
  String get aiInsight => 'AI maslahati';

  @override
  String get byCategory => 'Kategoriyalar bo‘yicha';

  @override
  String get seeAll => 'Hammasi';

  @override
  String get recent => 'Oxirgilari';

  @override
  String get viewAll => 'Hammasi';

  @override
  String get noExpensesTitle => 'Hali xarajat yo‘q';

  @override
  String get noExpensesBody =>
      'Chekni skanerlang yoki qo‘lda qo‘shing — bir necha soniya ketadi.';

  @override
  String get settings => 'Sozlamalar';

  @override
  String get search => 'Qidirish';

  @override
  String get previousMonth => 'Oldingi oy';

  @override
  String get nextMonth => 'Keyingi oy';

  @override
  String get searchHint => 'Do‘kon yoki izoh bo‘yicha qidirish';

  @override
  String get filterAll => 'Hammasi';

  @override
  String get today => 'Bugun';

  @override
  String get yesterday => 'Kecha';

  @override
  String offlineBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ta xarajat internet qaytganda sinxronlanadi',
      zero: 'xarajat qo‘shishda davom etishingiz mumkin',
    );
    return 'Internet yo‘q · $_temp0';
  }

  @override
  String syncingBanner(int count) {
    return '$count ta xarajat sinxronlanmoqda…';
  }

  @override
  String get waitingToSync => 'Sinxronlanishni kutmoqda';

  @override
  String get sourceReceipt => 'Chek skanerlangan';

  @override
  String get sourceAi => 'AI bilan qo‘shilgan';

  @override
  String get sourceManual => 'Qo‘lda qo‘shilgan';

  @override
  String get expenseDeleted => 'Xarajat o‘chirildi';

  @override
  String get undo => 'Qaytarish';

  @override
  String get nothingFound => 'Hech narsa topilmadi';

  @override
  String get addExpense => 'Xarajat qo‘shish';

  @override
  String get newExpense => 'Yangi xarajat';

  @override
  String get editExpense => 'Xarajatni tahrirlash';

  @override
  String get amount => 'Summa';

  @override
  String get quickAddHint => 'Yoki shunchaki yozing: “tushlik 45k kecha”';

  @override
  String get quickAddDone => 'AI to‘ldirdi — tekshirib saqlang';

  @override
  String get category => 'Kategoriya';

  @override
  String get newCategory => '+ Yangi';

  @override
  String get noteOrShop => 'Izoh yoki do‘kon';

  @override
  String get date => 'Sana';

  @override
  String get cash => 'Naqd';

  @override
  String get card => 'Karta';

  @override
  String get saveExpense => 'Saqlash';

  @override
  String get delete => 'O‘chirish';

  @override
  String get deleteConfirm => 'Bu xarajat o‘chirilsinmi?';

  @override
  String get cancel => 'Bekor qilish';

  @override
  String get enterAmount => 'Summani kiriting';

  @override
  String get newCategoryTitle => 'Yangi kategoriya';

  @override
  String get categoryName => 'Nomi';

  @override
  String get create => 'Yaratish';

  @override
  String get close => 'Yopish';

  @override
  String get scanTitle => 'Chekni skanerlash';

  @override
  String get holdReceipt => 'Chekni to‘liq ramka ichiga joylang';

  @override
  String get readingReceipt => 'Chek o‘qilmoqda…';

  @override
  String get gallery => 'Galereyadan tanlash';

  @override
  String get takePhoto => 'Suratga olish';

  @override
  String get enterManually => 'Qo‘lda kiritish';

  @override
  String get toggleFlash => 'Chiroqni yoqish/o‘chirish';

  @override
  String get cameraUnavailable =>
      'Kamera mavjud emas. Chekning rasmini tanlang.';

  @override
  String get choosePhoto => 'Rasm tanlash';

  @override
  String get scanHints => 'Galereya · Surat · Qo‘lda';

  @override
  String get reviewTitle => 'Chekni tekshirish';

  @override
  String get aiFilled =>
      'AI to‘ldirdi. Saqlashdan oldin belgilangan qatorlarni tekshiring.';

  @override
  String get merchant => 'Do‘kon';

  @override
  String get currency => 'Valyuta';

  @override
  String get total => 'Jami';

  @override
  String items(int count) {
    return 'Mahsulotlar ($count)';
  }

  @override
  String get checkThis => 'Yaxshi o‘qilmadi — tekshiring';

  @override
  String get retake => 'Qayta olish';

  @override
  String get back => 'Orqaga';

  @override
  String get askAiTitle => 'AI\'dan so‘rash';

  @override
  String get askAiSubtitle => 'Javoblar o‘z xarajatlaringizga asoslanadi';

  @override
  String get chatHint => 'Xarajatlaringiz haqida so‘rang…';

  @override
  String checkedExpenses(int count, String range) {
    return '$count ta xarajat ko‘rildi · $range';
  }

  @override
  String get suggestionCompare => 'O‘tgan oy bilan solishtir';

  @override
  String get suggestionBiggest => 'Shu oydagi eng katta xarid';

  @override
  String get suggestionFood => 'Ovqatga qancha ketdi?';

  @override
  String get chatEmpty =>
      'Xarajatlaringiz haqida istalgan narsani so‘rang — jami summa, o‘zgarishlar, qayerda tejash mumkin.';

  @override
  String get send => 'Yuborish';

  @override
  String get newChat => 'Yangi suhbat';

  @override
  String get insightsTitle => 'Oylik tahlil';

  @override
  String get aiSummary => 'AI xulosasi';

  @override
  String updatedAt(String time) {
    return '$time yangilandi';
  }

  @override
  String get spendingByWeek => 'Haftalar bo‘yicha';

  @override
  String get thousandUzs => 'ming so‘m';

  @override
  String get whatStoodOut => 'Nimalar ko‘zga tashlandi';

  @override
  String get insightsEmpty =>
      'Bir nechta xarajat qo‘shing — AI oyingizni shu yerda xulosa qiladi.';

  @override
  String get refresh => 'Yangilash';

  @override
  String get language => 'Til';

  @override
  String get systemLanguage => 'Telefon tili';

  @override
  String get signOut => 'Chiqish';

  @override
  String get account => 'Akkaunt';

  @override
  String get about => 'Ilova haqida';

  @override
  String get aboutText =>
      'Snapspend xarajatlarni avval telefonda saqlaydi va internet bo‘lganda sinxronlaydi.';

  @override
  String get errorNetwork => 'Serverga ulanib bo‘lmadi.';

  @override
  String get errorAiDisabled => 'Serverda AI hali sozlanmagan.';

  @override
  String get errorNotRecognized =>
      'Bu yerda xarajat topilmadi. Qayta urinib ko‘ring yoki qo‘lda kiriting.';

  @override
  String get errorRateLimited =>
      'AI\'ga juda ko‘p so‘rov yuborildi. Bir necha soniya kuting.';

  @override
  String get errorAiBusy => 'AI band. Bir daqiqadan keyin urinib ko‘ring.';

  @override
  String get errorGeneric => 'Nimadir xato ketdi. Qayta urinib ko‘ring.';

  @override
  String get errorEmailTaken => 'Bu email allaqachon ro‘yxatdan o‘tgan.';

  @override
  String get errorInvalidCredentials => 'Email yoki parol noto‘g‘ri.';

  @override
  String get errorNameTaken => 'Bu nomli kategoriya allaqachon bor.';

  @override
  String get tryAgain => 'Qayta urinish';

  @override
  String get uncategorized => 'Kategoriyasiz';

  @override
  String get catGroceries => 'Oziq-ovqat';

  @override
  String get catFood => 'Ovqat';

  @override
  String get catTransport => 'Transport';

  @override
  String get catBills => 'To‘lovlar';

  @override
  String get catShopping => 'Xaridlar';

  @override
  String get catHealth => 'Sog‘liq';

  @override
  String get catFun => 'Dam olish';

  @override
  String get catOther => 'Boshqa';
}
