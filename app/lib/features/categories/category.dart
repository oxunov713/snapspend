import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.color,
    required this.icon,
    required this.isDefault,
  });

  final String id;
  final String name;
  final String color; // "#2F5BEA"
  final String icon; // a key from [categoryIcons]
  final bool isDefault;

  Color get colorValue => parseHexColor(color);

  /// Default categories come from the server in English; show them in the app's language.
  String label(AppLocalizations l10n) {
    if (!isDefault) return name;
    return switch (name) {
      'Groceries' => l10n.catGroceries,
      'Food' => l10n.catFood,
      'Transport' => l10n.catTransport,
      'Bills' => l10n.catBills,
      'Shopping' => l10n.catShopping,
      'Health' => l10n.catHealth,
      'Fun' => l10n.catFun,
      'Other' => l10n.catOther,
      _ => name,
    };
  }

  IconData get iconData => categoryIcons[icon] ?? Icons.sell_outlined;

  factory Category.fromMap(Map map) => Category(
        id: map['id'] as String,
        name: map['name'] as String,
        color: map['color'] as String? ?? '#7C8CA8',
        icon: map['icon'] as String? ?? 'tag',
        isDefault: map['is_default'] as bool? ?? false,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'color': color,
        'icon': icon,
        'is_default': isDefault,
      };
}

const categoryIcons = <String, IconData>{
  'cart': Icons.shopping_cart_outlined,
  'utensils': Icons.restaurant_outlined,
  'car': Icons.directions_car_outlined,
  'receipt': Icons.receipt_long_outlined,
  'bag': Icons.shopping_bag_outlined,
  'heart': Icons.favorite_outline,
  'sparkles': Icons.auto_awesome_outlined,
  'tag': Icons.sell_outlined,
  'coffee': Icons.local_cafe_outlined,
  'home': Icons.home_outlined,
  'gift': Icons.card_giftcard_outlined,
  'book': Icons.menu_book_outlined,
};

/// Colors offered when the user creates a category.
const categoryPalette = ['#4F7BFF', '#F2A541', '#9FB6FF', '#F7D29A', '#7C8CA8', '#6FA3A0', '#C49AE0', '#E07A5F'];

Color parseHexColor(String hex) {
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16) ?? 0x7C8CA8;
  return Color(0xFF000000 | value);
}

/// A light tint of a category color for icon backgrounds.
Color tint(Color c) => Color.lerp(c, Colors.white, 0.82)!;
