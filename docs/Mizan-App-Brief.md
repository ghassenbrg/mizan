# Mizan — Build a personal zakat tracker for iOS and Android

**Implementation brief for Claude Code • Version 1.0**

> **Status at app version 1.0.0.** This is the original brief, kept for reference. It says what was asked for. The app as built is described in [RULES.md](RULES.md), [PRIVACY.md](PRIVACY.md) and [VERIFICATION.md](VERIFICATION.md), and those documents win where they differ from this one. Fact-check corrections have been applied below to the sources, the nisab, the price rule and the calendar. The main differences in the app as built:
>
> - **No scholarly review.** The presets, translations and examples have not been reviewed by a scholar. Mizan gives a personal estimate, not a religious ruling, and is not certified or endorsed by any authority.
> - **First run.** The first screen asks for language, main currency and time zone. There is no country field.
> - **Presets.** Hanafi and Hanbali deduct the full recorded debt. The Hanafi preset measures the nisab in silver with the Hanafi weights.
> - **Receipts.** A receipt is fixed only once a payment counts towards it. Until then it follows the journal.
> - **Prices.** The newest price on or before the date wins. An old price is accepted for following the year from day to day.
> - **Backup.** One file in a simple layout of Mizan's own, built only from standard primitives (PBKDF2-HMAC-SHA256 and AES-256-GCM).
> - **Exports.** PDF is offered in English and French only. CSV is offered in every language.
> - **Imports.** Fixed column mappings, with no editable column mapper.

## 1. Your assignment

Build **Mizan**, a working mobile app for tracking zakat on personal savings over many Hijri years. Read this whole file first. The user wants to open the app and immediately understand **how much may be due, when, why, and what has already been paid**. Let people follow their preferred school of Islamic law, keep the suggested configuration, or edit individual settings later.

Treat this file as the project brief. Inspect the repository and follow its conventions. If it already contains a mobile project, extend it in its existing stack. For an empty repository, create a Flutter app for iPhone and Android using stable Dart, a local SQLite database with migrations, typed repositories, a deterministic calculation engine, and native platform integrations where needed. Prefer a small set of maintained dependencies. Record the versions you actually use.

**Implement the app.** Start with a short plan, then write code, run tests, fix failures, and produce a runnable project. Keep going through the acceptance criteria. Work without paid API credentials. Ask only about blockers that materially affect implementation. If a platform toolchain is unavailable, finish the parts you can, document the exact missing check, and give the commands to run it. Avoid overwriting unrelated changes. Do not publish the app, transmit personal data, or move money.

This is an independent tracker for zakat al-mal. It records payments the person made elsewhere. The app must never give the impression that pressing a button transfers a donation.

### First successful session

A person can skip advanced setup, accept **Maliki** as the starting preset, choose a currency, add their existing savings and an unpaid card bill, and see the calculation even in airplane mode after entering prices manually. If history is incomplete, the app explains the smallest missing fact that could change the result. They can close and reopen it, record a payment later, and see the following year without rebuilding their accounts.

### Priorities

1. Correct, explainable arithmetic and trustworthy dates.
2. Fast recurring use. A monthly check-in should take less than a minute when only balances and one card bill changed.
3. Privacy, reliable offline operation, accessible design and user control.
4. A polished app that feels familiar to people who have never used a finance app.

## 2. Who this is for

Design for ordinary savers worldwide, including someone living in Japan, holding EUR and JPY, receiving a monthly salary and occasional bonuses, and using cards paid in full the next month. Also support someone with only one cash account who wants a single annual review.

Use **fictional examples** throughout the product, demos, screenshots, logs and tests. Start real profiles empty. Never put the owner's personal bank data, balances, name or prior estimates into the repository. Offer an optional, isolated demo profile that can be discarded without affecting real data.

**Release scope** covers cash, bank and e-wallet balances, separately tracked income and gifts, owned investment gold and silver, allowed liabilities, internal transfers, refunds, manual adjustments, payments and reminders. A user can enter a separately assessed eligible cash value with an explanatory note for an unsupported asset. Do not silently value stocks, businesses, pensions, farm assets, personal jewellery, crypto, property or disputed receivables. Zakat al-fitr, donation processing, bank credential collection and automatic religious rulings are outside this release.

## 3. First run and editable settings

Use four short steps with a clear back button, a progress indicator and **Use recommended settings**. Let someone explore without registration.

1. **Make it yours.** Language, country, calculation time zone and reporting currency. Suggest device settings. For Japan suggest JPY and Asia/Tokyo. Allow account currencies independent of location. Travelling must not shift an existing anniversary.
2. **Choose how to calculate.** Show Maliki selected, then Hanafi, Shafi‘i, Hanbali and Custom. Each card describes income timing, threshold checks and debt treatment in plain language. Offer “Compare methods” and “See sources”. No school is marked more correct than another.
3. **Choose your starting point.** “I know my zakat anniversary”, “Find it from my history”, or “Start tracking today”. Accept a Hijri or Gregorian date, the user's calendar convention and any uncertainty. Ask separately for the last payment. An earlier payment date alone cannot establish an anniversary. Starting today leaves prior years unassessed. Provide a path to backfill them.
4. **Add wealth.** Add opening money and liabilities, import a CSV, or explore the demo. Collect opening dates and ownership shares. If required FX or gold data is unavailable, offer a manual quote with date and units. Show a review screen with editable assumptions, then save.

### Profile defaults

This is the default product configuration for a new profile in Japan. Currency and time zone use the selected region for other users. Each field must be represented by a typed, persisted setting. A person can tap any displayed rule to see an explanation and edit it.

~~~json
{
  "schemaVersion": 1,
  "profileId": "maliki-personal-v1",
  "school": "maliki",
  "baseCurrency": "JPY",
  "timeZone": "Asia/Tokyo",
  "calendar": "umm_al_qura",
  "calendarAdjustmentDays": 0,
  "nisab": { "basis": "gold", "pureGrams": "85", "quoteType": "spot" },
  "annualRate": "0.025",
  "incomeTiming": "separate_anniversaries",
  "thresholdTest": "continuous",
  "debtPolicy": "eligible_uncovered_principal",
  "debtTiming": "throughout_cycle",
  "uncertainCrossing": "review_before_reset",
  "spendingAllocation": "newest_first",
  "rounding": "nearest_minor_unit_half_up",
  "showRoundUpOption": true,
  "primaryCardTemplate": {
    "statementPeriod": "calendar_month",
    "dueMonthOffset": 1,
    "dueDay": 27,
    "repayment": "full",
    "interest": "none"
  },
  "reminderDaysBefore": [30, 7, 1, 0],
  "notificationsEnabled": false,
  "privacyMode": true
}
~~~

The card template becomes active only after a user adds a card. Give one-tap templates for PayPay Card, Rakuten Card and a generic card. Names are labels, with no affiliation implied. The example payment date is editable per card. Do not invent held accounts, use a location to infer someone's school, or request a card number.

### Method selector

Implement these as **versioned starting configurations for personal cash**. The table chooses practical defaults for this app. It does not describe every ruling within a school. Map each religious rule to the evidence in section 13. Clearly distinguish religious guidance from accounting choices and locally configured assumptions.

| Starting profile | Independent new savings after nisab | Threshold test for cash | Debt setting offered initially |
| --- | --- | --- | --- |
| Maliki, selected | Each retained addition has its own Hijri anniversary | Continuous | Deduct qualifying debt only to the extent it is not covered by other available assets |
| Hanafi | Combine eligible like-kind cash at one annual date | At start and anniversary, with a separate check for complete depletion | Deduct the recorded debt in full |
| Shafi‘i | Track independent additions separately | Continuous | No debt deduction under the selected view |
| Hanbali | Track independent additions separately | Continuous | Deduct the recorded debt in full |
| Custom | Choose separate or combined timing | Choose continuous or start/end | None, immediate, uncovered, or an itemised selection |

Full deduction deducts whatever debt is recorded. For a long-term loan the account form therefore asks for only the payments that fall due within the next lunar year.

**Religious accuracy.** Offer the four profiles as functional choices. Label the precise assumptions in each, especially the treatment of amounts below nisab acquired later, debt coverage, changes in metal prices alone, and whether a temporary bill interrupts the year. Where the literature does not settle an implementation detail, explicitly identify the product convention and request confirmation when it materially changes an outcome. Do not claim certification. The named profiles, translations and examples have not been reviewed by a scholar, and a review is recommended before relying on them. Keep a review record per rule and version. Until a review is recorded, a method is a disclosed personal estimate and must be labelled as one.

**Conventions, not rulings.** The spending order, the choice between prices, the rounding, and treating a debt that arises mid-year as an interruption of the year (Maliki and Hanbali presets) are conventions of this app. The mid-year debt interruption could not be verified against a source, so do not present it as a ruling of either school. Ask before applying it.

**The user can change any of these later.**

- The nisab. 85 g of gold is the app's default. Many councils advise the lower of gold and 595 g of silver for cash. Hanafi texts give 87.48 g of gold and 612.36 g of silver. The person can choose gold, silver, the lower of the two, a locally adopted weight, or a dated monetary threshold from a trusted authority. Quote source, purity, retail tax treatment and date must be visible. Never switch automatically from spot to tax-inclusive retail. Provide an explicit Japanese retail option to reproduce an existing calculation.
- Lunar rate defaults to 2.5%. A different rate or a nonstandard threshold is a labelled Custom override. Store a decimal fraction and show percentages. Never turn 2.5% into 250%.
- Calendar convention, manual local dates, independent savings or one annual date, threshold continuity, covered debt, timing of deductions, lot spending order, account exclusions, reporting currency, language, reminders and rounding.
- Independently configure whether an obligation affects eligibility throughout the cycle or only at the assessment date. Explain the consequence of the choice. For a material possible restart, show the amount and dates before accepting the change.
- Offer **Use preset**, **Customise**, **Restore preset**, **Preview impact** and **Save changes**. Display “Maliki · customised” when calculation rules are overridden. Switching language or currency alone does not change the school.
- Preview old and new results, affected dates, explanations, and any open assessments. Choose “From today” or an explicit effective date. A prospective edit preserves accrued ownership history. If the new method cannot map existing dates reliably, ask the user to confirm the transition. Warn before recalculating past estimates. Keep paid records and prior calculation versions immutable. Changes that affect them produce a traceable proposed correction.

## 4. Product design and navigation

Match the Mizan concept if a reference image is supplied. This description is sufficient without it.

**Visual direction.** A warm ivory background, deep emerald typography, generous spacing and a distinctive green eight-leaf geometric rosette. Use one rich emerald hero with a fine gold crescent, sparse stars and two or three overlapping curved dunes in teal. Draw original scalable vector artwork locally. Keep all labels and money as real text. Use restrained mint highlights, fine row dividers and line icons. Avoid ornamental clutter, tiny grey labels, large gradients behind forms and excessive nested cards.

| Token | Value or direction |
| --- | --- |
| Canvas / surface | #F8F8F4 / #FFFFFF |
| Primary / deep ink | #006442 / #092D22 |
| Mint / warm gold | #E2F3EA / #E9B75F |
| Warning / negative | #854709 / #A42C25 with text and icon |
| Layout | 8 pt spacing rhythm, 20 pt screen insets, 20–24 pt hero radius |
| Type | Native system font, tabular money figures, 34–40 pt hero, 22–26 pt section titles, 16–17 pt body |

Respect safe areas, large text, dark mode, keyboard avoidance, reduced motion, voice reading order, right-to-left layout and platform touch target sizes. Pair every colour signal with words. Mask amounts on demand and obscure the app switcher preview. Format currencies with unambiguous ISO codes where symbols conflict. Never truncate a large balance.

**Four persistent tabs** are Home, Wealth, Calendar and Settings. Push details on the stack. Preserve scroll and draft states. Use sheets for short additions. No decorative actions without working destinations.

### Home

- Header with rosette, Mizan, privacy eye and reminders.
- Hero shows a single primary amount in the chosen currency, its status, and the next relevant date in both calendars. Use “Estimated at next review”, “Due now”, “Remaining”, “Below nisab” or “Needs review” according to evidence. A forecast is visually distinct from an assessed debt. If information is missing, show “Add a gold price” or the specific next action instead of a misleading zero.
- **Your zakat year** shows elapsed Hijri months, next anniversary and a tappable timeline. When there are several savings dates show “Next of 4 reviews”, with a list of all upcoming amounts. No arbitrary January or Ramadan reset.
- **Wealth summary** lists assets, deductible debts, net eligible wealth, nisab, and margin above or below. Show the valuation date. Tapping any line explains its components.
- **Monthly check-in** suggests only relevant actions, such as confirming a bill, updating cash, reconciling a transfer or resolving a missing price. Provide an accessible “Add entry” button.
- Include an unobtrusive annual forecast and payment history link. Never combine forecast and outstanding liability in one sum.

### Wealth

A green net-wealth line chart with 1M, 6M, 1Y and All filters, a gold nisab line, labelled crossings and an equivalent accessible table. Unknown periods have gaps. List bank accounts, cash, gold, silver and liabilities with native and converted values. Tap an account for history, running balance, age of remaining savings, edit, reconcile, export and archive. Archiving does not destroy history.

**Add entry** supports income, bonus, gift, expense, transfer, exchange, opening balance, balance check, card charge, card bill, settlement, refund, exclusion, metal purchase or sale and zakat payment. Require amount, currency or units, account, date, event type and relevant counterparty account. Provide optional note, tags, owner share and source. Show the expected balance before saving. Provide undo and a correction history.

### Calendar

Provide a switchable Hijri/Gregorian month and chronological list. Show anniversaries, upcoming bills, confirmed payments, possible interruptions, and missing snapshots. Tap a day for opening balances, changes, quotes, threshold, margin and closing balance. A “Why this date?” view shows the original threshold crossing, latest interruption, selected convention, any manual decisions and calculation source. People with a known anniversary can lock it and see conflicts with inferred dates.

### Estimate and assessment detail

Open from Home, Calendar or History. Show a large amount and an expandable calculation receipt in this order.

1. Included assets, excluded balances and debts, native currency and conversion rate.
2. Net wealth versus the threshold, with the exact metal calculation.
3. Savings that completed a year, newer amounts waiting, and any debt applied to that portion.
4. Eligible amount × rate, the rounding adjustment, recorded payments and remaining liability.
5. Method, rule sources, assumptions, missing information and an editable “What would change this?” section.

Offer **Review calculation**, **Record payment** and **Export summary**. If incomplete, the first action jumps to the most material missing input. Let a person record a payment they already made even if the exact assessment is pending. Keep it unallocated until explicitly reconciled.

### Settings

Profile and language, school and calculation rules, accounts and card templates, sources and price history, calendar, reminders, privacy, backup/restore, data export, delete profile, demo, explanation glossary and method references. Include English, Arabic, French and Japanese strings from the outset. Keep financial inputs understandable across locales. Test Arabic mirroring and mixed-direction currency labels. Arabic glossary terms include النصاب, الحول, زكاة المال and الديون. Bank interest is «فوائد ربوية», not just «فوائد».

## 5. Calculation engine

Implement a pure, deterministic module independent of UI, database and network. Given an as-of date, events, quote history, calendar mapping, rule versions and confirmed decisions, it must return the same result on every device. Every total must have an explanation tree with input references. Avoid hidden state, wall-clock calls or floating-point money in the engine.

### Values and prices

- Store cash in integer minor units plus ISO currency. Use a decimal or exact rational type for rates, conversions, percentages and metal quantities. Store the original precision. Respect JPY zero decimals, EUR two and TND three. Avoid rounding converted items individually. Round once per assessment in the payment currency. Show any voluntary round-up separately.
- Convert using base currency units per one unit of the source. Validate positive finite rates. Store quote date, time zone, source, units, price type, tax basis, freshness, manual flag and original value. A cross-rate uses compatible dated legs. Display the equation so a reversed quote is detectable.
- Metal value uses pure weight. For example, 20 g at 750 fineness equals 15 g of pure metal. Never apply purity twice. For a dealer's tax-inclusive price, label that basis on screen. Distinguish personal holdings from the reference price used to set nisab.
- Support manual and CSV quotes from day one. Add automatic dated FX retrieval for supported currencies from an authorised public source and a replaceable bullion adapter. Cache dated results. Use an authorised metal price service only when configured. No scraping, bundled secrets or invented quotes. Manual entry must support dates and sources and work offline. The newest price on or before the date wins. On the same date a price typed by hand beats a fetched one. This is a convention of the app.
- Keep a selected valuation method consistent across time. For a non-trading day the last previously published quote can be used under an explicit policy with its date visible. Never use a future quote for a historical day. Missing or incompatible data that can change a decision requires review. An old price is accepted for following the year from day to day, but a current or user-confirmed price is required to start a year, on a zakat date and for today's figures. A forecast can use today's price with a conspicuous “At today's prices” label.

~~~text
eligible_assets = sum(owned eligible cash and metal values in base currency)
uncovered_debt = max(0, qualifying_unpaid_principal - eligible_offset_assets)
deductible_debt = rule_selected_amount, capped at eligible_assets
net_wealth = eligible_assets - deductible_debt
nisab = selected_pure_grams * dated_price_per_pure_gram
margin = net_wealth - nisab
threshold_met = margin >= 0
~~~

Offset assets are the other assets the user confirms are available to cover the debt under the chosen rule. Do not reuse an offset against multiple bills. Do not both add an asset to eligible cash and use it as an external offset. Track interest credits separately and exclude only any excluded balance still present. Disposing of excluded interest reduces that excluded balance too. Do not count the disposal as zakat. An unknown amount is not a confirmed zero.

**Important distinction:** threshold testing uses the relevant combined wealth at that date. The amount charged uses only the eligible portion for that particular anniversary. Nisab is a threshold. Never subtract it as an allowance.

### Savings lots and spending

A **lot** is the amount still owned from a dated inflow. The UI can call it “Savings from [date]”. Store original and remaining amounts, currency, owner, acquisition date, original event, eligibility start, next anniversary, prior assessments and any split or transfer lineage.

1. While below the threshold, retain the dated inflows. When the first qualifying total is reached, group the surviving pre-threshold funds at the crossing date. An old bank account opening date does not establish a full year above nisab.
2. Under separate anniversaries, independent later savings such as wages, gifts or bonuses retain their own anniversaries. A small later deposit does not need to be as large as the threshold on its own when the selected rule counts it with an existing qualifying pool. Preserve any school-specific exceptions and surface uncertain categories for review. Do not classify business profit or metal revaluation as a new salary.
3. Under combined timing, include all eligible remaining like-kind funds at the annual assessment only once. Do not also generate separate assessments on those additions. If a user merely wants a convenient annual forecast while keeping separate anniversaries, show the forecast separately.
4. Spend from the specified account. Allow a specific lot, newest-first, oldest-first or proportional allocation. Default newest-first is a bookkeeping assumption, not a Maliki doctrine. Show the effect before changing the order. A withdrawal from a JPY account must not accidentally age or consume untouched EUR savings. Split partial lots exactly and preserve the original date of the remainder.
5. A transfer between owned accounts keeps acquisition history. A currency conversion of owned cash preserves linked dates by default, stores the executed rate and books any fee once. A transfer from a bank to a cash wallet is not automatically spending. A transfer to another person may be an actual expense. Ask for classification when ambiguous.
6. Track exclusions, lost ownership and refunds by original event where possible. Recompute all later derived balances from the first changed date. A balance correction must have a reason. Never infer a salary from a transfer, card refund, investment revaluation or imported opening balance.

### Hawl and renewal

Hawl means a completed lunar year. Use actual Hijri dates in the selected calendar. Store Gregorian civil date, Hijri date, calendar identifier, mapping version, adjustment, calculation zone and manual overrides. Use a tested calendar implementation and verify round trips over its supported range. As built, dates follow the Umm al-Qura calendar as tabulated in the `hijri` package (tables after R.H. van Gent), for 1359 to 1498 AH (civil years 1940 to 2075). Dates after 1450 AH, from about mid-2029, are projections. From 1451 AH on, this table differs by a day in places from other Umm al-Qura implementations, for example ICU's "islamic-umalqura", and from official announcements. The person can apply a manual day adjustment and can confirm a local date for a given year.

- When a cycle begins, schedule the same Hijri month and day in the following Hijri year. Never use a fixed 354, 355 or 365 days, 1 Muharram or 1 Ramadan as an automatic anniversary. If day 30 is unavailable, propose that month's last valid day, flag it and let the person confirm. Keep the original desired day for future years.
- Process changes at the effective local date. For a day with several events, preserve known times and source order. Show an end-of-day view and flag significant ambiguous intraday crossings. A local calendar can differ from a calculated one. Provide a manual review path.
- In continuous mode, evaluate every covered day including price-only changes, even without transactions. A confirmed disqualifying fall interrupts the affected active cycle. Start again when the applicable threshold is regained. Do not erase past amounts already due. If prices alone, temporary debt, or incomplete records cause a possible interruption, keep the earlier candidate visible and identify the disputed event. Let the person apply the selected policy or record an explicitly supported exception.
- In start/end mode an ordinary midyear dip does not automatically restart the year. Complete depletion and failure to meet nisab on the anniversary require separate handling. Never allow negative balances to pass the threshold.
- If detailed records are missing, let users attest to eligibility over a range, supply a known minimum or choose a verified date. Record whether an anchor is observed, inferred, attested or overridden. Do not certify continuous eligibility from monthly snapshots.
- **The next year starts at the qualifying anniversary.** At the boundary, assess the surviving portion once, then schedule the next Hijri anniversary for that portion if it remains eligible. A payment made later does not shift the anchor. Recording a payment must never start a duplicate cycle. Money still held may be assessed again in the following year. Newly acquired savings retain their own dates.
- A payment from a tracked account reduces ownership once on its actual date. A payment from an external source must not reduce an untouched account. If payment itself takes wealth below the threshold, evaluate subsequent eligibility without deleting what already became due.
- If several anniversaries passed while the app was closed, replay each boundary in order using that day's data. Preserve unpaid prior obligations separately from new estimates. Avoid assuming money was paid or deducting the same arrears repeatedly.

### Debt and card handling

The full-payment card workflow is essential. Support both **transaction mode** and **bill-only mode** per card and statement period.

| Event | Bank cash | Unpaid principal | Result when the full qualifying amount is deductible |
| --- | --- | --- | --- |
| Buy something for ¥8,000 on a card | Unchanged | +¥8,000 | Net wealth falls ¥8,000 |
| Receive statement for that purchase | Unchanged | Unchanged | Link purchase to statement |
| Bank settles ¥8,000 | −¥8,000 | −¥8,000 | No second reduction in net wealth |
| Merchant refunds ¥2,000 before settlement | Unchanged | −¥2,000 | Net wealth rises ¥2,000 |

In transaction mode, recognise purchases on their actual purchase dates, including charges not yet billed. The statement reconciles the charges and does not add them again. Actual settlement dates override nominal dates. Partial payment reduces only matched principal. Refunds after settlement create a card credit or deposit according to the actual event. Flag unexplained interest, fees, revolving balances or instalment principal for classification.

In bill-only mode, allow “Spent in November, ¥80,000, settled on 27 December”. You can reconstruct an outstanding amount after the billing period closes and before settlement, assuming full repayment and no adjustments. You cannot infer exactly when the November purchases occurred. Show a shaded uncertainty interval for the affected month. Do not backdate the full charge to day one. The 27th is a reminder until an actual debit is recorded. A weekend delay to the 28th or 29th must leave the balance outstanding until the actual debit. Current unbilled purchases can be entered as a dated cumulative snapshot. Replace earlier cumulative totals for that period rather than adding them. When itemised purchases arrive, reconcile overlapping records before activating them.

For spending allocation, model an unpaid deductible charge as a **temporary reservation** against eligible funds. Link it to the intended payment account when known. Use the configured spending order unless the user specifies a source. Convert the reservation into a real outflow at settlement, release it on cancellation and reduce it for a refund. If no account is assigned, allocate deterministically across eligible balances and explain the choice. Changing the debt setting must rebuild reservations without changing actual cash events.

~~~text
available_for_lot = remaining_owned_value - outstanding_reservations_on_that_lot
due_base = sum(available_for_lot for eligible lots in this assessment)
raw_due = max(0, due_base) * annual_rate
remaining_due = max(0, rounded_due - allocated_payments)
~~~

Apply a deduction exactly once in the assessment base. Do not subtract all debt again from each maturing lot. The net-wealth comparison and assessment are separate evaluations of the same ledger. When only a portion qualifies for deduction, reserve only that portion. Keep separate native amounts and exact base-currency equivalents.

## 6. Status, uncertainty and explanations

Model eligibility, valuation quality and payment status independently. A single flag such as “paid” cannot represent a person with several savings dates.

| Display state | Expected behaviour |
| --- | --- |
| Getting started | Prompt for a first account, dated opening amount or known anniversary |
| Below nisab | Show exact gap, dated threshold and next action |
| Tracking | Show current qualifying start, time remaining and upcoming portions |
| Needs review | Identify a missing fact, exact date and possible impact. Accept corrections or documented assumptions |
| Due / overdue | Show a dated assessed amount with its source and original anniversary |
| Partially paid | Show original due, paid so far, and remaining balance |
| Paid | Show receipt and next anniversary with its own status |

Keep the most important action visible. A disputed future cycle must not hide an older unpaid amount. Show a single best estimate under current settings, plus tappable reasons for uncertainty. Do not send a definitive “Pay now” alert based on incomplete evidence.

**Example copy:** “On 23 April your recorded wealth was ¥1,355 above nisab. More than ¥1,355 in additional deductible purchases could change the start date. Add purchases or confirm your balance.” Use actual computed values and dates in production. Give pathways to correct, confirm or defer. If a gap can only be bounded, display the range or last known status without fabricating a precise figure.

## 7. Payments and reminders

- Record amount, currency, actual date, source account or external source, optional recipient alias, note, and allocation to one or more assessments. Allow partial payment. Show the source currency and the conversion used to credit the obligation. Never silently change the locked assessment using today's rate.
- If a bank debit already exists, link it. Otherwise create one linked movement or mark it external. Support reversal with an audit trail. Receipts belong to the person and are not proof of a charity transfer by Mizan.
- An excess payment stays explicitly unallocated unless classified by the person. Do not automatically credit it to next year. A premature payment needs an explicit review under the selected method.
- Schedule local reminders only with permission. Offer 30, 7, 1 and 0 days, custom times, monthly balance checks and individual bill reminders. Use a generic lock-screen title such as “Review your zakat” by default. Cancel obsolete notifications after edits, payment or interruption. Group same-day events. No duplicates after restarting the app.
- Generate a private annual PDF and CSV with calculation dates, asset and debt totals, qualifying portions, threshold, rate, dated price sources, assumptions, payments and next reviews. Provide a share preview and an option to redact identifying information.

## 8. Imports, reconciliation and monthly upkeep

Support two entry styles for each account. **Detailed** records every movement. **Balance check** records dated closing balances and new excluded amounts. A snapshot is an observation, never additional income. Show the difference from the ledger and let the person classify the difference, link an existing event or leave it unresolved. A balance-only estimate may use a running minimum for an unchanged older portion under newest-first allocation. Mark it approximate. Do not infer continuous ownership or exact purchase timing from it.

### Import flow

1. Use a local file picker. Provide downloadable examples for bank transactions, snapshots, monthly card bills, prices and past payments. Support CSV with UTF-8 and Japanese Shift-JIS/CP932 input, quoted fields, signed amounts, thousands separators, day-first dates and Japanese date formats. Show a mapping preview and confirm ambiguous dates and currency.
2. Map Japanese headers such as 取引日 (date), 入出金(円) (movement), 残高(円) (balance) and 摘要 (description). Recognise 給与 as a proposed salary, 賞与 as bonus, 預金利息 and ボーナス金利息 as possible interest, and PAYPAYカード or ラクテンカード as possible card settlements. Normalise full-width and half-width text. Require confirmation on uncertain classifications.
3. For an existing Mizan spreadsheet, allow CSV exports of each tab. Map Savings B–D to date, closing yen and new interest. Savings L can supply a cumulative extra unpaid amount when documented. Cards B–D hold the actual debit date and the two card amounts. Match each to the bank debit. Import verified Payments records separately and require review of dates and credited amounts. Never import derived estimate columns as new cash. A euro opening balance belongs to its own account.
4. Detect duplicates by provider ID where present, else use a stable fingerprint with account, date, amount, balance, description and occurrence. Preserve legitimate identical transactions. Present suspected overlaps, transfers, refunds and card matches for approval. Do not use a payee name to assume ownership.
5. Preview changes to balances, estimated due and dates. Commit atomically with an import batch ID and rollback. A repeated import must not create duplicate transactions, debt or payment history. Flag reconciliation mismatches explicitly.

Example fictional CSV for the import tests. Bank debits are separate from card principal and linked by the last column.

~~~csv
date,account,currency,amount,balance,description,event_id,link_id
2026-10-31,Main,JPY,500000,500000,Opening,bank001,
2026-11-25,Main,JPY,300000,800000,給与,bank002,
2026-12-25,Main,JPY,300000,1100000,給与,bank003,
2026-12-28,Main,JPY,-80000,1020000,PAYPAYカード,bank004,bill001
2026-12-28,Main,JPY,-20000,1000000,ラクテンカード,bank005,bill002
~~~

~~~csv
card,period_start,period_end,principal,currency,actual_debit_date,bill_id
PayPay,2026-11-01,2026-11-30,80000,JPY,2026-12-28,bill001
Rakuten,2026-11-01,2026-11-30,20000,JPY,2026-12-28,bill002
~~~

On 27 December the known net position is ¥1,000,000 under full deduction, excluding any unreported spending. On 28 December the cash is ¥1,000,000 and the two November bills are cleared. The net amount stays the same.

### Returning user

On the first visit after month end, offer a short checklist. Show the last known balance beside each editable field, recent bills to match, missing current-month spending, excluded income, price refresh and a summary of what changed. Allow “Nothing changed”, “Review later” and “Import statement”. Record the scope of what was confirmed. A skipped month remains visibly incomplete.

## 9. Data and engineering contract

Use this model as a minimum. Adapt it to the host stack without losing auditability. Use stable identifiers, owner profile IDs and explicit time zones. Keep database migrations and a schema version.

| Record | Essential contents |
| --- | --- |
| Profile / RuleVersion | Language, currency, zone, calendar, school, effective date, typed overrides, review status, evidence IDs |
| Account | Kind, name, currency, inclusion, owner share, archive date, optional card settings |
| LedgerEvent / Leg | ID, recorded and effective timestamps, type, signed quantity, account, original currency, link, matched ID, source, reversal |
| Observation | Closing balance, observation time, coverage, confidence, confirmed exclusions and discrepancy |
| Lot / Allocation | Origin, remaining units, acquisition date, splits, consumed and reserved units, linked events |
| Liability / Statement | Principal, dates, period, card, charge coverage, offsets, payments, refunds and status |
| Quote | Asset, unit, fineness, currency pair, rate, provider, timestamp, basis, manual override, freshness |
| Cycle / Decision | Scope, anchor dates in both calendars, evidence, status, possible break, recorded decision and next review |
| Assessment / Line | Unique cycle and period, base currency, locked input IDs and prices, calculation version, eligible portion, deductions, rate, rounding, total, corrections |
| Payment / Credit | Date, amount, currency, payment-day FX, account leg, allocation per assessment, reversal |
| ImportBatch / Reminder / Audit | Stable keys, changes, local schedule, undo metadata and reason |

The immutable ledger and policy versions are the source of truth. Derived projections can be rebuilt. Keep locked assessments, corrections and payment allocations historically reproducible. Deduplicate assessments using a stable period and ownership identity independent of re-renders and rule edits. Editing a policy must not create a second payable assessment for the same money and period.

Suggested module boundaries for a new project:

~~~text
lib/
  app/                 navigation, localisation, theme, dependency setup
  domain/money/        decimal amounts, units, conversion and rounding
  domain/zakat/        policies, ledger replay, lots, eligibility and assessment
  domain/calendar/     Hijri mapping and manual overrides
  data/                SQLite, migrations, repositories and import adapters
  services/            quotations, reminders, exports, backups and privacy
  features/            onboarding, home, wealth, calendar, payments, settings
test/                  fixtures, rule tests, migrations, imports and UI tests
integration_test/      complete journeys including restart and offline use
docs/                  rules, source register, schema and operational notes
~~~

Core interface, expressed as pseudocode:

~~~text
evaluate(profile, asOf, events, quotes, calendar, decisions, priorAssessments)
  -> position, thresholds, activeCycles, dueByDate, forecasts, gaps, trace

previewChange(currentRevision, proposedChange)
  -> before, after, affectedPeriods, unresolvedDecisions

recordPayment(payment, allocations, expectedRevision, idempotencyKey)
  -> receipt, remainingDue, linkedLedgerEntry, renewedSchedules
~~~

Use local database transactions for payment and import operations. Cache daily summaries and replay from the earliest affected date. Avoid doing large imports on the UI thread. A changed quote invalidates dependent projections while preserving locked records. If a crash happens midway, recovery must leave either the old or fully committed state.

## 10. Privacy and accessibility

- No required account, cloud sync, ads or analytics. Keep private information on the device. Use platform-protected storage, a maintained encryption solution, and OS-protected keys. Avoid collecting card numbers or bank passwords.
- Price requests disclose only the instrument or currency pair and dates required. Never send transaction descriptions, budgets, balances, names or payment history to a model or external service. Remove amounts and paths from logs and crash diagnostics.
- Offer an optional biometric or device passcode lock, an automatic privacy screen, and private notifications. Explain device backup behaviour. Test re-entry after backgrounding.
- Provide encrypted, versioned backup and restore through the system file picker using maintained libraries. Never invent a cryptographic format. Document key recovery for the chosen library. Never export the raw device key. Verify a restore into a temporary store and show a preview before replacing data. Warn that a lost backup password may prevent recovery.
- Treat plain CSV and PDF exports as sensitive. Require a deliberate share action, neutralise spreadsheet formulas in free-text fields, keep numerical negatives numeric, and clear temporary files. Provide local deletion with confirmation and a backup offer.
- Include screen reader descriptions for charts, selectable currency precision, large text testing, semantic navigation and a non-colour status indicator. Test online and offline on small and large screens in all supported languages.

## 11. Acceptance tests Claude must implement

Supply automated tests for the named cases. Freeze time and inject the specified synthetic prices and calendar mappings. Never call live price feeds from unit tests. Unless stated otherwise use 2.5%, no other debts or assets, complete history, and threshold eligibility throughout. Treat test prices as examples only.

| ID | Input and action | Required result |
| --- | --- | --- |
| T01 | Pure gold €100/g × 85. Compare €8,499.99, €8,500 and €8,500.01 | Below, at, above. No instant charge when the threshold is first reached |
| T02 | €8,500 remains for a qualifying year | €212.50 due on the full amount |
| T03 | €10,000 qualifies on 5 Dhu al-Qi‘dah 1447. €2,000 salary saved six months later | Separate mode charges €250 at the first anniversary, then €50 on the salary's later anniversary if still eligible. Combined mode charges €300 once |
| T04 | €10,000 remains intact for two qualifying years. First €250 paid externally | €250 for each year. The second cycle starts at the first boundary |
| T05 | Same facts, first payment of €250 from the tracked bank at the boundary | Remaining balance €9,750, next year's due €243.75 if unchanged |
| T06 | Anniversary 5 Dhu al-Qi‘dah 1448. Payment 10 days late | The next anchor is 5 Dhu al-Qi‘dah 1449. Use Japan example mappings 12 April 2027 and 31 March 2028. Do not shift by ten days |
| T07 | €9,000 → €8,300 → €9,100, threshold €8,500 | Continuous mode restarts at verified recovery. Start/end mode preserves the original anchor if its requirements hold. Complete depletion gets its own test |
| T08 | Gold price rises, unchanged wealth falls below the new reference threshold | Flag the price-only crossing for review according to policy. A missing quote never becomes a zero price |
| T09 | Use the CSV examples in section 8 twice | One instance of each bank movement and bill. Net ¥1,000,000 on both sides of settlement |
| T10 | ¥100,000 bank, ¥8,000 card purchase, ¥2,000 pre-settlement refund, ¥6,000 debit | Net ¥92,000 then ¥94,000 then ¥94,000. No duplicated charge when the statement arrives |
| T11 | €12,000 eligible cash, €2,000 qualifying debt and €1,200 external cover | Uncovered amount €800, net €11,200, due €280 if all mature. No-deduction mode yields €300 |
| T12 | €9,000 mature and €2,000 new cash, €1,000 bill reserved against the newer money | Net €10,000. First eligible base €9,000. No second subtraction from old money |
| T13 | €1,000 transferred between owned accounts and converted at ¥160/€ with no fee | ¥160,000 destination. No new income or new anniversary. Reverse quote direction also tested |
| T14 | ¥1,000,000 cash plus €5,000 at ¥160/€. Gold ¥20,000/g, 85 g. Prior card bill ¥90,000 | Threshold ¥1,700,000. Net ¥1,710,000. Margin ¥10,000. An additional unknown purchase could affect continuity |
| T15 | T14 with ¥10,000 then ¥10,001 of additional purchases | First result exactly at threshold, second ¥1 below. Show the event and candidate restart |
| T16 | ¥500 interest included in ¥100,500 balance. Dispose of ¥500 later | Eligible amount stays ¥100,000 both times. No double deduction |
| T17 | €300 assessed. Pay €120, then €180. Submit second request twice | €180 remains after first payment, €0 after second. Exactly two receipts |
| T18 | Edit history or switch presets after paying | Show a before/after preview. Paid snapshot stays intact. No duplicate debt or unexplained new payment |
| T19 | 5 Dhu al-Qi‘dah next year, a missing day 30, a travel zone change, and an offline restart | Anniversary stays tied to chosen calendar and profile zone. Ambiguous dates request review |
| T20 | Unknown bank balance, absent metal quote or unreported card period | Show exactly what is unknown. Never assert “Paid”, “Nothing due” or a definitive later date from a gap |
| T21 | JPY 12,345 and EUR 123.456 converted results, plus TND 1.2345 at rounding stage | Rounded once to ¥12,345, €123.46 and TND 1.235 under half-up |
| T22 | Two same-day lots with a shared bill, partial withdrawal, cancellation and reversal | Reservations never exceed amount owed or owned. Total deductions count once across lots |
| T23 | Dark mode, Arabic layout, oversized text and masked balances | Complete setup, payment and history actions remain accessible |
| T24 | Encrypted backup, corrupted file, wrong password and valid restore | Failed restore leaves existing data intact. Valid restore reproduces balances, dates, payments and rules |

Add property tests for replay idempotence, non-negative remaining lot amounts, consistent allocations, conservation across transfers, repeated import safety and independence of results from UI currency formatting. Include at least one end-to-end test from empty install to the second annual review and one simulating several missed years.

## 12. Build sequence and definition of done

1. Inspect the repo. Write a short design note, select dependencies and define the schema, policy types, synthetic fixtures and expected results.
2. Implement and test the calendar, money, replay, cards, ownership and assessment modules before wiring the result to Home.
3. Build local persistence, onboarding and all four tabs. Prove the first complete journey offline using manual prices.
4. Add imports, reconciliation, profile comparison, price refresh, notifications, history, backup, exports and localisation.
5. Run formatting, static checks, unit and integration tests. Launch the app on each available simulator or device. Inspect light and dark screenshots, small-screen layouts, accessibility and right-to-left rendering. Fix issues before handoff.

**Deliver a repository containing** runnable source, platform setup, dependency lockfile, migrations, a synthetic demo, test fixtures and results, screenshots, README with exact commands, a privacy note and a rule/source register. For a new Flutter project run the equivalents of the following and include real results.

~~~sh
flutter doctor -v
flutter pub get
dart format lib test integration_test
flutter analyze
flutter test
flutter test integration_test
flutter build apk --debug
# On macOS with the iOS toolchain
flutter build ios --simulator
~~~

Every visible action must work or clearly indicate the necessary setup. The initial app should not depend on a server or a hard-coded sample return value. Include a short walkthrough for changing the school, entering a card bill, verifying an anniversary, paying part of the balance and seeing the next year. Report implementation gaps and review needs separately from tests passed. Finish by stating what was built, how to run it, and what still requires human or platform verification.

## 13. Evidence and reference register

These references are starting points for implementation and review. They have not been reviewed by a scholar for this use. The numbers are the ones [RULES.md](RULES.md) cites. Attribute the specific rule to the relevant source. Differentiate a text's position from a product choice. Do not claim that any source endorses Mizan, a specific debt-reservation algorithm, a particular bullion vendor or a user's forecast.

| # | Reference | Use in Mizan |
| --- | --- | --- |
| 1 | [UAE Awqaf, Services Guide, PDF p. 47](https://www.awqaf.gov.ae/assets/servicesguide/ServicesGuide-EN.pdf#page=47) | Gold 85 g and silver 595 g benchmarks, cash nisab as the value of 85 g of gold, cash percentage, lunar year and threshold interruption |
| 2 | [Islamweb 246004, Maliki approach to salary savings, Arabic](https://www.islamweb.net/ar/fatwa/246004/) | Independent additions after the initial nisab, citing al-Hattab |
| 3 | Ibn Rushd, Bidayat al-Mujtahid, Kitab al-Zakat, Arabic. Cited as a work, without a link | Distinguishes combining new independent money and assigning a new period |
| 4 | [Ibn Qudamah, Al-Mughni, cash reaching nisab and categories of additions, Arabic](https://www.islamweb.net/amp/ar/library/content/15/1389/مسألة-لا-زكاة-في-مال-حتى-يحول-عليه-الحول) | Hanbali reference for initial threshold and distinctions between acquisition types |
| 5 | [SeekersGuidance, Hanafi calculation overview](https://seekersguidance.org/answers/hanafi-fiqh/zakat-how-to-calculate-who-to-give/) | Start and end checks, depletion and eligible debt |
| 6 | [Islamweb 429106, cash nisab by gold or silver, Arabic](https://www.islamweb.net/ar/fatwa/429106/) | The cash nisab measured by gold or silver. Differences between continuous and start/end checks |
| 7 | [Islamweb 119873, views on deducting debt, Arabic](https://www.islamweb.net/ar/fatwa/119873/) | Differences in debt deductions, including the Maliki coverage question |
| 8 | [Al-Maqased, interruption of the zakat year, section 12, Arabic](https://almaqased.net/projects/research/انقطاع-الحول-وأثره-في-الزكاة/) | Disagreement about midyear debts. Avoid treating automatic restarts as a universal rule |
| 9 | [Islamweb 169659, savings retained over multiple years, Arabic](https://www.islamweb.net/ar/fatwa/169659/) | Zakat is due again each year on savings still held. An earlier payment does not cover later years |
| 10 | [Islamweb 443035, late payment, Arabic](https://www.islamweb.net/ar/fatwa/443035/) | A delayed payment does not move the underlying annual date |
| 11 | [National Zakat Foundation, bank interest](https://nzf.org.uk/knowledge/do-i-pay-zakat-on-the-interest-i-have-accrued-in-my-bank-account/) | Separate handling of bank interest («فوائد ربوية») |
| 12 | [ECB, euro and yen reference rates](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/eurofxref-graph-jpy.en.html) and [TANAKA historical gold prices](https://gold.tanaka.co.jp/commodity/souba/d-archive-gold.php) | Examples of published data for manual verification. Check licensing, access, date, tax and units before automating |
| 13 | [Japan, April 2027](https://www.islamiccal.com/en/gregorian-calendar/japan/2027/april/) and [Japan, March 2028](https://www.islamiccal.com/en/gregorian-calendar/japan/2028/march/) | Fixed calendar examples for T06. Other calendar conventions may map differently |

Keep this file with the implementation. Record policy IDs, source references, version history, tested examples and review status alongside the calculation code. **The product succeeds when a person can trace every amount and date, correct one missing entry and see exactly what changed.**
