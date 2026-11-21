import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:stay_nest/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/house_bloc.dart';
import '../models/house.dart';
import '../services/app_config.dart';
import '../components/brand_logo.dart';
import '../constants/app_strings.dart';

class PropertyDetailsScreen extends StatefulWidget {
  final int houseId;

  const PropertyDetailsScreen({super.key, required this.houseId});

  @override
  State<PropertyDetailsScreen> createState() => _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState extends State<PropertyDetailsScreen> {
  House? _house;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadHouseDetails();
  }

  Future<void> _loadHouseDetails() async {
    setState(() => _isLoading = true);
    try {
      final state = context.read<HouseBloc>().state;
      House? house;
      if (state is HouseLoaded) {
        house = state.houses.cast<House?>().firstWhere((h) => h?.id == widget.houseId, orElse: () => null);
        if (house != null) {
          setState(() {
            _house = house;
            _isLoading = false;
          });
          if (context.read<AuthBloc>().state is AuthAuthenticated) {
            await _fetchFromApi();
          }
        }
      }
      if (house == null) {
        await _fetchFromApi();
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchFromApi() async {
    try {
      final authState = context.read<AuthBloc>().state;
      final headers = authState is AuthAuthenticated
          ? {'Authorization': 'Bearer ${authState.token}'}
          : <String, String>{};
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/houses/${widget.houseId}/'),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        setState(() {
          _house = House.fromJson(json);
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Property not found';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load: $e';
        _isLoading = false;
      });
    }
  }

  void _handleBookNow() {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: const Color(0xFF1A1A1A),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) => _BookingForm(house: _house!, token: authState.token),
      );
    } else {
      Navigator.pushNamed(context, '/login');
    }
  }

  Future<void> _launchWhatsApp(String? contact) async {
    final digits = (contact ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    final uri = Uri.https(
      'wa.me',
      '/$digits',
      {'text': 'Hello, I am interested in ${_house?.name ?? 'this property'}.'},
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _callContact(String? contact) async {
    if (contact == null || contact.trim().isEmpty) return;
    final uri = Uri(scheme: 'tel', path: contact.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.surface,
        appBar: AppBar(
          backgroundColor: AppTheme.surface,
          title: const BrandLogo(fontSize: 18, iconSize: 22),
          centerTitle: true,
        ),
        body: const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }

    if (_errorMessage != null || _house == null) {
      return Scaffold(
        backgroundColor: AppTheme.surface,
        appBar: AppBar(
          backgroundColor: AppTheme.surface,
          title: const Text('Property Details', style: TextStyle(color: Colors.white)),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline_rounded, size: 48, color: AppTheme.error),
                const SizedBox(height: 16),
                Text(
                  _errorMessage ?? 'No property found',
                  style: AppTheme.textTheme.bodyMedium?.copyWith(color: AppTheme.error),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final house = _house!;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: AppTheme.surfaceRaised,
            expandedHeight: 320,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: house.imageUrls.isNotEmpty
                  ? CarouselSlider(
                      options: CarouselOptions(
                        height: 320,
                        viewportFraction: 1.0,
                        enableInfiniteScroll: false,
                        autoPlay: true,
                      ),
                      items: house.imageUrls.map((url) {
                        return CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          placeholder: (context, url) => Container(
                            color: AppTheme.surfaceOverlay,
                            child: const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: AppTheme.surfaceOverlay,
                            child: Icon(Icons.broken_image_rounded, color: Colors.white.withAlpha(51), size: 50),
                          ),
                        );
                      }).toList(),
                    )
                  : Container(
                      color: AppTheme.surfaceOverlay,
                      child: Center(
                        child: Icon(Icons.home_work_rounded, color: Colors.white.withAlpha(51), size: 80),
                      ),
                    ),
            ),
            title: Text(
              house.name.isNotEmpty ? house.name : house.category,
              style: AppTheme.textTheme.headlineSmall,
            ),
            centerTitle: true,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(
                height: 1,
                color: AppTheme.divider,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'KES ${house.price.toStringAsFixed(0)}',
                        style: AppTheme.textTheme.headlineMedium?.copyWith(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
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
                          house.isAvailable ? 'Available' : 'Not Available',
                          style: TextStyle(
                            color: house.isAvailable ? AppTheme.success : AppTheme.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Location',
                    style: AppTheme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded, size: 18, color: AppTheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          house.address,
                          style: AppTheme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  if (house.contactName != null || house.contactPhone != null) ...[
                    const SizedBox(height: 24),
                    Text('Contact', style: AppTheme.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    if (house.contactName?.isNotEmpty == true)
                      Text(house.contactName!, style: AppTheme.textTheme.bodyMedium),
                    if (house.contactPhone?.isNotEmpty == true)
                      Text(house.contactPhone!, style: AppTheme.textTheme.bodyMedium),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Availability',
                    style: AppTheme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceOverlay.withAlpha(102),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(color: AppTheme.divider),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.people_rounded, size: 20, color: AppTheme.primary),
                        const SizedBox(width: 12),
                        Text(
                          '${house.availableUnits} of ${house.totalUnits} units available',
                          style: AppTheme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Amenities',
                    style: AppTheme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildAmenityChip(
                        'Gas',
                        house.hasGas,
                        house.hasGas ? Colors.green[800]! : Colors.white38,
                        house.hasGas ? Colors.green[100]! : Colors.white12,
                        Icons.local_fire_department,
                      ),
                      const SizedBox(width: 8),
                      _buildAmenityChip(
                        'Water',
                        house.hasWater,
                        house.hasWater ? Colors.blue[800]! : Colors.white38,
                        house.hasWater ? Colors.blue[100]! : Colors.white12,
                        Icons.water_drop,
                      ),
                      const SizedBox(width: 8),
                      _buildAmenityChip(
                        'Electricity',
                        house.hasElectricity,
                        house.hasElectricity ? Colors.orange[800]! : Colors.white38,
                        house.hasElectricity ? Colors.orange[100]! : Colors.white12,
                        Icons.electric_bolt,
                      ),
                    ],
                  ),
                  if (house.description.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Description',
                      style: AppTheme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      house.description,
                      style: AppTheme.textTheme.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceOverlay,
          border: Border(top: BorderSide(color: AppTheme.divider)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (house.contactPhone?.isNotEmpty == true || house.contactWhatsapp?.isNotEmpty == true)
              Row(
                children: [
                  if (house.contactPhone?.isNotEmpty == true)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _callContact(house.contactPhone),
                        icon: const Icon(Icons.call_rounded),
                        label: const Text('Call'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  if (house.contactPhone?.isNotEmpty == true && house.contactWhatsapp?.isNotEmpty == true)
                    const SizedBox(width: 10),
                  if (house.contactWhatsapp?.isNotEmpty == true || house.contactPhone?.isNotEmpty == true)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _launchWhatsApp(
                          house.contactWhatsapp?.isNotEmpty == true
                              ? house.contactWhatsapp
                              : house.contactPhone,
                        ),
                        icon: const Icon(Icons.chat_rounded),
                        label: const Text(AppStrings.chatOnWhatsApp),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                ],
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  context.read<AuthBloc>().state is AuthAuthenticated
                      ? 'Contact details are unavailable.'
                      : 'Sign in to view contact details.',
                  style: AppTheme.textTheme.bodySmall,
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: house.isAvailable ? _handleBookNow : null,
                icon: const Icon(Icons.request_quote_rounded),
                label: const Text('Request to Rent', style: TextStyle(fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmenityChip(String label, bool available, Color textColor, Color bgColor, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        border: Border.all(color: textColor.withAlpha(51)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: textColor),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _BookingForm extends StatefulWidget {
  final House house;
  final String token;

  const _BookingForm({required this.house, required this.token});

  @override
  State<_BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends State<_BookingForm> {
  final _formKey = GlobalKey<FormState>();
  final _numOccupantsController = TextEditingController(text: '1');
  final _moveInDateController = TextEditingController();

  @override
  void dispose() {
    _numOccupantsController.dispose();
    _moveInDateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: Theme.of(context).colorScheme.primary,
              onPrimary: Colors.black,
              surface: Theme.of(context).cardColor,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (date != null) {
      setState(() {
        _moveInDateController.text = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      });
    }
  }

  void _submitBooking() {
    if (!_formKey.currentState!.validate()) return;

    context.read<HouseBloc>().add(
      RequestRent(
        houseId: widget.house.id,
        token: widget.token,
        numOccupants: int.tryParse(_numOccupantsController.text) ?? 1,
        moveInDatePreference: _moveInDateController.text.isNotEmpty ? _moveInDateController.text : null,
      ),
    );

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Rent request submitted!'),
        backgroundColor: Color(0xFF00BFFF),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        top: 20,
        left: 20,
        right: 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Book ${widget.house.name}',
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _numOccupantsController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Number of Occupants',
                labelStyle: const TextStyle(color: Colors.white60),
                prefixIcon: const Icon(Icons.people, color: Color(0xFF00BFFF)),
                enabledBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: Colors.white24),
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white10,
              ),
              validator: (v) {
                final num = int.tryParse(v ?? '');
                if (num == null || num < 1) return 'Must be at least 1';
                if (num > widget.house.availableUnits) return 'Cannot exceed available units';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _moveInDateController,
              readOnly: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Preferred Move-in Date',
                labelStyle: const TextStyle(color: Colors.white60),
                prefixIcon: const Icon(Icons.calendar_today, color: Color(0xFF00BFFF)),
                enabledBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: Colors.white24),
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white10,
                suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.white60),
              ),
              onTap: _selectDate,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00BFFF),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Submit Request', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}