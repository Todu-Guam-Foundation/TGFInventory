import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tgfinventory/UI/widgets/custom_refresh.dart';
import 'package:tgfinventory/UI/widgets/search_product.dart';

import '../../services/inventory_service.dart';
import '../../ui/theme/colors.dart';
import '../../utils/scroll_momentum.dart';

// TODO: Deleting logs from history and when it does it should make a new
// TODO: history entry called deleted product: item name, needs reindexing

// History cards for each item
class History {
  final int index;
  final String logId;
  final String name;
  final int amount;
  final bool add;
  final String user;
  final String note;

  const History({
    required this.index,
    required this.logId,
    required this.name,
    required this.amount,
    required this.add,
    required this.user,
    required this.note,
  });

  // Builds log from parsing individual lines from AppSheet transaction logs
  factory History.fromJson(Map<String, dynamic> json) {
    final rawQty = json['Quantity'];
    final int parsedQty = rawQty is int ? rawQty : int.tryParse(rawQty.toString()) ?? 0;

    final rawIndex = json['Index'];
    final int parsedIndex = rawIndex is int ? rawIndex : int.tryParse(rawIndex.toString()) ?? 0;

    return History(
      index: parsedIndex,
      logId: json['LogID']?.toString() ?? '',
      name: json['Item'] ?? json['name'] ?? 'Unknown Product',
      amount: parsedQty.abs(),
      add: parsedQty >= 0,
      user: json['User'] ?? 'Unknown User',
      note: json['Comment'] ?? json['note'] ?? '',
    );
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _historySearchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final InventoryService _apiService = InventoryService();

  List<History> _allHistory = [];
  List<History> _filteredHistory = [];

  bool _isLoadingInitial = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int? _lastIndex;
  String? _errorMessage;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadInitialHistory();
    _scrollController.addListener(_onScroll);
    _historySearchController.addListener(_onSearchQueryChanged);
  }

  @override
  void dispose() {
    _historySearchController.removeListener(_onSearchQueryChanged);
    _historySearchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // If using search bar, take from whole database instead of batch
  void _onSearchQueryChanged() async {
    final query = _historySearchController.text.trim();

    if (query.isNotEmpty && _hasMore && !_isLoadingMore) {
      setState(() => _isLoadingMore = true);
      try {
        final allRaw = await _apiService.readAllLogs();
        final allParsed = allRaw.map((json) => History.fromJson(json)).toList();

        if (!mounted) return;
        setState(() {
          _allHistory = allParsed;
          _hasMore = false;
          _isLoadingMore = false;
        });
      } catch (e) {
        if (mounted) setState(() => _isLoadingMore = false);
      }
    }

    _filterHistoryLogs(query);
  }

  // If scrolling past 200px, load batches from database
  void _onScroll() {
    final isSearching = _historySearchController.text.trim().isNotEmpty;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore &&
        !isSearching) {
      _loadMoreHistory();
    }
  }

  Future<void> _loadInitialHistory() async {
    if (!mounted) return;

    setState(() {
      _isLoadingInitial = true;
      _errorMessage = null;
      _hasMore = true;
      _lastIndex = null;
    });

    try {
      final rawLogs = await _apiService.fetchLogsBatch(lastIndex: null, limit: 20);
      final parsedLogs = rawLogs.map((json) => History.fromJson(json)).toList();

      if (!mounted) return;
      setState(() {
        _allHistory = parsedLogs;
        _isLoadingInitial = false;

        if (parsedLogs.isNotEmpty) {
          _lastIndex = parsedLogs.last.index;
        }
        if (parsedLogs.length < 20) {
          _hasMore = false;
        }
      });

      _filterHistoryLogs(_historySearchController.text);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingInitial = false;
        _errorMessage = 'Error loading history logs.\nSwipe down to retry.';
      });
    }
  }

  Future<void> _loadMoreHistory() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);

    try {
      final rawLogs = await _apiService.fetchLogsBatch(lastIndex: _lastIndex, limit: 20);
      final newLogs = rawLogs.map((json) => History.fromJson(json)).toList();

      if (!mounted) return;
      setState(() {
        _isLoadingMore = false;
        if (newLogs.isEmpty) {
          _hasMore = false;
        } else {
          _allHistory.addAll(newLogs);
          _lastIndex = newLogs.last.index;
          if (newLogs.length < 20) {
            _hasMore = false;
          }
        }
      });

      _filterHistoryLogs(_historySearchController.text);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
    }
  }

  void _filterHistoryLogs(String query) {
    final rawQuery = query.trim().toLowerCase();
    final tokens = rawQuery.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

    if (!mounted) return;

    if (rawQuery.isEmpty) {
      setState(() {
        _filteredHistory = List.from(_allHistory);
      });
      return;
    }

    setState(() {
      _filteredHistory = _allHistory.where((history) {
        final itemName = history.name.toLowerCase();
        final userName = history.user.toLowerCase();
        final note = history.note.toLowerCase();

        final combinedFields = "$itemName $userName $note";
        return tokens.every((token) => combinedFields.contains(token));
      }).toList();
    });
  }

  Future<void> _handleHistoryRefresh() async {
    await _loadInitialHistory();
  }

  void _showHistoryDetails(BuildContext context, History history) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: Text(history.name,
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Text(
          "${history.add ? 'Added' : 'Removed'} ${history.amount} Units\n\n"
              "Operator: ${history.user}\n\n"
              "Note: ${history.note.isEmpty ? 'No description' : history.note}",
          style: GoogleFonts.outfit(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Close",
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w600,
                fontSize: 16,
                color: AppColors.red,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for persistent tabs
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              // Title
              Center(
                child: Text(
                  "History",
                  style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Search bar
              SearchProduct(
                controller: _historySearchController,
                hintText: "Search by product/person",
                showRegisterOption: false,
                enableUserSearch: true,
                onItemSelected: (selectedQuery) {
                  _filterHistoryLogs(selectedQuery);
                },
              ),

              const SizedBox(height: 24),

              // Headings
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "History",
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: AppColors.greyText,
                      ),
                    ),
                    Text(
                      "QTY",
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: AppColors.greyText,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // List View
              Expanded(
                child: CustomPullToRefresh(
                  onRefresh: _handleHistoryRefresh,
                  child: _buildHistoryList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryList() {
    if (_isLoadingInitial) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return ListView(
        physics: const CustomScrollMomentum(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          Center(
            child: Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(color: Colors.grey),
            ),
          ),
        ],
      );
    }

    if (_filteredHistory.isEmpty) {
      return ListView(
        physics: const CustomScrollMomentum(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          Center(
            child: Text(
              _historySearchController.text.isNotEmpty
                  ? 'No matching logs found.'
                  : 'No historical logs registered yet.',
              style: GoogleFonts.outfit(color: Colors.grey),
            ),
          ),
        ],
      );
    }

    final isSearching = _historySearchController.text.trim().isNotEmpty;

    return ListView.separated(
      controller: _scrollController,
      physics: const CustomScrollMomentum(),
      itemCount: _filteredHistory.length + (_isLoadingMore && !isSearching ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == _filteredHistory.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16.0),
            child: Center(
              child: CircularProgressIndicator(
                color: AppColors.greenButton,
                strokeWidth: 2.5,
              ),
            ),
          );
        }

        return _buildHistoryCard(context, _filteredHistory[index]);
      },
    );
  }

  Widget _buildHistoryCard(BuildContext context, History history) {
    final Color addColor = history.add ? Colors.green.shade600 : Colors.red.shade600;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.border,
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.only(left: 12, right: 16, top: 16, bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              history.add
                  ? Icon(Icons.add_circle_outline_sharp, color: addColor, size: 40)
                  : Icon(Icons.remove_circle_outline_sharp, color: addColor, size: 32)
            ],
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => _showHistoryDetails(context, history),
                  child: Text(
                    history.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
                Text(
                  history.user,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade500,
                  ),
                ),
                if (history.note.isNotEmpty)
                  Text(
                    history.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade500,
                    ),
                  ),
              ],
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "${history.amount}",
                style: GoogleFonts.outfit(
                  fontSize: 38,
                  fontWeight: FontWeight.bold,
                  height: 1.0,
                  color: addColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "Units",
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}