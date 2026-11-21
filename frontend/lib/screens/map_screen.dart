import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:custom_info_window/custom_info_window.dart';
import 'package:stay_nest/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/house_bloc.dart';
import '../bloc/auth_bloc.dart';
import '../models/house.dart';
import '../components/filter_bottom_sheet.dart';
import '../components/brand_logo.dart';
import '../services/house_service.dart';
import '../services/house_repository.dart';

class MapScreen extends StatefulWidget {
  final House? initialHouse;

  const MapScreen({super.key, this.initialHouse});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  final CustomInfoWindowController _customInfoWindowController =
      CustomInfoWindowController();
  Set<Marker> _markers = {};
  late final HouseBloc _houseBloc;
  HouseService? _houseService;
  final Map<int, House> _houses = {}; // To store houses by ID for quick lookup
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _houseBloc = BlocProvider.of<HouseBloc>(context);
    _houseService = HouseService(); // Ideally, this would be injected or shared
    _houseBloc.add(LoadHouses());
  }

  @override
  void dispose() {
    _customInfoWindowController.dispose();
    _houseService?.dispose();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _customInfoWindowController.googleMapController = controller;

    // If we came from the dashboard for a specific house, zoom to it
    if (widget.initialHouse != null && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(widget.initialHouse!.latitude, widget.initialHouse!.longitude),
          15,
        ),
      );
    } else if (_houses.isNotEmpty) {
      _fitMapToMarkers();
    }
  }

  void _fitMapToMarkers() {
    if (_markers.isEmpty || _mapController == null) return;

    double minLat = 90.0,
        maxLat = -90.0,
        minLng = 180.0,
        maxLng = -180.0;

    for (final marker in _markers) {
      if (marker.position.latitude < minLat) minLat = marker.position.latitude;
      if (marker.position.latitude > maxLat) maxLat = marker.position.latitude;
      if (marker.position.longitude < minLng) minLng = marker.position.longitude;
      if (marker.position.longitude > maxLng) maxLng = marker.position.longitude;
    }

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        50.0, // padding
      ),
    );
  }

  void _onCameraMove(CameraPosition position) {
    _customInfoWindowController.onCameraMove?.call();
  }

  void _markersFromHouses(List<House> houses) {
    // Update our local house map
    _houses.clear(); // Clear existing to ensure filters/updates reflect correctly
    for (final house in houses) {
      _houses[house.id] = house;
    }

    final Set<Marker> markers = {};
    for (final house in _houses.values) {
      final marker = Marker(
        markerId: MarkerId(house.id.toString()),
        position: LatLng(house.latitude, house.longitude),
        onTap: () {
          _customInfoWindowController.addInfoWindow?.call(
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0x42000000), // Replaced with const-compatible color
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
              width: 280,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Property Image
                  if (house.imageUrls.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        house.imageUrls.first,
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            height: 120,
                            width: double.infinity,
                            color: Colors.grey[200],
                            child: Center(
                              child: CircularProgressIndicator(
                                value: loadingProgress.expectedTotalBytes != null
                                    ? (loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!)
                                    : null,
                                color: const Color(0xFF00BFFF),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) =>
                            Container(
                              height: 120,
                              width: double.infinity,
                              color: Colors.grey[300],
                              child: Icon(
                                Icons.home_work,
                                size: 40,
                                color: Colors.grey[600],
                              ),
                            ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  // Property Name/Category
                  Text(
                    house.name.isNotEmpty ? house.name : house.category,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00BFFF), // Sky Blue
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Address
                  Text(
                    house.address,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Price
                  Text(
                    'KES ${house.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Details Row
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(
                              Icons.home,
                              size: 16,
                              color: Colors.green,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${house.availableUnits}/${house.totalUnits} Units',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 16,
                              color: house.isAvailable
                                  ? Colors.green
                                  : Colors.red,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              house.isAvailable ? 'Available' : 'Not Available',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Utilities
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Chip( // Fixed: Removed unnecessary string interpolation
                        label: Text(
                          house.hasGas ? 'Gas' : 'No Gas',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black87,
                          ),
                        ),
                        backgroundColor:
                            house.hasGas ? Colors.green[100] : Colors.grey[300],
                        labelStyle: TextStyle(
                          color: house.hasGas
                              ? Colors.green[800]
                              : Colors.grey[700],
                          fontSize: 11,
                        ),
                        avatar: Icon(
                          house.hasGas
                              ? Icons.local_fire_department
                              : Icons.local_fire_department, // Fixed: removed _off suffix
                          size: 16,
                          color: house.hasGas
                              ? Colors.green[800]
                              : Colors.grey[700],
                        ),
                      ),
                      Chip(
                        label: Text(
                          house.hasWater ? 'Water' : 'No Water',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black87,
                          ),
                        ),
                        backgroundColor:
                            house.hasWater ? Colors.blue[100] : Colors.grey[300],
                        labelStyle: TextStyle(
                          color: house.hasWater
                              ? Colors.blue[800]
                              : Colors.grey[700],
                          fontSize: 11,
                        ),
                        avatar: Icon(
                          house.hasWater
                              ? Icons.local_drink
                              : Icons.local_drink, // Fixed: removed _off suffix
                          size: 16,
                          color: house.hasWater
                              ? Colors.blue[800]
                              : Colors.grey[700],
                        ),
                      ),
                      Chip(
                        label: Text(
                          house.hasElectricity ? 'Electricity' : 'No Power',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black87,
                          ),
                        ),
                        backgroundColor: house.hasElectricity
                            ? Colors.orange[100]
                            : Colors.grey[300],
                        labelStyle: TextStyle(
                          color: house.hasElectricity
                              ? Colors.orange[800]
                              : Colors.grey[700],
                          fontSize: 11,
                        ),
                        avatar: Icon(
                          house.hasElectricity
                              ? Icons.power
                              : Icons.power_off,
                          size: 16,
                          color: house.hasElectricity
                              ? Colors.orange[800]
                              : Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                  if (house.description.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      house.description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  // Action Button
SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final authState = context.read<AuthBloc>().state;
                        if (authState is AuthAuthenticated) {
                          try {
                            await HouseRepository().requestRent(house.id, authState.token, numOccupants: 1);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Rent request submitted!'),
                                backgroundColor: Color(0xFF00BFFF),
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Failed to book: $e')),
                            );
                          }
                        } else {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please login to request rent'),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.request_quote, size: 20),
                      label: const Text(
                        'Request to Rent',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00BFFF), // Sky Blue
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            LatLng(house.latitude, house.longitude),
          );
        },
      );
      markers.add(marker);
    }

    setState(() {
      _markers = markers;
      _isLoading = false;
    });

    // Only auto-fit if we didn't start with a specific house
    if (widget.initialHouse == null && _markers.isNotEmpty) {
      _fitMapToMarkers();
    }
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return const FilterBottomSheet();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const BrandLogo(fontSize: 18, iconSize: 22),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            onPressed: _showFilterBottomSheet,
            tooltip: 'Filter apartments',
          ),
          IconButton(
            icon: const Icon(Icons.message),
            onPressed: () {
              Navigator.of(context).pushNamed('/messages');
            },
            tooltip: 'Messages',
          ),
        ],
      ),
      body: BlocListener<HouseBloc, HouseState>(
        listener: (context, state) {
          if (state is HouseLoaded) {
            _markersFromHouses(state.houses);
          }
        },
        child: BlocBuilder<HouseBloc, HouseState>(
          builder: (context, state) {
            if (state is HouseLoading || _isLoading) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00BFFF)),
                ),
              );
            } else if (state is HouseLoaded) {
              return Stack(
                children: [
                  GoogleMap(
                    onMapCreated: _onMapCreated,
                    onCameraMove: _onCameraMove,
                    initialCameraPosition: const CameraPosition(
                      target: LatLng(0, 0),
                      zoom: 2,
                    ),
                    markers: _markers,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: true,
                    zoomControlsEnabled: true,
                    mapToolbarEnabled: true,
                    compassEnabled: true,
                    rotateGesturesEnabled: true,
                    scrollGesturesEnabled: true,
                    tiltGesturesEnabled: true,
                  ),
                  CustomInfoWindow(
                    controller: _customInfoWindowController,
                    height: 320,
                    width: 280,
                    offset: 30,
                  ),
                ],
              );
            } else if (state is HouseError) {
              return Center(
                child: Text(
                  'Error: ${state.message}',
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              );
            } else {
              return const Center(child: Text('No data available'));
            }
          },
        ),
      ),
    );
  }
}
