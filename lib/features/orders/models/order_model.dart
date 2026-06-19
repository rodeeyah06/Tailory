class OrderModel {
  final String id;
  final String tailorId;
  final String clientId;
  final String clientName;
  final String outfitName;
  final String? fabricType;
  final double? price;
  final double depositPaid;
  final String status;
  final DateTime? dueDate;
  final List<Map<String, dynamic>> expenseItems;
  final List<Map<String, dynamic>> marketChecklist;
  final String? notes;
  final DateTime createdAt;

  const OrderModel({
    required this.id,
    required this.tailorId,
    required this.clientId,
    required this.clientName,
    required this.outfitName,
    this.fabricType,
    this.price,
    this.depositPaid = 0,
    this.status = 'pending',
    this.dueDate,
    this.expenseItems = const [],
    this.marketChecklist = const [],
    this.notes,
    required this.createdAt,
  });

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    return OrderModel(
      id: map['id'] ?? '',
      tailorId: map['tailor_id'] ?? '',
      clientId: map['client_id'] ?? '',
      clientName: map['client_name'] ?? '',
      outfitName: map['outfit_name'] ?? '',
      fabricType: map['fabric_type'],
      price: map['price'] != null
          ? double.tryParse(map['price'].toString())
          : null,
      depositPaid: map['deposit_paid'] != null
          ? double.tryParse(map['deposit_paid'].toString()) ?? 0
          : 0,
      status: map['status'] ?? 'pending',
      dueDate: map['due_date'] != null
          ? DateTime.tryParse(map['due_date'])
          : null,
      expenseItems: map['expense_items'] != null
          ? List<Map<String, dynamic>>.from(map['expense_items'])
          : [],
      marketChecklist: map['market_checklist'] != null
          ? List<Map<String, dynamic>>.from(map['market_checklist'])
          : [],
      notes: map['notes'],
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at']) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  double get totalExpenses => expenseItems.fold(
      0, (sum, item) => sum + (double.tryParse(item['amount'].toString()) ?? 0));

  double get balance => (price ?? 0) - depositPaid;

  double get profit => (price ?? 0) - totalExpenses;

  int get marketItemsBought =>
      marketChecklist.where((i) => i['bought'] == true).length;

  OrderModel copyWith({
    String? status,
    double? price,
    double? depositPaid,
    List<Map<String, dynamic>>? expenseItems,
    List<Map<String, dynamic>>? marketChecklist,
    String? notes,
  }) {
    return OrderModel(
      id: id,
      tailorId: tailorId,
      clientId: clientId,
      clientName: clientName,
      outfitName: outfitName,
      fabricType: fabricType,
      price: price ?? this.price,
      depositPaid: depositPaid ?? this.depositPaid,
      status: status ?? this.status,
      dueDate: dueDate,
      expenseItems: expenseItems ?? this.expenseItems,
      marketChecklist: marketChecklist ?? this.marketChecklist,
      notes: notes ?? this.notes,
      createdAt: createdAt,
    );
  }
}