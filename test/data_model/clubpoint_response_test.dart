import 'package:active_ecommerce_cms_demo_app/data_model/clubpoint_response.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClubpointResponse', () {
    test('parses valid paginated response', () {
      const payload = '''
      {
        "data": [
          {
            "id": 10,
            "user_id": 42,
            "order_code": "ORD-1001",
            "points": 25,
            "convertible_club_point": 25,
            "convert_status": 0,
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

      final response = clubpointResponseFromJson(payload);

      expect(response.clubpoints, hasLength(1));
      expect(response.clubpoints!.first.id, 10);
      expect(response.clubpoints!.first.user_id, 42);
      expect(response.clubpoints!.first.orderCode, 'ORD-1001');
      expect(response.clubpoints!.first.points, 25.0);
      expect(response.clubpoints!.first.convertible_club_point, 25);
      expect(response.clubpoints!.first.convert_status, 0);
      expect(response.clubpoints!.first.date, '17-12-2026');
      expect(response.links?.first, 'https://example.com?page=1');
      expect(response.meta?.total, 1);
      expect(response.success, isTrue);
      expect(response.status, 200);
    });

    test('handles null data, links, and meta without throwing', () {
      const payload = '{"data": null, "links": null, "meta": null}';

      final response = clubpointResponseFromJson(payload);

      expect(response.clubpoints, isEmpty);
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
      const bannedPayload =
          '{"result": false, "status": "banned", "message": "User is banned"}';

      final response = clubpointResponseFromJson(bannedPayload);

      expect(response.clubpoints, isEmpty);
      expect(response.links, isNull);
      expect(response.meta, isNull);
      expect(response.status, isNull);
    });

    test('handles null or string points safely', () {
      const payload = '''
      {
        "data": [
          {"id": 1, "points": null},
          {"id": 2, "points": "12.5"}
        ]
      }
      ''';

      final response = clubpointResponseFromJson(payload);

      expect(response.clubpoints, hasLength(2));
      expect(response.clubpoints![0].points, isNull);
      expect(response.clubpoints![1].points, 12.5);
    });
  });
}
