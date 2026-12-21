# Decision log

| # | Decision | Reason |
|---|---|---|
| 1 | Aggregate procedures per encounter before joining | Joining encounters to procedures gives 60,922 rows and 3.9 times the true cost. |
| 2 | Keep February 2022 in all totals but exclude it from trend charts | It has 1 encounter, so a chart would show a false collapse. Totals still match the control totals. |
| 3 | Keep zero-cost (89) and over-24-hour (75) encounters | They are real records. They are reported as data-quality findings, not removed. |
| 4 | Report both depression screening codes separately | They are two codes with the same count, and merging them would hide a data quirk. |
| 5 | Report the six payers with about 0% coverage as found | It looks like a data quirk and is stated rather than corrected. |
| 6 | Give the outlook as a central case (last-6-month level) and a high case (last-12-month level) | The back-test showed every method under-predicted, so one number would overstate confidence. |
| 7 | Recommend planning at the high case | The back-test came in about 36% low over the first six months. |
| 8 | Show full numbers on dashboard cards | Abbreviated values (28K, 101.51M) hide the control totals that must match SQL and Python. |
| 9 | Build the top-10 procedures chart from an aggregate file with no relationship | The slicers do not filter it, so the chart is labelled "All years, not affected by slicers". |
| 10 | Keep the `.pbix` private and publish a PDF and screenshots | The file embeds patient-level rows. This is revisited once the data supplier is recorded. |
| 11 | Leave the hospital unnamed | The data has one organization, a name adds nothing, and its origin is not yet documented. |
| 12 | Keep the memo in `docs/` | It matches the layout of the earlier projects in this portfolio. |
