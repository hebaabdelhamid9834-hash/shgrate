// To parse this JSON data, do
//
//     final refundRequestResponse = refundRequestResponseFromJson(jsonString);

import 'dart:convert';

RefundRequestResponse refundRequestResponseFromJson(String str) {
  final decoded = json.decode(str);
  if (decoded is Map) {
    return RefundRequestResponse.fromJson(Map<String, dynamic>.from(decoded));
  }
  return RefundRequestResponse(refund_requests: []);
}

String refundRequestResponseToJson(RefundRequestResponse data) =>
    json.encode(data.toJson());

int? _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

class RefundRequestResponse {
  RefundRequestResponse({
    this.refund_requests,
    this.links,
    this.meta,
    this.success,
    this.status,
  });

  List<RefundRequest>? refund_requests;
  Links? links;
  Meta? meta;
  bool? success;
  int? status;

  factory RefundRequestResponse.fromJson(Map<String, dynamic> json) =>
      RefundRequestResponse(
        refund_requests: json["data"] is List
            ? List<RefundRequest>.from(
                (json["data"] as List).whereType<Map>().map(
                      (x) => RefundRequest.fromJson(
                        Map<String, dynamic>.from(x),
                      ),
                    ),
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
        "data": refund_requests != null
            ? List<dynamic>.from(refund_requests!.map((x) => x.toJson()))
            : [],
        "links": links?.toJson(),
        "meta": meta?.toJson(),
        "success": success,
        "status": status,
      };
}

class RefundRequest {
  RefundRequest({
    this.id,
    this.user_id,
    this.order_code,
    this.product_name,
    this.product_price,
    this.refund_status,
    this.refund_label,
    this.date,
  });

  int? id;
  int? user_id;
  String? order_code;
  String? product_name;
  String? product_price;
  int? refund_status;
  String? refund_label;
  String? date;

  factory RefundRequest.fromJson(Map<String, dynamic> json) => RefundRequest(
        id: _parseInt(json["id"]),
        user_id: _parseInt(json["user_id"]),
        order_code: json["order_code"]?.toString(),
        product_name: json["product_name"]?.toString(),
        product_price: json["product_price"]?.toString(),
        refund_status: _parseInt(json["refund_status"]),
        refund_label: json["refund_label"]?.toString(),
        date: json["date"]?.toString(),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "user_id": user_id,
        "order_code": order_code,
        "product_name": product_name,
        "product_price": product_price,
        "refund_status": refund_status,
        "refund_label": refund_label,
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
