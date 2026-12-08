# SpendWise Backend Documentation

## 1. Purpose

The SpendWise backend is the application's local data layer. It saves and
retrieves expense records and monthly budgets using SQLite, allowing this data
to remain available on the device without an internet connection.

This is not a remote server or web API. It is a standalone Flutter/Dart package
in `code/back_end`, designed to be used by the SpendWise Flutter application
when frontend integration is undertaken.

## 2. Scope

The backend implements the data responsibilities in the project proposal:

- Persistent local SQLite storage.
- Create, read, update, and delete (CRUD) operations for expenses.
- Searching expenses by description and filtering by category and date.
- Daily, weekly, and monthly spending totals with category breakdowns.
- Monthly budget storage and budget-status calculations.
- Validation of expense and budget values before saving.

Database categories are stored as text rather than being restricted to a fixed
list. This keeps the data layer independent of the UI's category presentation.

## 3. Technology

- **Language:** Dart
- **Framework/runtime:** Flutter
- **Database:** SQLite through the `sqflite` package
- **Database path handling:** `path`
- **Testing:** `flutter_test` and `sqflite_common_ffi`

## 4. Package Structure

| Location | Responsibility |
| --- | --- |
| `lib/spendwise_backend.dart` | Public package entry point and exported types |
| `lib/src/database/` | Opens SQLite, creates tables and indexes, and owns the schema version |
| `lib/src/models/` | Expense, filter, summary, and budget-status data models |
| `lib/src/repositories/` | Expense CRUD/search/reporting and monthly-budget operations |
| `lib/src/errors/` | Explicit validation and missing-record exceptions |
| `test/` | Automated repository and SQLite tests |

## 5. Database Design

### `expenses`

| Column | SQLite type | Purpose |
| --- | --- | --- |
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` | Unique expense identifier |
| `description` | `TEXT NOT NULL` | Short description of the expense |
| `amount_cents` | `INTEGER NOT NULL` | Amount stored in cents to avoid floating-point rounding |
| `category` | `TEXT NOT NULL` | Expense category |
| `payment_method` | `TEXT NOT NULL` | Payment method, such as Cash or GCash |
| `date_ms` | `INTEGER NOT NULL` | Expense date/time as epoch milliseconds |

Indexes on date and category/date support the list, category filter, and
date-range queries.

### `monthly_budgets`

| Column | SQLite type | Purpose |
| --- | --- | --- |
| `month_key` | `TEXT PRIMARY KEY` | Calendar month in `YYYY-MM` format |
| `amount_cents` | `INTEGER NOT NULL` | Monthly budget stored in cents |

The month key allows each month to have its own saved budget. SQLite constraints
also prevent non-positive amounts from being stored.

## 6. Main Components and Operations

### Database

`SpendWiseDatabase` opens the shared local database on first use and creates
the schema. It accepts an optional database factory and path for tests. Call
`close()` when the connection is no longer needed.

### Expense repository

`ExpenseRepository` provides:

- `create(expense)` — saves an expense and returns its generated ID.
- `getById(id)` — retrieves one expense, or returns `null` if it is absent.
- `getAll(filter: ...)` — lists newest expenses first, with optional search,
  category/date filters, and pagination.
- `update(expense)` — updates an existing record.
- `delete(id)` — removes a record.
- `getSummary(period: ...)` — returns the total, count, and category totals for
  today, the current week, or the current month.

The weekly summary uses a Monday-to-Sunday calendar week. Date filters use an
inclusive `dateFrom` and an exclusive `dateBefore` boundary.

### Budget repository

`BudgetRepository` provides:

- `setMonthlyBudget(amount, month: ...)` — creates or replaces a month's budget.
- `getMonthlyBudget(month: ...)` — returns the saved amount or `null`.
- `getStatus(month: ...)` — returns the budget, spending, remaining amount,
  progress, and exceeded status; returns `null` when no budget is set.

### Partial code snippets

These are illustrative fragments; they assume `expenses` and `budgets` have
already been created as shown in the usage example below.

Create an expense and search records by category and date:

```dart
final id = await expenses.create(
  ExpenseRecord(
    description: 'Lunch',
    amount: 120.50,
    category: 'Food and Drinks',
    paymentMethod: 'Cash',
    date: DateTime.now(),
  ),
);

final now = DateTime.now();
final monthStart = DateTime(now.year, now.month);
final nextMonth = DateTime(now.year, now.month + 1);
final matchingExpenses = await expenses.getAll(
  filter: ExpenseFilter(
    category: 'Food and Drinks',
    dateFrom: monthStart,
    dateBefore: nextMonth,
    limit: 20,
  ),
);
```

Get a period summary and check whether the monthly budget was exceeded:

```dart
final summary = await expenses.getSummary(
  period: SummaryPeriod.thisMonth,
);
final budgetStatus = await budgets.getStatus();

if (budgetStatus?.isExceeded ?? false) {
  // The UI can display a budget warning here.
}
```

Catch invalid input at the calling layer and present a clear message:

```dart
try {
  await expenses.create(expense);
} on ValidationException catch (error) {
  // Show error.message to the user.
}
```

The database stores money as integer cents and converts it back when reading:

```dart
'amount_cents': (amount * 100).round()
```

```dart
amount: (map['amount_cents'] as int) / 100
```

## 7. Validation and Error Handling

Before an expense is saved or updated, the backend checks that:

- Description, category, and payment method are not blank.
- Amount is finite, positive, and has no more than two decimal places.
- Expense date is not in the future.
- An update has a valid record ID.

Monthly budgets must also be finite, positive amounts with no more than two
decimal places. Invalid input throws `ValidationException`; updating or
deleting a missing expense throws `RecordNotFoundException`. These failures
are reported explicitly rather than treated as successful operations.

## 8. Example Usage

Import the public package entry point:

```dart
import 'package:spendwise_backend/spendwise_backend.dart';

final database = SpendWiseDatabase();
final expenses = ExpenseRepository(database);
final budgets = BudgetRepository(database);

final expenseId = await expenses.create(
  ExpenseRecord(
    description: 'Lunch',
    amount: 120.50,
    category: 'Food and Drinks',
    paymentMethod: 'Cash',
    date: DateTime.now(),
  ),
);

final savedExpense = await expenses.getById(expenseId);
await budgets.setMonthlyBudget(10000);

final status = await budgets.getStatus();
await database.close();
```

This package is not yet connected to the frontend. Add it as a local path
dependency in `front_end/pubspec.yaml` when integration is ready:

```yaml
dependencies:
  spendwise_backend:
    path: ../back_end
```

## 9. Testing

Run these commands from the `code/back_end` directory:

```powershell
flutter pub get
flutter analyze
flutter test --reporter expanded
```

The tests use an in-memory SQLite database and cover expense CRUD and money
precision, category/search/date filtering, monthly and category summaries,
budget status, calendar day/week boundaries, invalid input, and missing-record
updates.

## 10. Current Scope and Follow-up

The backend follows the current Flutter expense model: the proposal's expense
title is represented by `description`, and `paymentMethod` is also stored.
The proposal mentions optional notes, but the current frontend expense model
does not define a notes field, so notes are not persisted by this version.
Confirm the desired field with the team before adding it to the database and
frontend model.

The project proposal does not define account authentication. The backend
therefore focuses on expenses and budgets; the current frontend's temporary
in-memory sign-in/session data has not been replaced by this package.

### Report-ready summary

The SpendWise backend was developed as a local data layer using Dart, Flutter,
and SQLite. It provides persistent storage for expense records and monthly
budgets, together with expense CRUD operations, search and filtering, spending
summaries, budget-status calculations, and input validation. Monetary values
are stored as integer cents to avoid floating-point rounding, while expense
dates are stored as epoch milliseconds. The backend is organized into database,
model, repository, and error-handling components and is tested with an
in-memory SQLite database. Frontend integration is a separate follow-up task.
