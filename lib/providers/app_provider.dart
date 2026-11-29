import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

class AppProvider extends ChangeNotifier {
  String _language = 'tm';
  String _activePage = 'orders';
  bool _isLoggedIn = false;
  bool _isWaitingApproval = false;
  ShopModel? _shopInfo;
  StreamSubscription<DocumentSnapshot>? _shopSubscription;
  String? _shopDocId;
  String _portalType = 'restaurant'; // 'restaurant', 'market', 'taxi', or 'su'

  String? get shopDocId => _shopDocId;
  String get language => _language;
  String get activePage => _activePage;
  bool get isLoggedIn => _isLoggedIn;
  bool get isWaitingApproval => _isWaitingApproval;
  ShopModel? get shopInfo => _shopInfo;
  String get portalType => _portalType;
  bool get isMarketMode => (_shopInfo?.isMarket ?? false) || _portalType == 'market';
  bool get isTaxiMode => (_shopInfo?.isTaxi ?? false) || _portalType == 'taxi';
  bool get isWaterMode => (_shopInfo?.isWater ?? false) || _portalType == 'su';

  AppProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _language = prefs.getString('mugut_language') ?? 'tm';
    if (_language == 'tr' || _language.isEmpty) {
      _language = 'tm';
      await prefs.setString('mugut_language', 'tm');
    }
    _isLoggedIn = prefs.getBool('mugut_is_logged_in') ?? false;
    _shopDocId = prefs.getString('mugut_shop_doc_id');
    _portalType = prefs.getString('gelsin_portal_type') ?? 'restaurant';
    
    final shopInfoStr = prefs.getString('mugut_shop_info');
    if (shopInfoStr != null) {
      try {
        final decoded = json.decode(shopInfoStr);
        _shopInfo = ShopModel.fromMap(decoded, decoded['phone'] ?? '');
        _shopDocId ??= _shopInfo?.phone;
        _isWaitingApproval = _shopInfo?.isApproved == false;
        if (_shopInfo?.isMarket == true) {
          _portalType = 'market';
        } else if (_shopInfo?.isTaxi == true) {
          _portalType = 'taxi';
        } else if (_shopInfo?.isWater == true) {
          _portalType = 'su';
        }
        
        // Start listener if we have a shop info
        _startShopListener();
      } catch (e) {
        debugPrint("Error parsing cached shop info: $e");
      }
    }
    notifyListeners();
  }

  void setPortalType(String type) async {
    _portalType = type;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gelsin_portal_type', type);
    notifyListeners();
  }

  Future<void> loginAsGelsinMarket() async {
    setPortalType('market');
    await handleLogin('+99364550001', {
      'restaurantName': 'Gelsin Market',
      'businessType': 'market',
      'cuisineType': 'Market',
      'isOpen': true,
      'isApproved': true,
    });
  }

  Future<void> loginAsGelsinTaxi() async {
    setPortalType('taxi');
    await handleLogin('+99364550002', {
      'restaurantName': 'Gelsin Taxi',
      'businessType': 'taxi',
      'cuisineType': 'Taxi',
      'isOpen': true,
      'isApproved': true,
    });
  }

  Future<void> loginAsGelsinSu() async {
    setPortalType('su');
    await handleLogin('+99364550003', {
      'restaurantName': 'Gelsin Su',
      'businessType': 'su',
      'cuisineType': 'Su',
      'isOpen': true,
      'isApproved': true,
    });
  }

  void setLanguage(String lang) async {
    _language = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mugut_language', lang);
    notifyListeners();
  }

  void setActivePage(String page) {
    _activePage = page;
    notifyListeners();
  }

  void _startShopListener() {
    _shopSubscription?.cancel();
    if (_shopInfo == null || _shopDocId == null) return;

    final docRef = FirebaseFirestore.instance.collection('Dukkanlar').doc(_shopDocId!);
    _shopSubscription = docRef.snapshots().listen((docSnap) async {
      if (docSnap.exists) {
        final map = docSnap.data() as Map<String, dynamic>;
        debugPrint("Shop listener update - isApproved: ${map['isApproved']}");
        
        _shopInfo = ShopModel.fromMap(map, _shopInfo!.phone);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('mugut_shop_info', json.encode(_shopInfo!.toMap()));

        if (_shopInfo!.isApproved) {
          _isLoggedIn = true;
          _isWaitingApproval = false;
          await prefs.setBool('mugut_is_logged_in', true);
        } else {
          _isWaitingApproval = true;
        }
        notifyListeners();
      } else {
        // Shop deleted or rejected
        if (_isWaitingApproval) {
          _isWaitingApproval = false;
          _shopInfo = null;
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('mugut_shop_info');
          await prefs.remove('mugut_shop_doc_id');
          notifyListeners();
        }
      }
    }, onError: (e) {
      debugPrint("Shop subscription error: $e");
    });
  }

  Future<bool> checkShopExists(String fullPhone) async {
    try {
      final phoneWithoutPlus = fullPhone.replaceFirst('+', '');
      final localPhone = fullPhone.length >= 8 ? fullPhone.substring(fullPhone.length - 8) : fullPhone;
      final col = FirebaseFirestore.instance.collection('Dukkanlar');

      // Run all checks in parallel with a fast timeout (3.5s)
      final results = await Future.wait([
        col.doc(fullPhone).get(),
        col.doc(phoneWithoutPlus).get(),
        col.doc(localPhone).get(),
        col.where('phone', whereIn: [fullPhone, phoneWithoutPlus, localPhone]).limit(1).get(),
      ]).timeout(const Duration(milliseconds: 3500), onTimeout: () => []);

      if (results.isEmpty) return false;

      // Check document snapshots
      for (int i = 0; i < 3; i++) {
        if ((results[i] as DocumentSnapshot).exists) return true;
      }
      // Check query snapshot
      if ((results[3] as QuerySnapshot).docs.isNotEmpty) return true;

      return false;
    } catch (e) {
      debugPrint("Error checking shop existence: $e");
      return false;
    }
  }

  Future<void> handleLogin(String fullPhone, Map<String, dynamic> registerData) async {
    try {
      final phoneWithoutPlus = fullPhone.replaceFirst('+', '');
      final localPhone = fullPhone.length >= 8 ? fullPhone.substring(fullPhone.length - 8) : fullPhone;
      final col = FirebaseFirestore.instance.collection('Dukkanlar');

      // Determine the correct Firestore document ID with parallel lookup
      String docId = fullPhone;
      DocumentSnapshot? foundDoc;

      try {
        final results = await Future.wait([
          col.where('phone', whereIn: [fullPhone, phoneWithoutPlus, localPhone]).limit(1).get(),
          col.doc(fullPhone).get(),
          col.doc(phoneWithoutPlus).get(),
          col.doc(localPhone).get(),
        ]).timeout(const Duration(milliseconds: 4000), onTimeout: () => []);

        if (results.isNotEmpty) {
          final qSnap = results[0] as QuerySnapshot;
          final dSnap1 = results[1] as DocumentSnapshot;
          final dSnap2 = results[2] as DocumentSnapshot;
          final dSnap3 = results[3] as DocumentSnapshot;

          if (qSnap.docs.isNotEmpty) {
            docId = qSnap.docs.first.id;
            foundDoc = qSnap.docs.first;
          } else if (dSnap1.exists) {
            docId = fullPhone;
            foundDoc = dSnap1;
          } else if (dSnap2.exists) {
            docId = phoneWithoutPlus;
            foundDoc = dSnap2;
          } else if (dSnap3.exists) {
            docId = localPhone;
            foundDoc = dSnap3;
          }
        }
      } catch (e) {
        debugPrint("Parallel login lookup warning: $e");
      }

      _shopDocId = docId;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mugut_shop_doc_id', docId);

      final docRef = col.doc(docId);
      final docSnap = foundDoc ?? await docRef.get();

      String mugutId;
      Map<String, dynamic> existingData = {};
      
      if (docSnap.exists) {
        existingData = docSnap.data() as Map<String, dynamic>;
        mugutId = existingData['mugut_id']?.toString() ?? existingData['id']?.toString() ?? '';
      } else {
        mugutId = 'mugut_${1000 + (DateTime.now().millisecond % 9000)}';
      }

      final bool isNewShop = !docSnap.exists;
      final bool approvedStatus = existingData['isApproved'] != false;

      final fullShopData = {
        ...existingData,
        ...registerData,
        'phone': existingData['phone'] ?? fullPhone,
        'mugut_id': mugutId,
        'id': mugutId,
        'isOpen': existingData['isOpen'] ?? true,
        'isApproved': approvedStatus,
        'rating': existingData['rating'] ?? 0.0,
        'reviewCount': existingData['reviewCount'] ?? 0,
        'deliveryTime': registerData['deliveryTime'] ?? existingData['deliveryTime'] ?? "30-45 min",
        'deliveryFee': registerData['deliveryFee'] ?? existingData['deliveryFee'] ?? 0.0,
        'minOrderAmount': registerData['minOrderAmount'] ?? existingData['minOrderAmount'] ?? 0.0,
        'minOrderValue': (registerData['minOrderAmount'] ?? existingData['minOrderAmount'] ?? 0.0).toString(),
        'Minimum Sipariş Tutarı': registerData['minOrderAmount'] ?? existingData['minOrderAmount'] ?? 0.0,
        'couriers': existingData['couriers'] ?? ['Kurye 1', 'Kurye 2'],
        'courier_names': existingData['courier_names'] ?? ['Kurye 1', 'Kurye 2'],
        'isVisible': existingData['isVisible'] ?? true,
        'deleted': false,
        'latitude': registerData['latitude'] ?? existingData['latitude'] ?? 37.96,
        'longitude': registerData['longitude'] ?? existingData['longitude'] ?? 58.326,
        'location': {
          'lat': registerData['latitude'] ?? existingData['latitude'] ?? 37.96,
          'lng': registerData['longitude'] ?? existingData['longitude'] ?? 58.326
        },
        'restaurantName': registerData['restaurantName'] ?? existingData['restaurantName'] ?? '',
        'ownerName': registerData['ownerName'] ?? existingData['ownerName'] ?? '',
        'address': registerData['address'] ?? existingData['address'] ?? '',
        'region': registerData['region'] ?? existingData['region'] ?? 'Aşgabat',
        'city': registerData['city'] ?? existingData['city'] ?? registerData['region'] ?? existingData['region'] ?? 'Aşgabat',
        'saher': registerData['saher'] ?? existingData['saher'] ?? registerData['city'] ?? existingData['city'] ?? 'Aşgabat',
        if (registerData['businessType'] != null) 'businessType': registerData['businessType'],
        if (registerData['isTaxi'] != null) 'isTaxi': registerData['isTaxi'],
        if (registerData['isWater'] != null) 'isWater': registerData['isWater'],
        if (registerData['isMarket'] != null) 'isMarket': registerData['isMarket'],
        'updatedAt': FieldValue.serverTimestamp(),
        if (isNewShop) 'registrationDate': FieldValue.serverTimestamp()
      };

      await docRef.set({
        ...fullShopData,
        'status': fullShopData['isOpen'] == true ? 'open' : 'closed',
        'updatedAt': FieldValue.serverTimestamp()
      }, SetOptions(merge: true));

      // Get clean representation (replace FieldValue for local cache)
      final localDataMap = Map<String, dynamic>.from(fullShopData);
      localDataMap['updatedAt'] = DateTime.now().toIso8601String();
      if (isNewShop) localDataMap['registrationDate'] = DateTime.now().toIso8601String();

      _shopInfo = ShopModel.fromMap(localDataMap, existingData['phone'] ?? fullPhone);
      await prefs.setString('mugut_shop_info', json.encode(_shopInfo!.toMap()));

      if (approvedStatus) {
        _isLoggedIn = true;
        _isWaitingApproval = false;
        await prefs.setBool('mugut_is_logged_in', true);
      } else {
        _isWaitingApproval = true;
      }
      
      _startShopListener();
      notifyListeners();
    } catch (e) {
      debugPrint("Login error: $e");
      throw Exception("Girişde säwlik ýüze çykdy / Ошибка при входе: $e");
    }
  }

  Future<void> setShopStatus(bool newStatus) async {
    if (_shopInfo == null || _shopDocId == null) return;
    if (_shopInfo!.isOpen == newStatus) return;
    
    try {
      final statusMap = {
        'isOpen': newStatus,
        'status': newStatus ? 'open' : 'closed',
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // 1. Ana dokümanı güncelle
      final docRef = FirebaseFirestore.instance.collection('Dukkanlar').doc(_shopDocId!);
      await docRef.set(statusMap, SetOptions(merge: true));

      // 2. Telefon numarası dokümanı varsa güncelle
      if (_shopInfo!.phone.isNotEmpty && _shopInfo!.phone != _shopDocId) {
        await FirebaseFirestore.instance.collection('Dukkanlar').doc(_shopInfo!.phone).set(statusMap, SetOptions(merge: true));
      }

      // 3. mugutId dokümanı varsa güncelle
      if (_shopInfo!.mugutId.isNotEmpty && _shopInfo!.mugutId != _shopDocId && _shopInfo!.mugutId != _shopInfo!.phone) {
        await FirebaseFirestore.instance.collection('Dukkanlar').doc(_shopInfo!.mugutId).set(statusMap, SetOptions(merge: true));
      }

      // 4. phone eşleşen diğer belgeleri de güncelle
      if (_shopInfo!.phone.isNotEmpty) {
        final queryByPhone = await FirebaseFirestore.instance.collection('Dukkanlar').where('phone', isEqualTo: _shopInfo!.phone).get();
        for (var doc in queryByPhone.docs) {
          if (doc.id != _shopDocId && doc.id != _shopInfo!.phone) {
            await doc.reference.set(statusMap, SetOptions(merge: true));
          }
        }
      }
      
      _shopInfo = ShopModel.fromMap({
        ..._shopInfo!.toMap(),
        'isOpen': newStatus,
      }, _shopInfo!.phone);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mugut_shop_info', json.encode(_shopInfo!.toMap()));
      notifyListeners();
    } catch (e) {
      debugPrint("Status set error: $e");
      throw Exception("Dükan ýagdaýy täzelenmedi / Не удалось обновить статус магазина");
    }
  }

  Future<void> toggleShopStatus() async {
    if (_shopInfo == null) return;
    await setShopStatus(!_shopInfo!.isOpen);
  }

  Future<void> updateShopSettings(Map<String, dynamic> newSettings) async {
    if (_shopInfo == null || _shopDocId == null) return;

    try {
      final updateData = {
        ...newSettings,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (_shopDocId != null) {
        await FirebaseFirestore.instance.collection('Dukkanlar').doc(_shopDocId!).set(updateData, SetOptions(merge: true));
      }
      if (_shopInfo != null && _shopInfo!.phone.isNotEmpty && _shopInfo!.phone != _shopDocId) {
        await FirebaseFirestore.instance.collection('Dukkanlar').doc(_shopInfo!.phone).set(updateData, SetOptions(merge: true));
      }

      _shopInfo = ShopModel.fromMap({
        ..._shopInfo!.toMap(),
        ...newSettings,
      }, _shopInfo!.phone);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mugut_shop_info', json.encode(_shopInfo!.toMap()));
      notifyListeners();
    } catch (e) {
      debugPrint("Update settings error: $e");
      throw Exception("Ayarlar kaydedilemedi.");
    }
  }

  Future<void> updateSpecialOffer({
    required bool isActive,
    required double minAmount,
    required String text,
    double discount = 0.0,
    String type = 'gift',
  }) async {
    try {
      final updateData = {
        'specialOfferActive': isActive,
        'specialOfferMinAmount': minAmount,
        'specialOfferText': text,
        'specialOfferDiscount': discount,
        'specialOfferType': type,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (_shopDocId != null) {
        await FirebaseFirestore.instance.collection('Dukkanlar').doc(_shopDocId!).set(updateData, SetOptions(merge: true));
      }
      if (_shopInfo != null && _shopInfo!.phone.isNotEmpty && _shopInfo!.phone != _shopDocId) {
        await FirebaseFirestore.instance.collection('Dukkanlar').doc(_shopInfo!.phone).set(updateData, SetOptions(merge: true));
      }

      if (_shopInfo != null) {
        _shopInfo = ShopModel.fromMap({
          ..._shopInfo!.toMap(),
          ...updateData,
        }, _shopInfo!.phone);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('mugut_shop_info', json.encode(_shopInfo!.toMap()));
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Update special offer error: $e");
      throw Exception("Teklip saklanmady: $e");
    }
  }

  Future<void> handleLogout() async {
    _shopSubscription?.cancel();
    _shopSubscription = null;
    _shopInfo = null;
    _shopDocId = null;
    _isLoggedIn = false;
    _isWaitingApproval = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('mugut_shop_info');
    await prefs.remove('mugut_shop_doc_id');
    await prefs.remove('mugut_is_logged_in');
    
    notifyListeners();
  }

  @override
  void dispose() {
    _shopSubscription?.cancel();
    super.dispose();
  }
}
