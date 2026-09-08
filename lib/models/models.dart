import 'package:cloud_firestore/cloud_firestore.dart';

class ShopModel {
  final String phone;
  final String mugutId;
  final String restaurantName;
  final String ownerName;
  final String address;
  final String taxNumber;
  final String cuisineType;
  final double latitude;
  final double longitude;
  final bool isOpen;
  final bool isApproved;
  final double rating;
  final int reviewCount;
  final String deliveryTime;
  final double deliveryFee;
  final double minOrderAmount;
  final bool isVisible;
  final String logoUrl;
  final String coverUrl;
  final bool autoApprove;
  final String deliveryMode;
  final bool forwardToCourier;

  ShopModel({
    required this.phone,
    required this.mugutId,
    required this.restaurantName,
    required this.ownerName,
    required this.address,
    required this.taxNumber,
    required this.cuisineType,
    required this.latitude,
    required this.longitude,
    required this.isOpen,
    required this.isApproved,
    required this.rating,
    required this.reviewCount,
    required this.deliveryTime,
    required this.deliveryFee,
    required this.minOrderAmount,
    required this.isVisible,
    required this.logoUrl,
    required this.coverUrl,
    required this.autoApprove,
    required this.deliveryMode,
    required this.forwardToCourier,
  });

  factory ShopModel.fromMap(Map<String, dynamic> map, String phone) {
    return ShopModel(
      phone: phone,
      mugutId: map['mugut_id']?.toString() ?? map['id']?.toString() ?? '',
      restaurantName: map['restaurantName']?.toString() ?? map['name']?.toString() ?? map['shopName']?.toString() ?? map['dukkanAdi']?.toString() ?? '',
      ownerName: map['ownerName']?.toString() ?? map['owner_name']?.toString() ?? map['owner']?.toString() ?? '',
      address: map['address']?.toString() ?? '',
      taxNumber: map['taxNumber']?.toString() ?? '',
      cuisineType: map['cuisineType']?.toString() ?? 'Fast Food',
      latitude: double.tryParse(map['latitude']?.toString() ?? '') ?? 37.96,
      longitude: double.tryParse(map['longitude']?.toString() ?? '') ?? 58.326,
      isOpen: map['isOpen'] == true,
      isApproved: map['isApproved'] != false,
      rating: double.tryParse(map['rating']?.toString() ?? '') ?? 0.0,
      reviewCount: int.tryParse(map['reviewCount']?.toString() ?? '') ?? 0,
      deliveryTime: map['deliveryTime']?.toString() ?? '30-45 dk',
      deliveryFee: double.tryParse(map['deliveryFee']?.toString() ?? '') ?? 0.0,
      minOrderAmount: double.tryParse(map['minOrderAmount']?.toString() ?? map['minOrderValue']?.toString() ?? '') ?? 50.0,
      isVisible: map['isVisible'] != false,
      logoUrl: map['logoUrl']?.toString() ?? map['logo']?.toString() ?? '',
      coverUrl: map['coverUrl']?.toString() ?? map['cover']?.toString() ?? '',
      autoApprove: map['autoApprove'] == true,
      deliveryMode: map['deliveryMode']?.toString() ?? 'Kendi Kuryem',
      forwardToCourier: map['forwardToCourier'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'phone': phone,
      'mugut_id': mugutId,
      'id': mugutId,
      'restaurantName': restaurantName,
      'ownerName': ownerName,
      'address': address,
      'taxNumber': taxNumber,
      'cuisineType': cuisineType,
      'latitude': latitude,
      'longitude': longitude,
      'isOpen': isOpen,
      'isApproved': isApproved,
      'rating': rating,
      'reviewCount': reviewCount,
      'deliveryTime': deliveryTime,
      'deliveryFee': deliveryFee,
      'minOrderAmount': minOrderAmount,
      'isVisible': isVisible,
      'logoUrl': logoUrl,
      'coverUrl': coverUrl,
      'autoApprove': autoApprove,
      'deliveryMode': deliveryMode,
      'forwardToCourier': forwardToCourier,
    };
  }
}

class OrderModel {
  final String id;
  final String firestoreId;
  final String type; // 'new', 'ready', 'on-way', 'delivered', 'cancelled'
  final String customer;
  final String? customerUid;
  final String summary;
  final String address;
  final String total;
  final String payment;
  final String platform;
  final String contact;
  final String time;
  final String status;
  final String? courierName;
  final Timestamp? timestamp;
  final double? latitude;
  final double? longitude;
  final List<dynamic>? rawItems;
  final String? floor;
  final String? doorNo;
  final String? buildingNo;
  final String? street;
  final String? district;
  final String? city;
  final String? deliveryTime;
  final String? note;

  OrderModel({
    required this.id,
    required this.firestoreId,
    required this.type,
    required this.customer,
    this.customerUid,
    required this.summary,
    required this.address,
    required this.total,
    required this.payment,
    required this.platform,
    required this.contact,
    required this.time,
    required this.status,
    this.courierName,
    this.timestamp,
    this.latitude,
    this.longitude,
    this.rawItems,
    this.floor,
    this.doorNo,
    this.buildingNo,
    this.street,
    this.district,
    this.city,
    this.deliveryTime,
    this.note,
  });

  OrderModel copyWith({
    String? floor,
    String? doorNo,
    String? buildingNo,
    String? street,
    String? district,
    String? city,
    String? deliveryTime,
    String? note,
  }) {
    return OrderModel(
      id: id,
      firestoreId: firestoreId,
      type: type,
      customer: customer,
      customerUid: customerUid,
      summary: summary,
      address: address,
      total: total,
      payment: payment,
      platform: platform,
      contact: contact,
      time: time,
      status: status,
      courierName: courierName,
      timestamp: timestamp,
      latitude: latitude,
      longitude: longitude,
      rawItems: rawItems,
      floor: floor ?? this.floor,
      doorNo: doorNo ?? this.doorNo,
      buildingNo: buildingNo ?? this.buildingNo,
      street: street ?? this.street,
      district: district ?? this.district,
      city: city ?? this.city,
      deliveryTime: deliveryTime ?? this.deliveryTime,
      note: note ?? this.note,
    );
  }

  List<OrderItemModel> get itemsList {
    if (rawItems != null && rawItems!.isNotEmpty) {
      return rawItems!.map((it) {
        if (it is Map) {
          return OrderItemModel(
            name: it['name']?.toString() ?? it['title']?.toString() ?? 'Ürün',
            count: int.tryParse(it['count']?.toString() ?? it['quantity']?.toString() ?? it['adet']?.toString() ?? '1') ?? 1,
            price: double.tryParse(it['price']?.toString() ?? it['total']?.toString() ?? '0') ?? 0.0,
            note: it['note']?.toString() ?? it['notes']?.toString() ?? it['aciklama']?.toString(),
            imageUrl: it['imageUrl']?.toString() ?? it['image']?.toString() ?? it['img']?.toString(),
            description: it['description']?.toString() ?? it['desc']?.toString(),
            options: it['options'] is List ? (it['options'] as List) : (it['selectedOptions'] is List ? (it['selectedOptions'] as List) : null),
          );
        }
        return OrderItemModel(name: it.toString());
      }).toList();
    }

    if (summary.isNotEmpty && summary != "Ürün detayı bulunmuyor") {
      final parts = summary.split(RegExp(r'[,;\n]'));
      final list = parts.map((p) {
        final trimmed = p.trim();
        final match = RegExp(r'^(\d+)\s*x\s*(.*)$', caseSensitive: false).firstMatch(trimmed);
        if (match != null) {
          final count = int.tryParse(match.group(1) ?? '1') ?? 1;
          final name = match.group(2)?.trim() ?? trimmed;
          return OrderItemModel(name: name, count: count);
        }
        return OrderItemModel(name: trimmed, count: 1);
      }).where((item) => item.name.isNotEmpty).toList();

      if (list.isNotEmpty) return list;
    }

    return [OrderItemModel(name: summary, count: 1)];
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, String docId) {
    String currentStatus = (map['status'] ?? 'yeni').toString().toLowerCase();
    String computedType = 'new';
    
    if (currentStatus.contains('hazır') || currentStatus.contains('ready') || currentStatus.contains('hazırlanıyor') || currentStatus.contains('preparing') || currentStatus.contains('hazirlaniyor')) {
      computedType = 'ready';
    } else if (currentStatus.contains('yolda') || currentStatus.contains('on-way') || currentStatus.contains('on_the_way') || currentStatus.contains('courier') || currentStatus.contains('teslimatta')) {
      computedType = 'on-way';
    } else if (currentStatus.contains('teslim') || currentStatus.contains('tamam') || currentStatus.contains('delivered')) {
      computedType = 'delivered';
    } else if (currentStatus.contains('iptal') || currentStatus.contains('cancel') || currentStatus.contains('red')) {
      computedType = 'cancelled';
    }

    String orderTime = map['time']?.toString() ?? '';
    if (orderTime.isEmpty && map['createdAt'] != null) {
      try {
        Timestamp t = map['createdAt'] as Timestamp;
        DateTime dt = t.toDate();
        orderTime = "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
      } catch (_) {}
    }

    return OrderModel(
      id: map['id']?.toString() ?? docId,
      firestoreId: docId,
      type: computedType,
      customer: map['customer']?.toString() ?? map['user_name']?.toString() ?? map['userName']?.toString() ?? "İsimsiz Kullanıcı",
      customerUid: map['customerUid']?.toString() ?? map['userId']?.toString(),
      summary: map['summary']?.toString() ?? map['items_summary']?.toString() ?? "Ürün detayı bulunmuyor",
      address: map['deliveryAddress']?.toString() ?? map['address']?.toString() ?? map['address_text']?.toString() ?? map['customer_address']?.toString() ?? "",
      latitude: map['latitude'] != null ? double.tryParse(map['latitude'].toString()) : null,
      longitude: map['longitude'] != null ? double.tryParse(map['longitude'].toString()) : null,
      total: map['total']?.toString() ?? map['price']?.toString() ?? map['total_price']?.toString() ?? "0.00",
      payment: map['payment']?.toString() ?? map['payment_type']?.toString() ?? map['payment_method']?.toString() ?? "Bilinmiyor",
      platform: map['platform']?.toString() ?? "mugtgelsin",
      contact: map['contact']?.toString() ?? map['phone']?.toString() ?? map['user_phone']?.toString() ?? "-",
      time: orderTime,
      status: map['status']?.toString() ?? (computedType == 'new' ? 'Onay Bekliyor' : computedType),
      courierName: map['courier_name']?.toString(),
      timestamp: map['createdAt'] as Timestamp?,
      rawItems: map['items'] is List ? (map['items'] as List) : (map['order_items'] is List ? (map['order_items'] as List) : null),
      floor: map['floor']?.toString() ?? map['kat']?.toString() ?? map['gat']?.toString(),
      doorNo: map['doorNo']?.toString() ?? map['daire']?.toString() ?? map['daireNo']?.toString() ?? map['door_no']?.toString() ?? map['kapy']?.toString(),
      buildingNo: map['buildingNo']?.toString() ?? map['bina']?.toString() ?? map['binaNo']?.toString() ?? map['building_no']?.toString(),
      street: map['street']?.toString() ?? map['koche']?.toString() ?? map['cadde']?.toString() ?? map['sokak']?.toString(),
      district: map['district']?.toString() ?? map['etrap']?.toString() ?? map['ilce']?.toString(),
      city: map['city']?.toString() ?? map['saher']?.toString() ?? map['sehir']?.toString(),
      deliveryTime: map['deliveryTime']?.toString() ?? map['delivery_time']?.toString() ?? map['prepTime']?.toString() ?? map['estimatedTime']?.toString(),
      note: map['note']?.toString() ?? map['orderNote']?.toString() ?? map['customerNote']?.toString() ?? map['notes']?.toString(),
    );
  }
}

class OrderItemModel {
  final String name;
  final int count;
  final double price;
  final String? note;
  final String? imageUrl;
  final String? description;
  final List<dynamic>? options;

  const OrderItemModel({
    required this.name,
    this.count = 1,
    this.price = 0.0,
    this.note,
    this.imageUrl,
    this.description,
    this.options,
  });
}

class MenuItemModel {
  final String id;
  final String firestoreId;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final bool isVisible;
  final int stock;
  final bool deleted;
  final List<dynamic> variants;
  final List<dynamic> extras;
  final bool isCampaign;
  final double? oldPrice;
  final bool isDailyOffer;

  MenuItemModel({
    required this.id,
    required this.firestoreId,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.isVisible,
    required this.stock,
    required this.deleted,
    required this.variants,
    required this.extras,
    this.isCampaign = false,
    this.oldPrice,
    this.isDailyOffer = false,
  });

  factory MenuItemModel.fromMap(Map<String, dynamic> map, String docId) {
    return MenuItemModel(
      id: docId,
      firestoreId: docId,
      name: map['name']?.toString() ?? map['İsim']?.toString() ?? '',
      description: map['description']?.toString() ?? map['Açıklama']?.toString() ?? '',
      price: double.tryParse(map['price']?.toString() ?? map['Fiyat']?.toString() ?? '') ?? 0.0,
      imageUrl: map['image_url']?.toString() ?? map['Resim']?.toString() ?? map['logoUrl']?.toString() ?? '',
      category: map['category']?.toString() ?? 'Genel',
      isVisible: map['isVisible'] != false,
      stock: int.tryParse(map['stock']?.toString() ?? '') ?? 1,
      deleted: map['deleted'] == true,
      variants: map['variants'] as List<dynamic>? ?? [],
      extras: map['extras'] as List<dynamic>? ?? [],
      isCampaign: map['isCampaign'] == true || map['is_campaign'] == true,
      oldPrice: double.tryParse(map['oldPrice']?.toString() ?? map['old_price']?.toString() ?? ''),
      isDailyOffer: map['isDailyOffer'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'image_url': imageUrl,
      'category': category,
      'isDailyOffer': isDailyOffer,
      'isVisible': isVisible,
      'stock': stock,
      'deleted': deleted,
      'variants': variants,
      'extras': extras,
      'isCampaign': isCampaign,
      'oldPrice': oldPrice,
    };
  }
}

class RegionModel {
  final String id;
  final String name;
  final double radius;
  final double fee;
  final String deliveryTime;
  final double minOrder;
  final String color;
  final List<Map<String, double>> polygonPoints;

  RegionModel({
    required this.id,
    required this.name,
    required this.radius,
    required this.fee,
    required this.deliveryTime,
    required this.minOrder,
    required this.color,
    this.polygonPoints = const [],
  });

  factory RegionModel.fromMap(Map<String, dynamic> map, String docId) {
    List<Map<String, double>> parsedPoints = [];
    if (map['polygonPoints'] != null && map['polygonPoints'] is List) {
      for (var point in map['polygonPoints']) {
        if (point is Map) {
          parsedPoints.add({
            'lat': double.tryParse(point['lat']?.toString() ?? '0') ?? 0.0,
            'lng': double.tryParse(point['lng']?.toString() ?? '0') ?? 0.0,
          });
        }
      }
    }

    return RegionModel(
      id: docId,
      name: map['name']?.toString() ?? '',
      radius: double.tryParse(map['radius']?.toString() ?? '') ?? 3.0,
      fee: double.tryParse(map['fee']?.toString() ?? '') ?? 0.0,
      deliveryTime: map['deliveryTime']?.toString() ?? map['pricePerKm']?.toString() ?? '30 dk',
      minOrder: double.tryParse(map['minOrder']?.toString() ?? '') ?? 100.0,
      color: map['color']?.toString() ?? '#FF6B00',
      polygonPoints: parsedPoints,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'radius': radius,
      'fee': fee,
      'deliveryTime': deliveryTime,
      'minOrder': minOrder,
      'color': color,
      'polygonPoints': polygonPoints,
    };
  }
}
