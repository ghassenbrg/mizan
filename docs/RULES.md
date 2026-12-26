# Personal cash rules v1

All named presets, translations and examples are **pending qualified review**. No source certifies Mizan. The reference numbers below correspond in order to the linked [source register in the supplied brief](Mizan-App-Brief.md#13-evidence-and-reference-register). They identify the intended basis for review. They do not constitute a fresh scholarly validation.

| Rule and version | Implementation | Review references | Tests |
| --- | --- | --- | --- |
| cash.v1 | 85 g pure gold, 595 g silver or user override. At equality the whole eligible portion qualifies after a lunar year. Default 0.025 | 1, 6 | T01, T02, T21 |
| maliki-personal-v1 | Separate independent additions, continuous check, uncovered eligible principal | 2, 3, 6, 7, 8 | T03, T07, T11 |
| hanafi-personal-v1 | Combined cash, start and anniversary with depletion check, immediate principal | 3, 5, 6 | T03, T07 |
| shafii-personal-v1 | Separate, continuous, no debt deduction under the selected view | 3, 6, 7 | T11 |
| hanbali-personal-v1 | Separate, continuous, uncovered principal as the offered coverage choice | 4, 6, 7, 8 | T03, T11 |
| custom-personal-v1 | User selection, including itemised bills. No claim of religious authority | User configuration | T12, T22 |
| renewal.v1 | Surviving funds renew on their Hijri boundary even when payment is late | 9, 10, 13 | T04–06, T19 |
| exclusion.v1 | Interest remains excluded only while held | 11 | T16 |
| valuation.v1 | Dated units of base per source, manual priority and explicit retail basis | 12 | T08, T13–15 |

## Accounting decisions

The whole eligible pool establishes nisab. A small later addition can share that test while keeping its own date. Oldest, newest and proportional spending are allocation choices. Debt reservations use the linked account first, then other accounts. Enter external coverage once, on the applicable liability. The software cannot verify whether an external asset has already been pledged elsewhere. An unpaid principal is reserved once. Settlement debits bank cash and releases principal together. A statement in the same period as itemised charges reconciles them. Only a confirmed debit clears the bill.

Calendar mapping uses hijri 3.0.1 Umm al-Qura with a local day adjustment. T06 injects the brief's Japan mapping. Day 30 falling in a 29-day month requires review. Events are ordered by civil day and insertion order. Same-day zakat debits follow assessment, including an existing bank expense linked to the payment. Price or debt interruptions prompt a decision by default. A confirmation attests a range. It should be made only with supporting evidence. A snapshot cannot prove continuous eligibility.

The engine replays event, price, expiry, policy and anniversary boundaries. Between boundaries the position is constant. Stale or unknown inputs flag review. A forecast holds current prices and positions fixed. No forecast is added to arrears. Locked receipts retain the original inputs. Historical differences are proposed for review. A coincident receipt group or moved ownership period must be reviewed as a group.

## Change log

Version 1 is the first implementation from the supplied brief. No external sign-off has been recorded. Audit new interpretations, fixtures and translations before changing the version.
