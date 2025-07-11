import 'package:flutter/material.dart';

class UpgradeFullSheet extends StatefulWidget {
  const UpgradeFullSheet({super.key});

  @override
  State<UpgradeFullSheet> createState() => _UpgradeFullSheetState();
}

class _UpgradeFullSheetState extends State<UpgradeFullSheet> {
  String selectedPlan = '1 Month';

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
                child: Text(
                  "Upgrade to Premium",
                  style: TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              //  Benefits of Premium
              const Text(
                "Why Go Premium?",
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 12),
              _benefit("✔ Unlimited Goal Creation"),
              _benefit("✔ In-depth Progress Analytics"),
              _benefit("✔ No Ads, No Distractions"),
              _benefit("✔ Priority Customer Support"),
              const SizedBox(height: 30),

              //  Choose Plan Title
              const Text(
                "Choose a Plan:",
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 15),

              //  Plans
              _buildPlanOption("1 Month", "₹199"),
              _buildPlanOption("6 Months", "₹499"),
              _buildPlanOption("1 Year", "₹899"),
              const SizedBox(height: 30),

              //  Upgrade Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amberAccent,
                  foregroundColor: Colors.black,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Upgraded to Premium – $selectedPlan"),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                child: Text("Upgrade for ${_getPrice(selectedPlan)}"),
              ),
              const SizedBox(height: 15),

              //  Cancel Button
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Not now",
                      style: TextStyle(color: Colors.white60)),
                ),
              )
            ],
          ),
        );
      },
    );
  }

  //  Benefit Widget
  Widget _benefit(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white70, fontSize: 16),
      ),
    );
  }

  //  Plan Option Widget
  Widget _buildPlanOption(String title, String price) {
    bool isSelected = selectedPlan == title;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedPlan = title;
        });
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.amber.withOpacity(0.2) : Colors.white12,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: isSelected ? Colors.amber : Colors.transparent, width: 2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: const TextStyle(color: Colors.white, fontSize: 16)),
            Text(price,
                style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  String _getPrice(String plan) {
    switch (plan) {
      case "1 Month":
        return "₹199";
      case "6 Months":
        return "₹499";
      case "1 Year":
        return "₹899";
      default:
        return "";
    }
  }
}
