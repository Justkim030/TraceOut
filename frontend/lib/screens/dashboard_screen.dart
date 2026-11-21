import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:stay_nest/theme/app_theme.dart';
import '../bloc/house_bloc.dart';
import '../bloc/catalog_bloc.dart';
import '../bloc/auth_bloc.dart';
import '../models/house.dart';
import '../models/catalog.dart';
import '../components/brand_logo.dart';
import '../components/filter_bottom_sheet.dart';
import '../services/house_repository.dart';
import 'map_screen.dart';
import 'shimmer_loading_card.dart';
import 'admin_dashboard_screen.dart';
import 'bookings_screen.dart';
import 'property_details_screen.dart';
import 'profile_edit_screen.dart';

enum HomeTabLevel { counties, categories, houses }

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  HomeTabLevel _currentLevel = HomeTabLevel.counties;
  CatalogCounty? _selectedCounty;
  CatalogCategory? _selectedCategory;

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => const FilterBottomSheet(),
    );
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _goBack() {
    setState(() {
      if (_currentLevel == HomeTabLevel.houses) {
        _currentLevel = HomeTabLevel.categories;
        _selectedCategory = null;
      } else if (_currentLevel == HomeTabLevel.categories) {
        _currentLevel = HomeTabLevel.counties;
        _selectedCounty = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> pages = [
      _buildHomeTab(),
      const MapScreen(),
      const _ProfileTab(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      drawer: _buildDrawer(context),
      body: BlocListener<HouseBloc, HouseState>(
        listener: (context, state) {
          if (state is HouseLoaded) {
            context.read<CatalogBloc>().add(LoadCatalog());
          } else if (state is HouseError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Error: ${state.message}")),
            );
          }
        },
        child: IndexedStack(
          index: _selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF1A1A1A),
        selectedItemColor: const Color(0xFF00BFFF),
        unselectedItemColor: Colors.white70,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Map'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    context.read<CatalogBloc>().add(LoadCatalog());
    context.read<HouseBloc>().add(const LoadHouses());
  }

  Widget _buildHomeTab() {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: _currentLevel != HomeTabLevel.counties
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: _goBack,
              )
            : Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
        title: const BrandLogo(fontSize: 18, iconSize: 22),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune, color: Colors.white),
            onPressed: _showFilterBottomSheet,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<CatalogBloc>().add(LoadCatalog());
        },
        color: AppTheme.primary,
        child: BlocBuilder<CatalogBloc, CatalogState>(
          builder: (context, catalogState) {
            if (catalogState is CatalogLoading) {
              return _buildShimmerLoadingCatalog();
            } else if (catalogState is CatalogLoaded) {
              if (_currentLevel == HomeTabLevel.counties) {
                return _buildCountyList(catalogState.catalog);
              } else if (_currentLevel == HomeTabLevel.categories) {
                return _buildCategoryList(_selectedCounty!);
              } else if (_currentLevel == HomeTabLevel.houses) {
                final housesToDisplay = _selectedCategory?.houses ?? [];
                if (housesToDisplay.isEmpty) {
                  return Center(
                    child: Text(
                      "No ${_selectedCategory!.name} found in ${_selectedCounty!.name}",
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  );
                }
                return ListView.builder(
                  itemExtent: 530, // Approx height of _buildHouseCard
                  padding: const EdgeInsets.all(16),
                  itemCount: housesToDisplay.length,
                  itemBuilder: (context, index) =>
                      _buildHouseCard(housesToDisplay[index]),
                );
              }
            } else if (catalogState is CatalogError) {
              return Center(
                child: Text(
                  catalogState.message,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.redAccent),
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildCountyList(List<CatalogCounty> counties) {
    if (counties.isEmpty) {
      return Center(
        child: Text(
          "No counties with available houses found.",
          style: AppTheme.textTheme.bodyMedium,
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.1,
      ),
      itemCount: counties.length,
      itemBuilder: (context, index) {
        final county = counties[index];
        return InkWell(
          onTap: () => setState(() {
            _selectedCounty = county;
            _currentLevel = HomeTabLevel.categories;
          }),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceOverlay.withAlpha(102),
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              border: Border.all(color: AppTheme.divider),
              boxShadow: AppTheme.shadowsSoft,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withAlpha(38),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Icon(Icons.location_city_rounded, color: AppTheme.primary, size: 28),
                ),
                const SizedBox(height: 16),
                Text(
                  county.name,
                  style: AppTheme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${county.categories.length} categories',
                  style: AppTheme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategoryList(CatalogCounty county) {
    final categories = county.categories;
    if (categories.isEmpty) {
      return Center(
        child: Text(
          "No categories found for ${county.name}.",
          style: AppTheme.textTheme.bodyMedium,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(
            "Categories in ${county.name}",
            style: AppTheme.textTheme.titleMedium?.copyWith(
              color: AppTheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.2,
            ),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              return InkWell(
                onTap: () => setState(() {
                  _selectedCategory = cat;
                  _currentLevel = HomeTabLevel.houses;
                }),
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceOverlay.withAlpha(102),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    border: Border.all(color: AppTheme.divider),
                    boxShadow: AppTheme.shadowsSoft,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withAlpha(38),
                          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        ),
                        child: Icon(Icons.home_rounded, color: AppTheme.primary, size: 24),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        cat.name,
                        style: AppTheme.textTheme.titleMedium,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${cat.houses.length} listings',
                        style: AppTheme.textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: AppTheme.surfaceOverlay,
      child: BlocBuilder<HouseBloc, HouseState>(
        builder: (context, state) {
          return Column(
            children: [
              DrawerHeader(
                decoration: const BoxDecoration(color: AppTheme.surface),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BrandLogo(isVertical: true, showTagline: true),
                    const SizedBox(height: 16),
                    Container(
                      height: 1,
                      color: AppTheme.divider,
                    ),
                  ],
                ),
              ),
              if (state is HouseLoaded)
                Expanded(
                  child: ListView.builder(
                    itemCount: state.houses.length,
                    itemBuilder: (context, index) {
                      final house = state.houses[index];
                      return ListTile(
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withAlpha(38),
                            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                          ),
                          child: Icon(Icons.home_rounded, color: AppTheme.primary, size: 20),
                        ),
                        title: Text(house.category, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('KES ${house.price.toStringAsFixed(0)}', style: TextStyle(color: AppTheme.primary, fontSize: 13, fontWeight: FontWeight.w500)),
                            Text(house.address, style: TextStyle(color: Colors.white.withAlpha(77), fontSize: 11)),
                          ],
                        ),
                        onTap: () => Navigator.pop(context),
                      );
                    },
                  ),
                ),
              const Divider(height: 1, color: AppTheme.divider),
              BlocBuilder<AuthBloc, AuthState>(
                builder: (context, authState) {
                  if (authState is AuthAuthenticated && (authState.isAdmin || authState.isLandlord)) {
                    return ListTile(
                      leading: const Icon(Icons.admin_panel_settings_rounded, color: AppTheme.primary),
                      title: Text(
                        authState.isLandlord ? "Manage Listings" : "Admin Dashboard",
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const AdminDashboardScreen()),
                        );
                      },
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHouseCard(House house) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => PropertyDetailsScreen(houseId: house.id),
        ));
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          color: AppTheme.surfaceOverlay,
          boxShadow: AppTheme.shadowsMedium,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 220,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (house.imageUrls.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
                      child: CachedNetworkImage(
                        imageUrl: house.imageUrls.first,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            Shimmer.fromColors(
                          baseColor: Colors.white10,
                          highlightColor: Colors.white24,
                          child: Container(color: Colors.white, height: 220),
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceOverlay,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
                      ),
                      child: Center(
                        child: Icon(Icons.home_work_rounded, size: 48, color: Colors.white.withAlpha(51)),
                      ),
                    ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        'KES ${house.price.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: house.isAvailable
                            ? AppTheme.success.withAlpha(38)
                            : AppTheme.error.withAlpha(38),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                        border: Border.all(
                          color: house.isAvailable
                              ? AppTheme.success.withAlpha(77)
                              : AppTheme.error.withAlpha(77),
                        ),
                      ),
                      child: Text(
                        house.isAvailable ? 'Available' : 'Full',
                        style: TextStyle(
                          color: house.isAvailable ? AppTheme.success : AppTheme.error,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 80,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black.withAlpha(153)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          house.name.isNotEmpty ? house.name : house.category,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded, size: 14, color: Colors.white.withAlpha(102)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          house.address,
                          style: TextStyle(color: Colors.white.withAlpha(102), fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.people_rounded, size: 14, color: Colors.white.withAlpha(77)),
                      const SizedBox(width: 6),
                      Text(
                        '${house.availableUnits}/${house.totalUnits} units available',
                        style: TextStyle(color: Colors.white.withAlpha(77), fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        final authState = context.read<AuthBloc>().state;
                        if (authState is AuthAuthenticated) {
                          try {
                            await HouseRepository().requestRent(house.id, authState.token, numOccupants: 1);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Rent request submitted!'),
                                backgroundColor: AppTheme.primary,
                              ),
                            );
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const BookingsScreen()),
                            );
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Failed to book: $e')),
                              );
                            }
                          }
                        } else {
                          Navigator.pushNamed(context, '/login');
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        "Book Now",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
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

  Widget _buildShimmerLoadingCatalog() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.white10,
              highlightColor: Colors.white24,
              child: Container(height: 24, width: 150, color: Colors.white, margin: const EdgeInsets.only(bottom: 12, left: 20, top: 16)),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.0,
              ),
              itemCount: 4,
              itemBuilder: (context, idx) => const ShimmerLoadingCard(),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final userId = state is AuthAuthenticated ? state.userId : "User";
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 80),
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withAlpha(38),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppTheme.shadowsMedium,
                ),
                child: const Icon(Icons.person_rounded, size: 48, color: AppTheme.primary),
              ),
              const SizedBox(height: 24),
              Text("My Profile", style: AppTheme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text("User ID: $userId", style: AppTheme.textTheme.bodySmall),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    context.read<AuthBloc>().add(const LogoutRequested());
                    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text("Log Out"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.error.withAlpha(38),
                    foregroundColor: AppTheme.error,
                    side: const BorderSide(color: AppTheme.error),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ProfileEditScreen(userData: {
                      'first_name': state is AuthAuthenticated ? state.userId : '',
                      'last_name': '',
                      'email': '',
                      'phone': '',
                    })),
                  );
                },
                icon: const Icon(Icons.edit_rounded),
                label: const Text("Edit Profile"),
              ),
            ],
          ),
        );
      },
    );
  }
}