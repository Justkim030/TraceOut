import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/house_bloc.dart';
import '../models/filters.dart';

class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({super.key});

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedCategory;
  double? _minPrice;
  double? _maxPrice;
  bool? _hasGas;
  bool? _hasWater;
  bool? _hasElectricity;
  bool? _isAvailable;

  final List<String> _categories = [
    'Single Room', 
    'One Bedroom', 
    'Bedsitter',
    'Studio',
    'Two Bedroom'
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HouseBloc, HouseState>(
      builder: (context, state) {
        final currentFilters = state is HouseLoaded ? state.filters : HouseFilters();
        
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF1A1A1A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: const Text(
                      'Filter Apartments',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  
                  // Category Dropdown
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<String>(
                      decoration: InputDecoration(
                        labelText: 'Category',
                        labelStyle: const TextStyle(color: Colors.white60),
                        prefixIcon: const Icon(Icons.category, color: Color(0xFF00BFFF)), // Sky Blue
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Color(0xFF00BFFF)),
                        ),
                      ),
                      initialValue: _selectedCategory ?? currentFilters.category,
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('All Categories'),
                        ),
                        ..._categories.map((category) => DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        )),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value;
                        });
                      },
                      dropdownColor: const Color(0xFF1E1E1E),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  
                  // Price Range
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            decoration: InputDecoration(
                              labelText: 'Min Price (KES)',
                              labelStyle: const TextStyle(color: Colors.white60),
                              prefixIcon: const Icon(Icons.attach_money, color: Color(0xFF00BFFF)),
                              filled: true, // Sky Blue
                              fillColor: Colors.white.withValues(alpha: 0.05),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Color(0xFF00BFFF)),
                              ),
                            ),
                            keyboardType: TextInputType.number,
                            initialValue: currentFilters.minPrice?.toString(),
                            onChanged: (value) {
                              setState(() {
                                _minPrice = value.isEmpty ? null : double.tryParse(value);
                              });
                            },
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            decoration: InputDecoration(
                              labelText: 'Max Price (KES)',
                              labelStyle: const TextStyle(color: Colors.white60),
                              prefixIcon: const Icon(Icons.attach_money, color: Color(0xFF00BFFF)),
                              filled: true, // Sky Blue
                              fillColor: Colors.white.withValues(alpha: 0.05),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Color(0xFF00BFFF)),
                              ),
                            ),
                            keyboardType: TextInputType.number,
                            initialValue: currentFilters.maxPrice?.toString(),
                            onChanged: (value) {
                              setState(() {
                                _maxPrice = value.isEmpty ? null : double.tryParse(value);
                              });
                            },
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Facilities Section
                  Container(
                    margin: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Facilities',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _buildFilterChip(
                              'Gas',
                              Icons.local_fire_department,
                              _hasGas ?? currentFilters.hasGas ?? false,
                              (value) => setState(() => _hasGas = value), // Sky Blue
                            ),
                            _buildFilterChip(
                              'Water',
                              Icons.water_drop,
                              _hasWater ?? currentFilters.hasWater ?? false,
                              (value) => setState(() => _hasWater = value),
                            ),
                            _buildFilterChip(
                              'Electricity',
                              Icons.electric_bolt,
                              _hasElectricity ?? currentFilters.hasElectricity ?? false,
                              (value) => setState(() => _hasElectricity = value),
                            ),
                            _buildFilterChip(
                              'Available Only',
                              Icons.check_circle,
                              _isAvailable ?? currentFilters.isAvailable ?? false,
                              (value) => setState(() => _isAvailable = value),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // Action Buttons
                  Container(
                    margin: const EdgeInsets.only(top: 24),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white24),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text(
                              'Reset',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child:   ElevatedButton(
                            onPressed: () {
                              final houseBloc = BlocProvider.of<HouseBloc>(context);
                              houseBloc.add(UpdateFilters(
                                category: _selectedCategory,
                                minPrice: _minPrice,
                                maxPrice: _maxPrice,
                                hasGas: _hasGas ?? false,
                                hasWater: _hasWater ?? false,
                                hasElectricity: _hasElectricity ?? false,
                                isAvailable: _isAvailable ?? false,
                              ));
                              Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00BFFF),
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 2,
                            ),
                            child: const Text(
                              'Apply Filters',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

Widget _buildFilterChip(String label, IconData icon, bool value, ValueChanged<bool> onChanged) {
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          color: value ? Colors.white : Colors.white60,
          fontSize: 13,
        ),
      ),
      avatar: Icon(icon, size: 18, color: value ? Color(0xFF00BFFF) : Colors.white60),
      selected: value, // Sky Blue
      onSelected: onChanged,
      selectedColor: const Color(0xFF00BFFF).withValues(alpha: 0.2),
      checkmarkColor: Colors.white,
      labelPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: const EdgeInsets.all(4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }
}