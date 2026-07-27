import 'package:flutter/material.dart';

import '../../ui/theme/colors.dart';
import '../../ui/widgets/bulletin_board.dart';
import '../../ui/widgets/dashboard_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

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

              // Widget for bulletin board
              const Expanded(
                child: BulletinBoard(),
              ),

              const SizedBox(height: 18),

              // Widget for dashboard card
              Center(
                child: DashboardCard(
                  width: 150,
                  height: 130,
                  title: "Low Stock!",
                  value: "4",
                  valueColor: AppColors.red,
                  onTap: () {
                    // TODO: Make it count how many low stock in products
                    // pressing it shows all the low stock products
                  },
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