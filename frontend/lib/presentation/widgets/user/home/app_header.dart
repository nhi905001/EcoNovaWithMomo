import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geocoding/geocoding.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../screens/user/cart_screen.dart';
import '../cart/badge_icon_button.dart';
import '../../../../services/location_service.dart';
import 'package:provider/provider.dart';
import '../../../../providers/cart_provider.dart';


class AppHeader extends StatefulWidget {
  const AppHeader({Key? key}) : super(key: key);

  @override
  State<AppHeader> createState() => _AppHeaderState();
}

class _AppHeaderState extends State<AppHeader> {
  String _addressLine = 'Chọn địa chỉ';
  String _districtCity = '';

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final saved = await LocationService.getSavedAddress();
    if (saved != null && mounted) {
      setState(() {
        _addressLine = saved['addressLine']!;
        _districtCity = saved['districtCity']!;
      });
    }
  }

  /// ================= BOTTOM SHEET =================
  void _showLocationChoiceBottomSheet() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Chọn địa chỉ giao hàng',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),

            /// ===== CURRENT LOCATION =====
            ListTile(
              leading: const Icon(Icons.my_location),
              title: const Text('Sử dụng vị trí hiện tại'),
              onTap: () async {
                Navigator.pop(context);

                final allowed =
                    await LocationService.ensurePermission();
                if (!allowed) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Không có quyền truy cập vị trí')),
                  );
                  return;
                }

                final address =
                    await LocationService.getCurrentLocationAddress();
                if (address != null && mounted) {
                  await LocationService.saveAddress(
                    address['addressLine']!,
                    address['districtCity']!,
                  );
                  setState(() {
                    _addressLine = address['addressLine']!;
                    _districtCity = address['districtCity']!;
                  });
                }
              },
            ),

            /// ===== MAP PICK =====
            ListTile(
              leading: const Icon(Icons.map),
              title: const Text('Chọn trên bản đồ'),
              onTap: () {
                Navigator.pop(context);
                _pickFromMap();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// ================= MAP PICK =================
  Future<void> _pickFromMap() async {
    LatLng picked = const LatLng(16.0472, 108.2198);

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateModal) {
          return SizedBox(
            height: MediaQuery.of(context).size.height * 0.9,
            child: Column(
              children: [
                Expanded(
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: picked,
                      initialZoom: 15,
                      onTap: (_, point) {
                        setStateModal(() => picked = point);
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName:
                            'com.example.eco_nova_app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: picked,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_pin,
                              size: 40,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.pop(context, true),
                    child: const Text('Chọn vị trí này'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (ok == true && mounted) {
      await _reverseAndSave(picked);
    }
  }

  Future<void> _reverseAndSave(LatLng latLng) async {
    final placemarks = await placemarkFromCoordinates(
      latLng.latitude,
      latLng.longitude,
    );

    if (placemarks.isEmpty) return;

    final p = placemarks.first;

    final addressLine =
        '${p.street ?? ''} ${p.subLocality ?? ''}'.trim();
    final districtCity =
        '${p.subAdministrativeArea ?? ''}, ${p.administrativeArea ?? ''}';

    await LocationService.saveAddress(addressLine, districtCity);

    setState(() {
      _addressLine = addressLine;
      _districtCity = districtCity;
    });
  }
  /// ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.location_on, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Giao hàng đến',
                  style: AppTheme.bodySmall
                      .copyWith(color: AppTheme.textLight),
                ),
                InkWell(
                  onTap: _showLocationChoiceBottomSheet,
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          _addressLine,
                          style: AppTheme.bodyMedium
                              .copyWith(fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down,
                          size: 20, color: Colors.grey),
                    ],
                  ),
                ),
                Text(
                  _districtCity,
                  style: AppTheme.bodySmall
                      .copyWith(color: AppTheme.textLight),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          BadgeIconButton(
            icon: Icons.notifications_outlined,
            badgeCount: 1,
            onPressed: () {},
          ),
          const SizedBox(width: 8),
          Consumer<CartProvider>(
            builder: (context, cartProvider, child) {
              int totalItems = cartProvider.items.values
                  .fold(0, (sum, item) => sum + item.quantity);
              return BadgeIconButton(
                icon: Icons.shopping_cart_outlined,
                badgeCount: totalItems,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => CartScreen()),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
