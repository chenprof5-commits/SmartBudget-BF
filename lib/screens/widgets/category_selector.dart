import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../services/database_service.dart';
import '../../models/category_model.dart';

/// Widget réutilisable pour sélectionner une catégorie (avec sous-catégories)
/// Retourne via [onCategorySelected] l'id de la catégorie ou sous-catégorie choisie.
class CategorySelector extends StatefulWidget {
  final DatabaseService db;
  final String selectedCategoryId;
  final ValueChanged<String> onCategorySelected;
  final VoidCallback? onAddCategoryTap;

  const CategorySelector({
    super.key,
    required this.db,
    required this.selectedCategoryId,
    required this.onCategorySelected,
    this.onAddCategoryTap,
  });

  @override
  State<CategorySelector> createState() => _CategorySelectorState();
}

class _CategorySelectorState extends State<CategorySelector> {
  /// Catégorie parente actuellement "ouverte" pour afficher ses sous-catégories
  String? _expandedParentId;

  @override
  void initState() {
    super.initState();
    // Si la catégorie sélectionnée est une sous-catégorie, ouvrir son parent
    final allCats = widget.db.allCategories;
    final selected = allCats.where((c) => c.id == widget.selectedCategoryId).firstOrNull;
    if (selected != null && selected.parentId != null) {
      _expandedParentId = selected.parentId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final allCats = widget.db.allCategories;
    final rootCats = CategoryModel.getRootCategories(allCats);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Grille des catégories racines
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...rootCats.map((cat) {
              final hasChildren = CategoryModel.hasSubcategories(cat.id, allCats);
              final isExpanded = _expandedParentId == cat.id;
              final subCats = CategoryModel.getSubcategories(cat.id, allCats);
              // Une catégorie parente est "selected" si elle-même ou une de ses sous-cat est choisie
              final isSelected = widget.selectedCategoryId == cat.id ||
                  subCats.any((s) => s.id == widget.selectedCategoryId);

              return GestureDetector(
                onTap: () {
                  if (hasChildren) {
                    // Toggle le panneau de sous-catégories
                    setState(() {
                      _expandedParentId = isExpanded ? null : cat.id;
                    });
                    // Sélectionner automatiquement la catégorie parente si aucune sous-cat n'est déjà sélectionnée
                    if (!isSelected) {
                      widget.onCategorySelected(cat.id);
                    }
                  } else {
                    setState(() => _expandedParentId = null);
                    widget.onCategorySelected(cat.id);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? cat.color.withValues(alpha: 0.2)
                        : AppTheme.bgCardLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? cat.color : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(cat.icon,
                          size: 16,
                          color: isSelected ? cat.color : AppTheme.textMuted),
                      const SizedBox(width: 5),
                      Text(
                        cat.name,
                        style: GoogleFonts.outfit(
                          fontSize: 12.5,
                          color: isSelected ? cat.color : AppTheme.textSecondary,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      if (hasChildren) ...[
                        const SizedBox(width: 4),
                        AnimatedRotation(
                          turns: isExpanded ? 0.25 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            Icons.chevron_right,
                            size: 14,
                            color: isSelected ? cat.color : AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
            // Bouton "Nouvelle catégorie"
            if (widget.onAddCategoryTap != null)
              GestureDetector(
                onTap: widget.onAddCategoryTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryTeal.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.primaryTeal.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_circle_outline,
                          size: 14, color: AppTheme.primaryTeal),
                      const SizedBox(width: 5),
                      Text(
                        'Nouvelle catégorie',
                        style: GoogleFonts.outfit(
                          fontSize: 12.5,
                          color: AppTheme.primaryTeal,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),

        // Panneau des sous-catégories (affiché si un parent est sélectionné)
        if (_expandedParentId != null)
          _buildSubcategoryPanel(_expandedParentId!, allCats),
      ],
    );
  }

  Widget _buildSubcategoryPanel(String parentId, List<CategoryModel> allCats) {
    final parent = allCats.firstWhere((c) => c.id == parentId,
        orElse: () => allCats.first);
    final subCats = CategoryModel.getSubcategories(parentId, allCats);

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: parent.color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: parent.color.withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(parent.icon, size: 14, color: parent.color),
                const SizedBox(width: 6),
                Text(
                  'Sous-catégories de ${parent.name}',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: parent.color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                // Option "catégorie parente elle-même"
                _buildSubChip(
                  id: parentId,
                  label: parent.name,
                  icon: parent.icon,
                  color: parent.color,
                  isParent: true,
                ),
                // Sous-catégories existantes
                ...subCats.map((sub) => _buildSubChip(
                      id: sub.id,
                      label: sub.name,
                      icon: sub.icon,
                      color: parent.color,
                    )),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubChip({
    required String id,
    required String label,
    required IconData icon,
    required Color color,
    bool isParent = false,
  }) {
    final isSelected = widget.selectedCategoryId == id;
    return GestureDetector(
      onTap: () => widget.onCategorySelected(id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.25) : AppTheme.bgCardLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isParent)
              Icon(Icons.folder_open, size: 14, color: isSelected ? color : AppTheme.textMuted)
            else
              Icon(icon, size: 14, color: isSelected ? color : AppTheme.textMuted),
            const SizedBox(width: 5),
            Text(
              isParent ? '$label (général)' : label,
              style: GoogleFonts.outfit(
                fontSize: 12.5,
                color: isSelected ? color : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
