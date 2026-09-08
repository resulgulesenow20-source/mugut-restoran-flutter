import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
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
  StreamSubscription<QuerySnapshot>? _menuSubscription;
  StreamSubscription<QuerySnapshot>? _regionsSubscription;

  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _lastPlayedOrderId;
  bool _isAudioEnabled = true;
  bool _initialLoadDone = false;
  final Set<String> _knownOrderIds = {};

  List<OrderModel> get orders => _orders;
  List<MenuItemModel> get menuItems => _menuItems;
  List<RegionModel> get regions => _regions;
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
    _setupAlerts();
    _startListeners();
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
        title: '🔔 Bildirimler ve Ses Aktif!',
        body: 'Uygulamadan çıksanız bile yeni sipariş geldiğinde telefon çalacaktır.',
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
          title: '🔔 Test: Sipariş Zili Çalıyor',
          body: 'Ses ve bildirim sistemi başarıyla test edildi! Siparişler arka planda dahi ötecektir.',
          orderId: 'test_${DateTime.now().millisecondsSinceEpoch}',
        );
      }
    } catch (_) {}
  }

  void _startListeners() {
    _ordersSubscription?.cancel();
    _menuSubscription?.cancel();
    _regionsSubscription?.cancel();

    if (shopMugutId.isEmpty) return;

    // 1. Listen to Orders
    final validShopIds = [shopMugutId, shopPhone].where((id) => id.isNotEmpty).toList();
    _ordersSubscription = FirebaseFirestore.instance
        .collection('Emirler')
        .where('shop_id', whereIn: validShopIds)
        .snapshots()
        .listen((snapshot) {
      final List<OrderModel> ordersList = snapshot.docs.map((doc) {
        return OrderModel.fromMap(doc.data(), doc.id);
      }).toList();

      // Sort: newest first
      ordersList.sort((a, b) {
        final timeA = a.timestamp?.seconds ?? 0;
        final timeB = b.timestamp?.seconds ?? 0;
        return timeB.compareTo(timeA);
      });

      _orders = ordersList;

      // Check for new orders to play sound and trigger alert automatically
      if (!_initialLoadDone) {
        _initialLoadDone = true;
        for (var o in ordersList) {
          _knownOrderIds.add(o.firestoreId);
        }
        if (_orders.isNotEmpty) {
          _lastPlayedOrderId = _orders.first.firestoreId;
        }
      } else {
        OrderModel? alertOrder;

        // 1. Check docChanges: newly added or modified documents
        for (var change in snapshot.docChanges) {
          final data = change.doc.data();
          if (data != null) {
            final parsedOrder = OrderModel.fromMap(data, change.doc.id);
            if (parsedOrder.type == 'new' && !_knownOrderIds.contains(change.doc.id)) {
              _knownOrderIds.add(change.doc.id);
              _lastPlayedOrderId = change.doc.id;
              alertOrder = parsedOrder;
              break;
            }
          }
        }

        // 2. Also check orders list for any new unhandled order
        if (alertOrder == null) {
          for (var o in _orders) {
            if (o.type == 'new' && !_knownOrderIds.contains(o.firestoreId)) {
              _knownOrderIds.add(o.firestoreId);
              _lastPlayedOrderId = o.firestoreId;
              alertOrder = o;
              break;
            }
          }
        }

        // 3. Trigger alert automatically without any button press needed!
        if (alertOrder != null) {
          debugPrint("🔔 NEW ORDER ARRIVED! Playing sound automatically: #${alertOrder.id}");
          _triggerNewOrderAlert(alertOrder);
        }
      }

      notifyListeners();
    }, onError: (e) {
      debugPrint("Orders listener error: $e");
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
  }

  void _triggerNewOrderAlert(OrderModel order) {
    if (!_isAudioEnabled) return;

    // 1. Play user custom order ringtone through Web Audio & HTML5 Audio
    AlertService.playChime();

    // 2. Secondary audio player backup with user's order_ringtone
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

    // 3. System desktop/mobile notification
    final orderNum = order.id.isNotEmpty
        ? order.id
        : (order.firestoreId.length > 6 ? order.firestoreId.substring(0, 6) : order.firestoreId);
    final title = '🔔 Yeni Sipariş Geldi! #$orderNum';
    final customer = order.customer.isNotEmpty ? order.customer : 'Müşteri';
    final total = order.total.isNotEmpty ? '${order.total} TMT' : '';
    final address = order.address.isNotEmpty ? order.address : '';
    final body = '$customer • $total\n$address';

    AlertService.showNotification(
      title: title,
      body: body,
      orderId: order.firestoreId,
    );

    // 4. Start flashing title in background tabs
    AlertService.startTitleBlink('🔔 (#$orderNum) YENİ SİPARİŞ!');
  }

  Future<void> handleOrderAction(String firestoreId, String action, {String? courierName}) async {
    final order = _orders.firstWhere((o) => o.firestoreId == firestoreId);
    String nextStatus = '';

    if (action == 'accept') {
      if (order.type == 'new') {
        nextStatus = 'preparing';
      } else if (order.type == 'ready') {
        nextStatus = 'on_the_way';
      } else if (order.type == 'on-way') {
        nextStatus = 'delivered';
      }
    } else if (action == 'reject') {
      nextStatus = 'cancelled';
    }

    if (nextStatus.isNotEmpty) {
      try {
        final docRef = FirebaseFirestore.instance.collection('Emirler').doc(firestoreId);
        await docRef.update({
          'status': nextStatus,
          if (courierName != null) 'courier_name': courierName,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint("Error updating order action: $e");
        throw Exception("Sipariş güncellenemedi.");
      }
    }
  }

  Future<String> _uploadToStorage(String path, String fileName, Uint8List fileBytes) async {
    final ref = FirebaseStorage.instance.ref().child('$path/$fileName');
    final uploadTask = ref.putData(fileBytes);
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

      await FirebaseFirestore.instance.collection('Menuler').add({
        'name': name,
        'description': description,
        'price': price,
        'image_url': imageUrl,
        'shop_id': shopMugutId,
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
    } catch (e) {
      debugPrint("Error adding menu item: $e");
      throw Exception("Ürün eklenemedi: $e");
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
    } catch (e) {
      debugPrint("Error editing menu item: $e");
      throw Exception("Ürün güncellenemedi: $e");
    }
  }

  Future<void> deleteMenuItem(String firestoreId) async {
    try {
      await FirebaseFirestore.instance.collection('Menuler').doc(firestoreId).update({
        'deleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Error deleting menu item: $e");
      throw Exception("Ürün silinemedi.");
    }
  }

  Future<void> toggleMenuItemStock(String firestoreId, int newStock) async {
    try {
      await FirebaseFirestore.instance.collection('Menuler').doc(firestoreId).update({
        'stock': newStock,
        'inStock': newStock > 0,
        'isAvailable': newStock > 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });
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
      debugPrint('Bölge kaydedilemedi: $e');
      throw Exception("Bölge kaydedilemedi.");
    }
  }

  Future<void> deleteRegion(String id) async {
    try {
      await FirebaseFirestore.instance.collection('Bolgeler').doc(id).delete();
    } catch (e) {
      debugPrint("Error deleting region: $e");
      throw Exception("Bölge silinemedi.");
    }
  }

  Future<String> uploadLogoOrCover(Uint8List fileBytes, String fileName, bool isLogo) async {
    try {
      final folder = isLogo ? 'logos' : 'covers';
      final downloadUrl = await _uploadToStorage(folder, '${shopPhone}_${DateTime.now().millisecondsSinceEpoch}_$fileName', fileBytes);
      return downloadUrl;
    } catch (e) {
      debugPrint("Logo/Cover upload error: $e");
      throw Exception("Resim yüklenemedi: $e");
    }
  }

  void updateCouriers(List<String> list) {
    courierNames = list;
    notifyListeners();
  }

  Future<void> addCampaign({
    required String title,
    required String description,
    required String type,
    required double value,
    required double minAmount,
    String? code,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('Kampanyalar').add({
        'title': title,
        'description': description,
        'type': type,
        'value': value,
        'minAmount': minAmount,
        'code': code != null && code.isNotEmpty ? code.toUpperCase() : null,
        'shop_id': shopMugutId,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Error adding campaign: $e");
      throw Exception("Kampanya eklenemedi: $e");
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
      throw Exception("Kampanya durumu güncellenemedi.");
    }
  }

  Future<void> deleteCampaign(String docId) async {
    try {
      await FirebaseFirestore.instance.collection('Kampanyalar').doc(docId).delete();
    } catch (e) {
      debugPrint("Error deleting campaign: $e");
      throw Exception("Kampanya silinemedi.");
    }
  }

  @override
  void dispose() {
    _ordersSubscription?.cancel();
    _menuSubscription?.cancel();
    _regionsSubscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}
