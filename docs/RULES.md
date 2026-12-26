# Personal cash rules v1

Mizan gives a personal estimate, not a religious ruling. It is not certified or endorsed by any authority. The four school presets are simplified: each one reduces a school to a handful of settings. The presets, translations and examples have **not been reviewed by a scholar**, and a review is recommended before relying on them. Ask a scholar you trust about your own case.

The reference numbers below are the numbered rows of the [source register in the brief](Mizan-App-Brief.md#13-evidence-and-reference-register). They identify the intended basis for review. No source certifies Mizan.

| Rule and version | Implementation | Review references | Tests |
| --- | --- | --- | --- |
| cash.v1 | The default nisab is the value of 85 g of pure gold. Options: 595 g of silver, the lower of the two, a published amount, or other weights. At equality the whole eligible portion qualifies after a lunar year. Default rate 0.025 | 1, 6 | T01, T02, T21 |
| maliki-personal-v1 | Each addition has its own zakat date. The nisab must hold all year. A debt is deducted unless other assets cover it. Nisab 85 g of gold | 2, 3, 6, 7, 8 | T03, T07, T11 |
| hanafi-personal-v1 | One zakat date for everything. The nisab is checked at the start and end of the year, with a check for spending everything. The full recorded debt is deducted. Nisab measured in silver, 612.36 g. The gold weight is 87.48 g | 3, 5, 6 | T03, T07 |
| shafii-personal-v1 | Each addition has its own zakat date. The nisab must hold all year. No debt is deducted. Nisab 85 g of gold | 3, 6, 7 | T11 |
| hanbali-personal-v1 | Each addition has its own zakat date. The nisab must hold all year. The full recorded debt is deducted. Nisab 85 g of gold | 4, 6, 7, 8 | T03, T11 |
| custom-personal-v1 | User selection, including itemised bills. No claim of religious authority | User configuration | T12, T22 |
| renewal.v1 | Surviving funds renew on their Hijri boundary even when payment is late | 9, 10, 13 | T04–06, T19 |
| exclusion.v1 | Interest remains excluded only while held | 11 | T16 |
| valuation.v1 | Dated units of base per source. The newest price on or before the date is used, with an explicit retail basis for metals | 12 | T08, T13–15 |

The IDs in the first column are labels for this document. The journal stores a rule set as a school name with version 1. The presets are defined in `Rules.preset` in [models.dart](../lib/domain/models.dart). Choosing a preset resets every fine-tuning setting to its default: rate 2.5%, newest savings first, rounding to the nearest unit, prices valid for 4 days, debts counted all year, and "ask me" when a price change or a debt puts the user below the nisab. It keeps the currency, time zone, calendar adjustment and starting point.

## The nisab

85 g of gold is the app's default (reference 1). Many councils advise the lower of gold and 595 g of silver for cash (reference 6). Hanafi texts give 87.48 g of gold and 612.36 g of silver, and the Hanafi preset measures in silver. During setup the user can pick gold, silver or the lower of the two for any school. The nisab is a threshold. It is never subtracted as an allowance.

## Debts

- **Deducted unless other assets cover it** (Maliki preset). For each card or loan the user can record other assets, held outside Mizan, that cover it. Only the uncovered part is deducted. The software cannot verify that such an asset exists or is not pledged twice.
- **Deducted** (Hanafi and Hanbali presets). Whatever debt is recorded is deducted in full. For this reason the account form asks the user to record, for a long-term loan, only the payments that fall due within the next lunar year.
- **Not deducted** (Shafi‘i preset).
- **Only the bills you select** (custom).

A deduction is applied once. It is reserved against savings, first in the account the card is paid from, then in the others.

## Conventions of this app, not religious rules

These choices are bookkeeping. The sources do not settle them, and Mizan does not present them as rulings of any school:

- **Spending order.** Which savings a purchase uses up first: newest first by default, or oldest first, or spread across all.
- **Price selection.** The newest price on or before the date wins. On the same date a price typed by hand beats a fetched one. A later price never applies to an earlier day.
- **Price age.** A price older than the "days a price stays valid" setting, 4 by default, counts as out of date. See below for where that matters.
- **Rounding.** Once per receipt, in the main currency, to its smallest unit: half up by default, or always up. Rounding up to a whole amount is only suggested.
- **A mid-year debt as an interruption of the year.** With the Maliki and Hanbali presets the nisab must hold all year after debts. A new debt can therefore put the user below it. Scholars disagree on whether a debt that arises during the year interrupts it (reference 8). Mizan could not verify its handling against a source for either school. By default it asks, as described below. Treat the outcome as an app convention.
- **A price-only fall below the nisab.** Handled the same way: by default Mizan asks.
- **Day order.** Entries are ordered by civil day, then by the order they were recorded. A zakat payment made on a zakat date is applied after that date's receipt.

## The zakat year

A year starts on the first day the wealth counted for zakat reaches the nisab at a current price. If the user chose to start tracking today, earlier days are not considered. If the user entered a zakat date, the year is tied to that date instead. Each zakat date is the same Hijri day and month in the next Hijri year. A payment never moves it.

**A zakat date the user entered that is still ahead.** Savings already held, meaning opening balances and balance checks, are due on that date. Money earned after setup follows its own year when "each addition has its own zakat date" is on. With one zakat date for everything, all of it shares the entered date.

**Below the nisab during the year.** When the nisab must hold all year:

- If ordinary spending caused the fall, the year restarts. It starts again when the nisab is regained.
- If only a price change or a debt entry caused it, Mizan asks by default. The user chooses **Restart my year** or **Keep my zakat date**. Until then the item stays under Needs review, and no receipt is produced for that day or later. The rule "restart the year" can be chosen instead of being asked.
- A zakat payment from a tracked account that takes the wealth below the nisab also restarts the year.

When the nisab is checked only at the start and end, a fall during the year changes nothing.

In both modes, spending everything restarts the year.

**Below the nisab on a zakat date.** Nothing is due for that date. In start-and-end mode the year simply restarts, with no question. In all-year mode with the user's "keep my date" decision, the year continues and later years are assessed again.

**Decisions can be removed.** Restart and keep decisions, check-ins and local dates are listed on the "Why this date?" page and can be removed there. The journal is then worked out again.

## Receipts

On a zakat date Mizan produces a receipt: the portion that completed a year, the rate, the rounded amount and the prices used. It needs a current price, wealth at or above the nisab, and no open review item dated that day or earlier.

A receipt is **fixed only once a payment counts towards it**. Until then it is worked out again from the journal each time, so a correction or back-filled history simply takes effect. Once fixed, it keeps its original figures. If the journal later gives a different amount or date for it, Mizan shows the difference for review and asks before saving the change. It does not bill the same savings twice.

## Prices

A missing price is never treated as zero. An old price is different from a missing one:

- An old price is accepted for following the year from day to day.
- A current price is required to start a year, on a zakat date, and for today's figures. A monthly check-in that covers the day also accepts the old price for it.
- Confirming day 29 in place of day 30 settles only the date. It does not accept an old price.

ECB rates are reference rates, saved under the ECB's publication date. Gold and silver prices are typed in or imported. A metal price is used only if its basis, market price or Japan retail with tax, matches the selected one.

## Cards, loans and bills

- A card has monthly bills. Purchases entered one by one and a statement for the same month are reconciled, and a mismatch is flagged. Only a recorded payment clears the bill.
- **Spending not billed yet** is its own line beside the bills. A new figure replaces the previous one. The next statement takes its place, so the spending is not counted twice. Spending recorded after a statement is added to it, not hidden by it.
- A **loan** is a single amount. Entries raise or lower it. At a check-in the user enters the amount still owed and Mizan records the difference.
- A bill payment debits the chosen bank account and reduces the bill together. It can instead be matched to a bank debit that is already recorded, without a second debit.
- A refund reduces the bill. Any extra goes to the account the user names.

## Calendar

Hijri dates follow the Umm al-Qura calendar as tabulated in the `hijri` package, version 3.0.1 (tables after R.H. van Gent). Mizan accepts Hijri years 1359 to 1498 and civil years 1940 to 2075. T06 injects the brief's Japan mapping.

**Dates after 1450 AH, from about mid-2029, are projections.** From 1451 AH on, this table differs by a day in places from other Umm al-Qura implementations, for example ICU's `islamic-umalqura`, and it can differ from official announcements. Before 1420 AH the two also differ often, which matters only for old history. See [verification](VERIFICATION.md#calendar-comparison).

The user has three corrections:

- a calendar adjustment of up to two days either way, applied to every date;
- a local date for a given year, within three days of the calculated one, with a note;
- when the anniversary is day 30 and the month has 29 days that year, Mizan proposes the 29th and asks for confirmation. The original day is kept for later years.

The app uses its own Hijri month names in the four languages, for example "Dhu al-Qi‘dah".

## Other accounting decisions

The whole eligible pool establishes the nisab. A small later addition can share that test while keeping its own date. A transfer or exchange between owned accounts keeps the date of the savings. Bank interest is tracked apart and left out while it is held. Giving it away is not a zakat payment.

A check-in attests a period. It should be made only with supporting evidence. A balance snapshot cannot prove continuous ownership, and Mizan marks it as approximate.

The engine replays entry, price, rule and zakat-date boundaries. Between boundaries the position is constant. Missing or out-of-date inputs are flagged for review as described above. A forecast holds current prices and positions fixed. No forecast is added to arrears. Engine messages are shown as full sentences in the user's language.

## Change log

Version 1 is the first implementation from the brief. No scholarly review or external sign-off has been recorded.

Changed before release 1.0.0, without a version bump because no earlier version was published:

- A receipt is fixed when a payment counts towards it, not when it is first computed.
- An old price no longer blocks the whole year.
- The newest price wins. A typed price no longer overrides every later fetched price.
- The Hanbali preset deducts the full recorded debt. The Hanafi preset measures the nisab in silver with the Hanafi weights.
- Unbilled card spending and loans are modelled as described above.
- Below the nisab on a zakat date no longer blocks later years.

Audit new interpretations, fixtures and translations before changing the version.
