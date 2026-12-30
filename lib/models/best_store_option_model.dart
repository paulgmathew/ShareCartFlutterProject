double _readDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? 0;
  return 0;
}

class BestStoreOptionModel {
  final String? storeId;
  final String storeName;
  final double lowestPrice;
  final double? unitPrice;
  final double? unitSize;
  final double? quantity;
  final String? unit;

  const BestStoreOptionModel({
    required this.storeId,
    required this.storeName,
    required this.lowestPrice,
    this.unitPrice,
    this.unitSize,
    this.quantity,
    this.unit,
  });

  factory BestStoreOptionModel.fromJson(Map<String, dynamic> json) {
    return BestStoreOptionModel(
      storeId: json['storeId']?.toString(),
      storeName: (json['storeName'] ?? '').toString(),
      lowestPrice: json['price'] == null ? 0 : _readDouble(json['price']),
      unitPrice:
          json['unitPrice'] == null ? null : _readDouble(json['unitPrice']),
      unitSize: json['unitSize'] == null ? null : _readDouble(json['unitSize']),
      quantity: json['quantity'] == null ? null : _readDouble(json['quantity']),
      unit: json['unit']?.toString(),
    );
  }
}
