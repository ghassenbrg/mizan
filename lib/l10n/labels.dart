// Display text only. Persisted ledger values never depend on locale.
//
// Keys are the English text. A key may hold {0}, {1}… placeholders.
// Stored codes that read poorly in English get a clearer name in [plain].

/// Translates [key] into [lang], filling {n} placeholders from [args].
String localize(String lang, String key, [List<Object?> args = const []]) {
  final index = const ['fr', 'ar', 'ja'].indexOf(lang);
  var text = index < 0
      ? plain[key] ?? key
      : translations[key]?[index] ?? plain[key] ?? key;
  for (int i = 0; i < args.length; i++) {
    text = text.replaceAll('{$i}', '${args[i]}');
  }
  return text;
}

/// Engine and validation messages are stable English codes. This turns one
/// into a sentence in [lang], with names filled in and dates written by [day].
String explain(String lang, String raw, String Function(String) day) {
  final dated = RegExp(
    r'^(\d{4}-\d\d-\d\d) · (.*)$',
    dotAll: true,
  ).firstMatch(raw);
  if (dated != null) {
    return '${day(dated[1]!)} · ${explain(lang, dated[2]!, day)}';
  }
  String part(String s) =>
      RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(s) ? day(s) : localize(lang, s);
  for (final (pattern, text) in issues) {
    final m = pattern.firstMatch(raw);
    if (m != null) {
      return localize(lang, text, [
        for (int i = 1; i <= m.groupCount; i++) part(m[i]!),
      ]);
    }
  }
  return localize(lang, raw);
}

String hijriMonth(String lang, int month) =>
    (hijriMonths[lang] ?? hijriMonths['en']!)[month - 1];

const hijriMonths = {
  'en': [
    'Muharram', 'Safar', 'Rabi‘ al-Awwal', 'Rabi‘ al-Thani', //
    'Jumada al-Ula', 'Jumada al-Akhirah', 'Rajab', 'Sha‘ban',
    'Ramadan', 'Shawwal', 'Dhu al-Qi‘dah', 'Dhu al-Hijjah',
  ],
  'fr': [
    'Mouharram', 'Safar', 'Rabi‘ al-Awwal', 'Rabi‘ ath-Thani', //
    'Joumada al-Oula', 'Joumada al-Akhira', 'Rajab', 'Cha‘ban',
    'Ramadan', 'Chawwal', 'Dhou al-Qi‘da', 'Dhou al-Hijja',
  ],
  'ar': [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', //
    'جمادى الأولى', 'جمادى الآخرة', 'رجب', 'شعبان',
    'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ],
  'ja': [
    'ムハッラム', 'サファル', 'ラビーウ・アウワル', 'ラビーウ・サーニー', //
    'ジュマーダー・ウーラー', 'ジュマーダー・アーヒラ', 'ラジャブ', 'シャアバーン',
    'ラマダーン', 'シャウワール', 'ズー・アル＝カアダ', 'ズー・アル＝ヒッジャ',
  ],
};

/// ISO 4217 codes offered in pickers. Any other three-letter code still works
/// in imported files.
const currencyCodes = [
  'AED', 'AFN', 'ALL', 'AMD', 'ARS', 'AUD', 'AZN', 'BAM', 'BDT', 'BHD', //
  'BIF', 'BND', 'BRL', 'BWP', 'CAD', 'CHF', 'CLP', 'CNY', 'COP', 'CZK',
  'DJF', 'DKK', 'DZD', 'EGP', 'ETB', 'EUR', 'GBP', 'GEL', 'GHS', 'GMD',
  'GNF', 'HKD', 'HUF', 'IDR', 'ILS', 'INR', 'IQD', 'IRR', 'ISK', 'JOD',
  'JPY', 'KES', 'KGS', 'KMF', 'KRW', 'KWD', 'KZT', 'LBP', 'LKR', 'LYD',
  'MAD', 'MDL', 'MKD', 'MRU', 'MUR', 'MVR', 'MXN', 'MYR', 'NGN', 'NOK',
  'NPR', 'NZD', 'OMR', 'PHP', 'PKR', 'PLN', 'QAR', 'RON', 'RSD', 'RUB',
  'RWF', 'SAR', 'SDG', 'SEK', 'SGD', 'SLE', 'SOS', 'SYP', 'THB', 'TJS',
  'TMT', 'TND', 'TRY', 'TWD', 'TZS', 'UAH', 'UGX', 'USD', 'UZS', 'VND',
  'XAF', 'XOF', 'YER', 'ZAR',
];

const translations = <String, List<String>>{
  "Bank": ["Banque", "حساب بنكي", "銀行"],
  "Cash": ["Espèces", "نقد", "現金"],
  "E-wallet": ["Portefeuille numérique", "محفظة إلكترونية", "電子マネー"],
  "Gold": ["Or", "ذهب", "金"],
  "Silver": ["Argent métal", "فضة", "銀"],
  "Card": ["Carte", "بطاقة", "カード"],
  "Liability": ["Prêt ou autre dette", "قرض أو دين آخر", "ローン・借入"],
  "Assessed cash": ["Autre avoir estimé", "قيمة مقدّرة", "その他の資産"],
  "Type": ["Type", "النوع", "種類"],
  "Income": ["Revenu", "دخل", "収入"],
  "Bonus": ["Prime", "مكافأة", "賞与"],
  "Gift": ["Don reçu", "هدية", "贈与"],
  "Expense": ["Dépense", "مصروف", "支出"],
  "Transfer": ["Virement", "تحويل", "振替"],
  "Exchange": ["Change de devises", "صرف عملة", "両替"],
  "Balance check": ["Mise à jour du solde", "تحديث الرصيد", "残高の更新"],
  "Card charge": ["Achat par carte", "شراء بالبطاقة", "カード利用"],
  "Card bill": ["Relevé de carte", "فاتورة البطاقة", "カード請求"],
  "Unbilled total": [
    "Dépenses de carte hors relevé",
    "إنفاق البطاقة غير المفوتر",
    "未請求の利用額",
  ],
  "Settlement": ["Règlement du relevé", "سداد فاتورة", "引き落とし"],
  "Refund": ["Remboursement", "استرداد", "返金"],
  "Interest": ["Intérêts", "فوائد ربوية", "利息"],
  "Dispose interest": [
    "Intérêts donnés",
    "التخلص من الفوائد الربوية",
    "手放した利息",
  ],
  "Exclusion": ["Argent qui n’est pas à moi", "مال ليس لي", "自分のものではないお金"],
  "Metal purchase": ["Achat de métal", "شراء ذهب أو فضة", "金・銀の購入"],
  "Metal sale": ["Vente de métal", "بيع ذهب أو فضة", "金・銀の売却"],
  "Adjustment": ["Correction", "تصحيح", "調整"],
  "Zakat payment": ["Paiement de zakat", "دفعة زكاة", "ザカートの支払い"],
  "External cover": [
    "Autres avoirs couvrant une dette",
    "أموال أخرى تغطي الدَّين",
    "負債をまかなう他の資産",
  ],
  "Detailed": ["Détaillé", "مفصل", "明細"],
  "Bill only": ["Relevé seul", "الفاتورة فقط", "請求のみ"],
  "Ledger": ["Registre", "السجل", "台帳"],
  "Ownership %": ["Part détenue %", "نسبة الملكية %", "持分（%）"],
  "Tags": ["Étiquettes", "وسوم", "タグ"],
  "External": ["Hors Mizan", "مصدر خارجي", "Mizan外"],
  "Assessment": ["Échéance", "استحقاق", "算定"],
  "Unallocated": ["À décider plus tard", "غير مخصص", "未割り当て"],
  "Recipient alias": ["Alias du bénéficiaire", "اسم مستعار للمستفيد", "支払先の別名"],
  "Statement period end": ["Fin du relevé", "نهاية فترة الفاتورة", "締め日"],
  "Period start": ["Début de période", "بداية الفترة", "請求期間の開始日"],
  "Use preset": [
    "Utiliser un réglage prédéfini",
    "استخدام إعداد مسبق",
    "プリセットを使う",
  ],
  "Restore preset": ["Réinitialiser", "استعادة الإعداد", "設定を戻す"],
  "Customise": ["Personnaliser", "تخصيص", "カスタマイズ"],
  "Privacy": ["Confidentialité", "الخصوصية", "プライバシー"],
  "Device lock": ["Verrouillage de l’application", "قفل التطبيق", "アプリロック"],
  "Leave demo": ["Quitter la démo", "الخروج من العرض التجريبي", "デモを終了"],
  "Discard demo": ["Supprimer la démo", "حذف العرض التجريبي", "デモを削除"],
  "Delete profile": ["Supprimer le journal", "حذف السجل", "すべての記録を削除"],
  "Password": ["Mot de passe", "كلمة المرور", "パスワード"],
  "Review later": ["Vérifier plus tard", "المراجعة لاحقًا", "後で確認"],
  "Nothing changed": ["Rien n’a changé", "لم يتغير شيء", "変更なし"],
  "Hijri": ["Hégirien", "هجري", "ヒジュラ暦"],
  "Gregorian": ["Grégorien", "ميلادي", "西暦"],
  "Save changes": ["Enregistrer", "حفظ التعديلات", "変更を保存"],
  "Instrument": ["Actif", "الأصل", "対象"],
  "Other FX": ["Autre devise", "عملة أخرى", "その他の通貨"],
  "Opening balance": ["Solde initial", "الرصيد الافتتاحي", "開始残高"],
  "To": ["Vers", "إلى", "振替先"],
  "Debit from": ["Compte à débiter", "الخصم من", "引き落とし口座"],
  "Edit": ["Modifier", "تعديل", "編集"],
  "Archive": ["Archiver", "أرشفة", "アーカイブ"],
  "Reconcile": ["Rapprocher", "مطابقة", "照合"],
  "Uncovered": ["Non couvert", "غير مغطى", "未充当"],
  "Immediate": ["Immédiat", "مستحق فورًا", "即時支払"],
  "None": ["Aucune", "لا يوجد", "なし"],
  "Itemised": ["Détaillé", "حسب البند", "個別"],
  "Spending order": [
    "Ordre d’utilisation de l’épargne",
    "ترتيب الإنفاق",
    "貯蓄を使う順序",
  ],
  "Newest first": [
    "Épargne la plus récente d’abord",
    "أحدث المدخرات أولًا",
    "新しい貯蓄から",
  ],
  "Oldest first": [
    "Épargne la plus ancienne d’abord",
    "أقدم المدخرات أولًا",
    "古い貯蓄から",
  ],
  "Proportional": [
    "Répartition sur toute l’épargne",
    "موزَّع على جميع المدخرات",
    "すべての貯蓄から比例配分",
  ],
  "Save PDF": ["Enregistrer en PDF", "حفظ بصيغة PDF", "PDFで保存"],
  "Save CSV": ["Enregistrer en CSV", "حفظ بصيغة CSV", "CSVで保存"],
  "1M": ["1 mois", "شهر", "1か月"],
  "1Y": ["1 an", "سنة", "1年"],
  "6M": ["6 mois", "6 أشهر", "6か月"],
  "A bank account that holds your money.": [
    "Un compte bancaire où se trouve votre argent.",
    "حساب بنكي تحفظ فيه مالك.",
    "お金を預けている銀行口座です。",
  ],
  "A card bill paid from your bank account.": [
    "Un relevé de carte réglé depuis votre compte bancaire.",
    "فاتورة بطاقة سدّدتها من حسابك البنكي.",
    "銀行口座から支払ったカードの請求です。",
  ],
  "A change would move the zakat date from {0} to {1}. The calculation you paid towards is kept.": [
    "Une modification déplacerait la date de zakat du {0} au {1}. Le calcul sur lequel porte votre paiement est conservé.",
    "هناك تغيير ينقل موعد الزكاة من {0} إلى {1}. أما الزكاة المستحقة التي دفعتَ منها فتبقى محفوظة كما هي.",
    "変更により、ザカート基準日が{0}から{1}に移ります。支払いを充当済みの計算結果はそのまま残ります。",
  ],
  "A correction, with a note that explains it.": [
    "Une correction, accompagnée d’une note qui l’explique.",
    "تصحيح مع ملاحظة تشرح سببه.",
    "残高の調整です。理由をメモに書きます。",
  ],
  "A credit card you pay off. Its unpaid bill counts as a debt.": [
    "Une carte de crédit dont vous réglez le relevé. Le montant non réglé compte comme une dette.",
    "بطاقة ائتمان تسدّد فواتيرها. وتُحتسب فاتورتها غير المسددة دَينًا.",
    "後払いのクレジットカードです。未払いの請求は負債として扱います。",
  ],
  "A debt put your savings below the nisab ({1}).": [
    "Une dette a fait passer votre épargne sous le nisab ({1}).",
    "دَينٌ جعل مدخراتك دون النصاب ({1}).",
    "負債により、貯蓄がニサーブを下回りました（{1}）。",
  ],
  "A one-off payment from work.": [
    "Un versement exceptionnel lié à votre travail.",
    "مبلغ تتقاضاه من عملك لمرة واحدة.",
    "勤務先からの一時的な支給です。",
  ],
  "A past calculation needs checking": [
    "Un calcul passé est à vérifier",
    "حساب زكاة سابق يحتاج إلى مراجعة",
    "過去の計算に確認が必要です",
  ],
  "A payment app or prepaid balance.": [
    "Une application de paiement ou un solde prépayé.",
    "تطبيق دفع أو رصيد مدفوع مسبقًا.",
    "決済アプリやプリペイドの残高です。",
  ],
  "A payment never changes your zakat date.": [
    "Un paiement ne modifie jamais votre date de zakat.",
    "الدفع لا يغيّر موعد زكاتك أبدًا.",
    "支払いをしても、ザカート基準日は変わりません。",
  ],
  "A price change put your savings below the nisab ({0}).": [
    "Une variation de cours a fait passer votre épargne sous le nisab ({0}).",
    "تغيّرٌ في الأسعار جعل مدخراتك دون النصاب ({0}).",
    "価格の変動により、貯蓄がニサーブを下回りました（{0}）。",
  ],
  "A price is missing for this zakat date. Add it to work out the amount.": [
    "Il manque un cours pour cette date de zakat. Ajoutez-le pour calculer le montant.",
    "ينقص سعرٌ لموعد الزكاة هذا. أضفه ليُحسب المبلغ.",
    "このザカート基準日の価格がありません。価格を追加すると金額を計算できます。",
  ],
  "Mizan uses the newest price on or before each date. A price older than {0} days counts as out of date. ECB rates are reference rates. Gold and silver prices are entered by hand or imported.": [
    "Mizan utilise le cours le plus récent à chaque date. Un cours datant de plus de {0} jours est considéré comme périmé. Les taux de la BCE sont des taux de référence. Les cours de l’or et de l’argent sont saisis à la main ou importés.",
    "يعتمد ميزان أحدث سعر متاح حتى كل تاريخ. ويُعدّ السعر قديمًا إذا تجاوز عمره {0} من الأيام. أسعار البنك المركزي الأوروبي أسعار مرجعية. أما أسعار الذهب والفضة فتُدخل يدويًا أو تُستورد.",
    "それぞれの日付には、その日までの最新の価格を使います。{0}日より古い価格は期限切れとして扱います。欧州中央銀行（ECB）のレートは参考レートです。金と銀の価格は、手入力するかファイルから読み込みます。",
  ],
  "A private journal for the zakat on your savings. Free and open source under the MIT licence.": [
    "Un journal privé pour la zakat de votre épargne. Gratuit et open source, sous licence MIT.",
    "سجل خاص لزكاة مدخراتك. مجاني ومفتوح المصدر بترخيص MIT.",
    "貯蓄にかかるザカートのための、自分だけの記録帳です。MITライセンスで公開している、無料のオープンソースソフトウェアです。",
  ],
  "A published nisab amount": [
    "Un montant de nisab publié",
    "مقدار النصاب المعلَن",
    "公表されたニサーブ額",
  ],
  "A purchase made with the card.": [
    "Un achat effectué avec la carte.",
    "عملية شراء بالبطاقة.",
    "カードでの買い物です。",
  ],
  "A technical record of every change, kept for your reference.": [
    "Une trace technique de chaque modification, conservée pour votre information.",
    "سجل تقني بكل التغييرات، محفوظ لترجع إليه عند الحاجة.",
    "すべての変更の技術的な記録です。参照用に保存しています。",
  ],
  "About": ["À propos", "حول التطبيق", "アプリ情報"],
  "About Mizan": ["À propos de Mizan", "حول ميزان", "Mizanについて"],
  "Add a note that explains this adjustment": [
    "Ajoutez une note qui explique cette correction",
    "أضف ملاحظة تشرح هذا التصحيح",
    "この調整の理由をメモに入力してください",
  ],
  "Add a note, and choose a date within three days of the calculated one": [
    "Ajoutez une note et choisissez une date à trois jours au plus de la date calculée",
    "أضف ملاحظة، واختر موعدًا لا يبعد أكثر من ثلاثة أيام عن الموعد المحسوب",
    "メモを入力し、計算上の日付から3日以内の日付を選んでください",
  ],
  "Add another account": [
    "Ajouter un autre compte",
    "أضف حسابًا آخر",
    "口座をもう1つ追加",
  ],
  "Add another account in the same currency first": [
    "Ajoutez d’abord un autre compte dans la même devise",
    "أضف أولًا حسابًا آخر بالعملة نفسها",
    "先に、同じ通貨の口座をもう1つ追加してください",
  ],
  "Add the published nisab amount in {0} for this date.": [
    "Ajoutez le montant de nisab publié en {0} pour cette date.",
    "أضف مقدار النصاب المعلَن بعملة {0} لهذا التاريخ.",
    "この日付について、公表されたニサーブ額を{0}建てで追加してください。",
  ],
  "All dates": ["Toutes les dates", "كل التواريخ", "すべての日付"],
  "All your savings share one zakat date. When off, each addition has its own date.": [
    "Toute votre épargne a la même date de zakat. Si l’option est désactivée, chaque apport a sa propre date.",
    "لجميع مدخراتك موعد زكاة واحد. وعند إيقاف هذا الخيار يكون لكل إضافة موعدها.",
    "すべての貯蓄に同じザカート基準日を使います。オフにすると、入金ごとに基準日が決まります。",
  ],
  "Allow notifications for Mizan in your phone settings first": [
    "Autorisez d’abord les notifications de Mizan dans les réglages de votre téléphone",
    "اسمح أولًا بإشعارات ميزان من إعدادات هاتفك",
    "先に、端末の設定でMizanの通知を許可してください",
  ],
  "Already recorded as an expense?": [
    "Déjà enregistré comme dépense ?",
    "هل سبق تسجيلها ضمن المصروفات؟",
    "支出として記録済みですか？",
  ],
  "Already recorded in my bank entries": [
    "Déjà enregistré dans mes opérations bancaires",
    "مسجَّل من قبل في قيودي البنكية",
    "銀行口座の記録に入力済み",
  ],
  "Always up": ["Toujours à l’unité supérieure", "إلى الأعلى دائمًا", "常に切り上げ"],
  "Amount received · {0}": [
    "Montant reçu · {0}",
    "المبلغ المستلَم · {0}",
    "受取額 · {0}",
  ],
  "Amount you owe": ["Montant dû", "المبلغ المستحق عليك", "返済が必要な金額"],
  "Amount zakat is due on": [
    "Montant soumis à la zakat",
    "المبلغ الذي تجب فيه الزكاة",
    "ザカートがかかる金額",
  ],
  "Another currency": ["Autre devise", "عملة أخرى", "その他の通貨"],
  "Any account": ["N’importe quel compte", "أي حساب", "口座を指定しない"],
  "Anything else of value that you price yourself, such as money owed to you.": [
    "Tout autre bien de valeur que vous estimez vous-même, par exemple une somme que l’on vous doit.",
    "أي شيء آخر له قيمة تقدّرها بنفسك، مثل مال لك عند غيرك.",
    "貸しているお金など、自分で金額を見積もるその他の資産です。",
  ],
  "Apply from": ["Date d’application", "يسري ابتداءً من", "適用開始日"],
  "Ask for Face ID, fingerprint or your passcode when Mizan opens.": [
    "Demander Face ID, votre empreinte digitale ou votre code à l’ouverture de Mizan.",
    "يطلب ميزان عند فتحه Face ID أو بصمة الإصبع أو رمز الدخول.",
    "Mizanを開くときに、Face ID、指紋、またはパスコードで認証します。",
  ],
  "Ask me": ["Me demander", "اسألني", "その都度確認する"],
  "At today’s prices": ["Aux cours du jour", "بأسعار اليوم", "今日の価格で計算"],
  "Audit log": ["Historique des modifications", "سجل التغييرات", "変更履歴"],
  "Automatic · {0}": ["Automatique · {0}", "تلقائي · {0}", "自動 · {0}"],
  "Balance only": ["Solde uniquement", "الرصيد فقط", "残高のみ"],
  "Balance {0} → {1}": ["Solde {0} → {1}", "الرصيد {0} ← {1}", "残高 {0} → {1}"],
  "Bank interest is tracked separately and left out of your zakatable wealth. It should be given away to charity (National Zakat Foundation). Mizan does not count that as a zakat payment.": [
    "Les intérêts bancaires sont suivis à part et exclus de votre patrimoine soumis à la zakat. Ils doivent être donnés à une œuvre caritative (National Zakat Foundation). Mizan ne compte pas ce don comme un paiement de zakat.",
    "تُسجَّل فوائد البنوك الربوية على حدة ولا تدخل في مالك الذي تجب فيه الزكاة. وينبغي التخلص منها بصرفها في وجوه الخير (National Zakat Foundation). ولا يحتسب ميزان ذلك من دفعات الزكاة.",
    "銀行の利息は別に記録し、ザカート対象の資産には含めません。利息は慈善のために手放すべきものとされています（National Zakat Foundation）。Mizanはこれをザカートの支払いとして数えません。",
  ],
  "Bank interest received. It is kept out of your zakat.": [
    "Intérêts bancaires reçus. Ils sont exclus du calcul de votre zakat.",
    "فوائد ربوية وصلتك من البنك. تُستبعد من زكاتك.",
    "受け取った銀行の利息です。ザカートの計算には含めません。",
  ],
  "Bank or savings entries": [
    "Opérations bancaires ou d’épargne",
    "قيود حساب بنكي أو حساب ادخار",
    "銀行口座・貯蓄の記録",
  ],
  "Before each zakat date": [
    "Avant chaque date de zakat",
    "قبل كل موعد زكاة",
    "ザカート基準日の前に",
  ],
  "Bookkeeping choices": ["Choix comptables", "اختيارات محاسبية", "記帳上の取り決め"],
  "Bring in a CSV file from your bank or a spreadsheet. You will see a preview before anything is saved.": [
    "Importez un fichier CSV provenant de votre banque ou d’un tableur. Un aperçu s’affiche avant tout enregistrement.",
    "استورد ملف CSV من بنكك أو من جدول بيانات. ستظهر لك معاينة قبل حفظ أي شيء.",
    "銀行や表計算ソフトのCSVファイルを読み込みます。保存する前に、内容を確認できます。",
  ],
  "CSV": ["Fichier importé", "ملف مستورد", "読み込んだファイル"],
  "Cancel": ["Annuler", "إلغاء", "キャンセル"],
  "Card bills": ["Relevés de carte", "فواتير البطاقات", "カード請求"],
  "Card payment due": [
    "Échéance de paiement de la carte",
    "موعد سداد البطاقة",
    "カード支払日",
  ],
  "Card spending that is not on a statement yet.": [
    "Dépenses de carte qui ne figurent pas encore sur un relevé.",
    "إنفاق بالبطاقة لم يُدرج في فاتورة بعد.",
    "まだ請求が確定していないカードの利用額です。",
  ],
  "Change the calculation rules": [
    "Modifier les règles de calcul",
    "تغيير قواعد حساب الزكاة",
    "計算ルールを変更",
  ],
  "Change this only if the moon sighting where you live differs from the Umm al-Qura calendar.": [
    "Ne modifiez ce réglage que si l’observation de la lune là où vous vivez diffère du calendrier Umm al-Qura.",
    "لا تغيّر هذا إلا إذا اختلفت رؤية الهلال في بلدك عن تقويم أم القرى.",
    "お住まいの地域の新月の観測がウンム・アル＝クラー暦と異なる場合にのみ、変更してください。",
  ],
  "Check amount and date": [
    "Vérifiez le montant et la date. Un paiement ne peut pas être daté dans le futur.",
    "تحقق من المبلغ والتاريخ. لا يمكن أن يكون تاريخ الدفعة في المستقبل.",
    "金額と日付を確認してください。未来の日付の支払いは記録できません。",
  ],
  "Check date columns": [
    "Une date du fichier est illisible. Écrivez les dates au format AAAA-MM-JJ.",
    "تعذّرت قراءة أحد التواريخ في الملف. اكتب التواريخ بصيغة YYYY-MM-DD.",
    "ファイル内の日付を読み取れませんでした。日付はYYYY-MM-DDの形式で入力してください。",
  ],
  "Check payment account and date": [
    "Ce compte ne contenait pas assez à cette date.",
    "لم يكن في ذلك الحساب رصيد كافٍ في هذا التاريخ.",
    "この日付の時点では、その口座の残高が足りません。口座と日付を確認してください。",
  ],
  "Check the amount. It must match the expense you selected.": [
    "Vérifiez le montant. Il doit correspondre à la dépense sélectionnée.",
    "تحقق من المبلغ. يجب أن يطابق المصروف الذي اخترته.",
    "金額を確認してください。選択した支出と同じ金額にする必要があります。",
  ],
  "Check the balance": ["Vérifier le solde", "التحقق من الرصيد", "残高を確認"],
  "Check the columns and format": [
    "Le fichier ne contient pas les colonnes attendues. Comparez-le aux fichiers d’exemple.",
    "لا يحتوي الملف على الأعمدة المتوقعة. قارنه بالملفات النموذجية.",
    "ファイルに必要な列がありません。サンプルファイルと見比べてください。",
  ],
  "Check the currency column": [
    "Une devise du fichier n’est pas un code à trois lettres comme EUR.",
    "في الملف عملة غير مكتوبة برمز من ثلاثة أحرف مثل EUR.",
    "ファイル内の通貨が、EURのような3文字のコードになっていません。通貨の列を確認してください。",
  ],
  "Check the nisab weights, the rate and the price age": [
    "Vérifiez les poids du nisab, le taux et la durée de validité des cours",
    "تحقق من أوزان النصاب ونسبة الزكاة ومدة صلاحية السعر",
    "ニサーブの重量、ザカート率、価格の有効日数を確認してください",
  ],
  "Checking the period since": [
    "Période vérifiée depuis le",
    "مراجعة الفترة ابتداءً من",
    "確認期間の開始日",
  ],
  "Choose a Mizan backup file and enter its password. It replaces the journal on this phone.": [
    "Choisissez un fichier de sauvegarde Mizan et saisissez son mot de passe. La sauvegarde remplace le journal de ce téléphone.",
    "اختر ملف نسخة احتياطية من ميزان وأدخل كلمة مروره. وسيحلّ محل السجل الموجود على هذا الهاتف.",
    "Mizanのバックアップファイルを選び、パスワードを入力してください。この端末の記録は、バックアップの内容に置き換わります。",
  ],
  "Choose a currency": ["Choisissez une devise", "اختر عملة", "通貨を選んでください"],
  "Choose a currency and a time zone": [
    "Choisissez une devise et un fuseau horaire",
    "اختر عملة ومنطقة زمنية",
    "通貨とタイムゾーンを選んでください",
  ],
  "Choose the other currency": [
    "Choisissez l’autre devise",
    "اختر العملة الأخرى",
    "基準通貨とは別の通貨を選んでください",
  ],
  "Confirm import": ["Confirmer l’importation", "تأكيد الاستيراد", "読み込みを確定"],
  "Confirm it is you": ["Confirmez votre identité", "أكّد هويتك", "本人確認を行います"],
  "Confirm the 29th as my date": [
    "Confirmer le 29 comme ma date",
    "تأكيد يوم 29 موعدًا لزكاتي",
    "29日を基準日として確定",
  ],
  "Could not reach the ECB. Check your connection.": [
    "Impossible de joindre la BCE. Vérifiez votre connexion.",
    "تعذّر الاتصال بالبنك المركزي الأوروبي. تحقق من اتصالك بالإنترنت.",
    "欧州中央銀行（ECB）に接続できませんでした。通信環境を確認してください。",
  ],
  "Count debts all year": [
    "Tenir compte des dettes toute l’année",
    "احتساب الديون طوال الحول",
    "年間を通して負債を差し引く",
  ],
  "Count towards the zakat due {0}": [
    "Affecter à la zakat due le {0}",
    "احتسابها من الزكاة المستحقة في {0}",
    "{0}分のザカートに充当する",
  ],
  "Counted towards": ["Affecté à", "محتسَب من الزكاة المستحقة", "充当"],
  "Counts towards": ["Affecter à", "تُحتسب من", "充当先"],
  "Counts towards the zakat due {0}": [
    "Affecté à la zakat due le {0}",
    "تُحتسب من الزكاة المستحقة في {0}",
    "{0}分のザカートに充当",
  ],
  "Currency": ["Devise", "العملة", "通貨"],
  "Custom": ["Personnalisé", "مخصّص", "カスタム"],
  "Dates follow the Umm al-Qura calendar as tabulated by R.H. van Gent. Dates after 1450 AH are projections and can differ by a day from the official announcement. Adjust the calendar if your local moon sighting differs.": [
    "Les dates suivent le calendrier Umm al-Qura, d’après les tables de R.H. van Gent. Les dates postérieures à l’an 1450 de l’hégire sont des projections et peuvent différer d’un jour de l’annonce officielle. Ajustez le calendrier si l’observation de la lune dans votre région diffère.",
    "تتبع التواريخ تقويم أم القرى وفق جداول R.H. van Gent. والتواريخ بعد سنة 1450 هـ تقديرية، وقد تختلف بيوم عن الإعلان الرسمي. عدّل التقويم إذا اختلفت رؤية الهلال في بلدك.",
    "日付は、R.H. van Gent氏がまとめたウンム・アル＝クラー暦の暦表に基づきます。ヒジュラ暦1450年より後の日付は予測であり、公式発表と1日ずれることがあります。お住まいの地域の新月の観測と異なる場合は、暦を調整してください。",
  ],
  "Day": ["Jour", "اليوم", "日"],
  "Days a price stays valid": [
    "Durée de validité d’un cours (jours)",
    "مدة صلاحية السعر (بالأيام)",
    "価格の有効日数",
  ],
  "Debts are deducted": ["Les dettes sont déduites", "تُخصم الديون", "負債を差し引く"],
  "Debts are deducted unless other assets cover them": [
    "Les dettes sont déduites, sauf si d’autres avoirs les couvrent",
    "تُخصم الديون ما لم تغطِّها أموال أخرى",
    "他の資産でまかなえない負債だけを差し引く",
  ],
  "Debts are not deducted": [
    "Les dettes ne sont pas déduites",
    "لا تُخصم الديون",
    "負債を差し引かない",
  ],
  "Debts deducted": ["Dettes déduites", "الديون المخصومة", "差し引く負債"],
  "Debts · الديون": ["Dettes · الديون", "الديون", "負債 · الديون"],
  "Deduct this debt when working out zakat": [
    "Déduire ce montant pour le calcul de la zakat",
    "خصم هذا عند حساب الزكاة",
    "ザカートの計算から差し引く",
  ],
  "Delete": ["Supprimer", "حذف", "削除"],
  "Delete your journal?": [
    "Supprimer votre journal ?",
    "حذف سجلّك؟",
    "すべての記録を削除しますか？",
  ],
  "Deleting your journal in Settings erases your data from this phone.": [
    "Supprimer votre journal depuis les Réglages efface vos données de ce téléphone.",
    "حذف سجلّك من الإعدادات يمحو بياناتك من هذا الهاتف.",
    "「設定」ですべての記録を削除すると、この端末からデータが消去されます。",
  ],
  "Detect automatically": ["Détecter automatiquement", "تحديد تلقائي", "自動で判別"],
  "Discard the demo?": [
    "Supprimer la démo ?",
    "حذف العرض التجريبي؟",
    "デモを削除しますか？",
  ],
  "ECB": [
    "Banque centrale européenne",
    "البنك المركزي الأوروبي",
    "欧州中央銀行（ECB）",
  ],
  "Earlier imports": [
    "Importations précédentes",
    "عمليات استيراد سابقة",
    "過去の読み込み",
  ],
  "Enter a decimal number": [
    "Saisissez un nombre, par exemple 1250,50",
    "أدخل رقمًا، مثل 1250.50",
    "1250.50のように、数値を入力してください",
  ],
  "Enter a positive amount": [
    "Saisissez un montant positif",
    "أدخل مبلغًا موجبًا",
    "0より大きい金額を入力してください",
  ],
  "Enter a price above zero": [
    "Saisissez un cours supérieur à zéro",
    "أدخل سعرًا أكبر من صفر",
    "0より大きい価格を入力してください",
  ],
  "Enter an account name": [
    "Saisissez un nom de compte",
    "أدخل اسم الحساب",
    "口座名を入力してください",
  ],
  "Enter it as a Hijri date": [
    "La saisir en date hégirienne",
    "إدخاله بالتاريخ الهجري",
    "ヒジュラ暦の日付で入力",
  ],
  "Enter it the other way round": [
    "Saisir le taux dans l’autre sens",
    "إدخال السعر بالاتجاه المعاكس",
    "逆向きのレートで入力",
  ],
  "Enter only assets that are not recorded in Mizan. Count each one against a single card.": [
    "Ne saisissez que des avoirs qui ne sont pas enregistrés dans Mizan. Ne comptez chacun que pour une seule carte.",
    "أدخل فقط الأموال غير المسجلة في ميزان. واحتسب كلًّا منها مقابل بطاقة واحدة فقط.",
    "Mizanに記録していない資産だけを入力してください。1つの資産は、1枚のカードにだけ充ててください。",
  ],
  "Enter the balance the account shows now. If it differs from Mizan, add a note to explain why, or leave the note empty to review it later.": [
    "Saisissez le solde que le compte affiche actuellement. S’il diffère de celui de Mizan, ajoutez une note pour expliquer pourquoi, ou laissez la note vide pour y revenir plus tard.",
    "أدخل الرصيد الذي يظهره الحساب الآن. وإذا اختلف عمّا في ميزان فأضف ملاحظة تشرح السبب، أو اترك الملاحظة فارغة لتراجعه لاحقًا.",
    "口座の現在の残高を入力してください。Mizanの残高と違う場合は、理由をメモに書いてください。メモを空欄にしておくと、後で確認できます。",
  ],
  "Enter the nisab amount announced by an authority you follow.": [
    "Saisissez le montant du nisab annoncé par une autorité que vous suivez.",
    "أدخل مقدار النصاب الذي أعلنته جهة تتّبعها.",
    "あなたが従う機関が発表したニサーブ額を入力してください。",
  ],
  "Enter the price of 1 gram of pure metal ({0}).": [
    "Saisissez le prix d’un gramme de métal pur. Prix retenu : {0}.",
    "أدخل سعر غرام واحد من المعدن الخالص ({0}).",
    "純金または純銀1 gあたりの価格を入力してください（{0}）。",
  ],
  "Enter this month’s spending on “{0}”, or zero if there was none.": [
    "Saisissez les dépenses du mois pour « {0} », ou zéro s’il n’y en a pas eu.",
    "أدخل ما أنفقته هذا الشهر ببطاقة «{0}»، أو صفرًا إن لم تنفق بها شيئًا.",
    "「{0}」の今月の利用額を入力してください。利用がなければ0を入力します。",
  ],
  "Enter what each account shows today. Leave a field empty if nothing changed.": [
    "Saisissez ce que chaque compte affiche aujourd’hui. Laissez un champ vide si rien n’a changé.",
    "أدخل ما يظهره كل حساب اليوم. واترك الخانة فارغة إن لم يتغير شيء.",
    "各口座の今日の残高を入力してください。変わっていない口座は空欄のままにします。",
  ],
  "Entries": ["Opérations", "القيود", "記録"],
  "Erase": ["Effacer", "محو", "消去"],
  "Erase and start again": [
    "Effacer et recommencer",
    "المحو والبدء من جديد",
    "消去して最初からやり直す",
  ],
  "Erase and start again?": [
    "Effacer et recommencer ?",
    "المحو والبدء من جديد؟",
    "消去して最初からやり直しますか？",
  ],
  "Estimate for your next zakat date": [
    "Estimation à votre prochaine date de zakat",
    "تقدير الزكاة في موعدها القادم",
    "次回基準日の見込み額",
  ],
  "Estimates for past dates may change. Zakat already recorded as due stays as it is.": [
    "Les estimations pour des dates passées peuvent changer. La zakat déjà enregistrée comme due reste inchangée.",
    "قد تتغير تقديرات المواعيد السابقة. أما الزكاة التي سُجّلت مستحقةً فتبقى كما هي.",
    "過去の日付の見込み額は変わることがあります。すでに支払うべき額として確定したザカートは変わりません。",
  ],
  "Every transaction": ["Chaque opération", "كل عملية على حدة", "すべての取引"],
  "Everything you recorded is erased from this phone and cannot be recovered. Save an encrypted backup first if you may need it.": [
    "Tout ce que vous avez enregistré est effacé de ce téléphone et ne peut pas être récupéré. Enregistrez d’abord une sauvegarde chiffrée si vous pensez en avoir besoin.",
    "سيُمحى كل ما سجّلته من هذا الهاتف ولا يمكن استرجاعه. احفظ أولًا نسخة احتياطية مشفرة إن كنت قد تحتاج إليه.",
    "記録した内容はすべてこの端末から消去され、元に戻せません。必要になるかもしれない場合は、先に暗号化バックアップを保存してください。",
  ],
  "Example files": ["Fichiers d’exemple", "ملفات نموذجية", "サンプルファイル"],
  "Excluded": ["Exclu", "مستبعَد", "対象外"],
  "Explain how this value was worked out": [
    "Expliquez comment cette valeur a été estimée",
    "اشرح كيف قُدّرت هذه القيمة",
    "この金額をどのように算出したか入力してください",
  ],
  "Falling below the nisab during the year restarts it. When off, the nisab is checked only at the start and end.": [
    "Passer sous le nisab en cours d’année fait repartir l’année de zéro. Si l’option est désactivée, le nisab n’est vérifié qu’au début et à la fin.",
    "إذا نزل مالك عن النصاب أثناء الحول بدأ حول جديد. وعند إيقاف هذا الخيار يُعتبر النصاب في أول الحول وآخره فقط.",
    "年の途中でニサーブを下回ると、1年を数え直します。オフにすると、ニサーブは年の初めと終わりにだけ確認します。",
  ],
  "Fee · {0}": ["Frais · {0}", "الرسوم · {0}", "手数料 · {0}"],
  "Fictional": ["Cours d’exemple", "سعر تجريبي", "サンプル価格"],
  "Fine-tune": ["Réglages fins", "ضبط التفاصيل", "詳細設定"],
  "For a long-term loan, enter only the payments due within the next lunar year.": [
    "Pour un prêt à long terme, ne saisissez que les échéances dues au cours de la prochaine année lunaire.",
    "في القروض الطويلة الأجل، أدخل فقط الأقساط المستحقة خلال السنة القمرية القادمة.",
    "長期のローンの場合は、今後の太陰暦1年以内に支払期日が来る返済額だけを入力してください。",
  ],
  "For money that is not yours to give zakat on.": [
    "Pour de l’argent dont la zakat ne vous incombe pas.",
    "لمالٍ لستَ أنت من يزكّيه.",
    "自分がザカートを支払う対象ではないお金に使います。",
  ],
  "Get the ECB reference rate": [
    "Récupérer le taux de référence de la BCE",
    "جلب السعر المرجعي من البنك المركزي الأوروبي",
    "ECBの参考レートを取得",
  ],
  "Gold nisab in grams": [
    "Nisab en or (grammes)",
    "نصاب الذهب بالغرام",
    "金のニサーブ（グラム）",
  ],
  "Gold or silver you bought, by weight.": [
    "Or ou argent que vous avez acheté, au poids.",
    "ما اشتريتَه من ذهب أو فضة، بالوزن.",
    "購入した金または銀です。重量で入力します。",
  ],
  "Gold or silver you sold, by weight.": [
    "Or ou argent que vous avez vendu, au poids.",
    "ما بعتَه من ذهب أو فضة، بالوزن.",
    "売却した金または銀です。重量で入力します。",
  ],
  "Gold sets a higher threshold. Silver sets a lower one, so zakat is due sooner. Many fiqh councils advise the lower of the two for cash savings.": [
    "L’or fixe un seuil plus élevé. L’argent en fixe un plus bas, si bien que la zakat est due plus tôt. De nombreuses instances religieuses recommandent le plus bas des deux pour l’épargne monétaire.",
    "نصاب الذهب أعلى، ونصاب الفضة أدنى فتجب به الزكاة في وقت أبكر. وتنصح هيئات شرعية كثيرة بالأخذ بالأدنى منهما في المدخرات النقدية.",
    "金を基準にすると基準額は高くなります。銀を基準にすると低くなるため、より早くザカートの対象になります。現金の貯蓄については、多くのイスラーム法学評議会がどちらか低いほうを勧めています。",
  ],
  "Gold · {0} g": ["Or · {0} g", "الذهب · {0} غرام", "金 · {0} g"],
  "Hawl · الحول": ["Hawl · الحول", "الحول", "ハウル · الحول"],
  "Hide account names and notes": [
    "Masquer les noms de compte et les notes",
    "إخفاء أسماء الحسابات والملاحظات",
    "口座名とメモを隠す",
  ],
  "Hide password": ["Masquer le mot de passe", "إخفاء كلمة المرور", "パスワードを隠す"],
  "Hijri calendar": ["Calendrier hégirien", "التقويم الهجري", "ヒジュラ暦"],
  "Hijri calendar adjustment": [
    "Ajustement du calendrier hégirien",
    "تعديل التقويم الهجري",
    "ヒジュラ暦の調整",
  ],
  "Hijri date": ["Date hégirienne", "التاريخ الهجري", "ヒジュラ暦の日付"],
  "How this value was worked out": [
    "Comment cette valeur a été estimée",
    "كيف قُدّرت هذه القيمة",
    "この金額の算出方法",
  ],
  "How you keep it up to date": [
    "Comment vous le tenez à jour",
    "طريقة تحديث الحساب",
    "記録のしかた",
  ],
  "I am not sure of this date": [
    "Cette date est incertaine",
    "لست متأكدًا من هذا الموعد",
    "この日付は確かではない",
  ],
  "I checked my accounts from {0} to {1}, and everything that changed is recorded.": [
    "J’ai vérifié mes comptes du {0} au {1} et tout ce qui a changé est enregistré.",
    "راجعتُ حساباتي من {0} إلى {1}، وكل ما تغيّر مسجَّل.",
    "{0}から{1}までの口座を確認し、変わった内容はすべて記録しました。",
  ],
  "If a price change or a debt puts you below the nisab": [
    "Si une variation de cours ou une dette vous fait passer sous le nisab",
    "إذا أنزلك تغيّرٌ في الأسعار أو دَينٌ دون النصاب",
    "価格の変動や負債でニサーブを下回った場合",
  ],
  "If your wealth really fell below the nisab that day, restart the year. If it stayed above, keep your date.": [
    "Si votre patrimoine est réellement passé sous le nisab ce jour-là, recommencez l’année. S’il est resté au-dessus, conservez votre date.",
    "إذا نزل مالك فعلًا عن النصاب في ذلك اليوم فابدأ حولًا جديدًا. وإذا بقي فوقه فأبقِ موعدك.",
    "その日に資産が実際にニサーブを下回っていた場合は、1年を数え直してください。下回っていなかった場合は、基準日をそのままにしてください。",
  ],
  "Interest you gave away. It does not count as zakat.": [
    "Intérêts que vous avez donnés. Ce don ne compte pas comme zakat.",
    "فوائد ربوية تخلّصتَ منها. لا تُحتسب من الزكاة.",
    "手放した利息です。ザカートの支払いには数えません。",
  ],
  "Interest · الفوائد الربوية": [
    "Intérêts · الفوائد الربوية",
    "الفوائد الربوية",
    "利息 · الفوائد الربوية",
  ],
  "Invalid Hijri date": [
    "Cette date hégirienne n’existe pas. Vérifiez le jour et l’année.",
    "هذا التاريخ الهجري غير موجود. تحقق من اليوم والسنة.",
    "そのヒジュラ暦の日付は存在しません。日と年を確認してください。",
  ],
  "Invalid backup or password": [
    "Ce fichier n’est pas une sauvegarde Mizan, ou le mot de passe est incorrect.",
    "هذا الملف ليس نسخة احتياطية من ميزان، أو كلمة المرور غير صحيحة.",
    "Mizanのバックアップではないか、パスワードが違います。",
  ],
  "Its effect on your balances is reversed. The original stays in the audit log.": [
    "Son effet sur vos soldes est annulé. L’original reste dans l’historique des modifications.",
    "يُلغى أثره في أرصدتك. ويبقى الأصل في سجل التغييرات.",
    "残高への影響は取り消されます。元の記録は変更履歴に残ります。",
  ],
  "Japan retail · tax included": [
    "Prix de détail au Japon, TTC",
    "سعر التجزئة في اليابان، شامل الضريبة",
    "日本の小売価格（税込）",
  ],
  "Keep my zakat date": [
    "Conserver ma date de zakat",
    "إبقاء موعد زكاتي",
    "ザカート基準日を変えない",
  ],
  "Leave out of zakat": [
    "Exclure de la zakat",
    "استبعاده من الزكاة",
    "ザカートの対象外にする",
  ],
  "Left out of zakat": ["Exclu de la zakat", "مستبعَد من الزكاة", "ザカート対象外"],
  "Local adjustment": ["Ajustement local", "تعديل محلي", "地域に合わせた調整"],
  "Main": ["Principal", "الرئيسي", "メイン口座"],
  "Manual": ["Saisie manuelle", "إدخال يدوي", "手入力"],
  "Metal price used": [
    "Prix du métal retenu",
    "سعر المعدن المعتمد",
    "使用する金・銀の価格",
  ],
  "Metal you own as savings, measured by weight.": [
    "Métal que vous détenez comme épargne, mesuré au poids.",
    "معدن تملكه بقصد الادخار، يُقاس بالوزن.",
    "貯蓄として保有している貴金属です。重量で記録します。",
  ],
  "Missing device key": [
    "La clé de votre journal ne se trouve pas sur ce téléphone. Redémarrez Mizan.",
    "مفتاح سجلّك غير موجود على هذا الهاتف. أعد تشغيل ميزان.",
    "記録を開くための鍵がこの端末にありません。Mizanを再起動してください。",
  ],
  "Mizan could not open your journal. Unlock your phone and try again.": [
    "Mizan n’a pas pu ouvrir votre journal. Déverrouillez votre téléphone et réessayez.",
    "تعذّر على ميزان فتح سجلّك. افتح قفل هاتفك وحاول مرة أخرى.",
    "Mizanは記録を開けませんでした。端末のロックを解除してから、もう一度お試しください。",
  ],
  "Mizan gives a personal estimate, not a religious ruling. It is not certified or endorsed by any authority. Ask a scholar you trust about your own case.": [
    "Mizan fournit une estimation personnelle, pas un avis religieux. L’application n’est certifiée ni approuvée par aucune autorité. Pour votre situation personnelle, consultez un savant en qui vous avez confiance.",
    "يقدّم ميزان تقديرًا شخصيًا، لا فتوى شرعية. ولم تعتمده أو توصِ به أي جهة. اسأل عالمًا تثق به عن حالتك.",
    "Mizanが示すのは個人向けの概算であり、宗教上の法的判断ではありません。いかなる機関の認定や推奨も受けていません。ご自身の状況については、信頼できるイスラーム学者にご相談ください。",
  ],
  "Mizan keeps your journal on this phone only. There is no account, no server, no advertising and no analytics.": [
    "Mizan conserve votre journal uniquement sur ce téléphone. Il n’y a ni compte utilisateur, ni serveur, ni publicité, ni mesure d’audience.",
    "يحفظ ميزان سجلّك على هذا الهاتف فقط. لا حساب مستخدم، ولا خادم، ولا إعلانات، ولا تحليلات.",
    "Mizanは記録をこの端末にのみ保存します。アカウント登録、サーバー、広告、利用状況の分析は一切ありません。",
  ],
  "Mizan uses the internet only when you ask for an exchange rate. It then downloads a public file of rates from the European Central Bank. Nothing about you or your money is sent. As with any website, the bank’s server sees your network address.": [
    "Mizan n’utilise Internet que lorsque vous demandez un taux de change. L’application télécharge alors un fichier public de taux auprès de la Banque centrale européenne. Aucune information sur vous ou sur votre argent n’est envoyée. Comme pour tout site web, le serveur de la banque voit votre adresse réseau.",
    "لا يستخدم ميزان الإنترنت إلا حين تطلب سعر صرف. عندها ينزّل ملفًا عامًا بالأسعار من البنك المركزي الأوروبي. ولا يُرسَل أي شيء عنك أو عن مالك. وكما في أي موقع إلكتروني، يرى خادم البنك عنوان شبكتك.",
    "Mizanがインターネットに接続するのは、あなたが為替レートの取得を指示したときだけです。その際、欧州中央銀行（ECB）が公開しているレートのファイルをダウンロードします。あなた自身やお金に関する情報は一切送信されません。ただし、どのウェブサイトでも同じように、同行のサーバーにはあなたのネットワークアドレスが伝わります。",
  ],
  "Mizan works it out from the balances you enter.": [
    "Mizan la détermine à partir des soldes que vous saisissez.",
    "يستنتجه ميزان من الأرصدة التي تُدخلها.",
    "入力した残高をもとに、Mizanが基準日を求めます。",
  ],
  "Money changed from one currency to another.": [
    "Argent converti d’une devise à une autre.",
    "مال حوّلته من عملة إلى أخرى.",
    "ある通貨から別の通貨に替えたお金です。",
  ],
  "Money in this account that is not yours to give zakat on.": [
    "Argent de ce compte dont la zakat ne vous incombe pas.",
    "مال في هذا الحساب لستَ أنت من يزكّيه.",
    "この口座にあるお金のうち、自分がザカートを支払う対象ではないお金です。",
  ],
  "Money moved between two of your accounts.": [
    "Argent déplacé entre deux de vos comptes.",
    "مال نقلته بين حسابين من حساباتك.",
    "自分の口座の間で移したお金です。",
  ],
  "Money returned to the card.": [
    "Argent recrédité sur la carte.",
    "مبلغ أُعيد إلى البطاقة.",
    "カードに返金されたお金です。",
  ],
  "Money someone gave you.": [
    "Argent que quelqu’un vous a donné.",
    "مال أُهدي إليك.",
    "人からもらったお金です。",
  ],
  "Money you earned, such as a salary.": [
    "Argent que vous avez gagné, par exemple un salaire.",
    "مال كسبته، مثل الراتب.",
    "給与など、働いて得たお金です。",
  ],
  "Money you owe, such as a loan.": [
    "Argent que vous devez, par exemple un prêt.",
    "مال عليك لغيرك، مثل قرض.",
    "ローンなど、返済が必要なお金です。",
  ],
  "Money you spent or withdrew.": [
    "Argent que vous avez dépensé ou retiré.",
    "مال أنفقته أو سحبته.",
    "使ったお金や引き出したお金です。",
  ],
  "Month": ["Mois", "الشهر", "月"],
  "Monthly bill total": [
    "Total mensuel du relevé",
    "إجمالي الفاتورة الشهرية",
    "毎月の請求総額",
  ],
  "More interest was given away than was recorded as received.": [
    "Le montant des intérêts donnés dépasse celui des intérêts enregistrés comme reçus.",
    "ما تخلّصتَ منه من الفوائد الربوية أكثر مما سُجّل أنك تلقّيته.",
    "手放した利息が、受け取りとして記録した利息を上回っています。",
  ],
  "More options": ["Plus d’options", "خيارات إضافية", "その他の設定"],
  "My local date is different": [
    "Ma date locale est différente",
    "الموعد في بلدي مختلف",
    "私の地域では日付が異なる",
  ],
  "Needs review": ["À vérifier", "يحتاج إلى مراجعة", "要確認"],
  "Next of {0} zakat dates": [
    "Prochaine des {0} dates de zakat",
    "موعد الزكاة القادم (من أصل {0})",
    "次回のザカート基準日（全{0}件）",
  ],
  "Next zakat date": [
    "Prochaine date de zakat",
    "موعد الزكاة القادم",
    "次回のザカート基準日",
  ],
  "Nisab": ["Nisab", "النصاب", "ニサーブ"],
  "Nisab amount · {0}": [
    "Montant du nisab · {0}",
    "مقدار النصاب · {0}",
    "ニサーブ額 · {0}",
  ],
  "Nisab measured in": ["Nisab mesuré en", "أساس تقدير النصاب", "ニサーブの基準"],
  "Nisab · النصاب": ["Nisab · النصاب", "النصاب", "ニサーブ · النصاب"],
  "No balance is recorded for “{0}” this month.": [
    "Aucun solde n’est enregistré pour « {0} » ce mois-ci.",
    "لم يُسجَّل رصيد لحساب «{0}» هذا الشهر.",
    "「{0}」の今月の残高が記録されていません。",
  ],
  "No bill or spending is recorded for “{0}” this month.": [
    "Aucun relevé ni aucune dépense n’est enregistré pour « {0} » ce mois-ci.",
    "لم تُسجَّل فاتورة ولا إنفاق لبطاقة «{0}» هذا الشهر.",
    "「{0}」の今月の請求も利用額も記録されていません。",
  ],
  "No match": ["Aucun résultat", "لا توجد نتائج", "該当する項目がありません"],
  "No prices yet.": [
    "Aucun cours pour l’instant.",
    "لا توجد أسعار بعد.",
    "価格はまだありません。",
  ],
  "No, record it now": [
    "Non, l’enregistrer maintenant",
    "لا، سجّلها الآن",
    "いいえ、今記録する",
  ],
  "None · Umm al-Qura calendar": [
    "Aucun · calendrier Umm al-Qura",
    "بلا تعديل · تقويم أم القرى",
    "なし · ウンム・アル＝クラー暦",
  ],
  "Not assigned yet · {0}": [
    "Pas encore affecté · {0}",
    "غير مخصص بعد · {0}",
    "未割り当て · {0}",
  ],
  "Not billed yet": ["Pas encore sur un relevé", "غير مفوتر بعد", "未請求分"],
  "Note (optional)": ["Note (facultative)", "ملاحظة (اختيارية)", "メモ（任意）"],
  "Notes and coins you keep.": [
    "Les billets et les pièces que vous conservez.",
    "أوراق نقدية وعملات معدنية تحتفظ بها.",
    "手元にある紙幣や硬貨です。",
  ],
  "Nothing here yet. Add the accounts that hold your savings, and Mizan will track them against the nisab.": [
    "Rien ici pour l’instant. Ajoutez les comptes où se trouve votre épargne et Mizan les suivra par rapport au nisab.",
    "لا شيء هنا بعد. أضف الحسابات التي فيها مدخراتك، وسيتابعها ميزان ويقارنها بالنصاب.",
    "まだ何もありません。貯蓄のある口座を追加すると、Mizanがニサーブと照らし合わせて確認します。",
  ],
  "Nothing new was found in this file.": [
    "Ce fichier ne contient rien de nouveau.",
    "لا جديد في هذا الملف.",
    "このファイルには新しい内容がありませんでした。",
  ],
  "Nothing recorded for this month.": [
    "Rien d’enregistré pour ce mois.",
    "لا شيء مسجَّل في هذا الشهر.",
    "この月の記録はありません。",
  ],
  "Notifications are turned off for Mizan in your phone settings.": [
    "Les notifications de Mizan sont désactivées dans les réglages de votre téléphone.",
    "إشعارات ميزان متوقفة في إعدادات هاتفك.",
    "端末の設定で、Mizanの通知がオフになっています。",
  ],
  "Oldest unpaid bill": [
    "Relevé impayé le plus ancien",
    "أقدم فاتورة غير مسددة",
    "最も古い未払いの請求",
  ],
  "On the day": ["Le jour même", "في اليوم نفسه", "当日"],
  "On the first day of each month.": [
    "Le premier jour de chaque mois.",
    "في أول يوم من كل شهر.",
    "毎月1日にお知らせします。",
  ],
  "One lunar year of ownership. Maliki, Shafi‘i and Hanbali scholars give each new addition, such as a salary, its own year (Islamweb fatwa 246004; Ibn Qudamah, al-Mughni, Book of Zakat). Hanafi scholars add it to the year already running and check the nisab at its start and end (SeekersGuidance). Zakat is due again each year on savings you still hold, and paying late does not move the date (Islamweb fatwas 169659 and 443035).": [
    "Une année lunaire de possession. Les savants malikites, chaféites et hanbalites attribuent à chaque nouvel apport, par exemple un salaire, sa propre année (Islamweb, fatwa 246004 ; Ibn Qudama, al-Mughni, Livre de la zakat). Les savants hanafites l’ajoutent à l’année déjà en cours et vérifient le nisab au début et à la fin de celle-ci (SeekersGuidance). La zakat est due de nouveau chaque année sur l’épargne que vous détenez encore, et un paiement tardif ne déplace pas la date (Islamweb, fatwas 169659 et 443035).",
    "مرور سنة قمرية والمال في ملك صاحبه. يجعل المالكية والشافعية والحنابلة لكل إضافة جديدة إلى المال، كالراتب، حولًا خاصًّا بها (إسلام ويب، الفتوى 246004؛ ابن قدامة، المغني، كتاب الزكاة). أما الحنفية فيضمّونها إلى الحول القائم ويعتبرون النصاب في أوله وآخره (SeekersGuidance). وتجب الزكاة من جديد كل عام في المدخرات التي ما زالت عندك، وتأخير دفعها لا يغيّر موعدها (إسلام ويب، الفتويان 169659 و443035).",
    "資産を太陰暦で1年間保有することです。マーリク派、シャーフィイー派、ハンバル派の学者は、給与などの新しい入金それぞれに別々の1年を数えます（Islamwebファトワー246004、イブン・クダーマ『アル＝ムグニー』ザカートの書）。ハナフィー派の学者は、すでに進行中の1年に合算し、その始まりと終わりにニサーブを確認します（SeekersGuidance）。手元に残っている貯蓄には毎年あらためてザカートの義務が生じ、支払いが遅れても基準日は変わりません（Islamwebファトワー169659、443035）。",
  ],
  "Only the balance of “{0}” is known here, not when the money arrived. A monthly check-in confirms it.": [
    "Seul le solde de « {0} » est connu ici, pas la date d’arrivée de l’argent. Un point mensuel permet de le confirmer.",
    "المعروف هنا هو رصيد «{0}» فقط، لا تاريخ وصول المال. وتؤكّده مراجعة شهرية.",
    "ここでは「{0}」の残高だけが分かっており、お金がいつ入ったかは分かりません。月次確認を行うと確定します。",
  ],
  "Only the bills you select are deducted": [
    "Seuls les relevés que vous sélectionnez sont déduits",
    "لا تُخصم إلا الفواتير التي تختارها",
    "選んだ請求だけを差し引く",
  ],
  "Open-source licences": [
    "Licences open source",
    "تراخيص المصادر المفتوحة",
    "オープンソースライセンス",
  ],
  "Optional. For example your bank or a bullion dealer.": [
    "Facultatif. Par exemple votre banque ou un négociant en métaux précieux.",
    "اختياري. مثلًا: بنكك أو تاجر سبائك.",
    "任意です。例：取引銀行や地金商。",
  ],
  "Other": ["Autre", "شيء آخر", "その他"],
  "Other assets, outside Mizan, that cover a card debt.": [
    "D’autres avoirs, hors Mizan, qui couvrent une dette de carte.",
    "أموال أخرى، خارج ميزان، تغطي دَين بطاقة.",
    "カードの負債をまかなえる、Mizanに記録していない他の資産です。",
  ],
  "Paid from": ["Payé depuis", "الدفع من", "支払元"],
  "Paid to (optional)": [
    "Bénéficiaire (facultatif)",
    "المدفوع له (اختياري)",
    "支払先（任意）",
  ],
  "Payment day of the month": [
    "Jour de paiement dans le mois",
    "يوم السداد من الشهر",
    "毎月の支払日",
  ],
  "Personal zakat summary": [
    "Récapitulatif personnel de zakat",
    "ملخص الزكاة الشخصي",
    "ザカートの概要（個人用）",
  ],
  "Price must be positive": [
    "Un cours doit être supérieur à zéro.",
    "يجب أن يكون السعر أكبر من صفر.",
    "価格は0より大きい値にしてください。",
  ],
  "Price of": ["Cours de", "نوع السعر", "価格の対象"],
  "Price today": ["Cours du jour", "سعر اليوم", "今日の価格"],
  "Price used": ["Cours utilisé", "السعر المعتمد", "使用した価格"],
  "Privacy policy": [
    "Politique de confidentialité",
    "سياسة الخصوصية",
    "プライバシーポリシー",
  ],
  "Purity (parts per 1000)": [
    "Pureté (en millièmes)",
    "العيار (من 1000)",
    "純度（千分率）",
  ],
  "Purity must be between 0 and 1000": [
    "La pureté doit être comprise entre 0 et 1000",
    "يجب أن يكون العيار بين 0 و1000",
    "純度は0から1000の間で入力してください",
  ],
  "Put any extra into": ["Verser l’excédent sur", "إيداع الزائد في", "超過分の入金先"],
  "Rate": ["Taux", "النسبة", "率"],
  "Reached the nisab": ["Nisab atteint", "بلوغ النصاب", "ニサーブに到達"],
  "Reactivate": ["Réactiver", "إعادة التفعيل", "アーカイブを解除"],
  "Record a bill payment": [
    "Enregistrer le règlement d’un relevé",
    "تسجيل سداد فاتورة",
    "引き落としを記録",
  ],
  "Record a zakat payment you already made": [
    "Enregistrer un paiement de zakat déjà effectué",
    "تسجيل دفعة زكاة سبق أن دفعتها",
    "支払い済みのザカートを記録",
  ],
  "Record bank interest": [
    "Enregistrer des intérêts bancaires",
    "تسجيل فوائد ربوية",
    "銀行の利息を記録",
  ],
  "Remaining": ["Reste à payer", "المتبقي", "残額"],
  "Reminders also cover card payment days. Times follow {0}.": [
    "Les rappels portent aussi sur les jours de paiement des cartes. Les heures sont celles du fuseau {0}.",
    "تشمل التذكيرات أيضًا أيام سداد البطاقات. والأوقات بتوقيت {0}.",
    "リマインダーはカードの支払日にも届きます。時刻は{0}に従います。",
  ],
  "Reminders are scheduled on this phone. Backups and exports are files that you save where you choose. A backup is encrypted with your password. A PDF or CSV export is not encrypted.": [
    "Les rappels sont programmés sur ce téléphone. Les sauvegardes et les exports sont des fichiers que vous enregistrez à l’endroit de votre choix. Une sauvegarde est chiffrée avec votre mot de passe. Un export PDF ou CSV n’est pas chiffré.",
    "تُجدوَل التذكيرات على هذا الهاتف. والنسخ الاحتياطية والملفات المصدَّرة ملفات تحفظها حيث تشاء. النسخة الاحتياطية مشفرة بكلمة مرورك. أما التصدير بصيغة PDF أو CSV فغير مشفر.",
    "リマインダーはこの端末内で設定されます。バックアップと書き出しは、あなたが選んだ場所に保存するファイルです。バックアップはあなたのパスワードで暗号化されます。PDFやCSVの書き出しは暗号化されません。",
  ],
  "Remove": ["Retirer", "إزالة", "削除"],
  "Remove import {0}": [
    "Retirer l’importation n° {0}",
    "إزالة الاستيراد رقم {0}",
    "{0}回目の読み込みを削除",
  ],
  "Remove this entry?": [
    "Retirer cette opération ?",
    "إزالة هذا القيد؟",
    "この記録を削除しますか？",
  ],
  "Reopen and try again": [
    "Un autre enregistrement était en cours. Fermez cette page et réessayez.",
    "كان هناك حفظ آخر جارٍ. أغلق هذه الصفحة وحاول مرة أخرى.",
    "別の内容を保存している途中でした。この画面を閉じて、もう一度お試しください。",
  ],
  "Reopen the profile": [
    "Votre journal a changé entre-temps. Fermez Mizan puis rouvrez-le.",
    "تغيّر سجلّك في هذه الأثناء. أغلق ميزان ثم افتحه من جديد.",
    "その間に記録が変更されました。Mizanを閉じて、もう一度開いてください。",
  ],
  "Repeat password": [
    "Confirmer le mot de passe",
    "تأكيد كلمة المرور",
    "パスワード（確認用）",
  ],
  "Replace the journal on this phone?": [
    "Remplacer le journal de ce téléphone ?",
    "استبدال السجل الموجود على هذا الهاتف؟",
    "この端末の記録を置き換えますか？",
  ],
  "Reset to this school’s rules": [
    "Rétablir les règles de cette école",
    "العودة إلى قواعد هذا المذهب",
    "この学派のルールに戻す",
  ],
  "Restart my year from this day": [
    "Recommencer mon année à partir de ce jour",
    "بدء حولي من هذا اليوم",
    "この日から1年を数え直す",
  ],
  "Restart the year": ["Recommencer l’année", "بدء حول جديد", "1年を数え直す"],
  "Review allocation": [
    "Ce montant dépasse ce qu’il reste à payer pour cette date de zakat.",
    "هذا المبلغ أكبر مما بقي من زكاة ذلك الموعد.",
    "そのザカート基準日の残額を超えています。充当する金額を確認してください。",
  ],
  "Review negative closing balance before import": [
    "Le fichier indique un solde négatif. Vérifiez-le avant d’importer.",
    "يُظهر الملف رصيدًا سالبًا. تحقق منه قبل الاستيراد.",
    "ファイルの残高がマイナスになっています。読み込む前に確認してください。",
  ],
  "Rounded by {0}": [
    "Écart d’arrondi : {0}",
    "فرق التقريب: {0}",
    "端数処理の差額 {0}",
  ],
  "Rounding": ["Arrondi", "التقريب", "端数処理"],
  "Saved": ["Enregistré", "تم الحفظ", "保存しました"],
  "Savings from {0}": ["Épargné le {0}", "مدخرات {0}", "{0}に貯めた分"],
  "Saved: {0} · ECB, {1}": [
    "Enregistré : {0} · BCE, {1}",
    "تم الحفظ: {0} · البنك المركزي الأوروبي، {1}",
    "保存しました：{0} · ECB、{1}",
  ],
  "Saves your whole journal in one file, encrypted with a password you choose. Use at least 12 characters. If you forget the password, nobody can open the backup.": [
    "Enregistre tout votre journal dans un seul fichier, chiffré avec un mot de passe de votre choix. Utilisez au moins 12 caractères. Si vous oubliez le mot de passe, personne ne pourra ouvrir la sauvegarde.",
    "يحفظ سجلّك كله في ملف واحد مشفر بكلمة مرور تختارها. استخدم 12 حرفًا على الأقل. وإذا نسيت كلمة المرور فلن يستطيع أحد فتح النسخة الاحتياطية.",
    "すべての記録を、あなたが決めたパスワードで暗号化して1つのファイルに保存します。パスワードは12文字以上にしてください。パスワードを忘れると、誰もバックアップを開けなくなります。",
  ],
  "Savings added while you are below the nisab join one common pool. With one annual date, everything you still hold is counted once on that date. With continuous checking, falling below the nisab restarts the year. Spending everything always restarts it.": [
    "L’épargne ajoutée pendant que vous êtes sous le nisab est regroupée en un seul ensemble. Avec une seule date annuelle, tout ce que vous détenez encore est compté une fois à cette date. Avec une vérification continue, passer sous le nisab fait repartir l’année de zéro. Tout dépenser la fait toujours repartir de zéro.",
    "المدخرات التي تضاف وأنت دون النصاب تُضمّ معًا في مجموع واحد. ومع الموعد السنوي الواحد يُحتسب كل ما بقي عندك مرة واحدة في ذلك الموعد. ومع اشتراط بقاء النصاب طوال الحول، يبدأ حول جديد إذا نزل مالك عن النصاب. أما إنفاق المال كله فيبدأ بعده حول جديد في كل الأحوال.",
    "ニサーブを下回っている間に加わった貯蓄は、1つにまとめて扱います。基準日を1つにまとめる場合は、その日に残っている貯蓄全体を1回だけ計算します。年間を通して確認する場合は、ニサーブを下回ると1年を数え直します。貯蓄をすべて使い切った場合は、必ず数え直しになります。",
  ],
  "Savings counted": [
    "Épargne prise en compte",
    "المدخرات المحتسبة",
    "対象となる貯蓄",
  ],
  "Scholars differ on whether a debt reduces zakatable wealth (Islamweb fatwa 119873; Al-Maqased, section 12). The Maliki rule deducts a debt only when other assets do not cover it. The Hanafi and Hanbali presets deduct what you owe. The later Shafi‘i view deducts nothing.": [
    "Les savants divergent sur la question de savoir si une dette réduit le patrimoine soumis à la zakat (Islamweb, fatwa 119873 ; Al-Maqased, section 12). La règle malikite ne déduit une dette que si d’autres avoirs ne la couvrent pas. Les réglages prédéfinis hanafite et hanbalite déduisent ce que vous devez. L’avis tardif de l’école chaféite ne déduit rien.",
    "اختلف العلماء: هل يُنقص الدَّين المال الذي تجب فيه الزكاة؟ (إسلام ويب، الفتوى 119873؛ المقاصد، القسم 12). في المذهب المالكي لا يُخصم الدَّين إلا إذا لم تغطِّه أموال أخرى. وفي الإعدادين الحنفي والحنبلي يُخصم ما عليك من ديون. وعلى القول الجديد عند الشافعية لا يُخصم شيء.",
    "負債がザカート対象の資産を減らすかどうかについては、学者の間で見解が分かれています（Islamwebファトワー119873、Al-Maqased第12節）。マーリク派のルールでは、他の資産でまかなえない場合にのみ負債を差し引きます。ハナフィー派とハンバル派のプリセットでは、負っている負債を差し引きます。シャーフィイー派の後期の見解では、何も差し引きません。",
  ],
  "School": ["École juridique", "المذهب", "学派"],
  "Search": ["Rechercher", "بحث", "検索"],
  "Set a passcode on this phone first": [
    "Définissez d’abord un code sur ce téléphone",
    "عيّن أولًا رمز دخول على هذا الهاتف",
    "先に、この端末にパスコードを設定してください",
  ],
  "Show all dates": [
    "Afficher toutes les dates",
    "عرض كل التواريخ",
    "すべての日付を表示",
  ],
  "Show password": [
    "Afficher le mot de passe",
    "إظهار كلمة المرور",
    "パスワードを表示",
  ],
  "Show the month": ["Afficher le mois", "عرض الشهر", "月ごとに表示"],
  "Showing the first {0} of {1} lines": [
    "Affichage des {0} premières lignes sur {1}",
    "يُعرض أول {0} سطرًا من أصل {1}",
    "{1}行のうち最初の{0}行を表示しています",
  ],
  "Silver nisab in grams": [
    "Nisab en argent (grammes)",
    "نصاب الفضة بالغرام",
    "銀のニサーブ（グラム）",
  ],
  "Silver · {0} g": ["Argent · {0} g", "الفضة · {0} غرام", "銀 · {0} g"],
  "Something else was saved first. Close this page and try again.": [
    "Un autre enregistrement a eu lieu entre-temps. Fermez cette page et réessayez.",
    "حُفظ تغيير آخر قبل هذا. أغلق هذه الصفحة وحاول مرة أخرى.",
    "先に別の内容が保存されました。この画面を閉じて、もう一度お試しください。",
  ],
  "Spot": ["Cours du marché", "سعر السوق", "市場価格"],
  "Start again here, then restore your encrypted backup from the first screen.": [
    "Recommencez ici, puis restaurez votre sauvegarde chiffrée depuis le premier écran.",
    "ابدأ من جديد هنا، ثم استعد نسختك الاحتياطية المشفرة من الشاشة الأولى.",
    "ここで最初からやり直し、最初の画面で暗号化バックアップを復元してください。",
  ],
  "Start with the accounts that hold your savings. You can add the rest later.": [
    "Commencez par les comptes où se trouve votre épargne. Vous pourrez ajouter le reste plus tard.",
    "ابدأ بالحسابات التي فيها مدخراتك. ويمكنك إضافة الباقي لاحقًا.",
    "まずは貯蓄のある口座から追加しましょう。残りは後から追加できます。",
  ],
  "Step {0} of {1}": [
    "Étape {0} sur {1}",
    "الخطوة {0} من {1}",
    "ステップ{0}（全{1}ステップ）",
  ],
  "Still owed": ["Reste dû", "المتبقي عليك", "未返済額"],
  "Suggest rounding up": [
    "Proposer d’arrondir à l’unité supérieure",
    "اقتراح التقريب إلى الأعلى",
    "切り上げを提案する",
  ],
  "Text in UTF-8 or Shift-JIS. Dates as YYYY-MM-DD or DD/MM/YYYY.": [
    "Texte en UTF-8 ou Shift-JIS. Dates au format AAAA-MM-JJ ou JJ/MM/AAAA.",
    "النص بترميز UTF-8 أو Shift-JIS. والتواريخ بصيغة YYYY-MM-DD أو DD/MM/YYYY.",
    "文字コードはUTF-8またはShift-JIS、日付はYYYY-MM-DDまたはDD/MM/YYYYの形式にしてください。",
  ],
  "That did not work. Check what you entered and try again.": [
    "Cela n’a pas fonctionné. Vérifiez votre saisie et réessayez.",
    "لم ينجح ذلك. تحقق مما أدخلته وحاول مرة أخرى.",
    "うまくいきませんでした。入力内容を確認して、もう一度お試しください。",
  ],
  "That did not work. Try again.": [
    "Cela n’a pas fonctionné. Réessayez.",
    "لم ينجح ذلك. حاول مرة أخرى.",
    "うまくいきませんでした。もう一度お試しください。",
  ],
  "The ECB has no rate for this currency pair and date. Enter the rate yourself.": [
    "La BCE n’a pas de taux pour cette paire de devises à cette date. Saisissez le taux vous-même.",
    "لا يتوفر لدى البنك المركزي الأوروبي سعر لهاتين العملتين في هذا التاريخ. أدخل السعر بنفسك.",
    "欧州中央銀行（ECB）には、この通貨の組み合わせと日付のレートがありません。レートを手入力してください。",
  ],
  "The ECB service is unavailable. Try later.": [
    "Le service de la BCE est indisponible. Réessayez plus tard.",
    "خدمة البنك المركزي الأوروبي غير متاحة. حاول لاحقًا.",
    "欧州中央銀行（ECB）のサービスを利用できません。しばらくしてからお試しください。",
  ],
  "The European Central Bank does not publish a rate for {0}. Enter the rate yourself.": [
    "La Banque centrale européenne ne publie pas de taux pour la devise {0}. Saisissez le taux vous-même.",
    "لا ينشر البنك المركزي الأوروبي سعرًا لعملة {0}. أدخل السعر بنفسك.",
    "欧州中央銀行（ECB）は{0}のレートを公表していません。レートを手入力してください。",
  ],
  "The PDF shows Latin letters only. Use CSV if your account names use another script.": [
    "Le PDF n’affiche que les caractères latins. Utilisez le CSV si vos noms de compte sont écrits dans un autre alphabet.",
    "ملف PDF يعرض الحروف اللاتينية فقط. استخدم CSV إذا كانت أسماء حساباتك مكتوبة بحروف أخرى.",
    "PDFに表示できるのはラテン文字だけです。口座名に他の文字を使っている場合は、CSVをご利用ください。",
  ],
  "The balance in the file for “{0}” does not match its entries.": [
    "Dans le fichier, le solde de « {0} » ne correspond pas à ses opérations.",
    "رصيد «{0}» في الملف لا يطابق قيوده.",
    "ファイル内の「{0}」の残高が、その口座の記録と一致しません。",
  ],
  "The balance the account shows today.": [
    "Le solde que le compte affiche aujourd’hui.",
    "الرصيد الذي يظهره الحساب اليوم.",
    "口座の今日の残高です。",
  ],
  "The bill total for “{0}” does not match the purchases listed for it.": [
    "Le total du relevé de « {0} » ne correspond pas aux achats qui y figurent.",
    "إجمالي فاتورة «{0}» لا يطابق المشتريات المدرجة فيها.",
    "「{0}」の請求総額が、記録されている利用明細の合計と一致しません。",
  ],
  "The calendar adjustment moved a zakat date into the past. Check your dates.": [
    "L’ajustement du calendrier a déplacé une date de zakat dans le passé. Vérifiez vos dates.",
    "تعديل التقويم نقل أحد مواعيد الزكاة إلى الماضي. تحقق من مواعيدك.",
    "暦の調整により、ザカート基準日が過去の日付になりました。日付を確認してください。",
  ],
  "The calendar ends here.": [
    "Le calendrier s’arrête ici.",
    "ينتهي التقويم هنا.",
    "カレンダーはここまでです。",
  ],
  "The chart is hidden while amounts are hidden.": [
    "Le graphique est masqué tant que les montants le sont.",
    "الرسم البياني مخفي ما دامت المبالغ مخفية.",
    "金額を隠している間は、グラフも表示されません。",
  ],
  "The day before": ["La veille", "قبله بيوم", "前日"],
  "The demo data is removed. Your own journal is not affected.": [
    "Les données de la démo sont supprimées. Votre propre journal n’est pas concerné.",
    "ستُحذف بيانات العرض التجريبي. ولن يتأثر سجلّك الخاص.",
    "デモのデータを削除します。ご自身の記録には影響しません。",
  ],
  "The demo does not send reminders.": [
    "La démo n’envoie pas de rappels.",
    "العرض التجريبي لا يرسل تذكيرات.",
    "デモではリマインダーは届きません。",
  ],
  "The export is a CSV file, which keeps Arabic and Japanese text.": [
    "L’export est un fichier CSV, qui conserve le texte arabe et japonais.",
    "التصدير ملف CSV، وهو يحفظ النصوص العربية واليابانية.",
    "書き出されるのはCSVファイルです。アラビア語や日本語の文字もそのまま保存されます。",
  ],
  "The file is empty": ["Le fichier est vide", "الملف فارغ", "ファイルが空です"],
  "The journal saved on this phone cannot be opened, because its key is not on this device. This happens after moving to a new phone.": [
    "Le journal enregistré sur ce téléphone ne peut pas être ouvert, car sa clé ne se trouve pas sur cet appareil. Cela se produit après un changement de téléphone.",
    "تعذّر فتح السجل المحفوظ على هذا الهاتف، لأن مفتاحه غير موجود على هذا الجهاز. يحدث هذا بعد الانتقال إلى هاتف جديد.",
    "この端末に保存されている記録を開けません。記録を開くための鍵がこの端末にないためです。新しい端末に移行した後に起こります。",
  ],
  "The least wealth on which zakat is due. Mizan uses 85 g of gold unless you choose otherwise (UAE Awqaf Services Guide, p. 47). Many fiqh councils advise the lower of gold and 595 g of silver for cash (Islamweb fatwa 429106). Hanafi texts weigh it as 87.48 g of gold and 612.36 g of silver. Once you reach the nisab, zakat is due on all of it, not only on the part above.": [
    "Le patrimoine minimal à partir duquel la zakat est due. Mizan retient 85 g d’or, sauf si vous en décidez autrement (UAE Awqaf Services Guide, p. 47). De nombreuses instances religieuses recommandent, pour la monnaie, le plus bas des deux seuils entre l’or et 595 g d’argent (Islamweb, fatwa 429106). Les textes hanafites l’évaluent à 87,48 g d’or et 612,36 g d’argent. Une fois le nisab atteint, la zakat est due sur la totalité, et pas seulement sur la part qui le dépasse.",
    "أقل مال تجب فيه الزكاة. يعتمد ميزان 85 غرامًا من الذهب ما لم تختر غير ذلك (الهيئة العامة للشؤون الإسلامية والأوقاف والزكاة في الإمارات، دليل الخدمات، ص 47). وتنصح هيئات شرعية كثيرة بالأخذ في النقود بالأدنى من نصاب الذهب و595 غرامًا من الفضة (إسلام ويب، الفتوى 429106). وتقدّره كتب الحنفية بـ87.48 غرامًا من الذهب و612.36 غرامًا من الفضة. وإذا بلغ مالك النصاب وجبت الزكاة فيه كله، لا في ما زاد على النصاب فقط.",
    "ザカートの義務が生じる最低限の資産額（最低基準額）です。Mizanは、変更しない限り金85 gを使います（UAE Awqaf Services Guide、47ページ）。現金については、金と銀595 gのうち低いほうを勧めるイスラーム法学評議会が多くあります（Islamwebファトワー429106）。ハナフィー派の文献では、金87.48 g、銀612.36 gとしています。ニサーブに達した場合は、超えた分だけでなく全額がザカートの対象になります。",
  ],
  "The payment day must be between 1 and 31": [
    "Le jour de paiement doit être compris entre 1 et 31",
    "يجب أن يكون يوم السداد بين 1 و31",
    "支払日は1から31の間で入力してください",
  ],
  "The period must start before the statement date": [
    "La période doit commencer avant la date du relevé",
    "يجب أن تبدأ الفترة قبل تاريخ الفاتورة",
    "請求期間の開始日は、締め日より前にしてください",
  ],
  "The preview is hidden while amounts are hidden.": [
    "L’aperçu est masqué tant que les montants le sont.",
    "المعاينة مخفية ما دامت المبالغ مخفية.",
    "金額を隠している間は、プレビューも表示されません。",
  ],
  "The price of {0} is from {1}. Add a newer one.": [
    "{0} : le dernier cours date du {1}. Ajoutez-en un plus récent.",
    "آخر سعر ({0}) يعود إلى {1}. أضف سعرًا أحدث.",
    "{0}の価格は{1}時点のものです。新しい価格を追加してください。",
  ],
  "The published nisab amount is from {0}. Add a newer one.": [
    "Le montant de nisab publié date du {0}. Ajoutez-en un plus récent.",
    "مقدار النصاب المعلَن يعود إلى {0}. أضف مقدارًا أحدث.",
    "公表されたニサーブ額は{0}時点のものです。新しい金額を追加してください。",
  ],
  "The purchases on the bill ending {0} have no dates. A monthly check-in that covers them settles this.": [
    "Les achats du relevé arrêté au {0} ne sont pas datés. Un point mensuel couvrant cette période règle la question.",
    "مشتريات الفاتورة المنتهية في {0} بلا تواريخ. وتسوّي ذلك مراجعة شهرية تشملها.",
    "締め日が{0}の請求には、利用日のない明細があります。その期間を含む月次確認を行うと解決します。",
  ],
  "The total of one card statement.": [
    "Le total d’un relevé de carte.",
    "إجمالي فاتورة واحدة من فواتير البطاقة.",
    "カードの請求1回分の合計額です。",
  ],
  "The two passwords do not match": [
    "Les deux mots de passe ne correspondent pas",
    "كلمتا المرور غير متطابقتين",
    "2つのパスワードが一致しません",
  ],
  "The unreadable journal on this phone is erased. This cannot be undone.": [
    "Le journal illisible présent sur ce téléphone est effacé. Cette action est irréversible.",
    "سيُمحى من هذا الهاتف السجل الذي تعذّرت قراءته. لا يمكن التراجع عن ذلك.",
    "この端末にある、開けなくなった記録を消去します。この操作は元に戻せません。",
  ],
  "The yearly zakat on savings: 2.5% of eligible wealth that you have held for a full lunar year.": [
    "La zakat annuelle sur l’épargne : 2,5 % des biens soumis à la zakat que vous détenez depuis une année lunaire complète.",
    "الزكاة السنوية على المدخرات: 2.5% من المال الذي تجب فيه الزكاة وقد بقي في ملكك سنة قمرية كاملة.",
    "貯蓄に対する毎年のザカートです。太陰暦で丸1年保有した対象資産の2.5%にあたります。",
  ],
  "The zakat date you entered": [
    "La date de zakat que vous avez saisie",
    "موعد الزكاة الذي أدخلته",
    "入力したザカート基準日",
  ],
  "There is no price for {0} in {1} on this date. Add one.": [
    "{0} : aucun cours en {1} à cette date. Ajoutez-en un.",
    "لا يوجد سعر ({0}) بعملة {1} في هذا التاريخ. أضف سعرًا.",
    "この日付の{0}の価格（{1}建て）がありません。価格を追加してください。",
  ],
  "These files are not encrypted. Save them only somewhere you trust.": [
    "Ces fichiers ne sont pas chiffrés. Ne les enregistrez que dans un emplacement de confiance.",
    "هذه الملفات غير مشفرة. لا تحفظها إلا في مكان تثق به.",
    "これらのファイルは暗号化されません。信頼できる場所にのみ保存してください。",
  ],
  "These presets are simplified estimates, not religious rulings. Ask a scholar you trust about your own case.": [
    "Ces réglages prédéfinis sont des estimations simplifiées, pas des avis religieux. Pour votre situation personnelle, consultez un savant en qui vous avez confiance.",
    "هذه الإعدادات المسبقة تقديرات مبسّطة، لا فتاوى شرعية. اسأل عالمًا تثق به عن حالتك.",
    "これらのプリセットは簡略化した概算であり、宗教上の法的判断ではありません。ご自身の状況については、信頼できるイスラーム学者にご相談ください。",
  ],
  "This Hijri month has 29 days this year, not 30. Confirm the 29th as your zakat date.": [
    "Ce mois hégirien compte 29 jours cette année, et non 30. Confirmez le 29 comme date de zakat.",
    "هذا الشهر الهجري 29 يومًا هذا العام، لا 30. أكّد يوم 29 موعدًا لزكاتك.",
    "今年のこのヒジュラ暦の月は、30日ではなく29日までです。29日をザカート基準日として確定してください。",
  ],
  "This changes a past calculation": [
    "Cela modifie un calcul passé",
    "هذا يغيّر حساب زكاة سابقًا",
    "過去の計算が変わります",
  ],
  "This is more than the account holds. Check the amount and the date.": [
    "Ce montant dépasse ce que contient le compte. Vérifiez le montant et la date.",
    "هذا المبلغ أكبر مما في الحساب. تحقق من المبلغ والتاريخ.",
    "口座の残高を超えています。金額と日付を確認してください。",
  ],
  "This is more than the unpaid bill": [
    "Ce montant dépasse le relevé impayé",
    "هذا المبلغ أكبر من الفاتورة غير المسددة",
    "未払いの請求額を超えています",
  ],
  "In this month": ["Ce mois-ci", "هذا الشهر", "この月"],
  "This payment or refund is more than “{1}” owed.": [
    "Ce paiement ou ce remboursement dépasse ce qui était dû sur « {1} ».",
    "هذا السداد أو الاسترداد أكبر من المستحق على «{1}».",
    "この支払いまたは返金は、「{1}」の未払い額を超えています。",
  ],
  "Reminder time": ["Heure du rappel", "وقت التذكير", "通知時刻"],
  "Time to review your zakat": [
    "Il est temps de faire le point sur votre zakat",
    "حان وقت مراجعة زكاتك",
    "ザカートを確認する時期です",
  ],
  "To the nearest unit": ["À l’unité la plus proche", "إلى أقرب وحدة", "四捨五入"],
  "Today": ["Aujourd’hui", "اليوم", "今日"],
  "Totals are shown in this currency. The time zone decides when each day begins.": [
    "Les totaux sont affichés dans cette devise. Le fuseau horaire détermine le moment où chaque jour commence.",
    "تُعرض المجاميع بهذه العملة. والمنطقة الزمنية تحدّد متى يبدأ كل يوم.",
    "合計はこの通貨で表示されます。タイムゾーンによって、1日の始まりの時刻が決まります。",
  ],
  "Try again": ["Réessayer", "إعادة المحاولة", "もう一度試す"],
  "Umm al-Qura": ["Umm al-Qura", "أم القرى", "ウンム・アル＝クラー暦"],
  "Unknown": ["Inconnu", "غير معروف", "不明"],
  "Unknown event type": [
    "Le fichier utilise un type d’opération que Mizan ne connaît pas. Comparez-le aux fichiers d’exemple.",
    "في الملف نوع قيد لا يعرفه ميزان. قارنه بالملفات النموذجية.",
    "ファイルに、Mizanが対応していない記録の種類があります。サンプルファイルと見比べてください。",
  ],
  "Unknown version": [
    "Ce journal a été créé par une version plus récente de Mizan. Mettez d’abord l’application à jour.",
    "أُنشئ هذا السجل بإصدار أحدث من ميزان. حدّث التطبيق أولًا.",
    "この記録は、新しいバージョンのMizanで作成されています。先にアプリを更新してください。",
  ],
  "Unlock Mizan": ["Déverrouiller Mizan", "فتح قفل ميزان", "Mizanのロックを解除"],
  "Use 100 unless you share this account with someone.": [
    "Indiquez 100, sauf si vous partagez ce compte avec quelqu’un.",
    "أدخل 100 ما لم تكن تشارك غيرك في هذا الحساب.",
    "誰かと共有している口座でなければ、100にしてください。",
  ],
  "Use YYYY-MM-DD, 1940–2075": [
    "Choisissez une date comprise entre 1940 et 2075.",
    "اختر تاريخًا بين عامي 1940 و2075.",
    "1940年から2075年までの日付を選んでください。",
  ],
  "Use a card file or record linked entries in Wealth": [
    "Les virements et les opérations de carte ne peuvent pas provenir d’un fichier bancaire. Ajoutez-les plutôt dans Mizan.",
    "لا يمكن استيراد التحويلات وقيود البطاقات من ملف بنكي. أضفها في ميزان مباشرة.",
    "振替とカードの記録は、銀行のファイルからは読み込めません。Mizanで直接追加してください。",
  ],
  "Use at least 12 characters": [
    "Utilisez au moins 12 caractères",
    "استخدم 12 حرفًا على الأقل",
    "12文字以上で入力してください",
  ],
  "Use savings from": ["Épargne à utiliser", "السحب من مدخرات", "使う貯蓄"],
  "Used when the file does not name an account.": [
    "Utilisé lorsque le fichier n’indique pas de compte.",
    "يُستخدم إذا لم يذكر الملف اسم حساب.",
    "ファイルに口座名がない場合に使います。",
  ],
  "Value of 1 {0} in {1} that day": [
    "Valeur de 1 {0} en {1} ce jour-là",
    "قيمة 1 {0} بعملة {1} في ذلك اليوم",
    "その日の1 {0}の{1}換算額",
  ],
  "Version {0}": ["Version {0}", "الإصدار {0}", "バージョン {0}"],
  "Weight in grams": ["Poids en grammes", "الوزن بالغرام", "重量（グラム）"],
  "What the account held when you started tracking it.": [
    "Ce que le compte contenait quand vous avez commencé à le suivre.",
    "ما كان في الحساب حين بدأت متابعته.",
    "記録を始めた時点の口座残高です。",
  ],
  "What the file contains": ["Contenu du fichier", "محتوى الملف", "ファイルの内容"],
  "When off, debts are deducted only on the zakat date.": [
    "Si l’option est désactivée, les dettes ne sont déduites qu’à la date de zakat.",
    "عند إيقاف هذا الخيار، تُخصم الديون في موعد الزكاة فقط.",
    "オフにすると、負債はザカート基準日にだけ差し引きます。",
  ],
  "When you spend, this decides which savings are used up first.": [
    "Lorsque vous dépensez, ce réglage détermine quelle épargne est utilisée en premier.",
    "عند الإنفاق، يحدّد هذا أي المدخرات يُنفَق منها أولًا.",
    "支出があったとき、どの貯蓄から先に使ったものとして扱うかを決めます。",
  ],
  "Where this price comes from": [
    "Origine de ce cours",
    "مصدر هذا السعر",
    "この価格の出所",
  ],
  "Which bill": ["Quel relevé", "أي فاتورة", "対象の請求"],
  "Which savings a purchase uses up first, how prices are chosen and how amounts are rounded are practical conventions of this app, not religious rules. You can change them under Calculation rules.": [
    "L’épargne qu’un achat utilise en premier, le choix des cours et l’arrondi des montants sont des conventions pratiques de cette application, pas des règles religieuses. Vous pouvez les modifier dans « Règles de calcul ».",
    "أي المدخرات يُنفَق منها أولًا عند الشراء، وكيف تُختار الأسعار، وكيف تُقرَّب المبالغ: هذه كلها اصطلاحات عملية في هذا التطبيق، لا أحكام شرعية. يمكنك تغييرها من «قواعد حساب الزكاة».",
    "買い物でどの貯蓄から先に使ったものとするか、価格をどう選ぶか、金額をどう端数処理するかは、このアプリの実務上の取り決めであり、宗教上の規定ではありません。「計算ルール」で変更できます。",
  ],
  "Whichever is lower, gold or silver": [
    "Le plus bas des deux, or ou argent",
    "الأدنى من الذهب والفضة",
    "金と銀のうち低いほう",
  ],
  "Write amounts with a dot for decimals, such as 1234.50": [
    "Écrivez les montants avec un point pour les décimales, par exemple 1234.50",
    "اكتب المبالغ بنقطة للكسور العشرية، مثل 1234.50",
    "金額の小数点にはピリオドを使ってください（例：1234.50）",
  ],
  "Year": ["Année", "السنة", "年"],
  "Year restarted": ["Année recommencée", "بداية حول جديد", "1年の数え直し"],
  "You already pay on the same Hijri date each year.": [
    "Vous payez déjà chaque année à la même date hégirienne.",
    "اعتدتَ دفع زكاتك في التاريخ الهجري نفسه كل عام.",
    "すでに毎年、同じヒジュラ暦の日付に支払っています。",
  ],
  "You are {0} above the nisab. Spending more than that would put you below it.": [
    "Vous êtes à {0} au-dessus du nisab. Dépenser davantage vous ferait passer en dessous.",
    "مالك يزيد على النصاب بمقدار {0}. وإذا أنفقت أكثر من ذلك نزلت دونه.",
    "ニサーブを{0}上回っています。これより多く使うと、ニサーブを下回ります。",
  ],
  "You can round up by {0} if you wish.": [
    "Vous pouvez arrondir en ajoutant {0} si vous le souhaitez.",
    "يمكنك إن شئت تقريب المبلغ إلى الأعلى بزيادة {0}.",
    "ご希望であれば、{0}を足して切り上げることもできます。",
  ],
  "You confirmed the 29th": [
    "Vous avez confirmé le 29",
    "أكّدتَ يوم 29",
    "29日を基準日として確定しました",
  ],
  "You kept your zakat date": [
    "Vous avez conservé votre date de zakat",
    "أبقيتَ موعد زكاتك",
    "ザカート基準日を変えませんでした",
  ],
  "You paid towards zakat worked out as {0}, but your journal no longer gives an amount for that date.": [
    "Vous avez payé pour une zakat calculée à {0}, mais votre journal ne donne plus de montant pour cette date.",
    "دفعتَ من زكاة مستحقة قدرها {0}، لكن سجلّك لم يعد يُظهر مبلغًا لذلك الموعد.",
    "{0}の計算結果に対して支払い済みですが、現在の記録ではその日付の金額を求められなくなっています。",
  ],
  "You paid towards zakat worked out as {0}. Your journal now gives {1} for that date.": [
    "Vous avez payé pour une zakat calculée à {0}. Votre journal donne désormais {1} pour cette date.",
    "دفعتَ من زكاة مستحقة قدرها {0}. وسجلّك يُظهر الآن {1} لذلك الموعد.",
    "{0}の計算結果に対して支払い済みです。現在の記録では、その日付の金額は{1}になります。",
  ],
  "You restarted your year": [
    "Vous avez recommencé votre année",
    "بدأتَ حولًا جديدًا",
    "1年を数え直しました",
  ],
  "You typed new balances. Tap Save to record them, or clear them first.": [
    "Vous avez saisi de nouveaux soldes. Touchez « Enregistrer » pour les conserver, ou effacez-les d’abord.",
    "أدخلتَ أرصدة جديدة. اضغط «حفظ» لتسجيلها، أو امسحها أولًا.",
    "新しい残高が入力されています。「保存」をタップして記録するか、先に入力を消してください。",
  ],
  "You were not sure of your zakat date. Confirm it under Calculation rules.": [
    "Votre date de zakat était incertaine. Confirmez-la dans « Règles de calcul ».",
    "لم تكن متأكدًا من موعد زكاتك. أكّده من «قواعد حساب الزكاة».",
    "ザカート基準日が確かではないと設定されています。「計算ルール」で確定してください。",
  ],
  "Your entries are encrypted with a key kept in this phone’s secure storage. Nobody else, including the developer, can read them.": [
    "Ce que vous saisissez est chiffré avec une clé conservée dans l’espace de stockage sécurisé de ce téléphone. Personne d’autre, pas même le développeur, ne peut le lire.",
    "قيودك مشفرة بمفتاح محفوظ في التخزين الآمن لهذا الهاتف. ولا يستطيع أحد غيرك قراءتها، ولا حتى المطوّر.",
    "記録は、この端末の安全な保管領域にある鍵で暗号化されます。開発者を含め、あなた以外は誰も読むことができません。",
  ],
  "Your journal is encrypted and stays on this phone. Save an encrypted backup before you change or reset your phone.": [
    "Votre journal est chiffré et reste sur ce téléphone. Enregistrez une sauvegarde chiffrée avant de changer de téléphone ou de le réinitialiser.",
    "سجلّك مشفر ويبقى على هذا الهاتف. احفظ نسخة احتياطية مشفرة قبل تغيير هاتفك أو إعادة ضبطه.",
    "記録は暗号化され、この端末にのみ保存されます。機種変更や端末の初期化の前に、暗号化バックアップを保存してください。",
  ],
  "Your savings are below the nisab on the zakat date you entered.": [
    "Votre épargne est sous le nisab à la date de zakat que vous avez saisie.",
    "مدخراتك دون النصاب في موعد الزكاة الذي أدخلته.",
    "入力したザカート基準日の時点で、貯蓄がニサーブを下回っています。",
  ],
  "Your share %": ["Votre part (%)", "حصتك %", "あなたの持分（%）"],
  "Your share must be between 0 and 100": [
    "Votre part doit être comprise entre 0 et 100",
    "يجب أن تكون حصتك بين 0 و100",
    "持分は0から100の間で入力してください",
  ],
  "Your share {0}%": ["Votre part : {0} %", "حصتك {0}%", "持分 {0}%"],
  "Your year started when you reached the nisab": [
    "Votre année a commencé lorsque vous avez atteint le nisab",
    "بدأ حولك حين بلغ مالك النصاب",
    "ニサーブに達して1年が始まった日",
  ],
  "Your year starts today. Earlier years are not calculated.": [
    "Votre année commence aujourd’hui. Les années précédentes ne sont pas calculées.",
    "يبدأ حولك اليوم. ولا تُحسب السنوات السابقة.",
    "今日から1年を数え始めます。それ以前の年は計算しません。",
  ],
  "Your zakat date": ["Votre date de zakat", "موعد زكاتك", "ザカート基準日"],
  "Your zakat date is earlier than your first entry. Earlier years are not worked out.": [
    "Votre date de zakat est antérieure à votre première opération. Les années précédentes ne sont pas calculées.",
    "موعد زكاتك أسبق من أول قيد لك. ولا تُحسب السنوات السابقة.",
    "ザカート基準日が最初の記録より前です。それ以前の年は計算されません。",
  ],
  "Your zakat date stays as it is. Use this when you stayed above the nisab on {0}.": [
    "Votre date de zakat reste inchangée. Choisissez cette option si votre patrimoine est resté au-dessus du nisab le {0}.",
    "يبقى موعد زكاتك كما هو. اختر هذا إذا بقي مالك فوق النصاب في {0}.",
    "ザカート基準日はそのままです。{0}にニサーブを下回っていなかった場合に選んでください。",
  ],
  "Your zakat year starts again on {0}. The next zakat date moves a full lunar year later.": [
    "Votre année de zakat recommence le {0}. La prochaine date de zakat tombera une année lunaire complète plus tard.",
    "يبدأ حولك من جديد في {0}. ويصبح موعد الزكاة القادم بعد سنة قمرية كاملة من ذلك اليوم.",
    "ザカートの1年を{0}から数え直します。次回のザカート基準日は、その日から太陰暦で丸1年後に移ります。",
  ],
  "Zakat al-mal · زكاة المال": [
    "Zakat al-mal · زكاة المال",
    "زكاة المال",
    "財産のザカート · زكاة المال",
  ],
  "Zakat date where you live": [
    "Date de zakat là où vous vivez",
    "موعد الزكاة في بلدك",
    "お住まいの地域のザカート基準日",
  ],
  "Zakat date {0}": ["Date de zakat : {0}", "موعد الزكاة: {0}", "ザカート基準日 {0}"],
  "Zakat due": ["Zakat due", "الزكاة المستحقة", "支払うべきザカート"],
  "Zakat due {0}": ["Zakat due le {0}", "الزكاة المستحقة في {0}", "{0}分のザカート"],
  "Zakat falls on the same Hijri day each year. A payment never moves this date.": [
    "La zakat tombe chaque année le même jour du calendrier hégirien. Un paiement ne déplace jamais cette date.",
    "تحلّ الزكاة في اليوم الهجري نفسه كل عام. والدفع لا يغيّر هذا الموعد أبدًا.",
    "ザカートの基準日は、毎年同じヒジュラ暦の日付です。支払いをしても、この日付は変わりません。",
  ],
  "Zakat paid": ["Zakat payée", "الزكاة المدفوعة", "支払ったザカート"],
  "Zakat payments": ["Paiements de zakat", "دفعات الزكاة", "ザカートの支払い"],
  "Zakat rate %": ["Taux de zakat (%)", "نسبة الزكاة %", "ザカート率（%）"],
  "Zakat reminders": ["Rappels de zakat", "تذكيرات الزكاة", "ザカートのリマインダー"],
  "{0} amounts have at most {1} decimal places.": [
    "Nombre maximal de décimales pour les montants en {0} : {1}.",
    "الحد الأقصى للخانات العشرية في مبالغ {0} هو {1}.",
    "{0}の金額は、小数点以下{1}桁までです。",
  ],
  "“{0}” did not hold enough for this entry. Check the amount and the date.": [
    "« {0} » ne contenait pas assez pour cette opération. Vérifiez le montant et la date.",
    "لم يكن في «{0}» ما يكفي لهذا القيد. تحقق من المبلغ والتاريخ.",
    "「{0}」の残高が、この記録に対して足りません。金額と日付を確認してください。",
  ],
  "“{0}” differs from your entries by {1}. Add a note to the balance, or record what changed.": [
    "Le solde de « {0} » diffère de vos opérations de {1}. Ajoutez une note au solde ou enregistrez ce qui a changé.",
    "رصيد «{0}» يختلف عن قيودك بمقدار {1}. أضف ملاحظة إلى الرصيد، أو سجّل ما تغيّر.",
    "「{0}」の残高が、記録と{1}ずれています。残高にメモを付けるか、変わった内容を記録してください。",
  ],
  "“{0}” has no entries yet. Add what it held when you started.": [
    "« {0} » ne contient encore aucune opération. Ajoutez ce que le compte contenait au départ.",
    "لا قيود في «{0}» بعد. أضف ما كان فيه حين بدأت.",
    "「{0}」にはまだ記録がありません。記録を始めた時点の残高を追加してください。",
  ],
  "Maliki": ["Malikite", "المالكي", "マーリク派"],
  "Hanafi": ["Hanafite", "الحنفي", "ハナフィー派"],
  "Shafi‘i": ["Chaféite", "الشافعي", "シャーフィイー派"],
  "Hanbali": ["Hanbalite", "الحنبلي", "ハンバル派"],
  "All": ["Tout", "الكل", "すべて"],
  "Now": ["Actuellement", "الآن", "現在"],
  "After this change": ["Après cette modification", "بعد هذا التغيير", "変更後"],
  "Demo": ["Démo", "تجريبي", "デモ"],
  "customised": ["personnalisé", "مخصّص", "カスタマイズ済み"],
  "Archived": ["Archivé", "مؤرشف", "アーカイブ済み"],
  "Account": ["Compte", "حساب", "口座"],
  "Entry": ["Opération", "قيد", "記録"],
  "Check-in": ["Point mensuel", "المراجعة الشهرية", "月次確認"],
  "Linked": ["Lié à une dépense", "مرتبط بمصروف", "支出と紐づけ"],
  "{0} day": ["{0} jour", "{0} يوم", "{0}日"],
  "{0} days": ["{0} jours", "{0} يوم", "{0}日"],
  "{0} days before": ["{0} jours avant", "قبل {0} يوم", "{0}日前"],
  "{0} items need review": [
    "{0} points à vérifier",
    "بنود تحتاج إلى مراجعة: {0}",
    "要確認{0}件",
  ],
  "{0} accounts · {1} entries": [
    "{0} comptes · {1} opérations",
    "الحسابات: {0} · القيود: {1}",
    "口座{0}件 · 記録{1}件",
  ],
  "{0} entries · {1} prices": [
    "{0} opérations · {1} cours",
    "القيود: {0} · الأسعار: {1}",
    "記録{0}件 · 価格{1}件",
  ],
  "{0} of 12 lunar months": [
    "{0} mois lunaires sur 12",
    "{0} من 12 شهرًا قمريًا",
    "太陰暦12か月のうち{0}か月",
  ],
  "Counted on this date": [
    "Compté à cette date",
    "محتسب في هذا الموعد",
    "この基準日に計算",
  ],
  "Not yet held for a year": [
    "Pas encore détenu depuis un an",
    "لم يحُل عليه الحول بعد",
    "保有1年未満",
  ],
  "{0} set aside for debts": [
    "{0} réservés pour les dettes",
    "{0} مخصص للديون",
    "負債分として{0}を確保",
  ],
  "{0} counts towards this zakat. {1} stays unassigned.": [
    "{0} affectés à cette zakat. {1} restent à affecter.",
    "يُحتسب {0} من هذه الزكاة. ويبقى {1} دون تخصيص.",
    "{0}をこのザカートに充当します。{1}は未割り当てのままです。",
  ],
  "rate {0}": ["taux {0}", "سعر الصرف {0}", "レート {0}"],
  "{0} · 1 g": ["{0} · 1 g", "{0} · 1 غرام", "{0} · 1 g"],
  "{0} → {1}": ["{0} → {1}", "{0} ← {1}", "{0} → {1}"],
  "2.5 for a lunar year.": [
    "2,5 pour une année lunaire.",
    "2.5 للسنة القمرية.",
    "太陰暦の1年には2.5を使います。",
  ],
  "999.9 for fine bars, 916 for 22 carat, 750 for 18 carat.": [
    "999,9 pour les lingots d’or fin, 916 pour le 22 carats, 750 pour le 18 carats.",
    "999.9 للسبائك النقية، 916 لعيار 22، 750 لعيار 18.",
    "純金の延べ板は999.9、22金は916、18金は750です。",
  ],
  "ECB · EUR reference": [
    "BCE · taux de référence de l’euro",
    "البنك المركزي الأوروبي · سعر مرجعي لليورو",
    "ECB · ユーロ参考レート",
  ],
  "Nothing recorded yet.": [
    "Rien d’enregistré pour l’instant.",
    "لا شيء مسجَّل بعد.",
    "まだ記録はありません。",
  ],
  "Undo": ["Opération retirée", "إزالة قيد", "記録の削除"],
  "Allocate": ["Paiement affecté", "تخصيص دفعة", "支払いの充当"],
  "Confirm": ["Point mensuel confirmé", "تأكيد المراجعة الشهرية", "月次確認の完了"],
  "Decision": ["Décision sur l’année", "قرار بشأن الحول", "1年の扱いの決定"],
  "Crossing": ["Décision sur l’année", "قرار بشأن الحول", "1年の扱いの決定"],
  "Local date": ["Date de zakat locale", "موعد الزكاة المحلي", "現地のザカート基準日"],
  "Day 29": ["29e jour confirmé", "تأكيد يوم 29", "29日の確認"],
  "Quote": ["Cours ajouté", "إضافة سعر", "価格の追加"],
  "Setup draft": ["Configuration en cours", "إعداد غير مكتمل", "設定の途中"],
  "Record payment": ["Paiement enregistré", "تسجيل دفعة", "支払いの記録"],
  "Setup": ["Configuration", "الإعداد", "初期設定"],
  "Rules": ["Règles", "القواعد", "ルール"],
  "Reminders": ["Rappels", "التذكيرات", "リマインダー"],
  "Language": ["Langue", "اللغة", "言語"],
  "Restore": ["Restauration", "استعادة", "復元"],
  "Import": ["Importation", "استيراد", "読み込み"],
};

/// Clearer English for values that are stored as short codes.
const plain = <String, String>{
  'Device lock': 'App lock',
  'External': 'Outside Mizan',
  'Unallocated': 'Decide later',
  'Delete profile': 'Delete my journal',
  // Audit log
  'Undo': 'Entry removed',
  'Allocate': 'Payment assigned',
  'Confirm': 'Check-in confirmed',
  'Decision': 'Year decision',
  'Crossing': 'Year decision',
  'Local date': 'Local zakat date',
  'Day 29': 'The 29th confirmed',
  'Quote': 'Price added',
  'Setup draft': 'Setup in progress',
  'Record payment': 'Payment recorded',
  // Entry types
  'Settlement': 'Bill payment',
  'Card charge': 'Card purchase',
  'Unbilled total': 'Card spending not billed yet',
  'External cover': 'Other assets that cover a debt',
  'Dispose interest': 'Interest given away',
  'Exclusion': 'Money that is not mine',
  'Adjustment': 'Correction',
  'Balance check': 'Balance update',
  // Account types
  'Liability': 'Loan or other debt',
  'Other': 'Something else',
  // Prices
  'Manual': 'Entered by hand',
  'Fictional': 'Example price',
  'CSV': 'Imported file',
  'ECB': 'European Central Bank',
  'Spot': 'Market price',
  'Japan retail · tax included': 'Japan retail price, tax included',
  // Spending order
  'Newest first': 'Newest savings first',
  'Oldest first': 'Oldest savings first',
  'Proportional': 'Spread across all savings',
  // Chart ranges
  '1M': '1 month',
  '6M': '6 months',
  '1Y': '1 year',
  'All': 'All',
  // Messages raised as short codes
  'Reopen and try again':
      'Something else was being saved. Close this page and try again.',
  'Reopen the profile':
      'Your journal changed in the meantime. Close Mizan and open it again.',
  'Missing device key':
      'The key for your journal is not on this phone. Restart Mizan.',
  'Check amount and date':
      'Check the amount and the date. A payment cannot be in the future.',
  'Review allocation':
      'This is more than what is left to pay for that zakat date.',
  'Check payment account and date':
      'That account did not hold enough on this date.',
  'Invalid backup or password':
      'This is not a Mizan backup, or the password is wrong.',
  'Unknown version':
      'This journal was made by a newer version of Mizan. Update the app first.',
  'Check date columns':
      'A date in the file could not be read. Write dates as YYYY-MM-DD.',
  'Check the columns and format':
      'The file does not have the expected columns. Compare it with the example files.',
  'Check the currency column':
      'A currency in the file is not a three-letter code such as EUR.',
  'Price must be positive': 'A price must be above zero.',
  'Unknown event type':
      'The file uses an entry type that Mizan does not know. Compare it with the example files.',
  'Enter a decimal number': 'Enter a number, such as 1250.50',
  'Use YYYY-MM-DD, 1940–2075': 'Choose a date between 1940 and 2075.',
  'Invalid Hijri date':
      'That Hijri date does not exist. Check the day and the year.',
  'Review negative closing balance before import':
      'The file shows a negative balance. Check it before you import.',
  'Use a card file or record linked entries in Wealth':
      'Transfers and card entries cannot come from a bank file. Add them in Mizan instead.',
};

/// Engine and validation messages, matched to a translatable sentence.
///
/// The first match wins. Each captured group fills {0}, {1}… in order, after
/// being translated itself when it is a known word such as "Gold".
final issues = <(RegExp, String)>[
  (
    RegExp(r'^Authority / ([A-Z]{3})$'),
    'Add the published nisab amount in {0} for this date.',
  ),
  (
    RegExp(r'^(\S+) / ([A-Z]{3})$'),
    'There is no price for {0} in {1} on this date. Add one.',
  ),
  (
    RegExp(r'^Authority · stale since (\S+)$'),
    'The published nisab amount is from {0}. Add a newer one.',
  ),
  (
    RegExp(r'^(\S+) · stale since (\S+)$'),
    'The price of {0} is from {1}. Add a newer one.',
  ),
  (
    RegExp(r'^Opening balance · (.*)$'),
    '“{0}” has no entries yet. Add what it held when you started.',
  ),
  (
    RegExp(r'^Missing monthly balance · (.*)$'),
    'No balance is recorded for “{0}” this month.',
  ),
  (
    RegExp(r'^Missing card period · (.*)$'),
    'No bill or spending is recorded for “{0}” this month.',
  ),
  (
    RegExp(r'^Unreported spending · (.*)$'),
    'Enter this month’s spending on “{0}”, or zero if there was none.',
  ),
  (
    RegExp(r'^Purchase dates unknown through (\S+)$'),
    'The purchases on the bill ending {0} have no dates. A monthly check-in that covers them settles this.',
  ),
  (
    RegExp(r'^Insufficient eligible funds · (.*)$'),
    '“{0}” did not hold enough for this entry. Check the amount and the date.',
  ),
  (
    RegExp(r'^Unmatched (\S+) · (.*)$'),
    'This payment or refund is more than “{1}” owed.',
  ),
  (
    RegExp(r'^Statement mismatch · (.*)$'),
    'The bill total for “{0}” does not match the purchases listed for it.',
  ),
  (
    RegExp(r'^Check excluded balance$'),
    'More interest was given away than was recorded as received.',
  ),
  (
    RegExp(r'^Reconcile (.*) · (.*)$'),
    '“{0}” differs from your entries by {1}. Add a note to the balance, or record what changed.',
  ),
  (
    RegExp(r'^Approximate snapshot · verify ownership for (.*)$'),
    'Only the balance of “{0}” is known here, not when the money arrived. A monthly check-in confirms it.',
  ),
  (
    RegExp(r'^Closing balance mismatch · (.*)$'),
    'The balance in the file for “{0}” does not match its entries.',
  ),
  (
    RegExp(r'^Confirm starting date$'),
    'You were not sure of your zakat date. Confirm it under Calculation rules.',
  ),
  (
    RegExp(r'^Confirm day 29 in place of 30$'),
    'This Hijri month has 29 days this year, not 30. Confirm the 29th as your zakat date.',
  ),
  (
    RegExp(r'^Known anniversary predates recorded balances$'),
    'Your zakat date is earlier than your first entry. Earlier years are not worked out.',
  ),
  (
    RegExp(r'^Locked anniversary conflicts with nisab$'),
    'Your savings are below the nisab on the zakat date you entered.',
  ),
  (
    RegExp(r'^Calendar transition needs review$'),
    'The calendar adjustment moved a zakat date into the past. Check your dates.',
  ),
  (
    RegExp(r'^Anniversary needs a verified valuation$'),
    'A price is missing for this zakat date. Add it to work out the amount.',
  ),
  (
    RegExp(r'^Possible interruption · price change · (.*)$'),
    'A price change put your savings below the nisab ({0}).',
  ),
  (
    RegExp(r'^Possible interruption · (.*) · (.*)$'),
    'A debt put your savings below the nisab ({1}).',
  ),
  (
    RegExp(r'^Review moved savings · (\S+) → (\S+)$'),
    'A change would move the zakat date from {0} to {1}. The calculation you paid towards is kept.',
  ),
  (
    RegExp(r'^(\S+ \S+) → review ?$'),
    'You paid towards zakat worked out as {0}, but your journal no longer gives an amount for that date.',
  ),
  (
    RegExp(r'^(\S+ \S+) → (\S+ \S+)$'),
    'You paid towards zakat worked out as {0}. Your journal now gives {1} for that date.',
  ),
  (
    RegExp(r'^(\S+) allows (\d) decimal places$'),
    '{0} amounts have at most {1} decimal places.',
  ),
];
