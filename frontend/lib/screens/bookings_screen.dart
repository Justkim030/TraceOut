import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/house_bloc.dart';
import '../components/brand_logo.dart';
import '../models/booking.dart';
import '../services/house_service.dart';
import '../services/booking_service.dart';
import '../models/house.dart';
import 'map_screen.dart';

enum BookingSortOrder {
  newestFirst,
  oldestFirst,
  status,
}

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _BookingsScreenBody();
  }
}

class _BookingsScreenBody extends StatefulWidget {
  const _BookingsScreenBody();

  @override
  State<_BookingsScreenBody> createState() => _BookingsScreenBodyState();
}

class _BookingsScreenBodyState extends State<_BookingsScreenBody> {
  final BookingService _bookingService = BookingService();
  final HouseService _houseService = HouseService();
  List<Booking> _bookings = [];
  Map<int, House> _houseMap = {};
  bool _loading = true;
  final Set<int> _processingBookings = {};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  BookingSortOrder _sortOrder = BookingSortOrder.newestFirst;
  Timer? _searchDebounce;
  AuthAuthenticated? _authState;
  HouseBloc? _houseBloc;

  @override
  void initState() {
    super.initState();
    _authState = context.read<AuthBloc>().state is AuthAuthenticated
        ? context.read<AuthBloc>().state as AuthAuthenticated
        : null;
    _houseBloc = context.read<HouseBloc>();
    _loadData(isRefresh: true);
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newAuth = context.read<AuthBloc>().state;
    if (newAuth is AuthAuthenticated && newAuth != _authState) {
      _authState = newAuth;
    }
    final newHouseBloc = context.read<HouseBloc>();
    if (newHouseBloc != _houseBloc) {
      _houseBloc = newHouseBloc;
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _bookingService.dispose();
    _houseService.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() => _searchQuery = _searchController.text);
      }
    });
  }

  Future<void> _loadData({bool isRefresh = false}) async {
    final token = _authState?.token ?? '';
    if (token.isEmpty) {
      if (mounted && isRefresh) {
        setState(() => _loading = false);
      }
      return;
    }

    if (isRefresh) {
      setState(() => _loading = true);
    }

    List<Booking> newBookings;
    try {
      if (_houseMap.isEmpty) {
        final houses = await _houseService.fetchHouses();
        if (mounted) {
          setState(() {
            _houseMap = {for (final h in houses) h.id: h};
          });
        }
      }
      newBookings = await _bookingService.fetchBookings(token: token);
    } catch (e) {
      if (mounted && isRefresh) {
        setState(() => _loading = false);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load bookings: $e'), backgroundColor: Colors.redAccent),
        );
      }
      return;
    }

    if (mounted) {
      setState(() {
        _bookings = newBookings;
        _loading = false;
      });
    }
  }

  List<Booking> _getFilteredAndSortedBookings() {
    final query = _searchQuery.toLowerCase();
    final filtered = query.isEmpty
        ? _bookings
        : _bookings.where((b) {
            final userEmail = b.userEmail.toLowerCase();
            final status = b.status.toLowerCase();
            return userEmail.contains(query) || status.contains(query);
          }).toList();

    filtered.sort((a, b) {
      switch (_sortOrder) {
        case BookingSortOrder.newestFirst:
          return b.createdAt.compareTo(a.createdAt);
        case BookingSortOrder.oldestFirst:
          return a.createdAt.compareTo(b.createdAt);
        case BookingSortOrder.status:
          const statusOrder = {'PENDING': 0, 'CONFIRMED': 1, 'CANCELLED': 2};
          final aStatus = statusOrder[a.status] ?? 99;
          final bStatus = statusOrder[b.status] ?? 99;
          if (aStatus != bStatus) return aStatus.compareTo(bStatus);
          return b.createdAt.compareTo(a.createdAt);
      }
    });

    return filtered;
  }

  House _getHouse(int houseId) => _houseMap[houseId] ?? House(
    id: houseId,
    name: 'Unknown',
    category: 'N/A',
    address: 'N/A',
    latitude: 0,
    longitude: 0,
    countyId: 0,
    price: 0,
    availableUnits: 0,
    totalUnits: 0,
    imageUrls: [],
    formattedPrice: 'KES 0.00',
  );

  bool get _isAdmin => _authState?.isAdmin ?? false;

  Future<void> _handleConfirm(int bookingId) async {
    if (!mounted) return;
    setState(() => _processingBookings.add(bookingId));
    final token = _authState?.token ?? '';
    _houseBloc?.add(ConfirmBooking(bookingId, token));
    await _loadData(isRefresh: true);
    if (mounted) {
      setState(() => _processingBookings.remove(bookingId));
    }
  }

  Future<void> _handleCancel(int bookingId, String houseName) async {
    if (!mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Cancellation'),
        content: Text('Are you sure you want to cancel the booking for $houseName?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Yes, Cancel')),
        ],
      ),
    );
    if (confirm == true && mounted) {
      setState(() => _processingBookings.add(bookingId));
      final token = _authState?.token ?? '';
      _houseBloc?.add(CancelBooking(bookingId, token));
      await _loadData(isRefresh: true);
      if (mounted) {
        setState(() => _processingBookings.remove(bookingId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredBookings = _getFilteredAndSortedBookings();
    final isAdmin = _isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandLogo(fontSize: 16, iconSize: 20),
            const Text('Manage Bookings', style: TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      ),
      body: BlocListener<HouseBloc, HouseState>(
        listener: (context, state) {
          if (state is HouseOperationSuccess) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.message), backgroundColor: Colors.green));
          } else if (state is HouseError) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.message), backgroundColor: Colors.red));
          }
        },
        child: _loading
            ? _buildShimmerLoadingBookings()
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Search by user email or status...',
                              hintStyle: const TextStyle(color: Colors.white54),
                              prefixIcon: const Icon(Icons.search, color: Colors.white54),
                              filled: true,
                              fillColor: Theme.of(context).cardColor,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        DropdownButton<BookingSortOrder>(
                          value: _sortOrder,
                          dropdownColor: Theme.of(context).cardColor,
                          onChanged: (BookingSortOrder? newValue) {
                            if (newValue != null) {
                              setState(() => _sortOrder = newValue);
                            }
                          },
                          items: const [
                            DropdownMenuItem(value: BookingSortOrder.newestFirst, child: Text("Newest")),
                            DropdownMenuItem(value: BookingSortOrder.oldestFirst, child: Text("Oldest")),
                            DropdownMenuItem(value: BookingSortOrder.status, child: Text("Status")),
                          ],
                          underline: const SizedBox.shrink(),
                          icon: const Icon(Icons.sort, color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () => _loadData(isRefresh: true),
                      child: filteredBookings.isEmpty
                          ? Center(
                              child: Text(
                                'No bookings found',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white54),
                              ),
                            )
                          : ListView.builder(
                              itemCount: filteredBookings.length,
                              itemBuilder: (context, idx) {
                                final b = filteredBookings[idx];
                                final house = _getHouse(b.houseId);
                                final isProcessing = _processingBookings.contains(b.id);

                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  child: Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Column(
                                      children: [
                                        ListTile(
                                          leading: const Icon(Icons.calendar_month, color: Color(0xFF00BFFF)),
                                          title: Text('${house.category} - ${house.address}', style: Theme.of(context).textTheme.titleMedium),
                                          subtitle: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text('${b.startDate} → ${b.endDate}', style: Theme.of(context).textTheme.bodySmall),
                                              Text('Status: ${b.status}', style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                  color: b.status == 'CONFIRMED' ? Colors.greenAccent : (b.status == 'PENDING' ? Colors.amber : Colors.redAccent),
                                                )),
                                            ],
                                          ),
                                          isThreeLine: true,
                                          trailing: Text(house.formattedPrice, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.only(top: 8.0, right: 8.0),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              TextButton.icon(
                                                onPressed: () {
                                                  Navigator.of(context).push(MaterialPageRoute(
                                                    builder: (_) => MapScreen(initialHouse: house),
                                                  ));
                                                },
                                                icon: const Icon(Icons.map_outlined, size: 16),
                                                label: const Text('View on Map'),
                                              ),
                                              const Spacer(),
                                              if (isProcessing)
                                                const Padding(
                                                  padding: EdgeInsets.symmetric(horizontal: 12.0),
                                                  child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                                                )
                                              else ...[
                                                if (isAdmin && b.status == 'PENDING')
                                                  TextButton(
                                                    onPressed: () => _handleConfirm(b.id),
                                                    child: const Text('Confirm', style: TextStyle(color: Colors.greenAccent)),
                                                  ),
                                                if (isAdmin && (b.status == 'PENDING' || b.status == 'CONFIRMED'))
                                                  TextButton(
                                                    onPressed: () => _handleCancel(b.id, house.name),
                                                    child: Text(
                                                      'Cancel',
                                                      style: TextStyle(
                                                          color: b.status == 'PENDING' ? Colors.orange : Colors.redAccent),
                                                    ),
                                                  ),
                                              ]
                                            ],
                                          ),
                                        )
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildShimmerLoadingBookings() {
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) => Shimmer.fromColors(
        baseColor: Colors.white10,
        highlightColor: Colors.white24,
        child: Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ListTile(
            leading: Container(width: 40, height: 40, color: Colors.white),
            title: Container(width: double.infinity, height: 16, color: Colors.white),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: double.infinity, height: 12, color: Colors.white, margin: const EdgeInsets.only(top: 4)),
                Container(width: 100, height: 12, color: Colors.white, margin: const EdgeInsets.only(top: 4)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
