import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:stay_nest/theme/app_theme.dart';
import '../services/app_config.dart';
import '../models/house.dart';
import '../components/brand_logo.dart';
import 'property_details_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<House> _searchResults = [];
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _searchHouses(String query) async {
    if (query.isEmpty) {
      if (mounted) setState(() => _searchResults = []);
      return;
    }

    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/houses/?search=$query'),
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        final List<dynamic> data = decoded is Map && decoded.containsKey('results') ? decoded['results'] : (decoded as List<dynamic>);
        if (!mounted) return;
        setState(() {
          _searchResults = data.map((json) => House.fromJson(json)).toList();
          _isLoading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'Search failed';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        title: const BrandLogo(fontSize: 18, iconSize: 22),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: TextField(
              controller: _searchController,
              onChanged: _searchHouses,
              style: AppTheme.textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: 'Search by county, category, or address...',
                hintStyle: AppTheme.textTheme.bodySmall,
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppTheme.surfaceOverlay.withAlpha(102),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(child: Text(_errorMessage!, style: const TextStyle(color: Colors.redAccent)))
                    : _searchResults.isEmpty
                        ? Center(child: Text(_searchController.text.isEmpty ? 'Enter search terms' : 'No results found', style: const TextStyle(color: Colors.white60)))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _searchResults.length,
                            itemBuilder: (context, index) {
                              final house = _searchResults[index];
                              return _buildSearchResultCard(house);
                            },
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResultCard(House house) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 8, offset: const Offset(0, 4)),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 80,
            height: 80,
            child: house.imageUrls.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: house.imageUrls.first,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(color: Colors.white10),
                    errorWidget: (context, url, error) => const Icon(Icons.home, color: Colors.white24, size: 30),
                  )
                : Container(
                    color: Colors.white10,
                    child: const Icon(Icons.home, color: Colors.white24, size: 30),
                  ),
          ),
        ),
        title: Text(
          house.name.isNotEmpty ? house.name : house.category,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.location_on, size: 12, color: Colors.white54),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    house.address,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'KES ${house.price.toStringAsFixed(0)}/month',
              style: const TextStyle(color: Color(0xFF00BFFF), fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: house.isAvailable ? Colors.greenAccent.withValues(alpha: 0.15) : Colors.redAccent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            house.isAvailable ? 'Available' : 'Full',
            style: TextStyle(
              color: house.isAvailable ? Colors.greenAccent : Colors.redAccent,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => PropertyDetailsScreen(houseId: house.id)),
          );
        },
      ),
    );
  }
}