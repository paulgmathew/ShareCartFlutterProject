double _readDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? 0;
  return 0;
}

class BestPriceSummaryModel {
  final String? canonicalItemId;
  final String itemName;
  final double lowestPrice;
  final String? storeId;
  final String? storeName;
  final double? unitPrice;
  final double? unitSize;
  final double? quantity;
  final String? unit;

  const BestPriceSummaryModel({
    required this.canonicalItemId,
    required this.itemName,
    required this.lowestPrice,
    required this.storeId,
    required this.storeName,
    this.unitPrice,
    this.unitSize,
    this.quantity,
    this.unit,
  });

  factory BestPriceSummaryModel.fromJson(Map<String, dynamic> json) {
    return BestPriceSummaryModel(
      canonicalItemId: json['canonicalItemId']?.toString(),
      itemName: (json['itemName'] ?? '').toString(),
      lowestPrice:
          json['lowestPrice'] == null ? 0 : _readDouble(json['lowestPrice']),
      storeId: json['storeId']?.toString(),
      storeName: json['storeName']?.toString(),
      unitPrice:
          json['unitPrice'] == null ? null : _readDouble(json['unitPrice']),
      unitSize: json['unitSize'] == null ? null : _readDouble(json['unitSize']),
      quantity: json['quantity'] == null ? null : _readDouble(json['quantity']),
      unit: json['unit']?.toString(),
    );
  }
}
