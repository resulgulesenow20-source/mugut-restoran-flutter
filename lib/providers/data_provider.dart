import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/alert_service.dart';

class DataProvider extends ChangeNotifier {
  final String shopMugutId;
  final String shopPhone;

  List<OrderModel> _orders = [];
  List<MenuItemModel> _menuItems = [];
  List<RegionModel> _regions = [];

  StreamSubscription<QuerySnapshot>? _ordersSubscription;
  StreamSubscription<QuerySnapshot>? _taxiOrdersSubscription;
  StreamSubscription<QuerySnapshot>? _menuSubscription;
  StreamSubscription<QuerySnapshot>? _regionsSubscription;
  StreamSubscription<QuerySnapshot>? _shopNotificationsSubscription;

  List<OrderModel> _cachedRestaurantOrders = [];
  List<OrderModel> _cachedTaxiOrders = [];

  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _lastPlayedOrderId;
  bool _isAudioEnabled = true;
  bool _initialLoadDone = false;
  final Set<String> _knownOrderIds = {};

  List<Map<String, dynamic>> _shopNotifications = [];
  int _unreadShopNotificationsCount = 0;
  bool _initialShopNotificationsLoaded = false;
  int _lastReadNotificationTime = 0;

  List<OrderModel> get orders => _orders;
  List<MenuItemModel> get menuItems => _menuItems;
  List<RegionModel> get regions => _regions;
  List<Map<String, dynamic>> get shopNotifications => _shopNotifications;
  int get unreadShopNotificationsCount => _unreadShopNotificationsCount;
  bool get isAudioEnabled => _isAudioEnabled;
  bool get isNotificationGranted => AlertService.getNotificationPermission() == 'granted';
  String get notificationPermission => AlertService.getNotificationPermission();

  List<String> courierNames = ['Kurye 1', 'Kurye 2', 'Kurye 3', 'Kurye 4'];

  final List<String> regionColors = [
    '#FF6B00', // Orange
    '#007bff', // Blue
    '#28a745', // Green
    '#6f42c1', // Purple
    '#dc3545', // Red
    '#fd7e14', // Light Orange
    '#20c997'  // Teal
  ];

  DataProvider({required this.shopMugutId, required this.shopPhone}) {
    _loadAudioPreference();
    _loadLastReadNotificationTime();
    _loadCouriers();
    _setupAlerts();
    _startListeners();
  }

  Future<void> _loadCouriers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Clear legacy global key that leaked couriers across shops
      await prefs.remove('shop_courier_names');

      List<String>? local;
      if (shopMugutId.isNotEmpty) {
        local = prefs.getStringList('shop_courier_names_$shopMugutId');
      }
      if (local == null && shopPhone.isNotEmpty) {
        local = prefs.getStringList('shop_courier_names_$shopPhone');
      }

      if (local != null && local.isNotEmpty) {
        courierNames = local;
        notifyListeners();
      }

      DocumentSnapshot<Map<String, dynamic>>? doc;
      if (shopMugutId.isNotEmpty) {
        doc = await FirebaseFirestore.instance.collection('Dukkanlar').doc(shopMugutId).get();
      }
      if ((doc == null || !doc.exists) && shopPhone.isNotEmpty) {
        doc = await FirebaseFirestore.instance.collection('Dukkanlar').doc(shopPhone).get();
      }

      if (doc != null && doc.exists && doc.data() != null) {
        final data = doc.data()!;
        final raw = data['courier_names'] ?? data['couriers'];
        if (raw is List && raw.isNotEmpty) {
          final loaded = raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
          if (loaded.isNotEmpty) {
            courierNames = loaded;
            if (shopMugutId.isNotEmpty) {
              await prefs.setStringList('shop_courier_names_$shopMugutId', loaded);
            }
            if (shopPhone.isNotEmpty) {
              await prefs.setStringList('shop_courier_names_$shopPhone', loaded);
            }
            notifyListeners();
          }
        }
      }
    } catch (e) {
      debugPrint("Error loading couriers: $e");
    }
  }

  Future<void> _loadAudioPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isAudioEnabled = prefs.getBool('restaurant_audio_alerts_enabled') ?? true;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setAudioEnabled(bool enabled) async {
    _isAudioEnabled = enabled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('restaurant_audio_alerts_enabled', enabled);
    } catch (_) {}
    if (enabled) {
      AlertService.unlockAudio();
    }
  }

  void enableAudio() {
    setAudioEnabled(true);
  }

  void toggleAudio() {
    setAudioEnabled(!_isAudioEnabled);
  }

  void _setupAlerts() {
    AlertService.setTabResumedCallback(() {
      AlertService.stopTitleBlink();
      recheckConnection();
    });
    AlertService.requestWakeLock();
    AlertService.enableBackgroundKeepAlive();
  }

  void recheckConnection() {
    try {
      FirebaseFirestore.instance.enableNetwork();
    } catch (e) {
      debugPrint("Firestore enableNetwork error: $e");
    }
  }

  Future<bool> requestAndEnableBackgroundAlerts() async {
    enableAudio();
    AlertService.unlockAudio();
    AlertService.enableBackgroundKeepAlive();
    final perm = await AlertService.requestNotificationPermission();
    notifyListeners();

    AlertService.playChime();
    if (perm == 'granted') {
      AlertService.showNotification(
        title: '🔔 Duýduryşlar we Ses Işjeň! / Уведомления активны!',
        body: 'Programmadan çyksaňyz hem täze sargyt gelende jaň kakylar.',
        orderId: 'setup_${DateTime.now().millisecondsSinceEpoch}',
      );
    }
    return perm == 'granted';
  }

  Future<void> testSound() async {
    enableAudio();
    AlertService.unlockAudio();
    AlertService.enableBackgroundKeepAlive();
    AlertService.playChime();

    try {
      final perm = await AlertService.requestNotificationPermission();
      notifyListeners();
      if (perm == 'granted') {
        AlertService.showNotification(
          title: '🔔 Barlag: Sargyt Jaňy Kakylýar / Тест: Звук заказа',
          body: 'Ses we bildiriş ulgamy üstünlikli barlanyldy! / Система успешно протестирована!',
          orderId: 'test_${DateTime.now().millisecondsSinceEpoch}',
        );
      }
    } catch (_) {}
  }

  void _processAndCombineOrders() {
    final combined = [..._cachedRestaurantOrders, ..._cachedTaxiOrders];

    // Günüň sargyt tertip belgisini (1, 2, 3...) gije 00:00-dan 23:59-a çenli hasaplamak
    final Map<String, List<OrderModel>> ordersByDay = {};
    for (var o in combined) {
      final dt = o.timestamp?.toDate() ?? DateTime.now();
      final dayKey = "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";
      ordersByDay.putIfAbsent(dayKey, () => []).add(o);
    }

    final Map<String, int> dailyNumbersMap = {};
    ordersByDay.forEach((dayKey, dayOrders) {
      dayOrders.sort((a, b) {
        final tA = a.timestamp?.millisecondsSinceEpoch ?? 0;
        final tB = b.timestamp?.millisecondsSinceEpoch ?? 0;
        return tA.compareTo(tB);
      });

      for (int i = 0; i < dayOrders.length; i++) {
        final num = i + 1;
        dailyNumbersMap[dayOrders[i].firestoreId] = num;
        dailyNumbersMap[dayOrders[i].id] = num;
      }
    });

    final List<OrderModel> updatedOrdersList = combined.map((o) {
      final num = dailyNumbersMap[o.firestoreId] ?? dailyNumbersMap[o.id] ?? 1;
      return o.copyWith(dailyOrderNumber: num);
    }).toList();

    // Iň soňky täze sargytlar ýokarda bolar ýaly tertiplemek
    updatedOrdersList.sort((a, b) {
      final timeA = a.timestamp?.seconds ?? 0;
      final timeB = b.timestamp?.seconds ?? 0;
      return timeB.compareTo(timeA);
    });

    _orders = updatedOrdersList;

    // Check for new orders to play sound and trigger alert automatically
    if (!_initialLoadDone) {
      _initialLoadDone = true;
      for (var o in combined) {
        _knownOrderIds.add(o.firestoreId);
      }
      if (_orders.isNotEmpty) {
        _lastPlayedOrderId = _orders.first.firestoreId;
      }
    } else {
      OrderModel? alertOrder;
      for (var o in _orders) {
        if (o.type == 'new' && !_knownOrderIds.contains(o.firestoreId)) {
          _knownOrderIds.add(o.firestoreId);
          _lastPlayedOrderId = o.firestoreId;
          alertOrder = o;
          break;
        }
      }

      if (alertOrder != null) {
        debugPrint("🔔 TÄZE SARGYT / ÇAGYRYŞ GELDİ! Alert: #${alertOrder.id}");
        _triggerNewOrderAlert(alertOrder);
      }
    }

    notifyListeners();
  }

  void _startListeners() {
    _ordersSubscription?.cancel();
    _taxiOrdersSubscription?.cancel();
    _menuSubscription?.cancel();
    _regionsSubscription?.cancel();

    if (shopMugutId.isEmpty) return;

    final validShopIds = [shopMugutId, shopPhone].where((id) => id.isNotEmpty).toList();

    // 1. Restoran / Market Emirlerini Diňlemek
    _ordersSubscription = FirebaseFirestore.instance
        .collection('Emirler')
        .where('shop_id', whereIn: validShopIds)
        .snapshots()
        .listen((snapshot) {
      _cachedRestaurantOrders = snapshot.docs.map((doc) {
        return OrderModel.fromMap(doc.data(), doc.id);
      }).toList();

      _processAndCombineOrders();
    }, onError: (e) {
      debugPrint("Orders listener error: $e");
    });

    // 2. Taksi Çagyryşlaryny (TaksiSargytlar) Diňlemek
    _taxiOrdersSubscription = FirebaseFirestore.instance
        .collection('TaksiSargytlar')
        .snapshots()
        .listen((snapshot) {
      final cleanShopId = shopMugutId.trim().toLowerCase();
      final cleanPhone = shopPhone.trim().replaceAll(RegExp(r'\s+'), '');

      final List<OrderModel> taxiList = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final dId = (data['driverId'] ?? '').toString().trim().toLowerCase();
        final dPhone = (data['driverPhone'] ?? '').toString().trim().replaceAll(RegExp(r'\s+'), '');
        final dName = (data['driverName'] ?? '').toString().trim().toLowerCase();

        final matches = dId == cleanShopId ||
            (cleanPhone.isNotEmpty && (dPhone.contains(cleanPhone) || cleanPhone.contains(dPhone))) ||
            (cleanShopId.isNotEmpty && dName.contains(cleanShopId)) ||
            dId == 'all' ||
            dId.isEmpty;

        if (matches) {
          taxiList.add(OrderModel.fromTaxiRide(data, doc.id));
        }
      }

      _cachedTaxiOrders = taxiList;
      _processAndCombineOrders();
    }, onError: (e) {
      debugPrint("Taxi orders listener error: $e");
    });

    // 2. Listen to Menu Items
    _menuSubscription = FirebaseFirestore.instance
        .collection('Menuler')
        .where('shop_id', whereIn: validShopIds)
        .snapshots()
        .listen((snapshot) {
      final List<MenuItemModel> items = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (data['deleted'] != true) {
          items.add(MenuItemModel.fromMap(data, doc.id));
        }
      }
      _menuItems = items;
      notifyListeners();
    }, onError: (e) {
      debugPrint("Menu listener error: $e");
    });

    // 3. Listen to Regions
    _regionsSubscription = FirebaseFirestore.instance
        .collection('Bolgeler')
        .where('shop_id', isEqualTo: shopMugutId)
        .snapshots()
        .listen((snapshot) {
      _regions = snapshot.docs.map((doc) {
        return RegionModel.fromMap(doc.data(), doc.id);
      }).toList();
      notifyListeners();
    }, onError: (e) {
      debugPrint("Regions listener error: $e");
    });

    // 4. Dükkan Bildirimlerini Diňlemek (DukkanBildirimler)
    _shopNotificationsSubscription?.cancel();
    _shopNotificationsSubscription = FirebaseFirestore.instance
        .collection('DukkanBildirimler')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen((snapshot) {
      final List<Map<String, dynamic>> list = [];
      for (var doc in snapshot.docs) {
        final d = doc.data();
        d['id'] = doc.id;
        list.add(d);
      }

      if (_initialShopNotificationsLoaded) {
        for (var change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final d = change.doc.data();
            final title = d?['title'] ?? 'Admin Bildirişi';
            final body = d?['body'] ?? '';
            AlertService.showNotification(
              title: title,
              body: body,
              orderId: change.doc.id,
            );
            AlertService.playChime();
          }
        }
      } else {
        _initialShopNotificationsLoaded = true;
      }

      _shopNotifications = list;
      _updateUnreadShopNotificationsCount();
    }, onError: (e) {
      debugPrint("Shop notifications listener error: $e");
    });
  }

  Future<void> _loadLastReadNotificationTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _lastReadNotificationTime = prefs.getInt('last_read_shop_notif_time_$shopMugutId') ?? 0;
      _updateUnreadShopNotificationsCount();
    } catch (_) {}
  }

  void _updateUnreadShopNotificationsCount() {
    int unread = 0;
    for (var n in _shopNotifications) {
      final ts = n['timestamp'];
      int ms = 0;
      if (ts is Timestamp) {
        ms = ts.millisecondsSinceEpoch;
      }
      if (ms > _lastReadNotificationTime) {
        unread++;
      }
    }
    _unreadShopNotificationsCount = unread;
    notifyListeners();
  }

  Future<void> markShopNotificationsAsRead() async {
    _lastReadNotificationTime = DateTime.now().millisecondsSinceEpoch;
    _unreadShopNotificationsCount = 0;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('last_read_shop_notif_time_$shopMugutId', _lastReadNotificationTime);
    } catch (_) {}
  }

  void _triggerNewOrderAlert(OrderModel order) {
    if (!_isAudioEnabled) return;

    // 1. Play user custom order ringtone through Web Audio & HTML5 Audio
    AlertService.playChime();

    // 2. Secondary audio player backup with user's order_ringtone (Only for non-web native platforms)
    if (!kIsWeb) {
      try {
        _audioPlayer.stop();
        _audioPlayer.play(
          AssetSource('audio/order_ringtone.wav'),
          volume: 1.0,
        );
      } catch (_) {
        try {
          _audioPlayer.play(
            UrlSource('order_ringtone.wav'),
            volume: 1.0,
          );
        } catch (_) {}
      }
    }

    // 3. System desktop/mobile notification
    final orderNum = order.id.isNotEmpty
        ? order.id
        : (order.firestoreId.length > 6 ? order.firestoreId.substring(0, 6) : order.firestoreId);
    final title = order.isTaxiOrder ? '🚕 Täze Taksi Çagyryşy Geldi! #$orderNum' : '🔔 Täze Sargyt Geldi! #$orderNum';
    final customer = order.customer.isNotEmpty ? order.customer : 'Müşderi / Клиент';
    final total = order.total.isNotEmpty ? (order.total.endsWith('TMT') ? order.total : '${order.total} TMT') : '';
    final address = order.address.isNotEmpty ? order.address : '';
    final body = '$customer • $total\n$address';

    AlertService.showNotification(
      title: title,
      body: body,
      orderId: order.firestoreId,
    );

    // 4. Start flashing title in background tabs
    AlertService.startTitleBlink(order.isTaxiOrder ? '🚕 (#$orderNum) TÄZE TAKSI ÇAGYRYŞY!' : '🔔 (#$orderNum) TÄZE SARGYT!');
  }

  Future<void> handleOrderAction(String firestoreId, String action, {String? courierName, String? reason}) async {
    final orderIndex = _orders.indexWhere((o) => o.firestoreId == firestoreId || o.id == firestoreId);
    final order = orderIndex != -1 ? _orders[orderIndex] : null;

    if (order != null && order.isTaxiOrder) {
      String taxiStatus = 'accepted';
      if (action == 'arrived') {
        taxiStatus = 'arrived';
      } else if (action == 'on_way' || action == 'ready') {
        taxiStatus = 'on_way';
      } else if (action == 'delivered') {
        taxiStatus = 'completed';
      } else if (action == 'reject' || action == 'cancel') {
        taxiStatus = 'cancelled';
      } else if (action == 'accept') {
        if (order.type == 'new') {
          taxiStatus = 'accepted';
        } else if (order.type == 'ready') {
          taxiStatus = 'on_way';
        } else if (order.type == 'on-way') {
          taxiStatus = 'completed';
        }
      }

      try {
        final Map<String, dynamic> taxiUpdate = {
          'status': taxiStatus,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (taxiStatus == 'cancelled') {
          taxiUpdate['cancelledBy'] = 'driver';
          taxiUpdate['cancelledAt'] = FieldValue.serverTimestamp();
          if (reason != null && reason.trim().isNotEmpty) {
            taxiUpdate['cancelReason'] = reason.trim();
            taxiUpdate['cancellationReason'] = reason.trim();
          }
        }
        await FirebaseFirestore.instance.collection('TaksiSargytlar').doc(firestoreId).update(taxiUpdate);
        return;
      } catch (e) {
        debugPrint("Error updating taxi ride status: $e");
        throw Exception("Taksi çagyryşy täzelenmedi: $e");
      }
    }

    String nextStatus = '';

    if (action == 'on_the_way' || action == 'on_way' || action == 'yolda' || action == 'yola_cykar' || action == 'courier') {
      nextStatus = 'yolda';
    } else if (action == 'delivered' || action == 'gowsur' || action == 'teslim' || action == 'teslim edildi') {
      nextStatus = 'teslim edildi';
    } else if (action == 'preparing' || action == 'hazirla' || action == 'onayla') {
      nextStatus = 'hazırlanıyor';
    } else if (action == 'reject' || action == 'cancel' || action == 'yatyr') {
      nextStatus = 'iptal edildi';
    } else if (action == 'accept') {
      if (order?.type == 'new') {
        nextStatus = 'hazırlanıyor';
      } else if (order?.type == 'ready') {
        nextStatus = 'yolda';
      } else if (order?.type == 'on-way') {
        nextStatus = 'teslim edildi';
      } else {
        nextStatus = 'hazırlanıyor';
      }
    }

    if (nextStatus.isNotEmpty) {
      try {
        final Map<String, dynamic> updateData = {
          'status': nextStatus,
          'orderStatus': nextStatus,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (courierName != null && courierName.trim().isNotEmpty) {
          updateData['courier_name'] = courierName.trim();
          updateData['courierName'] = courierName.trim();
        }
        if (nextStatus == 'yolda') {
          updateData['dispatchedAt'] = FieldValue.serverTimestamp();
          updateData['dispatched_time'] = FieldValue.serverTimestamp();
        } else if (nextStatus == 'teslim edildi') {
          updateData['deliveredAt'] = FieldValue.serverTimestamp();
          updateData['delivered_time'] = FieldValue.serverTimestamp();
        } else if (nextStatus == 'hazırlanıyor') {
          updateData['acceptedAt'] = FieldValue.serverTimestamp();
        } else if (nextStatus == 'iptal edildi') {
          updateData['cancelledAt'] = FieldValue.serverTimestamp();
          updateData['cancelledBy'] = 'restaurant';
          if (reason != null && reason.trim().isNotEmpty) {
            updateData['cancelReason'] = reason.trim();
            updateData['cancellationReason'] = reason.trim();
            updateData['rejectReason'] = reason.trim();
            updateData['iptalSebabi'] = reason.trim();
            updateData['sebap'] = reason.trim();
          }
        }

        final docRef = FirebaseFirestore.instance.collection('Emirler').doc(firestoreId);
        await docRef.set(updateData, SetOptions(merge: true));

        // Optimistically update local order state
        if (orderIndex != -1 && order != null) {
          String newType = order.type;
          if (nextStatus == 'hazırlanıyor') newType = 'ready';
          else if (nextStatus == 'yolda') newType = 'on-way';
          else if (nextStatus == 'teslim edildi') newType = 'delivered';
          else if (nextStatus == 'iptal edildi') newType = 'cancelled';

          _orders[orderIndex] = OrderModel(
            id: order.id,
            firestoreId: order.firestoreId,
            type: newType,
            customer: order.customer,
            customerUid: order.customerUid,
            summary: order.summary,
            address: order.address,
            total: order.total,
            payment: order.payment,
            platform: order.platform,
            contact: order.contact,
            time: order.time,
            status: nextStatus == 'hazırlanıyor' ? 'Taýynlanylýar' : (nextStatus == 'yolda' ? 'Ýolda' : (nextStatus == 'teslim edildi' ? 'Gowşuryldy' : nextStatus)),
            courierName: courierName ?? order.courierName,
            timestamp: order.timestamp,
            latitude: order.latitude,
            longitude: order.longitude,
            rawItems: order.rawItems,
            floor: order.floor,
            doorNo: order.doorNo,
            buildingNo: order.buildingNo,
            street: order.street,
            district: order.district,
            city: order.city,
            deliveryTime: order.deliveryTime,
            note: order.note,
            addressDescription: order.addressDescription,
            dailyOrderNumber: order.dailyOrderNumber,
          );
          _processAndCombineOrders();
          notifyListeners();
        }
      } catch (e) {
        debugPrint("Error updating order action: $e");
        throw Exception("Sargyt täzelenmedi: $e");
      }
    }
  }

  /// Kuryeniň üstündäki paketi başga kuryerä geçirmek ýa-da kuryeden aýyrmak
  Future<void> changeOrderCourier(
    String firestoreId,
    String? newCourierName, {
    bool returnToPreparing = false,
  }) async {
    final orderIndex = _orders.indexWhere((o) => o.firestoreId == firestoreId || o.id == firestoreId);
    final order = orderIndex != -1 ? _orders[orderIndex] : null;

    final docRef = FirebaseFirestore.instance.collection('Emirler').doc(firestoreId);
    final Map<String, dynamic> updateData = {
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (newCourierName != null && newCourierName.trim().isNotEmpty) {
      // Başga kuryerä geçir
      updateData['courier_name'] = newCourierName.trim();
      updateData['courierName'] = newCourierName.trim();
      updateData['status'] = 'yolda';
      updateData['orderStatus'] = 'yolda';
    } else {
      // Kuryeniň üstünden aýyr
      updateData['courier_name'] = FieldValue.delete();
      updateData['courierName'] = FieldValue.delete();
      if (returnToPreparing) {
        // Taýynlanylýar / mutfaga yzyna al
        updateData['status'] = 'hazırlanıyor';
        updateData['orderStatus'] = 'hazırlanıyor';
      }
    }

    try {
      await docRef.set(updateData, SetOptions(merge: true));

      if (orderIndex != -1 && order != null) {
        final updatedCourier = (newCourierName != null && newCourierName.trim().isNotEmpty) ? newCourierName.trim() : null;
        final updatedType = (returnToPreparing && (newCourierName == null || newCourierName.isEmpty)) ? 'ready' : order.type;
        final updatedStatus = (returnToPreparing && (newCourierName == null || newCourierName.isEmpty)) ? 'Taýynlanylýar' : order.status;

        _orders[orderIndex] = order.copyWith(
          type: updatedType,
          status: updatedStatus,
          courierName: updatedCourier,
        );
        _processAndCombineOrders();
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Kuryer çalyşmakda ýalňyşlyk: $e");
      throw Exception("Kuryer maglumaty täzelenmedi: $e");
    }
  }

  Future<String> _uploadToStorage(String path, String fileName, Uint8List fileBytes) async {
    final ref = FirebaseStorage.instance.ref().child('$path/$fileName');
    final metadata = SettableMetadata(
      contentType: 'image/jpeg',
      cacheControl: 'public, max-age=31536000',
    );
    final uploadTask = ref.putData(fileBytes, metadata);
    final snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }

  Future<void> addMenuItem({
    required String name,
    required String description,
    required double price,
    required String category,
    required List<dynamic> variants,
    required List<dynamic> extras,
    bool isCampaign = false,
    double? oldPrice,
    bool isDailyOffer = false,
    Uint8List? imageBytes,
    String? imageName,
  }) async {
    try {
      String imageUrl = '';
      if (imageBytes != null && imageName != null) {
        imageUrl = await _uploadToStorage(
          'menu_items/$shopMugutId',
          '${DateTime.now().millisecondsSinceEpoch}_$imageName',
          imageBytes,
        );
      }

      final targetShopId = shopMugutId.isNotEmpty ? shopMugutId : (shopPhone.isNotEmpty ? shopPhone : 'gelsin_su');
      await FirebaseFirestore.instance.collection('Menuler').add({
        'name': name,
        'description': description,
        'price': price,
        'image_url': imageUrl,
        'shop_id': targetShopId,
        'restaurantId': targetShopId,
        'phone': shopPhone,
        'doc_id': shopMugutId,
        'category': category,
        'variants': variants,
        'extras': extras,
        'isVisible': true,
        'stock': 1,
        'deleted': false,
        'isCampaign': isCampaign,
        'oldPrice': oldPrice,
        'isDailyOffer': isDailyOffer,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _touchShopDoc();
    } catch (e) {
      debugPrint("Error adding menu item: $e");
      throw Exception("Haryt goşulmady / Товар не добавлен: $e");
    }
  }

  Future<void> _touchShopDoc() async {
    final targetShopId = shopMugutId.isNotEmpty ? shopMugutId : (shopPhone.isNotEmpty ? shopPhone : '');
    if (targetShopId.isNotEmpty) {
      final docIds = [targetShopId, if (shopPhone.isNotEmpty && shopPhone != targetShopId) shopPhone];
      for (var dId in docIds) {
        try {
          await FirebaseFirestore.instance.collection('Dukkanlar').doc(dId).set({
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (_) {}
      }
    }
  }

  Future<void> editMenuItem({
    required String firestoreId,
    required String name,
    required String description,
    required double price,
    required String category,
    required String currentImageUrl,
    required List<dynamic> variants,
    required List<dynamic> extras,
    bool isCampaign = false,
    double? oldPrice,
    bool isDailyOffer = false,
    Uint8List? newImageBytes,
    String? newImageName,
  }) async {
    try {
      String imageUrl = currentImageUrl;
      if (newImageBytes != null && newImageName != null) {
        imageUrl = await _uploadToStorage(
          'menu_items/$shopMugutId',
          '${DateTime.now().millisecondsSinceEpoch}_$newImageName',
          newImageBytes,
        );
      }

      await FirebaseFirestore.instance.collection('Menuler').doc(firestoreId).update({
        'name': name,
        'description': description,
        'price': price,
        'category': category,
        'image_url': imageUrl,
        'variants': variants,
        'extras': extras,
        'isCampaign': isCampaign,
        'oldPrice': oldPrice,
        'isDailyOffer': isDailyOffer,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _touchShopDoc();
    } catch (e) {
      debugPrint("Error editing menu item: $e");
      throw Exception("Haryt täzelenmedi / Товар не обновлен: $e");
    }
  }

  Future<void> deleteMenuItem(String firestoreId) async {
    try {
      await FirebaseFirestore.instance.collection('Menuler').doc(firestoreId).update({
        'deleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _touchShopDoc();
    } catch (e) {
      debugPrint("Error deleting menu item: $e");
      throw Exception("Haryt pozulmady / Товар не удален.");
    }
  }

  Future<void> toggleMenuItemStock(String firestoreId, int newStock) async {
    try {
      final isAvail = newStock > 0;
      await FirebaseFirestore.instance.collection('Menuler').doc(firestoreId).update({
        'stock': newStock,
        'inStock': isAvail,
        'isAvailable': isAvail,
        'status': isAvail ? 'active' : 'closed',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Dükkan belgesi içinde gömülü menu listesi varsa orayı da senkronize et
      final targetShopId = shopMugutId.isNotEmpty ? shopMugutId : (shopPhone.isNotEmpty ? shopPhone : '');
      if (targetShopId.isNotEmpty) {
        for (var docId in [targetShopId, if (shopPhone.isNotEmpty && shopPhone != targetShopId) shopPhone]) {
          try {
            final shopDoc = await FirebaseFirestore.instance.collection('Dukkanlar').doc(docId).get();
            if (shopDoc.exists) {
              final sData = shopDoc.data();
              if (sData != null && sData['menu'] is List) {
                List<dynamic> currentMenu = List.from(sData['menu']);
                bool changed = false;
                for (int i = 0; i < currentMenu.length; i++) {
                  if (currentMenu[i] is Map) {
                    final m = Map<String, dynamic>.from(currentMenu[i]);
                    if (m['id'] == firestoreId || m['doc_id'] == firestoreId) {
                      m['stock'] = newStock;
                      m['inStock'] = isAvail;
                      m['isAvailable'] = isAvail;
                      m['status'] = isAvail ? 'active' : 'closed';
                      currentMenu[i] = m;
                      changed = true;
                    }
                  }
                }
                if (changed) {
                  await FirebaseFirestore.instance.collection('Dukkanlar').doc(docId).update({
                    'menu': currentMenu,
                    'updatedAt': FieldValue.serverTimestamp(),
                  });
                }
              }
            }
          } catch (_) {}
        }
      }
    } catch (e) {
      debugPrint("Error toggling stock: $e");
    }
  }

  Future<void> saveRegion({
    String? editingId,
    required String name,
    required double radius,
    required double fee,
    required String deliveryTime,
    required double minOrder,
    List<Map<String, double>> polygonPoints = const [],
  }) async {
    try {
      if (editingId != null) {
        await FirebaseFirestore.instance.collection('Bolgeler').doc(editingId).update({
          'name': name,
          'radius': radius,
          'fee': fee,
          'deliveryTime': deliveryTime,
          'minOrder': minOrder,
          'polygonPoints': polygonPoints,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final colorIndex = _regions.length % regionColors.length;
        final selectedColor = regionColors[colorIndex];

        await FirebaseFirestore.instance.collection('Bolgeler').add({
          'shop_id': shopMugutId,
          'name': name,
          'radius': radius,
          'fee': fee,
          'deliveryTime': deliveryTime,
          'minOrder': minOrder,
          'color': selectedColor,
          'polygonPoints': polygonPoints,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      
    } catch (e) {
      debugPrint('Zolak ýatda saklanmady / Ошибка сохранения зоны: $e');
      throw Exception("Zolak ýatda saklanmady / Зона не сохранена.");
    }
  }

  Future<void> deleteRegion(String id) async {
    try {
      await FirebaseFirestore.instance.collection('Bolgeler').doc(id).delete();
    } catch (e) {
      debugPrint("Error deleting region: $e");
      throw Exception("Zolak pozulmady / Зона не удалена.");
    }
  }

  Future<String> uploadLogoOrCover(Uint8List fileBytes, String fileName, bool isLogo) async {
    try {
      final folder = isLogo ? 'logos' : 'covers';
      final downloadUrl = await _uploadToStorage(folder, '${shopPhone}_${DateTime.now().millisecondsSinceEpoch}_$fileName', fileBytes);
      return downloadUrl;
    } catch (e) {
      debugPrint("Logo/Cover upload error: $e");
      throw Exception("Surat ýüklenmedi / Изображение не загружено: $e");
    }
  }

  Future<void> updateCouriers(List<String> list) async {
    final cleaned = list.map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    courierNames = cleaned.isEmpty ? ['Kurye 1'] : cleaned;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (shopMugutId.isNotEmpty) {
        await prefs.setStringList('shop_courier_names_$shopMugutId', courierNames);
      }
      if (shopPhone.isNotEmpty) {
        await prefs.setStringList('shop_courier_names_$shopPhone', courierNames);
      }

      final updateData = {
        'courier_names': courierNames,
        'couriers': courierNames,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      final targetDoc = shopPhone.isNotEmpty ? shopPhone : shopMugutId;
      if (targetDoc.isNotEmpty) {
        await FirebaseFirestore.instance.collection('Dukkanlar').doc(targetDoc).set(updateData, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint("Error saving couriers: $e");
    }
  }

  Future<void> addCampaign({
    required String title,
    required String description,
    required String type,
    required double value,
    required double minAmount,
    String? code,
    String? businessType,
    String? shopName,
    String? shopDocId,
  }) async {
    try {
      final bType = (businessType ?? 'restaurant').toLowerCase();
      await FirebaseFirestore.instance.collection('Kampanyalar').add({
        'title': title,
        'description': description,
        'type': type,
        'value': value,
        'minAmount': minAmount,
        'code': code != null && code.isNotEmpty ? code.toUpperCase() : null,
        'shop_id': shopMugutId,
        'shopId': shopMugutId,
        'shopDocId': shopDocId,
        'shopName': shopName,
        'businessType': bType,
        'placement': bType,
        'target_section': bType,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Error adding campaign: $e");
      throw Exception("Aksiýa goşulmady / Акция не добавлеna: $e");
    }
  }

  Future<void> toggleCampaignStatus(String docId, bool currentStatus) async {
    try {
      await FirebaseFirestore.instance.collection('Kampanyalar').doc(docId).update({
        'isActive': !currentStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Error toggling campaign status: $e");
      throw Exception("Aksiýa ýagdaýy täzelenmedi / Статус акции не обновлен.");
    }
  }

  Future<void> deleteCampaign(String docId) async {
    try {
      await FirebaseFirestore.instance.collection('Kampanyalar').doc(docId).delete();
    } catch (e) {
      debugPrint("Error deleting campaign: $e");
      throw Exception("Aksiýa pozulmady / Акция не удалена.");
    }
  }

  @override
  void dispose() {
    _ordersSubscription?.cancel();
    _taxiOrdersSubscription?.cancel();
    _menuSubscription?.cancel();
    _regionsSubscription?.cancel();
    _shopNotificationsSubscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}
