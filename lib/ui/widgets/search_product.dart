import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../services/inventory_service.dart';
import '../../utils/search_utils.dart';
import '../theme/colors.dart';

class SearchProduct extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final bool showRegisterOption;
  final ValueChanged<String>? onItemSelected;
  final ValueChanged<String>? onRegisterTapped;

  const SearchProduct({
    super.key,
    required this.controller,
    this.hintText = "Search product",
    this.showRegisterOption = false,
    this.onItemSelected,
    this.onRegisterTapped,
  });

  @override
  State<SearchProduct> createState() => _SearchProductState();
}

class _SearchProductState extends State<SearchProduct> {
  final InventoryService _apiService = InventoryService();
  final SearchController _searchController = SearchController();

  List<String> _defaultProducts = [];
  bool _isLoadingDefault = true;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.controller.text;
    _preloadDefaultProducts(); // Preload items for empty search
  }

  Future<void> _preloadDefaultProducts() async {
    final products = await _apiService.fetchItemNames('');
    if (mounted) {
      setState(() {
        _defaultProducts = products;
        _isLoadingDefault = false;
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
    return SearchAnchor(
      searchController: _searchController,
      viewBackgroundColor: AppColors.background,
      builder: (BuildContext context, SearchController controller) {
        return TextFormField(
          controller: widget.controller,
          readOnly: true,
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: GoogleFonts.outfit(
              color: Colors.grey.shade400,
              fontSize: 18,
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: Colors.grey.shade700,
              size: 28,
            ),
            suffixIcon: widget.controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, color: Colors.grey),
                    onPressed: () {
                      widget.controller.clear();
                      _searchController.clear();
                      if (widget.onItemSelected != null) {
                        widget.onItemSelected!('');
                      }
                    },
                  )
                : null,
          ),
          onTap: () => controller.openView(),
        );
      },
      suggestionsBuilder:
          (BuildContext context, SearchController controller) async {
            final String rawQuery = controller.text.trim();

            // Show preloaded items
            if (rawQuery.isEmpty) {
              if (_isLoadingDefault) {
                return const [
                  Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ];
              }

              List<Widget> suggestions = [];

              for (var productName in _defaultProducts.take(15)) {
                suggestions.add(
                  ListTile(
                    leading: const Icon(
                      Icons.inventory_2_outlined,
                      color: Color(0xFF0F172A),
                    ),
                    title: Text(
                      productName,
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        color: const Color(0xFF0F172A),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onTap: () {
                      controller.closeView(productName);
                      widget.controller.text = productName;
                      if (widget.onItemSelected != null) {
                        widget.onItemSelected!(productName);
                      }
                    },
                  ),
                );
              }

              if (widget.showRegisterOption) {
                if (suggestions.isNotEmpty) {
                  suggestions.add(const Divider(height: 16));
                }
                suggestions.add(_buildRegisterTile(controller, ''));
              }

              return suggestions;
            }

            // Live query for typing
            final queryTokens = rawQuery
                .toLowerCase()
                .split(whitespaceRegex)
                .where((t) => t.isNotEmpty)
                .toList();

            final List<String> rawProducts = await _apiService.fetchItemNames(
              rawQuery,
            );

            final List<MapEntry<String, int>> scoredProducts = rawProducts
                .map(
                  (p) => MapEntry(
                    p,
                    calculateRelevanceScore(p, queryTokens, rawQuery),
                  ),
                )
                .where((entry) => entry.value > 0)
                .toList();

            scoredProducts.sort((a, b) => b.value.compareTo(a.value));

            List<Widget> suggestions = [];

            for (var entry in scoredProducts) {
              final productName = entry.key;
              suggestions.add(
                ListTile(
                  leading: const Icon(
                    Icons.inventory_2_outlined,
                    color: Color(0xFF0F172A),
                  ),
                  title: Text(
                    productName,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      color: const Color(0xFF0F172A),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onTap: () {
                    controller.closeView(productName);
                    widget.controller.text = productName;
                    if (widget.onItemSelected != null) {
                      widget.onItemSelected!(productName);
                    }
                  },
                ),
              );
            }

            if (widget.showRegisterOption) {
              if (suggestions.isNotEmpty) {
                suggestions.add(const Divider(height: 16));
              }
              suggestions.add(_buildRegisterTile(controller, rawQuery));
            }

            return suggestions;
          },
    );
  }

  Widget _buildRegisterTile(SearchController controller, String query) {
    return ListTile(
      leading: const Icon(
        Icons.add_circle_outline,
        color: AppColors.greenButton,
      ),
      title: Text(
        query.isEmpty ? 'Register New' : 'Register "$query"',
        style: GoogleFonts.outfit(
          color: AppColors.greenButton,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      onTap: () {
        controller.closeView('');
        if (widget.onRegisterTapped != null) {
          widget.onRegisterTapped!(query);
        } else {
          widget.controller.text = query;
        }
      },
    );
  }
}
