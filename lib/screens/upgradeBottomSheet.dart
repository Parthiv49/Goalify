import 'package:flutter/material.dart';
import 'package:goalify/models/premium_plan.dart'; // Import the new model
import 'package:goalify/providers/user_provider.dart';
import 'package:goalify/services/firebase_service.dart';
import 'package:provider/provider.dart';

class UpgradeFullSheet extends StatefulWidget {
  const UpgradeFullSheet({super.key});

  @override
  State<UpgradeFullSheet> createState() => _UpgradeFullSheetState();
}

class _UpgradeFullSheetState extends State<UpgradeFullSheet> {
  // A list of available plans using our new model.
  final List<PremiumPlan> _plans = const [
    PremiumPlan(id: '1_month', title: '1 Month', price: '₹199', durationInDays: 30),
    PremiumPlan(id: '6_months', title: '6 Months', price: '₹499', durationInDays: 180),
    PremiumPlan(id: '1_year', title: '1 Year', price: '₹899', durationInDays: 365),
  ];

  // The currently selected plan, initialized to the first in the list.
  late PremiumPlan _selectedPlan;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _selectedPlan = _plans.first;
  }

  /// Handles the purchase logic.
  Future<void> _handlePurchase() async {
    setState(() => _isProcessing = true);

    try {
      // Simulate network delay for a payment process.
      await Future.delayed(const Duration(seconds: 2));

      // Delegate the database update to the service.
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      await userProvider.upgradeToPremium(_selectedPlan);

      if (mounted) {
        Navigator.pop(context); // Close the bottom sheet on success.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Success! You are now a Premium member."),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("An error occurred: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.95,
      maxChildSize: 1.0,
      minChildSize: 0.5,
      builder: (context, scrollController) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          decoration: const BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ListView(
            controller: scrollController,
            children: [
              const Center(
                child: Text("Upgrade to Premium", style: TextStyle(color: Colors.amberAccent, fontSize: 24, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 20),
              const Text("Why Go Premium?", style: TextStyle(color: Colors.white, fontSize: 18)),
              const SizedBox(height: 12),
              _benefit("✔ Unlimited Goal Creation"),
              _benefit("✔ In-depth Progress Analytics"),
              _benefit("✔ No Ads, No Distractions"),
              _benefit("✔ Priority Customer Support"),
              const SizedBox(height: 30),
              const Text("Choose a Plan:", style: TextStyle(color: Colors.white, fontSize: 18)),
              const SizedBox(height: 15),

              // Build plan options dynamically from the list.
              ..._plans.map((plan) => _buildPlanOption(plan)),

              const SizedBox(height: 30),

              // Show a loading indicator or the upgrade button.
              _isProcessing
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amberAccent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _handlePurchase,
                      child: Text("Upgrade for ${_selectedPlan.price}"),
                    ),
              const SizedBox(height: 15),

              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Not now", style: TextStyle(color: Colors.white60)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _benefit(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 16)),
    );
  }

  // Updated widget to use the PremiumPlan model.
  Widget _buildPlanOption(PremiumPlan plan) {
    bool isSelected = _selectedPlan.id == plan.id;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPlan = plan;
        });
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.amber.withOpacity(0.2) : Colors.white12,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSelected ? Colors.amber : Colors.transparent, width: 2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(plan.title, style: const TextStyle(color: Colors.white, fontSize: 16)),
            Text(plan.price, style: const TextStyle(color: Colors.amberAccent, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
