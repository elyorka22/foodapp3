import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';

class VenueMapPick {
  const VenueMapPick({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

class VenueMapScreen extends StatefulWidget {
  const VenueMapScreen({super.key, this.latitude, this.longitude});

  final double? latitude;
  final double? longitude;

  @override
  State<VenueMapScreen> createState() => _VenueMapScreenState();
}

class _VenueMapScreenState extends State<VenueMapScreen> {
  static const _defaultLat = 41.311081;
  static const _defaultLng = 69.240562;

  late double _lat;
  late double _lng;
  late bool _picked;

  @override
  void initState() {
    super.initState();
    final lat = widget.latitude;
    final lng = widget.longitude;
    if (lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180) {
      _lat = lat;
      _lng = lng;
      _picked = true;
    } else {
      _lat = _defaultLat;
      _lng = _defaultLng;
      _picked = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final point = LatLng(_lat, _lng);
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.setCoordinates)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(AppStrings.mapTapHint),
          ),
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: point,
                initialZoom: _picked ? 16 : 12,
                onTap: (_, tapped) {
                  setState(() {
                    _lat = tapped.latitude;
                    _lng = tapped.longitude;
                    _picked = true;
                  });
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.foodapp.control_mobile',
                ),
                if (_picked)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: point,
                        width: 40,
                        height: 40,
                        alignment: Alignment.bottomCenter,
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.primary,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _picked
                      ? '${_lat.toStringAsFixed(6)}, ${_lng.toStringAsFixed(6)}'
                      : AppStrings.mapTapHint,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                const Text(
                  AppStrings.mapAttribution,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _picked
                      ? () {
                          Navigator.of(context).pop(
                            VenueMapPick(latitude: _lat, longitude: _lng),
                          );
                        }
                      : null,
                  child: const Text(AppStrings.save),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
