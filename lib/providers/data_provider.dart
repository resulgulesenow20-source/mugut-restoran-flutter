import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:audioplayers/audioplayers.dart';
import '../models/models.dart';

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
  bool _isAudioEnabled = false;

  List<OrderModel> get orders => _orders;
  List<MenuItemModel> get menuItems => _menuItems;
  List<RegionModel> get regions => _regions;
  bool get isAudioEnabled => _isAudioEnabled;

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
    _startListeners();
  }

  void enableAudio() {
    _isAudioEnabled = true;
    // Play a brief silent note to unlock audio on browsers
    _audioPlayer.play(UrlSource('https://assets.mixkit.co/active_storage/sfx/951/951-preview.mp3'), volume: 0.0);
    notifyListeners();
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

      // Check for new orders to play sound
      if (_orders.isNotEmpty) {
        final newestOrder = _orders.first;
        if (newestOrder.type == 'new' && newestOrder.firestoreId != _lastPlayedOrderId) {
          _lastPlayedOrderId = newestOrder.firestoreId;
          _playNotificationSound();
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

  void _playNotificationSound() async {
    if (!_isAudioEnabled) return;
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(
        UrlSource('https://assets.mixkit.co/active_storage/sfx/951/951-preview.mp3'),
        volume: 1.0,
      );
    } catch (e) {
      debugPrint("Audio playback error: $e");
    }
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
