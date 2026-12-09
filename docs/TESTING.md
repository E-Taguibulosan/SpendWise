# SpendWise: Integration, Testing and Debugging Report

Role: Functionality and Testing (feature integration, testing, debugging)

> **Status note:** The changes below were made by reading and editing the code.
> Flutter was not available where this was prepared, so the app and the tests
> have **not been run yet**. The "Actual result" and "Pass/Fail" columns are
> intentionally blank: fill them in while testing on a phone or emulator.

## 1. Feature integration (what was connected)

| Before | After |
| --- | --- |
| Screens read and wrote an in-memory list (`dummy_data.dart`) | Screens use `ExpenseStore` (`front_end/lib/data/expense_store.dart`), which saves to SQLite through `spendwise_backend` |
| Budget was a global variable (reset on restart) | Budget is saved per month in the `monthly_budgets` table |
| "Clear all expenses" only emptied the list | Calls the new `ExpenseRepository.deleteAll()` |
| Backend validation errors were never shown | Screens catch `BackendException` and show its message |

How it works: `main()` loads saved data before the first screen. Screens read
from an in-memory copy (so `build()` stays simple) and every add, edit, delete,
clear and budget save goes to SQLite first, then refreshes the copy.

Files changed:
- `front_end/pubspec.yaml`: depends on `../back_end`; adds `sqflite_common_ffi` for tests
- `front_end/lib/main.dart`: async start-up that loads saved data
- `front_end/lib/data/expense_store.dart`: **new**, bridge between UI and backend
- `front_end/lib/data/dummy_data.dart`: **removed**, no longer used
- `dashboard_screen`, `history_screen`, `reports_screen`, `settings_screen`, `expense_form_screen`, `expense_details_screen`, `budget_screen`: now use `ExpenseStore`
- `back_end/lib/src/repositories/expense_repository.dart`: added `deleteAll()`
- Tests: `front_end/test/expense_store_test.dart` (new), one new test in `back_end/test/expense_repository_test.dart`

## 2. Automated tests

Run from each folder:

```
cd code/back_end  && flutter pub get && flutter test
cd code/front_end && flutter pub get && flutter test
```

Also run `flutter analyze` in both folders before every merge.

## 3. Manual test cases

Test on an Android phone or emulator. **Do not test in Chrome**: `sqflite` does
not work on web.

| ID | Feature | Steps | Expected result | Actual result | Pass/Fail | Tester |
| --- | --- | --- | --- | --- | --- | --- |
| T01 | Start-up | Fresh install, open app | Splash, then Auth screen, no crash | | | |
| T02 | Sign up / log in | Create account, then log in with it | Opens the main screen with the bottom navigation | | | |
| T03 | Empty state | Log in with no expenses | Dashboard shows "Your story starts here"; History shows "No expenses yet" | | | |
| T04 | Add expense | Add: 120, Food and Drinks, "Lunch", Cash, today | "Expense saved"; appears on Dashboard and History | | | |
| T05 | Persistence | Add an expense, fully close the app (swipe away), reopen, log in | The expense is still there | | | |
| T06 | Validation: amount | Save with empty, `0`, `abc` | Error shown each time; nothing saved | | | |
| T07 | Validation: amount too large | Enter `2000000` | "Amount is too large" | | | |
| T08 | Validation: category | Save without choosing a category | "Choose a category" | | | |
| T09 | Validation: description | Save with empty or spaces only | "Add a short description" | | | |
| T10 | Decimals | Amount `99.5` and `99.50` | Saved as ₱99.50; `99.555` cannot be typed (2 decimals max) | | | |
| T11 | Date | Pick a past date; pick today | Past date is saved; today works; future dates cannot be picked | | | |
| T12 | Edit | Open an expense, Edit, change amount and category, save | Details/History/Dashboard/Reports all show new values | | | |
| T13 | Edit date to today | Edit an old expense, pick today, save | Saves without a "future date" error | | | |
| T14 | Delete | Open an expense, Delete, Confirm | Removed everywhere; totals update; "Expense deleted" | | | |
| T15 | Delete: cancel | Delete, then Cancel | Expense stays | | | |
| T16 | Double tap Save | Tap Save twice quickly | Only one expense is created | | | |
| T17 | Search | Search by part of a description; by category name | Matching expenses only; "No matches found" when none | | | |
| T18 | Category filter | Select a category chip, then combine with search | List narrows; count updates | | | |
| T19 | Clear filters | Use "Clear filters" on the no-match state | Full list returns | | | |
| T20 | Totals | Add expenses today and on other days of this month | "Today's total" and "Spent this month" are correct; count is correct | | | |
| T21 | Budget not set | Fresh install, view Dashboard | "No monthly budget yet" card with Set button | | | |
| T22 | Set budget | Set ₱5000 | Dashboard card shows spent / ₱5,000, progress bar, remaining; Settings shows ₱5,000 | | | |
| T23 | Budget 80% | Spend 80% to 99% of budget | Status shows warning and "% used" | | | |
| T24 | Budget exceeded | Spend more than the budget | "Over budget" with the amount; "Budget reached" text | | | |
| T25 | Budget exactly reached | Spend exactly the budget | 100% used, remaining ₱0, not "over" | | | |
| T26 | Budget validation | Try empty, `0`, `-5`, `abc`, `1e3`, `100.555`, `2000000` | Each shows an error; nothing saved | | | |
| T27 | Budget persistence | Set budget, close the app, reopen | Budget is still set | | | |
| T28 | Reports | Switch Today / Week / Month / All time | Total, donut chart and breakdown change correctly; top category is right | | | |
| T29 | Clear all expenses | Settings, clear records, confirm | List empty everywhere; budget is kept | | | |
| T30 | Navigation | Tap every button and tab; use the Back button on each screen | Goes to the right screen; Back never lands on Splash or Auth after login | | | |
| T31 | Log out | Settings, Log out, then Back | Returns to Auth; Back does not return to the app | | | |
| T32 | Many records | Add 30 or more expenses | List scrolls smoothly; no overflow | | | |
| T33 | Small screen | Run on a small emulator; large font setting | No "RenderFlex overflowed" errors | | | |
| T34 | Long text | Description with 100+ characters | Cards truncate with "..."; Details screen still readable | | | |

## 4. Bug log

Found while integrating (by reading the code against the backend rules). Please
re-verify each one on a device.

| No. | Bug | Where | Fix | Status |
| --- | --- | --- | --- | --- |
| B1 | Expenses and budget lived only in memory, so everything was lost when the app closed | all screens | Connected to SQLite through `ExpenseStore` | Fixed, verify with T05, T27 |
| B2 | Editing an expense to "today" could create a time later than now, which the backend rejects ("date cannot be in the future") | `expense_form_screen` `_pickDate` | Time is limited to the current time | Fixed, verify with T13 |
| B3 | Budget field accepted `NaN`, `Infinity`, `1e3` and 3+ decimals, which the backend then rejected | `budget_screen` validator | Only numbers with up to 2 decimals are accepted | Fixed, verify with T26 |
| B4 | Expense amount had no upper limit; a huge number could overflow the cents value stored in SQLite | `expense_form_screen` validator | Maximum ₱1,000,000 (same as the budget) | Fixed, verify with T07 |
| B5 | Saving is now asynchronous, so a double tap on Save could create duplicates | expense form, budget screen | Save button is disabled while saving | Fixed, verify with T16 |
| B6 | Dashboard showed a made-up ₱10,000 budget when none was set | `dashboard_screen` | Shows "No monthly budget yet" with a Set button | Fixed, verify with T21 |
| B7 | "Clear all expenses" only emptied the in-memory list | `settings_screen` | New `deleteAll()` in the backend | Fixed, verify with T29 |

## 5. Known limitations (not fixed, discuss with the group)

1. **Accounts are not saved.** `session.dart` keeps users in memory with plain-text passwords, so sign-ups are lost on restart and Splash always opens Auth. The backend has no users table. Decide whether to add one or keep this as a prototype.
2. **No web support.** `sqflite` runs on Android and iOS only.
3. **Budgets do not carry over.** Each month needs a new budget (the app asks for it on the Dashboard).
4. **"Week" in Reports means the last 7 days**, while the backend's weekly summary means Monday to Sunday. The UI currently computes its own totals, so this only matters if the backend summary is used later.
5. History search matches description **and** category; the backend search matches description only. The UI filters its in-memory list, so the screen behaves as designed.
6. `flutter pub get` must be run again in `front_end` (the committed `pubspec.lock` is out of date after adding the backend dependency).
