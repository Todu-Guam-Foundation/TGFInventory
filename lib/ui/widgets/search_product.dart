import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/inventory_service.dart';
import '../theme/colors.dart';

class SearchProduct extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final bool showRegisterOption;
  final bool hasBorder;
  final bool enableUserSearch;
  final ValueChanged<String>? onItemSelected;
  final ValueChanged<String>? onRegisterNewItem;
  final FormFieldValidator<String>? validator;

  const SearchProduct({
    super.key,
    required this.controller,
    this.hintText = "Search product",
    this.showRegisterOption = false,
    this.hasBorder = true,
    this.enableUserSearch = false,
    this.onItemSelected,
    this.onRegisterNewItem,
    this.validator,
  });

  @override
  State<SearchProduct> createState() => _SearchProductState();
}

class _SearchProductState extends State<SearchProduct> {
  final InventoryService _apiService = InventoryService();
  final SearchController _searchController = SearchController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.controller.text;
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final text = _searchController.text;
    if (widget.controller.text != text) {
      widget.controller.text = text;
      if (widget.onItemSelected != null) {
        widget.onItemSelected!(text);
      }
    }
  }

  int _calculateRelevanceScore(String item, List<String> queryTokens, String rawQuery) {
    final lowerItem = item.toLowerCase();
    int score = 0;

    if (lowerItem == rawQuery) score += 1000;
    if (lowerItem.startsWith(rawQuery)) score += 500;

    final itemWords = lowerItem.split(RegExp(r'\s+'));

    for (String token in queryTokens) {
      if (token.isEmpty) continue;
      for (String word in itemWords) {
        if (word == token) {
          score += 100;
        } else if (word.startsWith(token)) {
          score += 50;
        } else if (word.contains(token)) {
          score += 10;
        }
      }
    }
    return score;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: widget.hasBorder
          ? BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppColors.border, width: 1.5),
            )
          : const BoxDecoration(color: Colors.transparent),
      child: SearchAnchor(
        searchController: _searchController,
        viewBackgroundColor: AppColors.background,
        builder: (BuildContext context, SearchController controller) {
          return TextFormField(
            controller: widget.controller,
            readOnly: true, // Necessary to prevent prevailing search
            validator: widget.validator,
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
                  setState(() {
                    widget.controller.clear();
                    _searchController.clear();
                  });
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
          final List<String> queryTokens =
          rawQuery.toLowerCase().split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

          final List<String> rawProducts = await _apiService.fetchItemNames(rawQuery);
          final List<String> rawUsers = widget.enableUserSearch
              ? await _apiService.fetchUserNames(rawQuery) : [];

          // Rank products by relevance
          final List<MapEntry<String, int>> scoredProducts = rawProducts
              .map((p) => MapEntry(p, _calculateRelevanceScore(p, queryTokens, rawQuery)))
              .toList();
          scoredProducts.sort((a, b) => b.value.compareTo(a.value));

          // Rank users by relevance
          final List<MapEntry<String, int>> scoredUsers = rawUsers
              .map((u) => MapEntry(u, _calculateRelevanceScore(u, queryTokens, rawQuery)))
              .toList();
          scoredUsers.sort((a, b) => b.value.compareTo(a.value));

          final topProductScore = scoredProducts.isNotEmpty ? scoredProducts.first.value : -1;
          final topUserScore = scoredUsers.isNotEmpty ? scoredUsers.first.value : -1;

          List<Widget> suggestions = [];

          void buildProductSection() {
            if (scoredProducts.isEmpty) return;

            if (widget.enableUserSearch) {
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
            }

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

          void buildUserSection() {
            if (!widget.enableUserSearch || scoredUsers.isEmpty) return;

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

          // Sort rankings by relevance to user or product
          if (topUserScore > topProductScore) {
            buildUserSection();
            buildProductSection();
          } else {
            buildProductSection();
            buildUserSection();
          }

          final productNamesOnly = scoredProducts.map((e) => e.key).toList();
          final userNamesOnly = scoredUsers.map((e) => e.key).toList();

          if (rawQuery.isNotEmpty &&
              !productNamesOnly.contains(rawQuery) &&
              !userNamesOnly.contains(rawQuery)) {
            if (suggestions.isNotEmpty) {
              suggestions.add(const Divider(height: 16));
            }

            suggestions.add(
              ListTile(
                leading: Icon(
                  widget.showRegisterOption ? Icons.add_circle_outline : Icons.search,
                  color: AppColors.greenButton,
                ),
                title: Text(
                  widget.showRegisterOption ? 'Register "$rawQuery"' : 'Search "$rawQuery"',
                  style: GoogleFonts.outfit(
                    color: AppColors.greenButton,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                onTap: () {
                  controller.closeView(rawQuery);
                  widget.controller.text = rawQuery;
                  if (widget.onItemSelected != null) {
                    widget.onItemSelected!(rawQuery);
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