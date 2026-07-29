import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/theme/colors.dart';
import '../../ui/widgets/bulletin_board.dart';
import '../../ui/widgets/dashboard_card.dart';
import '../../services/inventory_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final InventoryService _inventoryService = InventoryService();

  List<Map<String, dynamic>> _lowStockItems = [];
  bool _isLoading = true;

  final int _lowStockThreshold = 5;

  @override
  void initState() {
    super.initState();
    _fetchLowStockData();
  }

  Future<void> _fetchLowStockData() async {
    final allItems = await _inventoryService.getAggregatedInventory();

    final lowStock = allItems.where((item) {
      final qtyRaw = item['Quantity'];
      final int qty = qtyRaw is int
          ? qtyRaw
          : int.tryParse(qtyRaw?.toString() ?? '0') ?? 0;

      return qty <= _lowStockThreshold;
    }).toList();

    if (mounted) {
      setState(() {
        _lowStockItems = lowStock;
        _isLoading = false;
      });
    }
  }

  void _showLowStockPopup() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Low Stock Items",
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              _lowStockItems.isEmpty
                  ? Text(
                "All stock levels are good!",
                style: GoogleFonts.outfit(fontSize: 16),
              )
                  : Expanded(
                child: ListView.separated(
                  itemCount: _lowStockItems.length,
                  separatorBuilder: (context, index) => const Divider(),
                  itemBuilder: (context, index) {
                    final item = _lowStockItems[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        item['Item'] ?? 'Unknown Item',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                      ),
                      trailing: Text(
                        "${item['Quantity']} Left",
                        style: GoogleFonts.outfit(
                          color: AppColors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Image.asset(
                "assets/images/TGFLogo.png",
                height: 70,
              ),
              const SizedBox(height: 10),

              const Expanded(
                child: BulletinBoard(),
              ),

              const SizedBox(height: 18),

              Center(
                child: _isLoading
                    ? const CircularProgressIndicator(color: AppColors.red)
                    : DashboardCard(
                  width: 150,
                  height: 130,
                  title: "Low Stock",
                  value: _lowStockItems.length.toString(),
                  valueColor: _lowStockItems.isNotEmpty ? AppColors.red : Colors.green,
                  onTap: _showLowStockPopup,
                ),
              ),
              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }
}