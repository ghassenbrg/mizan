import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'strings_ar.dart';
import 'strings_en.dart';
import 'strings_fr.dart';
import 'strings_ja.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Strings
/// returned by `Strings.of(context)`.
///
/// Applications need to include `Strings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Strings.localizationsDelegates,
///   supportedLocales: Strings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the Strings.supportedLocales
/// property.
abstract class Strings {
  Strings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Strings? of(BuildContext context) {
    return Localizations.of<Strings>(context, Strings);
  }

  static const LocalizationsDelegate<Strings> delegate = _StringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
    Locale('ja'),
  ];

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @wealth.
  ///
  /// In en, this message translates to:
  /// **'Wealth'**
  String get wealth;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Make it yours'**
  String get welcome;

  /// No description provided for @intro.
  ///
  /// In en, this message translates to:
  /// **'Track your zakat privately, on this device.'**
  String get intro;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country code'**
  String get country;

  /// No description provided for @zone.
  ///
  /// In en, this message translates to:
  /// **'Calculation time zone'**
  String get zone;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Reporting currency'**
  String get currency;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Use recommended settings'**
  String get skip;

  /// No description provided for @demo.
  ///
  /// In en, this message translates to:
  /// **'Explore the demo'**
  String get demo;

  /// No description provided for @method.
  ///
  /// In en, this message translates to:
  /// **'Choose how to calculate'**
  String get method;

  /// No description provided for @when.
  ///
  /// In en, this message translates to:
  /// **'Choose a starting point'**
  String get when;

  /// No description provided for @known.
  ///
  /// In en, this message translates to:
  /// **'I know my zakat anniversary'**
  String get known;

  /// No description provided for @infer.
  ///
  /// In en, this message translates to:
  /// **'Find it from my history'**
  String get infer;

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Start tracking today'**
  String get now;

  /// No description provided for @addWealth.
  ///
  /// In en, this message translates to:
  /// **'Add wealth'**
  String get addWealth;

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'Review calculation'**
  String get review;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get account;

  /// No description provided for @bill.
  ///
  /// In en, this message translates to:
  /// **'Add card bill'**
  String get bill;

  /// No description provided for @quote.
  ///
  /// In en, this message translates to:
  /// **'Add a price'**
  String get quote;

  /// No description provided for @gold.
  ///
  /// In en, this message translates to:
  /// **'Add a gold price'**
  String get gold;

  /// No description provided for @entry.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get entry;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'Payment history'**
  String get history;

  /// No description provided for @pay.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get pay;

  /// No description provided for @record.
  ///
  /// In en, this message translates to:
  /// **'Only record payments already made. Mizan never transfers money.'**
  String get record;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @source.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// No description provided for @due.
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get due;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @below.
  ///
  /// In en, this message translates to:
  /// **'Below nisab'**
  String get below;

  /// No description provided for @needs.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get needs;

  /// No description provided for @forecast.
  ///
  /// In en, this message translates to:
  /// **'Estimated at next review'**
  String get forecast;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'At today’s prices'**
  String get today;

  /// No description provided for @year.
  ///
  /// In en, this message translates to:
  /// **'Your zakat year'**
  String get year;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Wealth summary'**
  String get summary;

  /// No description provided for @assets.
  ///
  /// In en, this message translates to:
  /// **'Included assets'**
  String get assets;

  /// No description provided for @debts.
  ///
  /// In en, this message translates to:
  /// **'Deductible debts'**
  String get debts;

  /// No description provided for @net.
  ///
  /// In en, this message translates to:
  /// **'Net eligible wealth'**
  String get net;

  /// No description provided for @nisab.
  ///
  /// In en, this message translates to:
  /// **'Nisab'**
  String get nisab;

  /// No description provided for @margin.
  ///
  /// In en, this message translates to:
  /// **'Margin'**
  String get margin;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly check-in'**
  String get monthly;

  /// No description provided for @accounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accounts;

  /// No description provided for @rules.
  ///
  /// In en, this message translates to:
  /// **'Calculation rules'**
  String get rules;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Hide amounts'**
  String get privacy;

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show amounts'**
  String get show;

  /// No description provided for @prices.
  ///
  /// In en, this message translates to:
  /// **'Prices & exchange rates'**
  String get prices;

  /// No description provided for @importCsv.
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get importCsv;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup'**
  String get backup;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get restore;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export summary'**
  String get export;

  /// No description provided for @sources.
  ///
  /// In en, this message translates to:
  /// **'Sources & glossary'**
  String get sources;

  /// No description provided for @empty.
  ///
  /// In en, this message translates to:
  /// **'No entries yet'**
  String get empty;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @why.
  ///
  /// In en, this message translates to:
  /// **'Why this date?'**
  String get why;

  /// No description provided for @comparison.
  ///
  /// In en, this message translates to:
  /// **'Compare methods'**
  String get comparison;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview impact'**
  String get preview;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get name;

  /// No description provided for @opening.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get opening;

  /// No description provided for @separate.
  ///
  /// In en, this message translates to:
  /// **'Each addition has its own anniversary'**
  String get separate;

  /// No description provided for @combined.
  ///
  /// In en, this message translates to:
  /// **'One annual date'**
  String get combined;

  /// No description provided for @continuous.
  ///
  /// In en, this message translates to:
  /// **'Continuous threshold'**
  String get continuous;

  /// No description provided for @ends.
  ///
  /// In en, this message translates to:
  /// **'Start and end checks'**
  String get ends;
}

class _StringsDelegate extends LocalizationsDelegate<Strings> {
  const _StringsDelegate();

  @override
  Future<Strings> load(Locale locale) {
    return SynchronousFuture<Strings>(lookupStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_StringsDelegate old) => false;
}

Strings lookupStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return StringsAr();
    case 'en':
      return StringsEn();
    case 'fr':
      return StringsFr();
    case 'ja':
      return StringsJa();
  }

  throw FlutterError(
    'Strings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
