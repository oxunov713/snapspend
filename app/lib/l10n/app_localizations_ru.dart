// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Snapspend';

  @override
  String get welcomeTitle => 'Учёт расходов без лишнего ввода';

  @override
  String get welcomeSubtitle =>
      'Сканируйте чеки, пишите коротко и спрашивайте AI, куда уходят деньги.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Пароль';

  @override
  String get passwordHint => 'Минимум 8 символов';

  @override
  String get yourName => 'Ваше имя';

  @override
  String get signIn => 'Войти';

  @override
  String get createAccount => 'Создать аккаунт';

  @override
  String get haveAccount => 'Уже есть аккаунт? Войти';

  @override
  String get noAccount => 'Впервые здесь? Создайте аккаунт';

  @override
  String get invalidEmail => 'Введите корректный email';

  @override
  String get shortPassword => 'Пароль должен быть не короче 8 символов';

  @override
  String get navHome => 'Главная';

  @override
  String get navExpenses => 'Расходы';

  @override
  String get navAskAi => 'AI чат';

  @override
  String get navInsights => 'Аналитика';

  @override
  String get scanReceipt => 'Сканировать чек';

  @override
  String get goodMorning => 'Доброе утро';

  @override
  String get goodAfternoon => 'Добрый день';

  @override
  String get goodEvening => 'Добрый вечер';

  @override
  String get spentThisMonth => 'Потрачено в этом месяце';

  @override
  String lessThan(int percent, String month) {
    return 'на $percent% меньше, чем в $month';
  }

  @override
  String moreThan(int percent, String month) {
    return 'на $percent% больше, чем в $month';
  }

  @override
  String alsoSpent(String amount) {
    return 'ещё $amount';
  }

  @override
  String get aiInsight => 'Совет AI';

  @override
  String get byCategory => 'По категориям';

  @override
  String get seeAll => 'Все';

  @override
  String get recent => 'Последние';

  @override
  String get viewAll => 'Все';

  @override
  String get noExpensesTitle => 'Расходов пока нет';

  @override
  String get noExpensesBody =>
      'Отсканируйте чек или добавьте вручную — это пара секунд.';

  @override
  String get settings => 'Настройки';

  @override
  String get search => 'Поиск';

  @override
  String get previousMonth => 'Предыдущий месяц';

  @override
  String get nextMonth => 'Следующий месяц';

  @override
  String get searchHint => 'Поиск по магазину или заметке';

  @override
  String get filterAll => 'Все';

  @override
  String get today => 'Сегодня';

  @override
  String get yesterday => 'Вчера';

  @override
  String offlineBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count расходов синхронизируются, когда появится сеть',
      few: '$count расхода синхронизируются, когда появится сеть',
      one: '$count расход синхронизируется, когда появится сеть',
      zero: 'можно продолжать добавлять расходы',
    );
    return 'Нет сети · $_temp0';
  }

  @override
  String syncingBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Синхронизация $count расходов…',
      one: 'Синхронизация $count расхода…',
    );
    return '$_temp0';
  }

  @override
  String get waitingToSync => 'Ждёт синхронизации';

  @override
  String get sourceReceipt => 'Отсканированный чек';

  @override
  String get sourceAi => 'Добавлено с AI';

  @override
  String get sourceManual => 'Добавлено вручную';

  @override
  String get expenseDeleted => 'Расход удалён';

  @override
  String get undo => 'Отменить';

  @override
  String get nothingFound => 'Ничего не найдено';

  @override
  String get addExpense => 'Добавить расход';

  @override
  String get newExpense => 'Новый расход';

  @override
  String get editExpense => 'Изменить расход';

  @override
  String get amount => 'Сумма';

  @override
  String get quickAddHint => 'Или просто напишите: «обед 45к вчера»';

  @override
  String get quickAddDone => 'AI заполнил — проверьте и сохраните';

  @override
  String get category => 'Категория';

  @override
  String get newCategory => '+ Новая';

  @override
  String get noteOrShop => 'Заметка или магазин';

  @override
  String get date => 'Дата';

  @override
  String get cash => 'Наличные';

  @override
  String get card => 'Карта';

  @override
  String get saveExpense => 'Сохранить';

  @override
  String get delete => 'Удалить';

  @override
  String get deleteConfirm => 'Удалить этот расход?';

  @override
  String get cancel => 'Отмена';

  @override
  String get enterAmount => 'Введите сумму';

  @override
  String get newCategoryTitle => 'Новая категория';

  @override
  String get categoryName => 'Название';

  @override
  String get create => 'Создать';

  @override
  String get close => 'Закрыть';

  @override
  String get scanTitle => 'Сканирование чека';

  @override
  String get holdReceipt => 'Поместите весь чек в рамку';

  @override
  String get readingReceipt => 'Читаем чек…';

  @override
  String get gallery => 'Выбрать из галереи';

  @override
  String get takePhoto => 'Сделать снимок';

  @override
  String get enterManually => 'Ввести вручную';

  @override
  String get toggleFlash => 'Вспышка';

  @override
  String get cameraUnavailable => 'Камера недоступна. Выберите фото чека.';

  @override
  String get choosePhoto => 'Выбрать фото';

  @override
  String get scanHints => 'Галерея · Снимок · Вручную';

  @override
  String get reviewTitle => 'Проверка чека';

  @override
  String get aiFilled =>
      'Заполнено AI. Проверьте выделенные строки перед сохранением.';

  @override
  String get merchant => 'Магазин';

  @override
  String get currency => 'Валюта';

  @override
  String get total => 'Итого';

  @override
  String items(int count) {
    return 'Позиции ($count)';
  }

  @override
  String get checkThis => 'Плохо читается — проверьте';

  @override
  String get retake => 'Переснять';

  @override
  String get back => 'Назад';

  @override
  String get askAiTitle => 'Спросить AI';

  @override
  String get askAiSubtitle => 'Ответы основаны на ваших расходах';

  @override
  String get chatHint => 'Спросите о своих расходах…';

  @override
  String checkedExpenses(int count, String range) {
    return 'Просмотрено расходов: $count · $range';
  }

  @override
  String get suggestionCompare => 'Сравни с прошлым месяцем';

  @override
  String get suggestionBiggest => 'Самая крупная покупка за месяц';

  @override
  String get suggestionFood => 'Сколько ушло на еду?';

  @override
  String get chatEmpty =>
      'Спросите что угодно о своих расходах — суммы, изменения, где можно сэкономить.';

  @override
  String get send => 'Отправить';

  @override
  String get newChat => 'Новый чат';

  @override
  String get insightsTitle => 'Итоги месяца';

  @override
  String get aiSummary => 'Вывод AI';

  @override
  String updatedAt(String time) {
    return 'обновлено $time';
  }

  @override
  String get spendingByWeek => 'По неделям';

  @override
  String get thousandUzs => 'тыс. сум';

  @override
  String get whatStoodOut => 'Что выделилось';

  @override
  String get insightsEmpty =>
      'Добавьте несколько расходов, и AI подведёт итоги месяца здесь.';

  @override
  String get refresh => 'Обновить';

  @override
  String get language => 'Язык';

  @override
  String get systemLanguage => 'Как в телефоне';

  @override
  String get signOut => 'Выйти';

  @override
  String get account => 'Аккаунт';

  @override
  String get about => 'О приложении';

  @override
  String get aboutText =>
      'Snapspend сначала сохраняет расходы на телефоне и синхронизирует их, когда есть сеть.';

  @override
  String get errorNetwork => 'Нет связи с сервером.';

  @override
  String get errorAiDisabled => 'AI на сервере ещё не настроен.';

  @override
  String get errorNotRecognized =>
      'Не удалось найти расход. Попробуйте ещё раз или введите вручную.';

  @override
  String get errorRateLimited =>
      'Слишком много запросов к AI. Подождите несколько секунд.';

  @override
  String get errorAiBusy => 'AI занят. Попробуйте через минуту.';

  @override
  String get errorGeneric => 'Что-то пошло не так. Попробуйте ещё раз.';

  @override
  String get errorEmailTaken => 'Этот email уже зарегистрирован.';

  @override
  String get errorInvalidCredentials => 'Неверный email или пароль.';

  @override
  String get errorNameTaken => 'Категория с таким названием уже есть.';

  @override
  String get tryAgain => 'Повторить';

  @override
  String get uncategorized => 'Без категории';

  @override
  String get catGroceries => 'Продукты';

  @override
  String get catFood => 'Еда';

  @override
  String get catTransport => 'Транспорт';

  @override
  String get catBills => 'Счета';

  @override
  String get catShopping => 'Покупки';

  @override
  String get catHealth => 'Здоровье';

  @override
  String get catFun => 'Отдых';

  @override
  String get catOther => 'Другое';
}
