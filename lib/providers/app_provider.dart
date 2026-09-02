import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

class AppProvider extends ChangeNotifier {
  String _language = 'tr';
  String _activePage = 'orders';
  bool _isLoggedIn = false;
  bool _isWaitingApproval = false;
  ShopModel? _shopInfo;
  StreamSubscription<DocumentSnapshot>? _shopSubscription;
  String? _shopDocId;

  String get language => _language;
  String get activePage => _activePage;
  bool get isLoggedIn => _isLoggedIn;
  bool get isWaitingApproval => _isWaitingApproval;
  ShopModel? get shopInfo => _shopInfo;

  AppProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _language = prefs.getString('mugut_language') ?? 'tr';
    _isLoggedIn = prefs.getBool('mugut_is_logged_in') ?? false;
    _shopDocId = prefs.getString('mugut_shop_doc_id');
    
    final shopInfoStr = prefs.getString('mugut_shop_info');
    if (shopInfoStr != null) {
      try {
        final decoded = json.decode(shopInfoStr);
        _shopInfo = ShopModel.fromMap(decoded, decoded['phone'] ?? '');
        _shopDocId ??= _shopInfo?.phone;
        _isWaitingApproval = _shopInfo?.isApproved == false;
        
        // Start listener if we have a shop info
        _startShopListener();
      } catch (e) {
        debugPrint("Error parsing cached shop info: $e");
      }
    }
    notifyListeners();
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
      // 1. Check if document with ID fullPhone exists
      final docSnap1 = await FirebaseFirestore.instance.collection('Dukkanlar').doc(fullPhone).get();
      if (docSnap1.exists) return true;

      // 2. Check if document with ID without '+' exists
      final phoneWithoutPlus = fullPhone.replaceFirst('+', '');
      final docSnap2 = await FirebaseFirestore.instance.collection('Dukkanlar').doc(phoneWithoutPlus).get();
      if (docSnap2.exists) return true;

      // 3. Check if document with ID of local 8 digits exists
      final localPhone = fullPhone.substring(fullPhone.length - 8);
      final docSnap3 = await FirebaseFirestore.instance.collection('Dukkanlar').doc(localPhone).get();
      if (docSnap3.exists) return true;

      // 4. Query by the phone field (matching fullPhone, phoneWithoutPlus, or localPhone)
      final querySnap = await FirebaseFirestore.instance
          .collection('Dukkanlar')
          .where('phone', whereIn: [fullPhone, phoneWithoutPlus, localPhone])
          .limit(1)
          .get();

      if (querySnap.docs.isNotEmpty) return true;

      return false;
    } catch (e) {
      debugPrint("Error checking shop existence: $e");
      return false;
    }
  }

  Future<void> handleLogin(String fullPhone, Map<String, dynamic> registerData) async {
    try {
      // Determine the correct Firestore document ID
      String docId = fullPhone;
      
      // 1. Query by phone field
      final phoneWithoutPlus = fullPhone.replaceFirst('+', '');
      final localPhone = fullPhone.substring(fullPhone.length - 8);
      
      final querySnap = await FirebaseFirestore.instance
          .collection('Dukkanlar')
          .where('phone', whereIn: [fullPhone, phoneWithoutPlus, localPhone])
          .limit(1)
          .get();
          
      if (querySnap.docs.isNotEmpty) {
        docId = querySnap.docs.first.id;
      } else {
        // 2. Query by document ID existences
        final docSnap1 = await FirebaseFirestore.instance.collection('Dukkanlar').doc(fullPhone).get();
        if (docSnap1.exists) {
          docId = fullPhone;
        } else {
          final docSnap2 = await FirebaseFirestore.instance.collection('Dukkanlar').doc(phoneWithoutPlus).get();
          if (docSnap2.exists) {
            docId = phoneWithoutPlus;
          } else {
            final docSnap3 = await FirebaseFirestore.instance.collection('Dukkanlar').doc(localPhone).get();
            if (docSnap3.exists) {
              docId = localPhone;
            }
          }
        }
      }

      _shopDocId = docId;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mugut_shop_doc_id', docId);

      final docRef = FirebaseFirestore.instance.collection('Dukkanlar').doc(docId);
      final docSnap = await docRef.get();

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
        'deliveryTime': registerData['deliveryTime'] ?? existingData['deliveryTime'] ?? "30-45 dk",
        'deliveryFee': registerData['deliveryFee'] ?? existingData['deliveryFee'] ?? 0.0,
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
      throw Exception("Giriş yapılırken hata oluştu: $e");
    }
  }

  Future<void> toggleShopStatus() async {
    if (_shopInfo == null || _shopDocId == null) return;
    
    final newStatus = !_shopInfo!.isOpen;
    try {
      final docRef = FirebaseFirestore.instance.collection('Dukkanlar').doc(_shopDocId!);
      await docRef.update({
        'isOpen': newStatus,
        'status': newStatus ? 'open' : 'closed',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      _shopInfo = ShopModel.fromMap({
        ..._shopInfo!.toMap(),
        'isOpen': newStatus,
      }, _shopInfo!.phone);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mugut_shop_info', json.encode(_shopInfo!.toMap()));
      notifyListeners();
    } catch (e) {
      debugPrint("Status toggle error: $e");
      throw Exception("Dükkan durumu güncellenemedi.");
    }
  }

  Future<void> updateShopSettings(Map<String, dynamic> newSettings) async {
    if (_shopInfo == null || _shopDocId == null) return;

    try {
      final docRef = FirebaseFirestore.instance.collection('Dukkanlar').doc(_shopDocId!);
      await docRef.set({
        ...newSettings,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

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
