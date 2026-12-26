# Design v1
Flutter views subscribe to a profile controller. An encrypted SQLite record per profile stores the versioned event journal, rule history, price observations, decisions, immutable assessment receipts and payment links. Atomic revision checks guard writes. Derived balances, lots, reservations and daily history can be discarded and rebuilt. Demo uses a distinct record.

Use exact rationals through valuation and allocation, integer minor units for cash, ISO local civil dates and Umm al-Qura day mappings. Replay changes in date and input order, apply anniversary obligations before same-day zakat debits, then renew surviving portions. Unresolved crossings keep a candidate date and block new final amounts. Forecasts use the current position. Preset assumptions are pending review.

The synthetic acceptance matrix and expected outcomes are in Mizan-App-Brief.md section 11. Start with threshold equality, renewal, debt reservations and transfers. Then exercise imports, restart, redaction, encrypted restore and accessible layouts.
