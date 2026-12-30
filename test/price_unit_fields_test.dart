import 'package:flutter_test/flutter_test.dart';
import 'package:share_cart/models/confirm_prices_request_model.dart';
import 'package:share_cart/models/item_price_model.dart';

void main() {
  test('confirm price item preserves unit price and unit size', () {
    final item = ConfirmPriceItem(
      itemName: 'Apples',
      price: 2.50,
      unitPrice: 1.00,
      unitSize: 0.5,
      quantity: 1.25,
      unit: 'lb',
      confidence: 0.95,
      edited: true,
    );

    final json = item.toJson();

    expect(json['price'], 2.50);
    expect(json['unitPrice'], 1.00);
    expect(json['unitSize'], 0.5);
    expect(json['quantity'], 1.25);
    expect(json['unit'], 'lb');
  });

  test('price history item parses unit price and unit size', () {
    final item = ItemPriceModel.fromJson({
      'id': 'price-1',
      'itemName': 'Apples',
      'price': 2.50,
      'unitPrice': 1.00,
      'unitSize': 0.5,
      'quantity': 1.25,
      'unit': 'lb',
      'capturedAt': '2026-12-29T23:00:00Z',
      'createdAt': '2026-12-29T23:00:00Z',
    });

    expect(item.price, 2.50);
    expect(item.unitPrice, 1.00);
    expect(item.unitSize, 0.5);
    expect(item.quantity, 1.25);
    expect(item.unit, 'lb');
  });
}
