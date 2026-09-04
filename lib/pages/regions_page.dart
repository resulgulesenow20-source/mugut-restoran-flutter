import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../translations/translations.dart';

class RegionsPage extends StatefulWidget {
  const RegionsPage({super.key});

  @override
  State<RegionsPage> createState() => _RegionsPageState();
}

class _RegionsPageState extends State<RegionsPage> {
  final MapController _mapController = MapController();
  String? _activeRegionId;

  // Map layer state (0: Voyager Retina HD, 1: Satellite Imagery, 2: Positron Light)
  int _selectedMapLayer = 0;

  // Mobile layout state
  int _mobileTabIndex = 0; // 0: List, 1: Map

  // Polygon drawing state
  bool _isDrawing = false;
  List<LatLng> _currentPolygonPoints = [];
  RegionModel? _editingRegion;

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final dataProvider = Provider.of<DataProvider>(context);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);
    final shop = appProvider.shopInfo;
    final regions = dataProvider.regions;

    final LatLng shopPos = LatLng(shop?.latitude ?? 37.96, shop?.longitude ?? 58.326);

    // Filter active region to center map if clicked
    if (_activeRegionId != null) {
      final activeReg = regions.where((r) => r.id == _activeRegionId);
      if (activeReg.isNotEmpty) {
        final reg = activeReg.first;
        final zoom = 13.0 - (reg.radius / 5.0);
        // Delay slightly to prevent calling during build
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _mapController.move(shopPos, zoom.clamp(1.0, 18.0));
        });
      }
    }

    final double width = MediaQuery.of(context).size.width;
    final bool isDesktop = width > 900;

    if (isDesktop) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.navigation, color: Color(0xFF5D3EBC)),
                          const SizedBox(width: 8),
                          Text(
                            t('regions_title'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black87),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t('regions_desc'),
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(t('regions_add')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5D3EBC),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    onPressed: () => _showAddEditRegionDialog(context, null, [], shopPos, t),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Split screen
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Left sidebar
                    SizedBox(
                      width: 320,
                      child: Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        color: Colors.white,
                        child: _buildRegionList(context, regions, t),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Right map
                    Expanded(
                      child: Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _buildMap(shopPos, regions, t),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      // Mobile screen with tabs
      if (_isDrawing) {
        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FA),
          body: SafeArea(child: _buildMap(shopPos, regions, t)),
        );
      }

      return Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        body: Column(
          children: [
            // Tabs selector
            Container(
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _mobileTabIndex = 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _mobileTabIndex == 0 ? const Color(0xFF5D3EBC) : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          'Zolaklar / Зоны (${regions.length})',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _mobileTabIndex == 0 ? const Color(0xFF5D3EBC) : Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _mobileTabIndex = 1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _mobileTabIndex == 1 ? const Color(0xFF5D3EBC) : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          'Karta / Карта',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _mobileTabIndex == 1 ? const Color(0xFF5D3EBC) : Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: _mobileTabIndex == 0
                  ? Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ElevatedButton.icon(
                            icon: const Icon(Icons.add),
                            label: Text(t('regions_add')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF5D3EBC),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              elevation: 0,
                            ),
                            onPressed: () {
                              setState(() {
                                _mobileTabIndex = 1; // Haritaya geç
                                _isDrawing = true;
                                _currentPolygonPoints = [];
                                _editingRegion = null;
                              });
                            },
                          ),
                          const SizedBox(height: 12),
                          Expanded(child: _buildRegionList(context, regions, t)),
                        ],
                      ),
                    )
                  : _buildMap(shopPos, regions, t),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildRegionList(BuildContext context, List<RegionModel> regions, Function(String) t) {
    if (regions.isEmpty) {
      return Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.map_outlined, size: 40, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text(t('regions_empty'), style: const TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    final dataProvider = Provider.of<DataProvider>(context, listen: false);

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: regions.length,
      itemBuilder: (ctx, idx) {
        final reg = regions[idx];
        final active = _activeRegionId == reg.id;

        // Parse hex color to Flutter Color
        Color circleColor = const Color(0xFF5D3EBC);
        try {
          final hex = reg.color.replaceAll('#', '');
          circleColor = Color(int.parse('FF$hex', radix: 16));
        } catch (_) {}

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: active ? 2 : 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: active ? circleColor : Colors.grey.shade200, width: active ? 1.5 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              setState(() {
                _activeRegionId = reg.id;
              });
              if (!isDesktop(context)) {
                // Switch to Map tab on mobile
                setState(() {
                  _mobileTabIndex = 1;
                });
              }
            },
            child: Container(
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: circleColor, width: 6)),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(reg.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, size: 16, color: Colors.blue),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              setState(() {
                                _isDrawing = true;
                                _editingRegion = reg;
                                if (reg.polygonPoints.isNotEmpty) {
                                  _currentPolygonPoints = reg.polygonPoints.map((p) => LatLng(p['lat'] ?? 0, p['lng'] ?? 0)).toList();
                                } else {
                                  _currentPolygonPoints = [];
                                }
                                if (MediaQuery.of(context).size.width < 900) {
                                  _mobileTabIndex = 1;
                                }
                              });
                            },
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => _confirmDeleteRegion(context, reg, dataProvider, t),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (reg.polygonPoints.isEmpty) _buildDetailBadge(Icons.track_changes, '${reg.radius} km'),
                      if (reg.polygonPoints.isEmpty) const SizedBox(width: 12),
                      _buildDetailBadge(Icons.payments_outlined, '${reg.fee} TMT'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.shopping_basket_outlined, size: 12, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text('Iň az sargyt: ${reg.minOrder} TMT / Мин. заказ:', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  bool isDesktop(BuildContext context) => MediaQuery.of(context).size.width > 900;

  Widget _buildDetailBadge(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 12, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildMap(LatLng center, List<RegionModel> regions, Function(String) t) {
    final sortedRegs = List<RegionModel>.from(regions);
    sortedRegs.sort((a, b) => b.radius.compareTo(a.radius));

    final List<Map<String, dynamic>> cities = [
      {'name': 'Aşgabat', 'pos': const LatLng(37.96, 58.326)},
      {'name': 'Balkanabat', 'pos': const LatLng(39.5108, 54.3671)},
      {'name': 'Türkmenbaşy', 'pos': const LatLng(40.0222, 52.9553)},
      {'name': 'Mary', 'pos': const LatLng(37.5997, 61.8317)},
      {'name': 'Türkmenabat', 'pos': const LatLng(39.0733, 63.5786)},
      {'name': 'Daşoguz', 'pos': const LatLng(41.8363, 59.9666)},
    ];

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: center,
            initialZoom: 12.5,
            minZoom: 4.0,
            maxZoom: 19.0,
            onTap: (tapPosition, point) {
              if (_isDrawing) {
                setState(() {
                  _currentPolygonPoints.add(point);
                });
              }
            },
          ),
          children: [
            // Modern Map Layers (Retina Voyager HD @2x, Esri Satellite, Positron Light)
            if (_selectedMapLayer == 0)
              TileLayer(
                urlTemplate: 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
                maxZoom: 20,
              )
            else if (_selectedMapLayer == 1)
              TileLayer(
                urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
                maxZoom: 19,
              )
            else
              TileLayer(
                urlTemplate: 'https://basemaps.cartocdn.com/rastertiles/light_all/{z}/{x}/{y}@2x.png',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
                maxZoom: 20,
              ),

            // Polygons
            PolygonLayer(
              polygons: [
                ...sortedRegs.where((r) => r.polygonPoints.isNotEmpty).map((reg) {
                  Color polyColor = const Color(0xFF5D3EBC);
                  try {
                    final hex = reg.color.replaceAll('#', '');
                    polyColor = Color(int.parse('FF$hex', radix: 16));
                  } catch (_) {}
                  final active = _activeRegionId == reg.id || (_isDrawing && _editingRegion?.id == reg.id);
                  return Polygon(
                    points: reg.polygonPoints.map((p) => LatLng(p['lat'] ?? 0, p['lng'] ?? 0)).toList(),
                    color: polyColor.withValues(alpha: active ? 0.35 : 0.15),
                    borderColor: polyColor,
                    borderStrokeWidth: active ? 3.0 : 1.5,
                  );
                }),
                if (_isDrawing && _currentPolygonPoints.isNotEmpty)
                  Polygon(
                    points: _currentPolygonPoints,
                    color: Colors.blue.withValues(alpha: 0.35),
                    borderColor: Colors.blue,
                    borderStrokeWidth: 3.0,
                  ),
              ],
            ),

            // Circles
            CircleLayer(
              circles: sortedRegs.where((r) => r.polygonPoints.isEmpty).map((reg) {
                Color circleColor = const Color(0xFF5D3EBC);
                try {
                  final hex = reg.color.replaceAll('#', '');
                  circleColor = Color(int.parse('FF$hex', radix: 16));
                } catch (_) {}

                final active = _activeRegionId == reg.id;

                return CircleMarker(
                  point: center,
                  radius: reg.radius * 1000,
                  useRadiusInMeter: true,
                  color: circleColor.withValues(alpha: active ? 0.35 : 0.15),
                  borderColor: circleColor,
                  borderStrokeWidth: active ? 3.0 : 1.5,
                );
              }).toList(),
            ),

            // Shop Center 3D Pulsing Marker
            MarkerLayer(
              markers: [
                Marker(
                  point: center,
                  width: 120,
                  height: 100,
                  alignment: Alignment.topCenter,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF5B21B6),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF5B21B6).withValues(alpha: 0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.storefront_rounded, color: Colors.white, size: 12),
                            SizedBox(width: 4),
                            Text(
                              'Dükanyňyz',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF7C3AED).withValues(alpha: 0.25),
                            ),
                          ),
                          Container(
                            width: 16,
                            height: 16,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF5B21B6),
                              boxShadow: [
                                BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
                              ],
                            ),
                            child: const Center(
                              child: Icon(Icons.circle, color: Colors.white, size: 6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),

        // Floating Top City Chips (Horizontal scrollable)
        if (!_isDrawing)
          Positioned(
            top: 12,
            left: 12,
            right: 130,
            child: SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: cities.length,
                separatorBuilder: (ctx, i) => const SizedBox(width: 6),
                itemBuilder: (ctx, i) {
                  final c = cities[i];
                  return Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    elevation: 2,
                    shadowColor: Colors.black26,
                    child: InkWell(
                      onTap: () {
                        _mapController.move(c['pos'] as LatLng, 13.0);
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_city_rounded, size: 12, color: Color(0xFF5B21B6)),
                            const SizedBox(width: 4),
                            Text(
                              c['name'] as String,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

        // Floating Map Layer Switcher (Top Right)
        if (!_isDrawing)
          Positioned(
            top: 12,
            right: 12,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              elevation: 3,
              shadowColor: Colors.black26,
              child: Container(
                padding: const EdgeInsets.all(3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildLayerToggleBtn(icon: Icons.map_outlined, tooltip: 'HD Şehir', index: 0),
                    const SizedBox(width: 2),
                    _buildLayerToggleBtn(icon: Icons.satellite_alt_rounded, tooltip: 'Uydu (Satellite)', index: 1),
                    const SizedBox(width: 2),
                    _buildLayerToggleBtn(icon: Icons.layers_outlined, tooltip: 'Sade (Positron)', index: 2),
                  ],
                ),
              ),
            ),
          ),

        // Floating Zoom & Recenter Controls (Bottom Right)
        if (!_isDrawing)
          Positioned(
            bottom: 20,
            right: 14,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Recenter to Shop
                FloatingActionButton.small(
                  heroTag: 'recenter_shop',
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF5B21B6),
                  elevation: 3,
                  tooltip: 'Dükanyma Git / К магазину',
                  onPressed: () => _mapController.move(center, 14.0),
                  child: const Icon(Icons.my_location_rounded, size: 18),
                ),
                const SizedBox(height: 8),
                // Zoom In
                FloatingActionButton.small(
                  heroTag: 'zoom_in_map',
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0F172A),
                  elevation: 3,
                  onPressed: () {
                    final currentZoom = _mapController.camera.zoom;
                    _mapController.move(_mapController.camera.center, currentZoom + 1);
                  },
                  child: const Icon(Icons.add, size: 20),
                ),
                const SizedBox(height: 4),
                // Zoom Out
                FloatingActionButton.small(
                  heroTag: 'zoom_out_map',
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0F172A),
                  elevation: 3,
                  onPressed: () {
                    final currentZoom = _mapController.camera.zoom;
                    _mapController.move(_mapController.camera.center, currentZoom - 1);
                  },
                  child: const Icon(Icons.remove, size: 20),
                ),
              ],
            ),
          ),

        // Polygon drawing banner overlay
        if (_isDrawing)
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Card(
              color: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.draw_rounded, color: Color(0xFF5B21B6)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _currentPolygonPoints.isEmpty
                                ? 'Karta degip zolagyň burçlaryny çyzyň. / Нарисуйте углы зоны, касаясь карты.'
                                : '${_currentPolygonPoints.length} nokat goşuldy. / точек добавлено.',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),
                        if (_currentPolygonPoints.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.undo, color: Color(0xFF5B21B6)),
                            tooltip: 'Soňky nokady poz / Удалить последнюю точку',
                            onPressed: () {
                              setState(() {
                                _currentPolygonPoints.removeLast();
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () {
                              setState(() {
                                _isDrawing = false;
                                _currentPolygonPoints = [];
                                _editingRegion = null;
                              });
                            },
                            child: const Text('Bes et / Отмена', style: TextStyle(fontSize: 13), textAlign: TextAlign.center),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF16A34A),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: _currentPolygonPoints.length >= 3
                                ? () {
                                    _showAddEditRegionDialog(context, _editingRegion, _currentPolygonPoints, center, t);
                                    setState(() {
                                      _isDrawing = false;
                                    });
                                  }
                                : null,
                            child: const Text('Tamamla / Завершить', style: TextStyle(fontSize: 13), textAlign: TextAlign.center),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLayerToggleBtn({
    required IconData icon,
    required String tooltip,
    required int index,
  }) {
    final active = _selectedMapLayer == index;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () => setState(() => _selectedMapLayer = index),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF5B21B6) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 16,
            color: active ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteRegion(BuildContext context, RegionModel reg, DataProvider dataProvider, Function(String) t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('regions_delete')),
        content: Text(t('regions_delete_confirm').replaceAll('{name}', reg.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('menu_cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await dataProvider.deleteRegion(reg.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t('menu_delete'))),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Hata: ')),
                  );
                }
              }
            },
            child: Text(t('menu_delete'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAddEditRegionDialog(BuildContext context, RegionModel? editingRegion, List<LatLng> polygonPoints, LatLng shopPos, Function(String) t) {
    final nameController = TextEditingController(text: editingRegion?.name ?? '');
    final radiusController = TextEditingController(text: editingRegion?.radius.toString() ?? '');
    final feeController = TextEditingController(text: editingRegion?.fee.toString() ?? '');
    final deliveryTimeController = TextEditingController(text: editingRegion?.deliveryTime ?? '');
    final minController = TextEditingController(text: editingRegion?.minOrder.toString() ?? '100');
    final dataProvider = Provider.of<DataProvider>(context, listen: false);

    bool isFetchingName = false;

    Future<void> fetchZoneName(StateSetter setState) async {
      if (polygonPoints.isEmpty) return; // Only for polygons
      if (editingRegion != null) return; // Only fetch for new
      try {
        // Calculate center
        double sumLat = 0;
        double sumLng = 0;
        for (var p in polygonPoints) {
          sumLat += p.latitude;
          sumLng += p.longitude;
        }
        double centerLat = sumLat / polygonPoints.length;
        double centerLng = sumLng / polygonPoints.length;

        final url = Uri.parse('https://nominatim.openstreetmap.org/reverse?format=json&lat=&lon=');
        final response = await http.get(url, headers: {'User-Agent': 'mugut_restoran_flutter'});
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['address'] != null) {
            final address = data['address'];
            String zoneName = address['suburb'] ?? address['neighbourhood'] ?? address['village'] ?? address['city_district'] ?? address['town'] ?? address['city'] ?? 'Bilinmeyen Bölge / Неизвестный регион';
            nameController.text = zoneName;
          } else {
            nameController.text = 'Bilinmeyen Bölge / Неизвестный регион';
          }
        }
      } catch (e) {
        nameController.text = 'Bilinmeyen Bölge / Неизвестный регион';
      } finally {
        if (context.mounted) {
          setState(() {
            isFetchingName = false;
          });
        }
      }
    }

    // Initialize fetching flag if we should fetch
    if (editingRegion == null && polygonPoints.isNotEmpty) {
      isFetchingName = true;
      nameController.text = 'Gözlenýär... / Поиск...';
    }

    double calculatedDistance = 0.0;
    if (polygonPoints.isNotEmpty) {
      // Find distance to center of region
      double sumLat = 0;
      double sumLng = 0;
      for (var p in polygonPoints) {
        sumLat += p.latitude;
        sumLng += p.longitude;
      }
      double centerLat = sumLat / polygonPoints.length;
      double centerLng = sumLng / polygonPoints.length;
      final centerPoint = LatLng(centerLat, centerLng);
      calculatedDistance = const Distance().as(LengthUnit.Kilometer, shopPos, centerPoint);
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          if (isFetchingName && nameController.text == 'Gözlenýär... / Поиск...') {
            fetchZoneName(setState);
          }
          
          return AlertDialog(
            title: Text(editingRegion != null ? 'Zolagy üýtget / Изменить зону' : t('regions_add')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                       color: Colors.deepPurple.shade50,
                       borderRadius: BorderRadius.circular(8),
                       border: Border.all(color: Colors.deepPurple.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.location_on, size: 16, color: Colors.deepPurple),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                nameController.text,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ),
                            if (isFetchingName) const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('Uzaklyk / Расстояние:  km', style: const TextStyle(fontSize: 13, color: Colors.black87)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (polygonPoints.isEmpty) ...[
                    TextField(
                      controller: radiusController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Radius / Радиус (km)', hintText: 'Meselem / Например: 10', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: feeController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Eltip berme nyrhy / Стоимость (TMT)', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: deliveryTimeController,
                    decoration: const InputDecoration(labelText: 'Eltip berme wagty / Время доставки', hintText: 'Meselem / Например: 30-40 min', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: minController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Iň az sargyt möçberi / Мин. сумма (TMT)', border: OutlineInputBorder()),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isFetchingName ? null : () => Navigator.pop(ctx),
                child: Text(t('menu_cancel')),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5D3EBC), foregroundColor: Colors.white),
                onPressed: isFetchingName ? null : () async {
                  final name = nameController.text.trim();
                  final radius = double.tryParse(radiusController.text) ?? (editingRegion?.radius ?? 10.0);
                  final fee = double.tryParse(feeController.text) ?? 0.0;
                  final deliveryTime = deliveryTimeController.text.trim();
                  final minOrder = double.tryParse(minController.text) ?? 100.0;

                  if (name.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Zolak ady boş bolup bilmez / Имя зоны не может быть пустым')),
                    );
                    return;
                  }

                  Navigator.pop(ctx);
                  try {
                    final mappedPoints = polygonPoints.map((p) => {'lat': p.latitude, 'lng': p.longitude}).toList();
                    await dataProvider.saveRegion(
                      editingId: editingRegion?.id,
                      name: name,
                      radius: radius,
                      fee: fee,
                      deliveryTime: deliveryTime,
                      minOrder: minOrder,
                      polygonPoints: mappedPoints,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Zolak üstünlikli ýatda saklandy / Зона успешно сохранена.')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Hata / Ошибка: ')),
                      );
                    }
                  }
                },
                child: const Text('Ýatda sakla / Сохранить'),
              ),
            ],
          );
        }
      ),
    );
  }
}
