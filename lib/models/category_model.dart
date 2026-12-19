import 'package:flutter/material.dart';

class CategoryModel {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final bool isCustom;
  final String? parentId; // null = catégorie racine, non-null = sous-catégorie

  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.isCustom = false,
    this.parentId,
  });

  bool get isSubcategory => parentId != null;

  static List<CategoryModel> defaultCategories = [
    const CategoryModel(
      id: 'alimentation',
      name: 'Alimentation',
      icon: Icons.restaurant,
      color: Color(0xFFFF6B6B),
    ),
    const CategoryModel(
      id: 'transport',
      name: 'Transport',
      icon: Icons.directions_bus,
      color: Color(0xFF4ECDC4),
    ),
    const CategoryModel(
      id: 'loyer',
      name: 'Loyer',
      icon: Icons.home,
      color: Color(0xFF45B7D1),
    ),
    const CategoryModel(
      id: 'loisirs',
      name: 'Loisirs',
      icon: Icons.sports_esports,
      color: Color(0xFFFFA07A),
    ),
    const CategoryModel(
      id: 'sante',
      name: 'Santé',
      icon: Icons.local_hospital,
      color: Color(0xFF98D8C8),
    ),
    const CategoryModel(
      id: 'education',
      name: 'Éducation',
      icon: Icons.school,
      color: Color(0xFF7C4DFF),
    ),
    const CategoryModel(
      id: 'telephone',
      name: 'Téléphone / Internet',
      icon: Icons.phone_android,
      color: Color(0xFFFFD93D),
    ),
    const CategoryModel(
      id: 'vetements',
      name: 'Vêtements',
      icon: Icons.checkroom,
      color: Color(0xFFE091AA),
    ),
    const CategoryModel(
      id: 'epargne',
      name: 'Épargne',
      icon: Icons.savings,
      color: Color(0xFF6BCB77),
    ),
    const CategoryModel(
      id: 'autres',
      name: 'Autres',
      icon: Icons.more_horiz,
      color: Color(0xFF95A5A6),
    ),
  ];

  /// Icônes disponibles pour les catégories personnalisées
  static const List<IconData> availableIcons = [
    Icons.shopping_cart,
    Icons.fastfood,
    Icons.local_cafe,
    Icons.sports_soccer,
    Icons.music_note,
    Icons.movie,
    Icons.pets,
    Icons.celebration,
    Icons.fitness_center,
    Icons.travel_explore,
    Icons.flight,
    Icons.directions_car,
    Icons.build,
    Icons.computer,
    Icons.camera_alt,
    Icons.videogame_asset,
    Icons.child_care,
    Icons.family_restroom,
    Icons.volunteer_activism,
    Icons.church,
    Icons.store,
    Icons.local_gas_station,
    Icons.water_drop,
    Icons.bolt,
    Icons.liquor,
    Icons.lunch_dining,
    Icons.local_pizza,
    Icons.emoji_food_beverage,
  ];

  /// Couleurs disponibles pour les catégories personnalisées
  static const List<Color> availableColors = [
    Color(0xFFFF6B6B),
    Color(0xFF4ECDC4),
    Color(0xFF45B7D1),
    Color(0xFFFFA07A),
    Color(0xFF98D8C8),
    Color(0xFF7C4DFF),
    Color(0xFFFFD93D),
    Color(0xFFE091AA),
    Color(0xFF6BCB77),
    Color(0xFF95A5A6),
    Color(0xFFFF8C42),
    Color(0xFF6A4C93),
    Color(0xFF1982C4),
    Color(0xFF8AC926),
    Color(0xFFFF595E),
    Color(0xFFFFCA3A),
    Color(0xFF6A994E),
    Color(0xFFBC4749),
    Color(0xFF3A86FF),
    Color(0xFFFF006E),
  ];

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'iconCode': icon.codePoint,
        'iconFontFamily': icon.fontFamily ?? 'MaterialIcons',
        'colorValue': color.toARGB32(),
        'isCustom': isCustom,
        'parentId': parentId,
      };

  /// Résout un codePoint vers une icône constante (requis pour le tree-shaking Flutter).
  static IconData iconFromCodePoint(int codePoint) {
    for (final icon in availableIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    for (final cat in defaultCategories) {
      if (cat.icon.codePoint == codePoint) return cat.icon;
    }
    return Icons.category_rounded;
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map) => CategoryModel(
        id: map['id'] as String,
        name: map['name'] as String,
        icon: iconFromCodePoint(map['iconCode'] as int),
        color: Color(map['colorValue'] as int),
        isCustom: map['isCustom'] as bool? ?? true,
        parentId: map['parentId'] as String?,
      );

  /// Retourne les catégories racines (sans parent)
  static List<CategoryModel> getRootCategories(List<CategoryModel> allCats) {
    return allCats.where((c) => c.parentId == null).toList();
  }

  /// Retourne les sous-catégories d'un parent donné
  static List<CategoryModel> getSubcategories(
    String parentId,
    List<CategoryModel> allCats,
  ) {
    return allCats.where((c) => c.parentId == parentId).toList();
  }

  /// Vérifie si une catégorie a des sous-catégories
  static bool hasSubcategories(String id, List<CategoryModel> allCats) {
    return allCats.any((c) => c.parentId == id);
  }

  /// Cherche dans les catégories par défaut + personnalisées
  static CategoryModel getCategoryById(
    String id, [
    List<CategoryModel>? customCategories,
  ]) {
    final allCats = [...defaultCategories, ...(customCategories ?? [])];
    return allCats.firstWhere(
      (c) => c.id == id,
      orElse: () => defaultCategories.last,
    );
  }
}
