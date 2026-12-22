import 'package:flutter/material.dart';

import 'category_color.dart';

const categoryIcons = <String, IconData>{
  'restaurant': Icons.restaurant_rounded,
  'local_activity': Icons.local_activity_rounded,
  'shopping_bag': Icons.shopping_bag_rounded,
  'shopping_cart': Icons.shopping_cart_rounded,
  'directions_car': Icons.directions_car_rounded,
  'home': Icons.home_rounded,
  'receipt_long': Icons.receipt_long_rounded,
  'subscriptions': Icons.subscriptions_rounded,
  'medical_services': Icons.medical_services_rounded,
  'school': Icons.school_rounded,
  'content_cut': Icons.content_cut_rounded,
  'flight': Icons.flight_rounded,
  'pets': Icons.pets_rounded,
  'redeem': Icons.redeem_rounded,
  'percent': Icons.percent_rounded,
  'swap_horiz': Icons.swap_horiz_rounded,
  'credit_card': Icons.credit_card_rounded,
  'more_horiz': Icons.more_horiz_rounded,
  'payments': Icons.payments_rounded,
  'work': Icons.work_rounded,
  'savings': Icons.savings_rounded,
  'undo': Icons.undo_rounded,
  'add_circle': Icons.add_circle_rounded,
  'label': Icons.label_rounded,
};

class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    required this.icon,
    required this.hue,
    super.key,
    this.size = 40,
  });

  final String? icon;
  final int? hue;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = categoryBadgeColors(hue, Theme.of(context).brightness);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: BorderRadius.circular(size * 0.35),
          ),
          child: Center(
            child: Icon(
              categoryIcons[icon] ?? Icons.category_rounded,
              size: size * 0.5,
              color: colors.foreground,
            ),
          ),
        ),
      ),
    );
  }
}
