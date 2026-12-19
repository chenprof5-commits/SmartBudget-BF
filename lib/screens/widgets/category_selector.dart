import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../services/database_service.dart';
import '../../models/category_model.dart';

/// Sélecteur de catégories en grille 3 colonnes (Stitch) avec support des sous-catégories.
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
  String? _expandedParentId;

  @override
  void initState() {
    super.initState();
    final allCats = widget.db.allCategories;
    final selected =
        allCats.where((c) => c.id == widget.selectedCategoryId).firstOrNull;
    if (selected != null && selected.parentId != null) {
      _expandedParentId = selected.parentId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final allCats = widget.db.allCategories;
    final rootCats = CategoryModel.getRootCategories(allCats);
    final totalItems =
        rootCats.length + (widget.onAddCategoryTap != null ? 1 : 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.32,
          ),
          itemCount: totalItems,
          itemBuilder: (context, index) {
            if (index == rootCats.length && widget.onAddCategoryTap != null) {
              return _buildAddChip(context);
            }
            final cat = rootCats[index];
            final hasChildren = CategoryModel.hasSubcategories(cat.id, allCats);
            final subCats = CategoryModel.getSubcategories(cat.id, allCats);
            final isSelected = widget.selectedCategoryId == cat.id ||
                subCats.any((s) => s.id == widget.selectedCategoryId);
            final isExpanded = _expandedParentId == cat.id;

            return GestureDetector(
              onTap: () {
                if (hasChildren) {
                  setState(() {
                    _expandedParentId = isExpanded ? null : cat.id;
                  });
                  if (!isSelected) {
                    widget.onCategorySelected(cat.id);
                  }
                } else {
                  setState(() => _expandedParentId = null);
                  widget.onCategorySelected(cat.id);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.greenPillBg(context)
                      : AppTheme.card(context),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.vertBourse
                        : AppTheme.border(context),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      cat.icon,
                      size: 22,
                      color: isSelected
                          ? AppTheme.greenPillFg(context)
                          : AppTheme.textMuted(context),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cat.name,
                      style: AppTheme.labelMd(
                        color: isSelected
                            ? AppTheme.greenPillFg(context)
                            : AppTheme.textPrimary(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        if (_expandedParentId != null)
          _buildSubcategoryPanel(context, _expandedParentId!, allCats),
      ],
    );
  }

  Widget _buildAddChip(BuildContext context) {
    return GestureDetector(
      onTap: widget.onAddCategoryTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.surface(context),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: AppTheme.vertBourse.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.add_circle_outline_rounded,
              size: 22,
              color: AppTheme.vertBourse,
            ),
            const SizedBox(height: 6),
            Text(
              'Nouvelle',
              style: AppTheme.labelMd(color: AppTheme.vertBourse),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubcategoryPanel(
    BuildContext context,
    String parentId,
    List<CategoryModel> allCats,
  ) {
    final parent = allCats.firstWhere(
      (c) => c.id == parentId,
      orElse: () => allCats.first,
    );
    final subCats = CategoryModel.getSubcategories(parentId, allCats);

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: AppTheme.cardDecoration(
          context,
          radius: AppTheme.radiusMd,
          backgroundColor: AppTheme.cardLow(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sous-catégories de ${parent.name}',
              style: AppTheme.labelMd(color: AppTheme.textPrimary(context)),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildSubChip(
                  context,
                  id: parentId,
                  label: '${parent.name} (général)',
                  icon: parent.icon,
                ),
                ...subCats.map(
                  (sub) => _buildSubChip(
                    context,
                    id: sub.id,
                    label: sub.name,
                    icon: sub.icon,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubChip(
    BuildContext context, {
    required String id,
    required String label,
    required IconData icon,
  }) {
    final isSelected = widget.selectedCategoryId == id;
    return GestureDetector(
      onTap: () => widget.onCategorySelected(id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.vertBourse
              : AppTheme.card(context),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected ? AppTheme.vertBourse : AppTheme.border(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected
                  ? AppTheme.blancPur
                  : AppTheme.textMuted(context),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTheme.labelMd(
                color: isSelected
                    ? AppTheme.blancPur
                    : AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
