/// Represents a single, purchasable subscription plan in the app.
///
/// Using a `const` constructor allows for compile-time constant creation,
/// which is efficient for data that does not change.
class PremiumPlan {
  /// A unique identifier for the plan, used internally and potentially
  /// with payment services (e.g., '1_month_plan').
  final String id;

  /// The user-facing name of the plan (e.g., '1 Month').
  final String title;

  /// The user-facing price of the plan as a formatted string (e.g., '₹199').
  final String price;

  /// The duration of the plan in days, used to calculate the subscription's
  /// end date after a successful purchase.
  final int durationInDays;

  /// Creates a constant instance of a premium plan.
  /// All fields are required to ensure data integrity.
  const PremiumPlan({
    required this.id,
    required this.title,
    required this.price,
    required this.durationInDays,
  });
}