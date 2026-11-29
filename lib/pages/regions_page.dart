import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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

  // Map layer state (0: CartoDB Voyager HD Retina, 1: Satellite Imagery, 2: Positron Light)
  int _selectedMapLayer = 0;

  // Mobile layout state
  bool _hasInitializedPoints = false;

  // Polygon drawing state
  List<LatLng> _currentPolygonPoints = [];
  RegionModel? _editingRegion;

  LatLng _getShopPosition(ShopModel? shop) {
    if (shop != null && shop.latitude > 0 && shop.latitude != 37.96) {
      return LatLng(shop.latitude, shop.longitude);
    }
    // Default to Balkanabat city center as in reference design
    return const LatLng(39.5108, 54.3671);
  }

  void _initSamplePointsIfEmpty(LatLng shopPos, List<RegionModel> regions) {
    if (_hasInitializedPoints) return;
    _hasInitializedPoints = true;

    if (regions.isNotEmpty && regions.first.polygonPoints.isNotEmpty) {
      _currentPolygonPoints = regions.first.polygonPoints
          .map((p) => LatLng((p['lat'] as num).toDouble(), (p['lng'] as num).toDouble()))
          .toList();
      _editingRegion = regions.first;
    } else {
      // 4 points around Balkanabat matching media_1795263598871.png
      _currentPolygonPoints = [
        LatLng(shopPos.latitude + 0.014, shopPos.longitude - 0.027),
        LatLng(shopPos.latitude - 0.003, shopPos.longitude - 0.049),
        LatLng(shopPos.latitude - 0.018, shopPos.longitude + 0.035),
        LatLng(shopPos.latitude + 0.008, shopPos.longitude + 0.041),
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final dataProvider = Provider.of<DataProvider>(context);
    String t(String k) => AppTranslations.translate(k, appProvider.language);
    final shop = appProvider.shopInfo;
    final regions = dataProvider.regions;
    final LatLng shopPos = _getShopPosition(shop);

    _initSamplePointsIfEmpty(shopPos, regions);

    final String cityName = (shop?.city != null && shop!.city!.isNotEmpty)
        ? shop.city!
        : (shop?.region != null && shop!.region!.isNotEmpty ? shop.region! : 'Balkanabat');

    final double width = MediaQuery.of(context).size.width;
    final bool isDesktop = width > 900;

    if (isDesktop) {
      return _buildDesktopLayout(context, shopPos, regions, cityName, dataProvider, t);
    } else {
      return _buildMobileLayout(context, shopPos, regions, cityName, dataProvider, t);
    }
  }

  // ---------------------------------------------------------------------------
  // MOBILE VIEW (Pixel-perfect matching media_1795263598871.png)
  // ---------------------------------------------------------------------------
  Widget _buildMobileLayout(
    BuildContext context,
    LatLng shopPos,
    List<RegionModel> regions,
    String cityName,
    DataProvider dataProvider,
    String Function(String) t,
  ) {
    final bool isReady = _currentPolygonPoints.length >= 3;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 1. High-Quality Map Layer
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: shopPos,
              initialZoom: 13.0,
              minZoom: 4.0,
              maxZoom: 19.0,
              onTap: (tapPosition, point) {
                setState(() {
                  _currentPolygonPoints.add(point);
                });
              },
            ),
            children: [
              _buildTileLayer(),

              // Polygons Layer
              PolygonLayer(
                polygons: [
                  // Other saved regions
                  ...regions
                      .where((r) => r.polygonPoints.isNotEmpty && r.id != _editingRegion?.id)
                      .map((reg) {
                    Color polyColor = const Color(0xFF531ABF);
                    try {
                      final hex = reg.color.replaceAll('#', '');
                      polyColor = Color(int.parse('FF$hex', radix: 16));
                    } catch (_) {}
                    return Polygon(
                      points: reg.polygonPoints.map((p) => LatLng(p['lat'] ?? 0, p['lng'] ?? 0)).toList(),
                      color: polyColor.withValues(alpha: 0.12),
                      borderColor: polyColor.withValues(alpha: 0.7),
                      borderStrokeWidth: 2.0,
                    );
                  }),
                  // Active drawing polygon
                  if (isReady)
                    Polygon(
                      points: _currentPolygonPoints,
                      color: const Color(0xFF531ABF).withValues(alpha: 0.14),
                      borderColor: const Color(0xFF531ABF),
                      borderStrokeWidth: 2.5,
                    ),
                ],
              ),

              // Polyline if < 3 points
              if (_currentPolygonPoints.length >= 2 && !isReady)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _currentPolygonPoints,
                      color: const Color(0xFF531ABF),
                      strokeWidth: 2.5,
                    ),
                  ],
                ),

              // Markers Layer: Shop pin + Polygon vertex dots
              MarkerLayer(
                markers: [
                  // Shop Pin: Teardrop marker + "Dükanymyz" pill
                  Marker(
                    point: shopPos,
                    width: 140,
                    height: 48,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 32,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: Color(0xFF531ABF),
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(16),
                              topRight: Radius.circular(16),
                              bottomLeft: Radius.circular(2),
                              bottomRight: Radius.circular(16),
                            ),
                            boxShadow: [
                              BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
                            ],
                          ),
                          child: const Center(
                            child: Icon(Icons.restaurant_rounded, color: Colors.white, size: 16),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF381084),
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 1)),
                            ],
                          ),
                          child: const Text(
                            'Dükanymyz',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Vertices Markers
                  for (int i = 0; i < _currentPolygonPoints.length; i++)
                    Marker(
                      point: _currentPolygonPoints[i],
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF531ABF), width: 2.5),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 1)),
                          ],
                        ),
                        child: Center(
                          child: Container(
                            width: 5.5,
                            height: 5.5,
                            decoration: const BoxDecoration(
                              color: Color(0xFF531ABF),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // 2. Floating Top-Left Interactive Zone Card
          Positioned(
            top: 14,
            left: 14,
            right: 76,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              elevation: 4,
              shadowColor: Colors.black.withValues(alpha: 0.12),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  _showZonesListOrEditSheet(context, regions, shopPos, cityName, t);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3E8FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.draw_rounded,
                            color: Color(0xFF531ABF),
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Eltip bermek zolagyny düzüň',
                                    style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      color: const Color(0xFF0F172A),
                                      letterSpacing: -0.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              regions.isNotEmpty
                                  ? '${regions.length} zolak bar • Basyp sazlaň'
                                  : 'Kartada nokatlara degip, zolagy çyzyň',
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.tune_rounded,
                          color: Color(0xFF531ABF),
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 3. Floating Top-Right 4 Round Action Buttons
          Positioned(
            top: 14,
            right: 14,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // GPS Recenter Button
                _buildCircularMapButton(
                  icon: Icons.my_location_rounded,
                  tooltip: 'Dükana git',
                  onTap: () {
                    _mapController.move(shopPos, 13.0);
                  },
                ),
                const SizedBox(height: 10),
                // Zoom In (+)
                _buildCircularMapButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Ýakynlaşdyr',
                  onTap: () {
                    final currentZoom = _mapController.camera.zoom;
                    _mapController.move(_mapController.camera.center, (currentZoom + 1).clamp(4.0, 19.0));
                  },
                ),
                const SizedBox(height: 10),
                // Zoom Out (-)
                _buildCircularMapButton(
                  icon: Icons.remove_rounded,
                  tooltip: 'Uzaklaşdyr',
                  onTap: () {
                    final currentZoom = _mapController.camera.zoom;
                    _mapController.move(_mapController.camera.center, (currentZoom - 1).clamp(4.0, 19.0));
                  },
                ),
                const SizedBox(height: 10),
                // Layers Switcher
                _buildCircularMapButton(
                  icon: Icons.layers_rounded,
                  tooltip: 'Görnüşi çalyş',
                  onTap: () {
                    setState(() {
                      _selectedMapLayer = (_selectedMapLayer + 1) % 3;
                    });
                    final names = ['Google Şäher (Roadmap)', 'Google Hemra (Satellite)', 'Açyk Karta (OSM)'];
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(names[_selectedMapLayer]),
                        duration: const Duration(milliseconds: 1000),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // 4. Bottom Sheet Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.1),
                    blurRadius: 18,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag handle
                    Center(
                      child: Container(
                        width: 44,
                        height: 4.5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Row 1: Check icon + Title/Subtitle + Undo + Clear
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: isReady ? const Color(0xFF531ABF) : const Color(0xFFEDE9FE),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isReady ? Icons.check_rounded : Icons.edit_location_alt_rounded,
                            color: isReady ? Colors.white : const Color(0xFF531ABF),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              _showZonesListOrEditSheet(context, regions, shopPos, cityName, t);
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      isReady ? 'Zolak taýýar' : 'Zolak çyzyň',
                                      style: GoogleFonts.nunito(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        color: const Color(0xFF0F172A),
                                      ),
                                    ),
                                    if (regions.isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF3E8FF),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '${regions.length} zolak',
                                          style: const TextStyle(
                                            color: Color(0xFF531ABF),
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_currentPolygonPoints.length} nokat • $cityName',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Undo Button
                        Material(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            onTap: _currentPolygonPoints.isNotEmpty
                                ? () {
                                    setState(() {
                                      _currentPolygonPoints.removeLast();
                                    });
                                  }
                                : null,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.undo_rounded, size: 16, color: Color(0xFF475569)),
                                  SizedBox(width: 5),
                                  Text(
                                    'Yza al',
                                    style: TextStyle(
                                      color: Color(0xFF475569),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Clear Button
                        Material(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            onTap: _currentPolygonPoints.isNotEmpty
                                ? () {
                                    setState(() {
                                      _currentPolygonPoints.clear();
                                    });
                                  }
                                : null,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFF475569)),
                                  SizedBox(width: 5),
                                  Text(
                                    'Arassala',
                                    style: TextStyle(
                                      color: Color(0xFF475569),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Row 2: "Bes et" and "Ýatda sakla"
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _currentPolygonPoints.clear();
                                  _editingRegion = null;
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF531ABF), width: 1.5),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                foregroundColor: const Color(0xFF531ABF),
                              ),
                              child: const Text(
                                'Bes et',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () {
                                if (isReady) {
                                  _showAddEditRegionDialog(context, _editingRegion, _currentPolygonPoints, shopPos, cityName, t);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Zolak çyzmak üçin kartada iň az 3 nokada basyň'),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF531ABF),
                                disabledBackgroundColor: const Color(0xFF531ABF).withValues(alpha: 0.35),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 0,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text(
                                'Ýatda sakla',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                            ),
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
      ),
    );
  }

  Widget _buildCircularMapButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: Colors.black26,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          child: Icon(
            icon,
            color: const Color(0xFF531ABF),
            size: 22,
          ),
        ),
      ),
    );
  }

  Widget _buildTileLayer() {
    if (_selectedMapLayer == 0) {
      // Google Maps Roadmap (HD, fast, free, no API key, no watermark)
      return TileLayer(
        urlTemplate: 'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
        subdomains: const ['0', '1', '2', '3'],
        userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
        maxZoom: 20,
      );
    } else if (_selectedMapLayer == 1) {
      // Google Maps Hybrid Satellite (Satellite + road labels, free, no API key)
      return TileLayer(
        urlTemplate: 'https://mt{s}.google.com/vt/lyrs=y&x={x}&y={y}&z={z}',
        subdomains: const ['0', '1', '2', '3'],
        userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
        maxZoom: 20,
      );
    } else {
      // OpenStreetMap FR HOT (Light / Humanitarian, free, no API key)
      return TileLayer(
        urlTemplate: 'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
        userAgentPackageName: 'com.mugutgelsin.mugut_restoran_flutter',
        maxZoom: 19,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // DESKTOP VIEW
  // ---------------------------------------------------------------------------
  Widget _buildDesktopLayout(
    BuildContext context,
    LatLng shopPos,
    List<RegionModel> regions,
    String cityName,
    DataProvider dataProvider,
    String Function(String) t,
  ) {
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
                        const Icon(Icons.navigation, color: Color(0xFF531ABF)),
                        const SizedBox(width: 8),
                        Text(
                          t('regions_title'),
                          style: GoogleFonts.nunito(fontWeight: FontWeight.w900, fontSize: 22, color: const Color(0xFF0F172A)),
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
                    backgroundColor: const Color(0xFF531ABF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  onPressed: () => _showAddEditRegionDialog(context, null, _currentPolygonPoints, shopPos, cityName, t),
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
                    width: 340,
                    child: Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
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
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: Colors.grey.shade200),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          FlutterMap(
                            mapController: _mapController,
                            options: MapOptions(
                              initialCenter: shopPos,
                              initialZoom: 13.0,
                              minZoom: 4.0,
                              maxZoom: 19.0,
                              onTap: (tapPosition, point) {
                                setState(() {
                                  _currentPolygonPoints.add(point);
                                });
                              },
                            ),
                            children: [
                              _buildTileLayer(),
                              PolygonLayer(
                                polygons: [
                                  ...regions.where((r) => r.polygonPoints.isNotEmpty).map((reg) {
                                    Color polyColor = const Color(0xFF531ABF);
                                    try {
                                      final hex = reg.color.replaceAll('#', '');
                                      polyColor = Color(int.parse('FF$hex', radix: 16));
                                    } catch (_) {}
                                    final active = _activeRegionId == reg.id;
                                    return Polygon(
                                      points: reg.polygonPoints.map((p) => LatLng(p['lat'] ?? 0, p['lng'] ?? 0)).toList(),
                                      color: polyColor.withValues(alpha: active ? 0.35 : 0.14),
                                      borderColor: polyColor,
                                      borderStrokeWidth: active ? 3.0 : 2.0,
                                    );
                                  }),
                                  if (_currentPolygonPoints.length >= 3)
                                    Polygon(
                                      points: _currentPolygonPoints,
                                      color: const Color(0xFF531ABF).withValues(alpha: 0.14),
                                      borderColor: const Color(0xFF531ABF),
                                      borderStrokeWidth: 2.5,
                                    ),
                                ],
                              ),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: shopPos,
                                    width: 140,
                                    height: 48,
                                    alignment: Alignment.centerLeft,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 38,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF531ABF),
                                            borderRadius: BorderRadius.only(
                                              topLeft: Radius.circular(16),
                                              topRight: Radius.circular(16),
                                              bottomLeft: Radius.circular(2),
                                              bottomRight: Radius.circular(16),
                                            ),
                                          ),
                                          child: const Center(
                                            child: Icon(Icons.restaurant_rounded, color: Colors.white, size: 16),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF381084),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            'Dükanymyz',
                                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  for (int i = 0; i < _currentPolygonPoints.length; i++)
                                    Marker(
                                      point: _currentPolygonPoints[i],
                                      width: 20,
                                      height: 20,
                                      alignment: Alignment.center,
                                      child: Container(
                                        width: 16,
                                        height: 16,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: const Color(0xFF531ABF), width: 2),
                                        ),
                                        child: Center(
                                          child: Container(
                                            width: 5,
                                            height: 5,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF531ABF),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),

                          // Desktop Map Layer Switcher
                          Positioned(
                            top: 14,
                            right: 14,
                            child: Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              elevation: 3,
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildDesktopLayerBtn(icon: Icons.map_outlined, label: 'Google Şäher', index: 0),
                                    const SizedBox(width: 4),
                                    _buildDesktopLayerBtn(icon: Icons.satellite_alt_rounded, label: 'Google Hemra', index: 1),
                                    const SizedBox(width: 4),
                                    _buildDesktopLayerBtn(icon: Icons.layers_outlined, label: 'Açyk Karta', index: 2),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopLayerBtn({required IconData icon, required String label, required int index}) {
    final active = _selectedMapLayer == index;
    return InkWell(
      onTap: () => setState(() => _selectedMapLayer = index),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF531ABF) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? Colors.white : const Color(0xFF64748B)),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: active ? Colors.white : const Color(0xFF64748B))),
          ],
        ),
      ),
    );
  }

  Widget _buildRegionList(BuildContext context, List<RegionModel> regions, Function(String) t) {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);

    if (regions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.map_outlined, size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(
                t('regions_empty'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: regions.length,
      separatorBuilder: (ctx, i) => const SizedBox(height: 8),
      itemBuilder: (ctx, idx) {
        final reg = regions[idx];
        final isSelected = _activeRegionId == reg.id;

        return Material(
          color: isSelected ? const Color(0xFFF3E8FF) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              setState(() {
                _activeRegionId = reg.id;
              });
              if (reg.polygonPoints.isNotEmpty) {
                final lat = (reg.polygonPoints.first['lat'] as num).toDouble();
                final lng = (reg.polygonPoints.first['lng'] as num).toDouble();
                _mapController.move(LatLng(lat, lng), 13.5);
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF531ABF).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.location_on, color: Color(0xFF531ABF), size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(reg.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                        const SizedBox(height: 2),
                        Text('${reg.fee} TMT • Iň az: ${reg.minOrder} TMT', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                    onPressed: () => _confirmDeleteRegion(context, reg, dataProvider, t),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
                    SnackBar(content: Text('${t('menu_error_occurred')}: $e')),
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

  // ---------------------------------------------------------------------------
  // SAVE / EDIT REGION MODAL SHEET
  // ---------------------------------------------------------------------------
  void _showAddEditRegionDialog(
    BuildContext context,
    RegionModel? editingRegion,
    List<LatLng> polygonPoints,
    LatLng shopPos,
    String cityName,
    Function(String) t,
  ) {
    final nameController = TextEditingController(text: editingRegion?.name ?? '$cityName merkezi');
    final feeController = TextEditingController(text: editingRegion?.fee.toString() ?? '15.00');
    final deliveryTimeController = TextEditingController(text: editingRegion?.deliveryTime ?? '30-45 min');
    final minController = TextEditingController(text: editingRegion?.minOrder.toString() ?? '50.00');
    final dataProvider = Provider.of<DataProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(3)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: const Color(0xFFF3E8FF), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.map_rounded, color: Color(0xFF531ABF), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    editingRegion != null ? 'Zolagy üýtget' : 'Eltip bermek zolagyny ýatda saklaň',
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w900, fontSize: 17, color: const Color(0xFF0F172A)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Zolak ady',
                hintText: 'Meselem: $cityName merkezi',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.edit_location_alt_rounded, color: Color(0xFF531ABF)),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: feeController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Töleg (TMT)',
                      hintText: '15.00',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.payments_outlined, color: Color(0xFF531ABF)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: minController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Iň az sargyt (TMT)',
                      hintText: '50.00',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.shopping_bag_outlined, color: Color(0xFF531ABF)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: deliveryTimeController,
              decoration: InputDecoration(
                labelText: 'Eltip berme wagty',
                hintText: '30-45 min',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.access_time_rounded, color: Color(0xFF531ABF)),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        foregroundColor: const Color(0xFF475569),
                      ),
                      child: const Text('Bes et', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF531ABF),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        final name = nameController.text.trim();
                        final fee = double.tryParse(feeController.text) ?? 15.0;
                        final deliveryTime = deliveryTimeController.text.trim();
                        final minOrder = double.tryParse(minController.text) ?? 50.0;

                        if (name.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Zolak adyny ýazyň')),
                          );
                          return;
                        }

                        Navigator.pop(ctx);
                        try {
                          final mappedPoints = polygonPoints.map((p) => {'lat': p.latitude, 'lng': p.longitude}).toList();
                          await dataProvider.saveRegion(
                            editingId: editingRegion?.id,
                            name: name,
                            radius: 10.0,
                            fee: fee,
                            deliveryTime: deliveryTime,
                            minOrder: minOrder,
                            polygonPoints: mappedPoints,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: Color(0xFF16A34A),
                                content: Text('Zolak üstünlikli ýatda saklandy!'),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Ýalňyşlyk: $e')),
                            );
                          }
                        }
                      },
                      child: const Text('Ýatda sakla', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showZonesListOrEditSheet(
    BuildContext context,
    List<RegionModel> regions,
    LatLng shopPos,
    String cityName,
    Function(String) t,
  ) {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.78,
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E8FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.layers_rounded, color: Color(0xFF531ABF), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Eltip bermek zolaklary',
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        regions.isEmpty
                            ? 'Heniz hiç zolak goşulmadyk'
                            : '${regions.length} zolak hasaba alnan',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _currentPolygonPoints.clear();
                      _editingRegion = null;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Kartada nokatlara basyp täze zolak çyzyň'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Täze zolak'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF531ABF),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (regions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF8FAFC),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.map_outlined, size: 40, color: Color(0xFF94A3B8)),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Zolaklar tapylmady',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF334155)),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Kartada nokatlara degip zolagy çyzyň we aşakdaky "Ýatda sakla" düwmesine basyň.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: regions.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (ctx2, idx) {
                    final reg = regions[idx];
                    final isEditingThis = _editingRegion?.id == reg.id;

                    Color polyColor = const Color(0xFF531ABF);
                    try {
                      final hex = reg.color.replaceAll('#', '');
                      polyColor = Color(int.parse('FF$hex', radix: 16));
                    } catch (_) {}

                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isEditingThis ? const Color(0xFFF3E8FF) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isEditingThis ? const Color(0xFF531ABF) : const Color(0xFFE2E8F0),
                          width: isEditingThis ? 1.5 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: polyColor.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.location_on_rounded, color: polyColor, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  reg.name,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF0F172A)),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Töleg: ${reg.fee} TMT • Iň az: ${reg.minOrder} TMT • ${reg.deliveryTime}',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Edit / Select Button
                          Material(
                            color: const Color(0xFFEDE9FE),
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                Navigator.pop(ctx);
                                setState(() {
                                  _editingRegion = reg;
                                  _activeRegionId = reg.id;
                                  if (reg.polygonPoints.isNotEmpty) {
                                    _currentPolygonPoints = reg.polygonPoints
                                        .map((p) => LatLng((p['lat'] as num).toDouble(), (p['lng'] as num).toDouble()))
                                        .toList();
                                    final lat = (reg.polygonPoints.first['lat'] as num).toDouble();
                                    final lng = (reg.polygonPoints.first['lng'] as num).toDouble();
                                    _mapController.move(LatLng(lat, lng), 13.5);
                                  }
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('"${reg.name}" zolagy saýlandy. Kartada üýtgedip bilersiňiz.'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                child: Text(
                                  'Düzelt',
                                  style: TextStyle(
                                    color: Color(0xFF531ABF),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          // Delete Button
                          Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                Navigator.pop(ctx);
                                _confirmDeleteRegion(context, reg, dataProvider, t);
                              },
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
            if (_currentPolygonPoints.length >= 3)
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _showAddEditRegionDialog(context, _editingRegion, _currentPolygonPoints, shopPos, cityName, t);
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Häzirki zolagy ýatda sakla', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF531ABF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
