class TransactionFilter {
  const TransactionFilter({
    this.accountId,
    this.categoryId,
    this.startDate,
    this.endDate,
    this.searchNote,
  });

  final int? accountId;
  final int? categoryId;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? searchNote;

  TransactionFilter copyWith({
    int? accountId,
    int? categoryId,
    DateTime? startDate,
    DateTime? endDate,
    String? searchNote,
    bool clearAccount = false,
    bool clearCategory = false,
    bool clearDates = false,
    bool clearSearch = false,
  }) {
    return TransactionFilter(
      accountId: clearAccount ? null : (accountId ?? this.accountId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      startDate: clearDates ? null : (startDate ?? this.startDate),
      endDate: clearDates ? null : (endDate ?? this.endDate),
      searchNote: clearSearch ? null : (searchNote ?? this.searchNote),
    );
  }

  bool get hasFilters =>
      accountId != null ||
      categoryId != null ||
      startDate != null ||
      endDate != null ||
      (searchNote != null && searchNote!.isNotEmpty);
}
