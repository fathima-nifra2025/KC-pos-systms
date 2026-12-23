import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../models/store_attributes.dart';
import '../providers/auth_provider.dart';
import '../providers/category_provider.dart';
import '../theme/app_theme.dart';
import '../utils/fashion_assets.dart';
import '../widgets/category_dialog.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CategoryProvider>(context, listen: false).loadCategories();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _openAddCategoryDialog() async {
    final messenger = ScaffoldMessenger.of(context);
    final categoryProvider = Provider.of<CategoryProvider>(context, listen: false);
    categoryProvider.clearError();

    await showDialog<bool>(
      context: context,
      builder: (context) => CategoryDialog(
        onSaveAdd: ({required name, description}) async {
          final ok = await categoryProvider.addCategory(name: name, description: description);
          if (!ok && categoryProvider.errorMessage != null) {
            messenger.showSnackBar(
              SnackBar(content: Text(categoryProvider.errorMessage!), backgroundColor: AppColors.error),
            );
          }
          return ok;
        },
        onSaveEdit: (_) async => false,
      ),
    );
  }

  void _openEditCategoryDialog(Category category) async {
    final messenger = ScaffoldMessenger.of(context);
    final categoryProvider = Provider.of<CategoryProvider>(context, listen: false);
    categoryProvider.clearError();

    await showDialog<bool>(
      context: context,
      builder: (context) => CategoryDialog(
        category: category,
        onSaveAdd: ({required name, description}) async => false,
        onSaveEdit: (updated) async {
          final ok = await categoryProvider.updateCategory(updated);
          if (!ok && categoryProvider.errorMessage != null) {
            messenger.showSnackBar(
              SnackBar(content: Text(categoryProvider.errorMessage!), backgroundColor: AppColors.error),
            );
          }
          return ok;
        },
      ),
    );
  }

  void _confirmDeleteCategory(Category category) async {
    final messenger = ScaffoldMessenger.of(context);
    final categoryProvider = Provider.of<CategoryProvider>(context, listen: false);
    categoryProvider.clearError();

    final productCount = categoryProvider.getProductCount(category.name);

    if (productCount > 0) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.cardWhite,
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 26),
              const SizedBox(width: 10),
              Text('Cannot Delete Category', style: AppTheme.titleStyle(size: 18)),
            ],
          ),
          content: Text(
            '$productCount product(s) are currently assigned to category "${category.name}".\n\nPlease reassign or delete those products before deleting this category.',
            style: AppTheme.subtitleStyle(size: 14),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: AppTheme.primaryButtonStyle(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        title: Text('Delete Category', style: AppTheme.titleStyle(size: 18)),
        content: Text(
          'Are you sure you want to delete category "${category.name}"?\nThis action cannot be undone.',
          style: AppTheme.subtitleStyle(size: 14),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: AppTheme.dangerButtonStyle(),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await categoryProvider.deleteCategory(category.id);
      if (mounted) {
        if (success) {
          messenger.showSnackBar(
            SnackBar(content: Text('Category "${category.name}" deleted'), backgroundColor: AppColors.success),
          );
        } else if (categoryProvider.errorMessage != null) {
          messenger.showSnackBar(
            SnackBar(content: Text(categoryProvider.errorMessage!), backgroundColor: AppColors.error),
          );
        }
      }
    }
  }

  void _openAddSizeDialog() {
    final sizeCtrl = TextEditingController();
    final provider = Provider.of<CategoryProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        title: Text('Add Garment Size', style: AppTheme.titleStyle(size: 17)),
        content: TextField(
          controller: sizeCtrl,
          autofocus: true,
          decoration: AppTheme.inputDecoration(label: 'Size Label *', hint: 'e.g. 3XL, 32, 34, Free'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final nav = Navigator.of(ctx);
              final ok = await provider.addSize(sizeCtrl.text);
              if (ok) {
                nav.pop();
              } else if (provider.errorMessage != null) {
                messenger.showSnackBar(SnackBar(content: Text(provider.errorMessage!), backgroundColor: AppColors.error));
              }
            },
            style: AppTheme.primaryButtonStyle(),
            child: const Text('Add Size'),
          ),
        ],
      ),
    );
  }

  void _openAddColorDialog() {
    final nameCtrl = TextEditingController();
    final hexCtrl = TextEditingController(text: '#1E3A8A');
    final provider = Provider.of<CategoryProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    const quickPalette = [
      '#111827',
      '#F8FAFC',
      '#1E3A8A',
      '#7F1D1D',
      '#065F46',
      '#D4A5A5',
      '#D6C7B2',
      '#312E81',
      '#D97706',
      '#7C3AED',
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: AppColors.cardWhite,
          title: Text('Add Fashion Color', style: AppTheme.titleStyle(size: 17)),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: AppTheme.inputDecoration(label: 'Color Name *', hint: 'e.g. Burgundy, Teal, Coral'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hexCtrl,
                  onChanged: (_) => setModalState(() {}),
                  decoration: AppTheme.inputDecoration(
                    label: 'Hex Code',
                    hint: '#1E3A8A',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: FashionAssets.parseHexColor(hexCtrl.text),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.borderStrong),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: quickPalette.map((hex) {
                    return InkWell(
                      onTap: () => setModalState(() => hexCtrl.text = hex),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: FashionAssets.parseHexColor(hex),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: hexCtrl.text.toUpperCase() == hex ? AppColors.primaryBright : AppColors.borderStrong,
                            width: hexCtrl.text.toUpperCase() == hex ? 2.5 : 1,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final nav = Navigator.of(ctx);
                final ok = await provider.addColor(name: nameCtrl.text, hexCode: hexCtrl.text.trim());
                if (ok) {
                  nav.pop();
                } else if (provider.errorMessage != null) {
                  messenger.showSnackBar(SnackBar(content: Text(provider.errorMessage!), backgroundColor: AppColors.error));
                }
              },
              style: AppTheme.primaryButtonStyle(),
              child: const Text('Add Color'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final isAdmin = authProvider.isAdmin;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Categories, Sizes & Colors', style: AppTheme.headingStyle(size: 25)),
                    const SizedBox(height: 4),
                    Text(
                      'Configure clothing categories, XS–XXL size options, and fashion color swatches',
                      style: AppTheme.subtitleStyle(),
                    ),
                  ],
                ),
                if (isAdmin)
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _openAddSizeDialog,
                        icon: const Icon(Icons.straighten, size: 17),
                        label: const Text('ADD SIZE'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _openAddColorDialog,
                        icon: const Icon(Icons.palette_outlined, size: 17),
                        label: const Text('ADD COLOR'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _openAddCategoryDialog,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('ADD CATEGORY'),
                        style: AppTheme.primaryButtonStyle(),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Tabs
            TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              tabs: [
                Tab(text: 'Clothing Categories (${categoryProvider.categories.length})'),
                Tab(text: 'Sizes XS–XXL (${categoryProvider.sizes.length})'),
                Tab(text: 'Colors (${categoryProvider.colors.length})'),
              ],
            ),
            const SizedBox(height: 16),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // TAB 1: Categories
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: TextField(
                                controller: _searchController,
                                onChanged: (val) => categoryProvider.setSearchQuery(val),
                                decoration: AppTheme.inputDecoration(
                                  hint: 'Search categories...',
                                  prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Expanded(
                        child: categoryProvider.isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : categoryProvider.categories.isEmpty
                                ? Center(child: Text('No Categories Found', style: AppTheme.titleStyle(size: 16)))
                                : GridView.builder(
                                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 340,
                                      mainAxisExtent: 170,
                                      crossAxisSpacing: 16,
                                      mainAxisSpacing: 16,
                                    ),
                                    itemCount: categoryProvider.categories.length,
                                    itemBuilder: (context, index) {
                                      final cat = categoryProvider.categories[index];
                                      final prodCount = categoryProvider.getProductCount(cat.name);

                                      return Container(
                                        padding: const EdgeInsets.all(18),
                                        decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.all(9),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.primarySoft,
                                                    borderRadius: BorderRadius.circular(10),
                                                  ),
                                                  child: const Icon(Icons.local_offer_outlined, color: AppColors.primaryBright, size: 18),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    cat.name,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: AppTheme.titleStyle(size: 15),
                                                  ),
                                                ),
                                                if (isAdmin) ...[
                                                  IconButton(
                                                    icon: const Icon(Icons.edit_outlined, size: 17, color: AppColors.primaryBright),
                                                    onPressed: () => _openEditCategoryDialog(cat),
                                                  ),
                                                  IconButton(
                                                    icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.error),
                                                    onPressed: () => _confirmDeleteCategory(cat),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            Text(
                                              (cat.description != null && cat.description!.isNotEmpty)
                                                  ? cat.description!
                                                  : 'No description available',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTheme.subtitleStyle(size: 12),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: prodCount > 0 ? AppColors.successSoft : AppColors.surfaceMuted,
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                '$prodCount Products',
                                                style: GoogleFonts.inter(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: prodCount > 0 ? AppColors.success : AppColors.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),

                  // TAB 2: Sizes (XS..XXL)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Available Garment Sizes', style: AppTheme.titleStyle(size: 16)),
                        const SizedBox(height: 6),
                        Text(
                          'Standard fashion sizes (XS, S, M, L, XL, XXL) and custom retail sizes used across your product variant matrix.',
                          style: AppTheme.subtitleStyle(size: 12),
                        ),
                        const SizedBox(height: 18),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: categoryProvider.sizes.map((sz) {
                                final isCore = FashionDefaults.standardSizes.contains(sz.name);
                                return Container(
                                  width: 140,
                                  padding: const EdgeInsets.all(14),
                                  decoration: AppTheme.cardDecoration(color: AppColors.canvas, radius: 12, elevated: false),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(sz.name, style: AppTheme.titleStyle(size: 16)),
                                          Text(
                                            isCore ? 'Standard' : 'Custom',
                                            style: GoogleFonts.inter(fontSize: 10, color: AppColors.textMuted),
                                          ),
                                        ],
                                      ),
                                      if (isAdmin && !isCore)
                                        IconButton(
                                          icon: const Icon(Icons.close, size: 16, color: AppColors.error),
                                          onPressed: () => categoryProvider.deleteSize(sz.id),
                                        )
                                      else
                                        const Icon(Icons.verified_outlined, size: 16, color: AppColors.primaryBright),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // TAB 3: Colors
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.cardDecoration(color: AppColors.cardWhite),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Fashion Color Palette', style: AppTheme.titleStyle(size: 16)),
                        const SizedBox(height: 6),
                        Text(
                          'Manage garment color names and visual swatches displayed in POS product cards and variant pickers.',
                          style: AppTheme.subtitleStyle(size: 12),
                        ),
                        const SizedBox(height: 18),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: categoryProvider.colors.map((clr) {
                                final swatch = FashionAssets.parseHexColor(clr.hexCode);
                                return Container(
                                  width: 210,
                                  padding: const EdgeInsets.all(12),
                                  decoration: AppTheme.cardDecoration(color: AppColors.canvas, radius: 12, elevated: false),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                          color: swatch,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: AppColors.borderStrong),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(clr.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
                                            Text(clr.hexCode.toUpperCase(), style: GoogleFonts.inter(fontSize: 10, color: AppColors.textMuted)),
                                          ],
                                        ),
                                      ),
                                      if (isAdmin)
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.error),
                                          onPressed: () => categoryProvider.deleteColor(clr.id),
                                        ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
