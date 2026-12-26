typedef Json = Map<String, dynamic>;
const schools = ['Maliki', 'Hanafi', 'Shafi‘i', 'Hanbali', 'Custom'];
const debts = ['Uncovered', 'Immediate', 'None', 'Itemised'];
const methods = ['Newest first', 'Oldest first', 'Proportional'];
const metals = ['Gold', 'Silver'];
const accountKinds = [
  'Bank',
  'Cash',
  'E-wallet',
  'Gold',
  'Silver',
  'Card',
  'Liability',
  'Assessed cash',
];
const types = [
  'Opening balance',
  'Income',
  'Bonus',
  'Gift',
  'Expense',
  'Transfer',
  'Exchange',
  'Balance check',
  'Card charge',
  'Card bill',
  'Unbilled total',
  'Settlement',
  'Refund',
  'Interest',
  'Dispose interest',
  'Exclusion',
  'Metal purchase',
  'Metal sale',
  'Adjustment',
  'Zakat payment',
  'External cover',
];

class Rules {
  final String effective;
  final String base;
  final String zone;
  final String country;
  final String school;
  final String calendar;
  final int adjustment;
  final String basis;
  final String grams;
  final String silver;
  final String quoteType;
  final String rate;
  final bool combined;
  final bool continuous;
  final String debt;
  final bool throughout;
  final String order;
  final String rounding;
  final bool offerRoundUp;
  final int fresh;
  final String start;
  final String anchor;
  final bool uncertain;
  final bool custom;
  final int version;
  final String crossing;
  const Rules({
    this.effective = "1900-01-01",
    this.base = "JPY",
    this.zone = "Asia/Tokyo",
    this.country = "JP",
    this.school = "Maliki",
    this.calendar = "Umm al-Qura",
    this.adjustment = 0,
    this.basis = "Gold",
    this.grams = "85",
    this.silver = "595",
    this.quoteType = "Spot",
    this.rate = "0.025",
    this.combined = false,
    this.continuous = true,
    this.debt = "Uncovered",
    this.throughout = true,
    this.order = "Newest first",
    this.rounding = "Half up",
    this.offerRoundUp = true,
    this.fresh = 4,
    this.start = "",
    this.anchor = "",
    this.uncertain = false,
    this.custom = false,
    this.version = 1,
    this.crossing = "Review",
  });
  factory Rules.read(Json j) => Rules(
    effective: j['effective'] ?? "1900-01-01",
    base: j['base'] ?? "JPY",
    zone: j['zone'] ?? "Asia/Tokyo",
    country: j['country'] ?? "JP",
    school: j['school'] ?? "Maliki",
    calendar: j['calendar'] ?? "Umm al-Qura",
    adjustment: j['adjustment'] ?? 0,
    basis: j['basis'] ?? "Gold",
    grams: j['grams'] ?? "85",
    silver: j['silver'] ?? "595",
    quoteType: j['quoteType'] ?? "Spot",
    rate: j['rate'] ?? "0.025",
    combined: j['combined'] ?? false,
    continuous: j['continuous'] ?? true,
    debt: j['debt'] ?? "Uncovered",
    throughout: j['throughout'] ?? true,
    order: j['order'] ?? "Newest first",
    rounding: j['rounding'] ?? "Half up",
    offerRoundUp: j['offerRoundUp'] ?? true,
    fresh: j['fresh'] ?? 4,
    start: j['start'] ?? "",
    anchor: j['anchor'] ?? "",
    uncertain: j['uncertain'] ?? false,
    custom: j['custom'] ?? false,
    version: j['version'] ?? 1,
    crossing: j['crossing'] ?? "Review",
  );
  Json toJson() => {
    'effective': effective,
    'base': base,
    'zone': zone,
    'country': country,
    'school': school,
    'calendar': calendar,
    'adjustment': adjustment,
    'basis': basis,
    'grams': grams,
    'silver': silver,
    'quoteType': quoteType,
    'rate': rate,
    'combined': combined,
    'continuous': continuous,
    'debt': debt,
    'throughout': throughout,
    'order': order,
    'rounding': rounding,
    'offerRoundUp': offerRoundUp,
    'fresh': fresh,
    'start': start,
    'anchor': anchor,
    'uncertain': uncertain,
    'custom': custom,
    'version': version,
    'crossing': crossing,
  };
  Rules edit(Json changes) => Rules.read({...toJson(), ...changes});
  Rules preset(String name) => Rules(
    base: base,
    country: country,
    zone: zone,
    school: name,
    anchor: anchor,
    start: start,
    uncertain: uncertain,
    adjustment: adjustment,
    calendar: calendar,
    effective: effective,
    // Hanafi texts weigh the nisab as 20 mithqal and 200 dirham at 87.48 g
    // and 612.36 g, and most Hanafi fatwa uses silver for cash.
    basis: name == 'Hanafi' ? 'Silver' : 'Gold',
    grams: name == 'Hanafi' ? '87.48' : '85',
    silver: name == 'Hanafi' ? '612.36' : '595',
    combined: name == 'Hanafi',
    continuous: name != 'Hanafi',
    // Only the Maliki rule sets a debt against other assets first.
    debt: switch (name) {
      'Shafi‘i' => 'None',
      'Hanafi' || 'Hanbali' => 'Immediate',
      _ => 'Uncovered',
    },
  );
}

class Account {
  final String id;
  final String name;
  final String unit;
  final String kind;
  final String share;
  final String purity;
  final bool excluded;
  final String archived;
  final String mode;
  final int dueDay;
  final int offset;
  final String payFrom;
  final String statement;
  final String repayment;
  final String interest;
  const Account({
    required this.id,
    required this.name,
    required this.unit,
    this.kind = "Bank",
    this.share = "100",
    this.purity = "1000",
    this.excluded = false,
    this.archived = "",
    this.mode = "Detailed",
    this.dueDay = 27,
    this.offset = 1,
    this.payFrom = "",
    this.statement = "Calendar month",
    this.repayment = "Full",
    this.interest = "None",
  });
  factory Account.read(Json j) => Account(
    id: j['id'],
    name: j['name'],
    unit: j['unit'],
    kind: j['kind'] ?? "Bank",
    share: j['share'] ?? "100",
    purity: j['purity'] ?? "1000",
    excluded: j['excluded'] ?? false,
    archived: j['archived'] ?? "",
    mode: j['mode'] ?? "Detailed",
    dueDay: j['dueDay'] ?? 27,
    offset: j['offset'] ?? 1,
    payFrom: j['payFrom'] ?? "",
    statement: j['statement'] ?? "Calendar month",
    repayment: j['repayment'] ?? "Full",
    interest: j['interest'] ?? "None",
  );
  Json toJson() => {
    'id': id,
    'name': name,
    'unit': unit,
    'kind': kind,
    'share': share,
    'purity': purity,
    'excluded': excluded,
    'archived': archived,
    'mode': mode,
    'dueDay': dueDay,
    'offset': offset,
    'payFrom': payFrom,
    'statement': statement,
    'repayment': repayment,
    'interest': interest,
  };
  Account edit(Json changes) => Account.read({...toJson(), ...changes});
  bool get debt => kind == 'Card' || kind == 'Liability';
  bool get metal => metals.contains(kind);
}

class Entry {
  final String id;
  final String date;
  final String type;
  final String account;
  final String amount;
  final String unit;
  final String to;
  final String received;
  final String fee;
  final String link;
  final String period;
  final String until;
  final String source;
  final String note;
  final String batch;
  final String recorded;
  final String lot;
  final bool deduct;
  final String credit;
  final String expected;
  final String tags;
  const Entry({
    required this.id,
    required this.date,
    required this.type,
    this.account = "",
    this.amount = "0",
    this.unit = "",
    this.to = "",
    this.received = "0",
    this.fee = "0",
    this.link = "",
    this.period = "",
    this.until = "",
    this.source = "Manual",
    this.note = "",
    this.batch = "",
    this.recorded = "",
    this.lot = "",
    this.deduct = true,
    this.credit = "0",
    this.expected = "",
    this.tags = "",
  });
  factory Entry.read(Json j) => Entry(
    id: j['id'],
    date: j['date'],
    type: j['type'],
    account: j['account'] ?? "",
    amount: j['amount'] ?? "0",
    unit: j['unit'] ?? "",
    to: j['to'] ?? "",
    received: j['received'] ?? "0",
    fee: j['fee'] ?? "0",
    link: j['link'] ?? "",
    period: j['period'] ?? "",
    until: j['until'] ?? "",
    source: j['source'] ?? "Manual",
    note: j['note'] ?? "",
    batch: j['batch'] ?? "",
    recorded: j['recorded'] ?? "",
    lot: j['lot'] ?? "",
    deduct: j['deduct'] ?? true,
    credit: j['credit'] ?? "0",
    expected: j['expected'] ?? "",
    tags: j['tags'] ?? "",
  );
  Json toJson() => {
    'id': id,
    'date': date,
    'type': type,
    'account': account,
    'amount': amount,
    'unit': unit,
    'to': to,
    'received': received,
    'fee': fee,
    'link': link,
    'period': period,
    'until': until,
    'source': source,
    'note': note,
    'batch': batch,
    'recorded': recorded,
    'lot': lot,
    'deduct': deduct,
    'credit': credit,
    'expected': expected,
    'tags': tags,
  };
  Entry edit(Json changes) => Entry.read({...toJson(), ...changes});
}

class Quote {
  final String id;
  final String date;
  final String asset;
  final String base;
  final String value;
  final String source;
  final String zone;
  final String kind;
  final bool manual;
  final String batch;
  final String divisor;
  const Quote({
    required this.id,
    required this.date,
    required this.asset,
    required this.base,
    required this.value,
    this.source = "Manual",
    this.zone = "Asia/Tokyo",
    this.kind = "Spot",
    this.manual = true,
    this.batch = "",
    this.divisor = "1",
  });
  factory Quote.read(Json j) => Quote(
    id: j['id'],
    date: j['date'],
    asset: j['asset'],
    base: j['base'],
    value: j['value'],
    source: j['source'] ?? "Manual",
    zone: j['zone'] ?? "Asia/Tokyo",
    kind: j['kind'] ?? "Spot",
    manual: j['manual'] ?? true,
    batch: j['batch'] ?? "",
    divisor: j['divisor'] ?? "1",
  );
  Json toJson() => {
    'id': id,
    'date': date,
    'asset': asset,
    'base': base,
    'value': value,
    'source': source,
    'zone': zone,
    'kind': kind,
    'manual': manual,
    'batch': batch,
    'divisor': divisor,
  };
  Quote edit(Json changes) => Quote.read({...toJson(), ...changes});
}

class Assessment {
  final String id;
  final String date;
  final String base;
  final String portion;
  final String amount;
  final String rate;
  final String detail;
  final String inputs;
  final int revision;
  const Assessment({
    required this.id,
    required this.date,
    required this.base,
    required this.portion,
    required this.amount,
    required this.rate,
    required this.detail,
    required this.inputs,
    this.revision = 1,
  });
  factory Assessment.read(Json j) => Assessment(
    id: j['id'],
    date: j['date'],
    base: j['base'],
    portion: j['portion'],
    amount: j['amount'],
    rate: j['rate'],
    detail: j['detail'],
    inputs: j['inputs'],
    revision: j['revision'] ?? 1,
  );
  Json toJson() => {
    'id': id,
    'date': date,
    'base': base,
    'portion': portion,
    'amount': amount,
    'rate': rate,
    'detail': detail,
    'inputs': inputs,
    'revision': revision,
  };
  Assessment edit(Json changes) => Assessment.read({...toJson(), ...changes});
}

class Profile {
  String lang = 'en';
  bool ready = false,
      masked = true,
      lock = false,
      notifications = false,
      monthly = false;
  int hour = 9;
  List<int> leads = [30, 7, 1, 0];
  List<Rules> versions = [const Rules()];
  List<Account> accounts = [];
  List<Entry> events = [];
  List<Quote> prices = [];
  List<Assessment> locked = [];
  List<String> audit = [];
  Profile();
  Rules get rules => versions.last;
  Rules at(String date) => versions.lastWhere(
    (v) => v.effective.compareTo(date) <= 0,
    orElse: () => versions.first,
  );
  Account account(String id) => accounts.firstWhere((a) => a.id == id);
  Set<String> get undone =>
      events.where((e) => e.type == 'Undo').map((e) => e.link).toSet();
  List<Entry> get active {
    final skip = undone;
    return events
        .where(
          (e) =>
              e.type != 'Undo' &&
              !skip.contains(e.id) &&
              !skip.contains(e.batch),
        )
        .toList();
  }

  List<Quote> get quotes {
    final skip = undone;
    return prices
        .where((e) => !skip.contains(e.id) && !skip.contains(e.batch))
        .toList();
  }

  Json toJson() => {
    'schema': 1,
    'lang': lang,
    'ready': ready,
    'masked': masked,
    'lock': lock,
    'notifications': notifications,
    'monthly': monthly,
    'hour': hour,
    'leads': leads,
    'versions': versions.map((v) => v.toJson()).toList(),
    'accounts': accounts.map((v) => v.toJson()).toList(),
    'events': events.map((v) => v.toJson()).toList(),
    'prices': prices.map((v) => v.toJson()).toList(),
    'locked': locked.map((v) => v.toJson()).toList(),
    'audit': audit,
  };
  Profile.read(Json j) {
    if (j['schema'] != 1) throw const FormatException('Unknown version');
    lang = j['lang'];
    ready = j['ready'];
    masked = j['masked'];
    lock = j['lock'];
    notifications = j['notifications'];
    monthly = j['monthly'];
    hour = j['hour'];
    leads = List<int>.from(j['leads']);
    versions = (j['versions'] as List).cast<Json>().map(Rules.read).toList();
    // An earlier import could add a second account under an ID already in
    // use. The first is the one the owner edited, so that one is kept.
    final seen = <String>{};
    accounts = (j['accounts'] as List)
        .cast<Json>()
        .map(Account.read)
        .where((a) => seen.add(a.id))
        .toList();
    events = (j['events'] as List).cast<Json>().map(Entry.read).toList();
    prices = (j['prices'] as List).cast<Json>().map(Quote.read).toList();
    locked = (j['locked'] as List).cast<Json>().map(Assessment.read).toList();
    audit = List<String>.from(j['audit']);
  }
  Profile copy() => Profile.read(toJson());
}
