class Budget {
  final String id;
  final DateTime startDate;
  final DateTime endDate;
  final double amount;
  final String categoryId;

  Budget({
    required this.id,
    required this.startDate,
    required this.endDate,
    required this.amount,
    required this.categoryId,
  });
}
