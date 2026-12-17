// To parse this JSON data, do
//
//     final clubpointResponse = clubpointResponseFromJson(jsonString);

import 'dart:convert';

ClubpointResponse clubpointResponseFromJson(String str) {
  final decoded = json.decode(str);
  if (decoded is Map) {
    return ClubpointResponse.fromJson(Map<String, dynamic>.from(decoded));
  }
  return ClubpointResponse(clubpoints: []);
}

String clubpointResponseToJson(ClubpointResponse data) =>
    json.encode(data.toJson());

int? _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double? _parseDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

class ClubpointResponse {
  ClubpointResponse({
    this.clubpoints,
    this.links,
    this.meta,
    this.success,
    this.status,
  });

  List<ClubPoint>? clubpoints;
  Links? links;
  Meta? meta;
  bool? success;
  int? status;

  factory ClubpointResponse.fromJson(Map<String, dynamic> json) =>
      ClubpointResponse(
        clubpoints: json["data"] is List
            ? List<ClubPoint>.from(
                (json["data"] as List)
                    .whereType<Map>()
                    .map((x) => ClubPoint.fromJson(Map<String, dynamic>.from(x))),
              )
            : [],
        links: json["links"] is Map
            ? Links.fromJson(Map<String, dynamic>.from(json["links"]))
            : null,
        meta: json["meta"] is Map
            ? Meta.fromJson(Map<String, dynamic>.from(json["meta"]))
            : null,
        success: json["success"] is bool ? json["success"] : null,
        status: _parseInt(json["status"]),
      );

  Map<String, dynamic> toJson() => {
        "data": clubpoints != null
            ? List<dynamic>.from(clubpoints!.map((x) => x.toJson()))
            : [],
        "links": links?.toJson(),
        "meta": meta?.toJson(),
        "success": success,
        "status": status,
      };
}

class ClubPoint {
  ClubPoint({
    this.id,
    this.user_id,
    this.orderCode,
    this.points,
    this.convertible_club_point,
    this.convert_status,
    this.date,
  });

  int? id;
  int? user_id;
  var orderCode;
  double? points;
  var convertible_club_point;
  int? convert_status;
  String? date;

  factory ClubPoint.fromJson(Map<String, dynamic> json) => ClubPoint(
        id: _parseInt(json["id"]),
        user_id: _parseInt(json["user_id"]),
        orderCode: json["order_code"],
        points: _parseDouble(json["points"]),
        convertible_club_point: json["convertible_club_point"],
        convert_status: _parseInt(json["convert_status"]),
        date: json["date"]?.toString(),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "user_id": user_id,
        "order_code": orderCode,
        "points": points,
        "convertible_club_point": convertible_club_point,
        "convert_status": convert_status,
        "date": date,
      };
}

class Links {
  Links({
    this.first,
    this.last,
    this.prev,
    this.next,
  });

  String? first;
  String? last;
  dynamic prev;
  String? next;

  factory Links.fromJson(Map<String, dynamic> json) => Links(
        first: json["first"]?.toString(),
        last: json["last"]?.toString(),
        prev: json["prev"],
        next: json["next"]?.toString(),
      );

  Map<String, dynamic> toJson() => {
        "first": first,
        "last": last,
        "prev": prev,
        "next": next,
      };
}

class Meta {
  Meta({
    this.currentPage,
    this.from,
    this.lastPage,
    this.path,
    this.perPage,
    this.to,
    this.total,
  });

  int? currentPage;
  int? from;
  int? lastPage;
  String? path;
  int? perPage;
  int? to;
  int? total;

  factory Meta.fromJson(Map<String, dynamic> json) => Meta(
        currentPage: _parseInt(json["current_page"]),
        from: _parseInt(json["from"]),
        lastPage: _parseInt(json["last_page"]),
        path: json["path"]?.toString(),
        perPage: _parseInt(json["per_page"]),
        to: _parseInt(json["to"]),
        total: _parseInt(json["total"]),
      );

  Map<String, dynamic> toJson() => {
        "current_page": currentPage,
        "from": from,
        "last_page": lastPage,
        "path": path,
        "per_page": perPage,
        "to": to,
        "total": total,
      };
}
