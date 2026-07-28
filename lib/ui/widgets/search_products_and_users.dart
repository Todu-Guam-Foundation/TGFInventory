import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../services/inventory_service.dart';
import '../../utils/search_utils.dart';
import '../theme/colors.dart';

class SearchProductsAndUsers extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final bool showRegisterOption;
  final ValueChanged<String>? onItemSelected;
  final ValueChanged<String>? onRegisterTapped;

  const SearchProductsAndUsers({
    super.key,
    required this.controller,
    this.hintText = "Search by product or person",
    this.showRegisterOption = false,
    this.onItemSelected,
    this.onRegisterTapped,
  });

  @override
  State<SearchProductsAndUsers> createState() => _SearchProductsAndUsersState();
}

class _SearchProductsAndUsersState extends State<SearchProductsAndUsers> {
  final InventoryService _apiService = InventoryService();
  final SearchController _searchController = SearchController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.controller.text;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: SearchAnchor(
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
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
        suggestionsBuilder: (BuildContext context, SearchController controller) async {
          final String rawQuery = controller.text.trim();
          final queryTokens = rawQuery
              .toLowerCase()
              .split(whitespaceRegex)
              .where((t) => t.isNotEmpty)
              .toList();

          final results = await Future.wait([
            _apiService.fetchItemNames(rawQuery),
            _apiService.fetchUserNames(rawQuery),
          ]);

          final List<String> rawProducts = results[0];
          final List<String> rawUsers = results[1];

          // Process Products
          List<MapEntry<String, int>> scoredProducts;
          if (rawQuery.isEmpty) {
            scoredProducts = rawProducts.map((p) => MapEntry(p, 0)).take(10).toList();
          } else {
            scoredProducts = rawProducts
                .map((p) => MapEntry(p, calculateRelevanceScore(p, queryTokens, rawQuery)))
                .where((entry) => entry.value > 0)
                .toList();
            scoredProducts.sort((a, b) => b.value.compareTo(a.value));
          }

          // Process Users
          List<MapEntry<String, int>> scoredUsers;
          if (rawQuery.isEmpty) {
            scoredUsers = rawUsers.map((u) => MapEntry(u, 0)).take(10).toList();
          } else {
            scoredUsers = rawUsers
                .map((u) => MapEntry(u, calculateRelevanceScore(u, queryTokens, rawQuery)))
                .where((entry) => entry.value > 0)
                .toList();
            scoredUsers.sort((a, b) => b.value.compareTo(a.value));
          }

          List<Widget> suggestions = [];

          if (scoredProducts.isNotEmpty) {
            suggestions.add(
              Padding(
                padding: const EdgeInsets.only(left: 16, top: 12, bottom: 4),
                child: Text(
                  "PRODUCTS",
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
            );

            for (var entry in scoredProducts) {
              final productName = entry.key;
              suggestions.add(
                ListTile(
                  leading: const Icon(Icons.inventory_2_outlined, color: Color(0xFF0F172A)),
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
          }

          if (scoredUsers.isNotEmpty) {
            if (suggestions.isNotEmpty) {
              suggestions.add(const Divider(height: 16));
            }

            suggestions.add(
              Padding(
                padding: const EdgeInsets.only(left: 16, top: 8, bottom: 4),
                child: Text(
                  "PEOPLE",
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
            );

            for (var entry in scoredUsers) {
              final userName = entry.key;
              suggestions.add(
                ListTile(
                  leading: const Icon(Icons.person_outline, color: Color(0xFF0F172A)),
                  title: Text(
                    userName,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      color: const Color(0xFF0F172A),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onTap: () {
                    controller.closeView(userName);
                    widget.controller.text = userName;
                    if (widget.onItemSelected != null) {
                      widget.onItemSelected!(userName);
                    }
                  },
                ),
              );
            }
          }

          if (widget.showRegisterOption) {
            if (suggestions.isNotEmpty) {
              suggestions.add(const Divider(height: 16));
            }

            suggestions.add(
              ListTile(
                leading: const Icon(Icons.add_circle_outline, color: AppColors.greenButton),
                title: Text(
                  rawQuery.isEmpty ? 'Register New' : 'Register "$rawQuery"',
                  style: GoogleFonts.outfit(
                    color: AppColors.greenButton,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                onTap: () {
                  controller.closeView('');
                  if (widget.onRegisterTapped != null) {
                    widget.onRegisterTapped!(rawQuery);
                  } else {
                    widget.controller.text = rawQuery;
                  }
                },
              ),
            );
          }
          return suggestions;
        },
      ),
    );
  }
}