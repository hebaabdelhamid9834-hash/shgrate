import 'package:active_ecommerce_cms_demo_app/data_model/refund_request_response.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RefundRequestResponse', () {
    test('parses valid paginated response', () {
      const payload = '''
      {
        "data": [
          {
            "id": 7,
            "user_id": 42,
            "order_code": "ORD-2002",
            "product_name": "Demo Product",
            "product_price": "99.00 SAR",
            "refund_status": 1,
            "refund_label": "Approved",
            "date": "17-12-2026"
          }
        ],
        "links": {
          "first": "https://example.com?page=1",
          "last": "https://example.com?page=1",
          "prev": null,
          "next": null
        },
        "meta": {
          "current_page": 1,
          "from": 1,
          "last_page": 1,
          "path": "https://example.com",
          "per_page": 10,
          "to": 1,
          "total": 1
        },
        "success": true,
        "status": 200
      }
      ''';

      final response = refundRequestResponseFromJson(payload);

      expect(response.refund_requests, hasLength(1));
      expect(response.refund_requests!.first.id, 7);
      expect(response.refund_requests!.first.user_id, 42);
      expect(response.refund_requests!.first.order_code, 'ORD-2002');
      expect(response.refund_requests!.first.product_name, 'Demo Product');
      expect(response.refund_requests!.first.product_price, '99.00 SAR');
      expect(response.refund_requests!.first.refund_status, 1);
      expect(response.refund_requests!.first.refund_label, 'Approved');
      expect(response.refund_requests!.first.date, '17-12-2026');
      expect(response.links?.first, 'https://example.com?page=1');
      expect(response.meta?.total, 1);
      expect(response.success, isTrue);
      expect(response.status, 200);
    });

    test('handles null data, links, and meta without throwing', () {
      const payload = '{"data": null, "links": null, "meta": null}';

      final response = refundRequestResponseFromJson(payload);

      expect(response.refund_requests, isEmpty);
      expect(response.links, isNull);
      expect(response.meta, isNull);
      expect(response.toJson(), {
        'data': [],
        'links': null,
        'meta': null,
        'success': null,
        'status': null,
      });
    });

    test('handles error/unauthenticated/banned responses without throwing', () {
      const errorPayload =
          '{"result": false, "status": "banned", "message": "User is banned"}';

      final response = refundRequestResponseFromJson(errorPayload);

      expect(response.refund_requests, isEmpty);
      expect(response.links, isNull);
      expect(response.meta, isNull);
      expect(response.status, isNull);
    });
  });
}
