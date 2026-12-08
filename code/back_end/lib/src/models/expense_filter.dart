/// Optional criteria for searching and paging through expenses.
///
/// [dateBefore] is exclusive, which makes date ranges easy to express as
/// `[start of day, start of the following day)`.
class ExpenseFilter {
  const ExpenseFilter({
    this.search,
    this.category,
    this.dateFrom,
    this.dateBefore,
    this.limit,
    this.offset = 0,
  });

  final String? search;
  final String? category;
  final DateTime? dateFrom;
  final DateTime? dateBefore;
  final int? limit;
  final int offset;
}
