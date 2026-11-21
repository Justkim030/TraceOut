import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../bloc/auth_bloc.dart';
import '../bloc/house_bloc.dart';
import '../components/brand_logo.dart';
import '../models/house.dart';
import '../models/county.dart';
import '../models/dimension_category.dart';
import '../services/app_config.dart';
import '../services/house_repository.dart';
import 'bookings_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final isLandlord = authState is AuthAuthenticated && authState.isLandlord;
    final List<Widget> pages = isLandlord
        ? [const _AdminHomeTab()]
        : [
            const _AdminOverviewTab(),
            const _AdminHomeTab(),
            const _AdminProfileTab(),
          ];

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandLogo(fontSize: 16, iconSize: 20),
            Text(
              isLandlord ? 'My Listings' : 'Admin Dashboard',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        centerTitle: true,
        actions: isLandlord
            ? const []
            : [
          IconButton(
            icon: const Icon(Icons.book_online),
            tooltip: 'Manage Bookings',
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BookingsScreen()));
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: isLandlord
          ? null
          : BottomNavigationBar(
        backgroundColor: const Color(0xFF1A1A1A),
        selectedItemColor: const Color(0xFF00BFFF),
        unselectedItemColor: Colors.white70,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class _AdminOverviewTab extends StatefulWidget {
  const _AdminOverviewTab();

  @override
  State<_AdminOverviewTab> createState() => _AdminOverviewTabState();
}

class _AdminOverviewTabState extends State<_AdminOverviewTab> with AutomaticKeepAliveClientMixin {
  Map<String, dynamic>? _stats;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  bool get wantKeepAlive => true;

  Future<void> _fetchData() async {
    final auth = context.read<AuthBloc>().state;
    context.read<HouseBloc>().add(const LoadHouses());
    if (auth is! AuthAuthenticated) return;
    
    try {
      final response = await http.get(
        Uri.parse(AppConfig.dashboardStatsUrl),
        headers: {'Authorization': 'Bearer ${auth.token}'},
      );
      if (response.statusCode == 200) {
        if (!mounted) return;
        setState(() {
          _stats = json.decode(response.body);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) return const Center(child: CircularProgressIndicator());

    return RefreshIndicator(
      onRefresh: _fetchData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Statistics',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: 0.2),
            ),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 600;
                if (isWide) {
                  return Row(
                    children: [
                      Expanded(child: _buildStatTile(
                        context,
                        icon: Icons.home_work,
                        title: 'Total Listings',
                        value: '${_stats?['total_listings'] ?? 0}',
                        color: const Color(0xFF00BFFF),
                        onTap: () {
                          final adminDashboardState = context.findAncestorStateOfType<_AdminDashboardScreenState>();
                          adminDashboardState?._onItemTapped(1);
                        },
                      )),
                      const SizedBox(width: 16),
                      Expanded(child: _buildStatTile(
                        context,
                        icon: Icons.pending_actions,
                        title: 'Pending Requests',
                        value: '${_stats?['pending_requests'] ?? 0}',
                        color: Colors.orange,
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BookingsScreen()));
                        },
                      )),
                    ],
                  );
                }
                return Column(
                  children: [
                    _buildStatTile(
                      context,
                      icon: Icons.home_work,
                      title: 'Total Listings',
                      value: '${_stats?['total_listings'] ?? 0}',
                      color: const Color(0xFF00BFFF),
                      onTap: () {
                        final adminDashboardState = context.findAncestorStateOfType<_AdminDashboardScreenState>();
                        adminDashboardState?._onItemTapped(1);
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildStatTile(
                      context,
                      icon: Icons.pending_actions,
                      title: 'Pending Requests',
                      value: '${_stats?['pending_requests'] ?? 0}',
                      color: Colors.orange,
                      onTap: () {
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BookingsScreen()));
                      },
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),
            const Text(
              'Quick Actions',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: 0.2),
            ),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 600;
                if (isWide) {
                  return Row(
                    children: [
                      Expanded(child: _buildActionTile(
                        context,
                        icon: Icons.add_home,
                        label: 'Add New Property',
                        onTap: () {
                          final adminDashboardState = context.findAncestorStateOfType<_AdminDashboardScreenState>();
                          adminDashboardState?._onItemTapped(1);
                        },
                      )),
                      const SizedBox(width: 16),
                      Expanded(child: _buildActionTile(
                        context,
                        icon: Icons.book_online,
                        label: 'Manage Bookings',
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BookingsScreen()));
                        },
                      )),
                    ],
                  );
                }
                return Column(
                  children: [
                    _buildActionTile(
                      context,
                      icon: Icons.add_home,
                      label: 'Add New Property',
                      onTap: () {
                        final adminDashboardState = context.findAncestorStateOfType<_AdminDashboardScreenState>();
                        adminDashboardState?._onItemTapped(1);
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildActionTile(
                      context,
                      icon: Icons.book_online,
                      label: 'Manage Bookings',
                      onTap: () {
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BookingsScreen()));
                      },
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),
            const Text(
              'Recent Activity',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: 0.2),
            ),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor.withAlpha(102),
                border: Border(top: BorderSide(color: Colors.white.withAlpha(15), width: 1)),
              ),
              child: _buildRecentActivityList(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivityList(BuildContext context) {
    return BlocBuilder<HouseBloc, HouseState>(
      builder: (context, state) {
        if (state is HouseLoaded) {
          return Column(
            children: state.houses.take(3).map((house) {
              return Container(
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.white.withAlpha(15), width: 1)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFF00BFFF).withAlpha(51),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.home_work, color: Color(0xFF00BFFF), size: 20),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(house.name, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                            const SizedBox(height: 2),
                            Text('KES ${house.price.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white60, fontSize: 13)),
                          ],
                        ),
                      ),
                      Flexible(child: Text(house.address, style: const TextStyle(color: Colors.white38, fontSize: 12), overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        }
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: const Center(child: Text('No recent activity', style: TextStyle(color: Colors.white54, fontSize: 14))),
        );
      },
    );
  }

  Widget _buildStatTile(BuildContext context, {required IconData icon, required String title, required String value, required Color color, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor.withAlpha(102),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withAlpha(8), blurRadius: 8, offset: const Offset(0, 2)),
            BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 16, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 16),
            Text(
              value,
              style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(color: Colors.white60, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile(BuildContext context, {required IconData icon, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor.withAlpha(102),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withAlpha(8), blurRadius: 8, offset: const Offset(0, 2)),
            BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 16, offset: const Offset(0, 8)),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF00BFFF), size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminHomeTab extends StatefulWidget {
  const _AdminHomeTab();
  
  @override
  State<_AdminHomeTab> createState() => _AdminHomeTabState();
}

class _AdminHomeTabState extends State<_AdminHomeTab> {
  List<House> _houses = [];
  List<County> _counties = [];
  List<DimensionCategory> _categories = [];
  bool _isLoading = true;
  bool _isUploading = false;
  String _searchQuery = '';
  
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _constituencyController = TextEditingController();
  final TextEditingController _latitudeController = TextEditingController();
  final TextEditingController _longitudeController = TextEditingController();
  final TextEditingController _imageUrlController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _totalUnitsController = TextEditingController();
  final TextEditingController _availableUnitsController = TextEditingController();
  final TextEditingController _occupantsController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  int? _selectedCategoryId;
  int? _selectedCountyId;
  bool _hasGas = false;
  bool _hasWater = false;
  bool _hasElectricity = false;
  DateTime? _moveInDate;
  House? _editingHouse;

  GoogleMapController? _mapController;
  static const CameraPosition _initialPosition = CameraPosition(target: LatLng(-1.2921, 36.8219), zoom: 10);

  List<House> get _filteredHouses {
    final query = _searchQuery.toLowerCase();
    if (query.isEmpty) return _houses;
    return _houses.where((h) => h.name.toLowerCase().contains(query)).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _constituencyController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _imageUrlController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _totalUnitsController.dispose();
    _availableUnitsController.dispose();
    _occupantsController.dispose();
    _notesController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final houseRepo = HouseRepository();
    final authState = context.read<AuthBloc>().state;
    final token = authState is AuthAuthenticated ? authState.token : null;
    try {
      final fetchedHouses = await houseRepo.fetchHouses(token: token);
      final fetchedCounties = await houseRepo.fetchCounties();
      final fetchedCategories = await houseRepo.fetchCategories();
      if (!mounted) return;
      setState(() {
        _houses = fetchedHouses;
        _counties = fetchedCounties;
        _categories = fetchedCategories;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load data: $e')),
        );
      }
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showPropertySheet({House? house}) {
    _editingHouse = house;
    if (house != null) {
      _nameController.text = house.name;
      _constituencyController.text = house.address;
      _latitudeController.text = house.latitude.toString();
      _longitudeController.text = house.longitude.toString();
      _descriptionController.text = house.description;
      _priceController.text = house.price.toString();
      _totalUnitsController.text = house.totalUnits.toString();
      _availableUnitsController.text = house.availableUnits.toString();
      _hasGas = house.hasGas;
      _hasWater = house.hasWater;
      _hasElectricity = house.hasElectricity;
      _selectedCountyId = house.countyId;
      // Resolve category ID from fetched categories
      final category = _categories.firstWhere((c) => c.name == house.category, orElse: () => DimensionCategory(id: 0, name: ''));
      _selectedCategoryId = category.id;
    } else {
      _nameController.clear();
      _constituencyController.clear();
      _latitudeController.clear();
      _longitudeController.clear();
      _imageUrlController.clear();
      _descriptionController.clear();
      _priceController.clear();
      _totalUnitsController.clear();
      _availableUnitsController.clear();
      _occupantsController.clear();
      _notesController.clear();
      _hasGas = false;
      _hasWater = false;
      _hasElectricity = false;
      _selectedCountyId = null;
      _selectedCategoryId = null;
      _moveInDate = null;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildPropertyForm(),
    );
  }

  Widget _buildPropertyForm() {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: StatefulBuilder(
        builder: (context, setModalState) => SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _editingHouse == null ? 'Add New Property' : 'Edit Property',
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _selectedCategoryId,
                decoration: const InputDecoration(labelText: 'Category'),
                dropdownColor: Theme.of(context).cardColor,
                hint: const Text('Select Category', style: TextStyle(color: Colors.white54)),
                items: _categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name, style: const TextStyle(color: Colors.white)))).toList(),
                onChanged: (v) => setModalState(() => _selectedCategoryId = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _selectedCountyId,
                decoration: const InputDecoration(labelText: 'County'),
                dropdownColor: Theme.of(context).cardColor,
                hint: const Text('Select County', style: TextStyle(color: Colors.white54)),
                items: _counties.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name, style: const TextStyle(color: Colors.white)))).toList(),
                onChanged: (v) => setModalState(() => _selectedCountyId = v),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _constituencyController,
                decoration: const InputDecoration(labelText: 'Constituency / Address'),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 200,
                child: GoogleMap(
                  initialCameraPosition: _initialPosition,
                  onMapCreated: (controller) => _mapController = controller,
                  onTap: (latLng) {
                    setModalState(() {
                      _latitudeController.text = latLng.latitude.toString();
                      _longitudeController.text = latLng.longitude.toString();
                    });
                  },
                  markers: {
                    if (_latitudeController.text.isNotEmpty && _longitudeController.text.isNotEmpty)
                      Marker(
                        markerId: const MarkerId('selected'),
                        position: LatLng(
                          double.tryParse(_latitudeController.text) ?? 0,
                          double.tryParse(_longitudeController.text) ?? 0,
                        ),
                      ),
                  },
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _latitudeController,
                decoration: const InputDecoration(labelText: 'Latitude'),
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _longitudeController,
                decoration: const InputDecoration(labelText: 'Longitude'),
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _imageUrlController,
                decoration: const InputDecoration(labelText: 'Image URLs (comma separated)'),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              _buildFacilityToggle('Gas', _hasGas, (v) => setModalState(() => _hasGas = v)),
              _buildFacilityToggle('Water', _hasWater, (v) => setModalState(() => _hasWater = v)),
              _buildFacilityToggle('Power', _hasElectricity, (v) => setModalState(() => _hasElectricity = v)),
              const SizedBox(height: 16),
              TextField(
                controller: _priceController,
                decoration: const InputDecoration(labelText: 'Price'),
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _totalUnitsController,
                decoration: const InputDecoration(labelText: 'Total Units'),
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _availableUnitsController,
                decoration: const InputDecoration(labelText: 'Available Units'),
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _occupantsController,
                decoration: const InputDecoration(labelText: 'Number of Occupants'),
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setModalState(() => _moveInDate = picked);
                  }
                },
                child: Text(
                  _moveInDate == null
                      ? 'Select Preferred Move-in Date'
                      : 'Move-in Date: ${DateFormat.yMd().format(_moveInDate!)}',
                  style: const TextStyle(color: Color(0xFF00BFFF)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _notesController,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
                maxLines: 2,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);                        
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white38),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isUploading ? null : () => _saveProperty(),
                      child: Text(_editingHouse == null ? 'Save Listing' : 'Update Listing'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  void _saveProperty() async {
    setState(() => _isUploading = true);
    
    final authState = context.read<AuthBloc>().state;
    final token = authState is AuthAuthenticated ? authState.token : '';
    
    final imageUrls = _imageUrlController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    
    try {
      if (_editingHouse == null) {
        context.read<HouseBloc>().add(AddHouse(
          name: _nameController.text,
          categoryId: _selectedCategoryId ?? 0,
          address: _constituencyController.text,
          countyId: _selectedCountyId ?? 0,
          latitude: double.tryParse(_latitudeController.text) ?? 0,
          longitude: double.tryParse(_longitudeController.text) ?? 0,
          price: double.tryParse(_priceController.text) ?? 0,
          totalUnits: int.tryParse(_totalUnitsController.text) ?? 0,
          availableUnits: int.tryParse(_availableUnitsController.text) ?? 0,
          imageUrls: imageUrls,
          description: _descriptionController.text,
          hasGas: _hasGas,
          hasWater: _hasWater,
          hasElectricity: _hasElectricity,
          numOccupants: int.tryParse(_occupantsController.text) ?? 1,
          moveInDatePreference: _moveInDate,
          token: token,
        ));
      } else {
        context.read<HouseBloc>().add(EditHouse(
          houseId: _editingHouse!.id,
          name: _nameController.text,
          categoryId: _selectedCategoryId ?? 0,
          address: _constituencyController.text,
          countyId: _selectedCountyId ?? 0,
          latitude: double.tryParse(_latitudeController.text) ?? 0,
          longitude: double.tryParse(_longitudeController.text) ?? 0,
          price: double.tryParse(_priceController.text) ?? 0,
          totalUnits: int.tryParse(_totalUnitsController.text) ?? 0,
          availableUnits: int.tryParse(_availableUnitsController.text) ?? 0,
          imageUrls: imageUrls,
          description: _descriptionController.text,
          hasGas: _hasGas,
          hasWater: _hasWater,
          hasElectricity: _hasElectricity,
          numOccupants: int.tryParse(_occupantsController.text) ?? 1,
          moveInDatePreference: _moveInDate,
          token: token,
        ));
      }
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save property: $e')),
        );
      }
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Widget _buildFacilityToggle(String label, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      title: Text(label, style: const TextStyle(color: Colors.white70)),
      value: value,
      onChanged: onChanged,
      secondary: Icon(
        label == 'Gas' ? Icons.local_fire_department : 
        label == 'Water' ? Icons.local_drink : Icons.power,
        color: value ? const Color(0xFF00BFFF) : Colors.white38,
      ),
    );
  }

  Widget _buildAdminHouseCard(House house) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: house.imageUrls.isNotEmpty
            ? Image.network(house.imageUrls.first, width: 50, height: 50, fit: BoxFit.cover)
            : const Icon(Icons.home, color: Color(0xFF00BFFF), size: 40),
        title: Text(house.name, style: const TextStyle(color: Colors.white)),
        subtitle: Text(house.address, style: const TextStyle(color: Colors.white70)),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              _showPropertySheet(house: house);
            } else if (value == 'delete') {
              _showDeleteConfirmation(house);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            const PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(House house) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: const Text('Delete Property', style: TextStyle(color: Colors.white)),
        content: Text(
          'Are you sure you want to delete ${house.name}?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final authState = context.read<AuthBloc>().state;
              if (authState is AuthAuthenticated) {
                context.read<HouseBloc>().add(DeleteHouse(house.id, authState.token));
              }
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showPropertySheet(),
        backgroundColor: const Color(0xFF00BFFF),
        child: const Icon(Icons.add, color: Colors.black),
      ),
      body: BlocListener<HouseBloc, HouseState>(
        listener: (context, state) {
          if (state is HouseLoaded) {
            _loadData();
          } else if (state is HouseOperationSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          } else if (state is HouseError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error: ${state.message}')),
            );
          }
        },
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: InputDecoration(
                        hintText: 'Search properties...',
                        hintStyle: const TextStyle(color: Colors.white38),
                        prefixIcon: const Icon(Icons.search, color: Colors.white70),
                        filled: true,
                        fillColor: Theme.of(context).cardColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  Expanded(
                    child: _houses.isEmpty
                        ? const Center(child: Text('No properties found', style: TextStyle(color: Colors.white70)))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _filteredHouses.length,
                            itemBuilder: (context, index) {
                              return _buildAdminHouseCard(_filteredHouses[index]);
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _AdminProfileTab extends StatelessWidget {
  const _AdminProfileTab();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 50,
              backgroundColor: Color(0xFF1E1E1E),
              child: Icon(Icons.admin_panel_settings, size: 50, color: Color(0xFF00BFFF)),
            ),
            const SizedBox(height: 20),
            const Text('Staff Account', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  context.read<AuthBloc>().add(const LogoutRequested());
                  Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
                },
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent.withValues(alpha: 0.1),
                  foregroundColor: Colors.redAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: Colors.redAccent),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}