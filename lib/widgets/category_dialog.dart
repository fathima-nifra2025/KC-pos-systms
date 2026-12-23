import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/category.dart';
import '../theme/app_theme.dart';

class CategoryDialog extends StatefulWidget {
  final Category? category;
  final Future<bool> Function({required String name, String? description}) onSaveAdd;
  final Future<bool> Function(Category category) onSaveEdit;

  const CategoryDialog({
    super.key,
    this.category,
    required this.onSaveAdd,
    required this.onSaveEdit,
  });

  @override
  State<CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<CategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  bool _isSaving = false;
  String? _inlineError;

  bool get _isEditing => widget.category != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _descriptionController = TextEditingController(text: widget.category?.description ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _handleSave() async {
    setState(() => _inlineError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    bool success = false;
    if (_isEditing) {
      final updated = widget.category!.copyWith(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
      );
      success = await widget.onSaveEdit(updated);
    } else {
      success = await widget.onSaveAdd(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
      );
    }

    if (mounted) {
      if (success) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(28.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.category, color: AppColors.primaryBright, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _isEditing ? 'Edit Category' : 'Add New Category',
                        style: AppTheme.titleStyle(size: 18),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (_inlineError != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.errorBorder),
                  ),
                  child: Text(_inlineError!, style: GoogleFonts.inter(color: AppColors.error, fontSize: 13)),
                ),
                const SizedBox(height: 16),
              ],

              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: AppTheme.inputDecoration(
                  label: 'Category Name *',
                  hint: 'e.g. Dresses, Shirts, Jeans',
                ),
                validator: (val) => (val == null || val.trim().isEmpty) ? 'Category name is required' : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: AppTheme.inputDecoration(
                  label: 'Description (Optional)',
                  hint: 'Enter category description...',
                ),
              ),
              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _handleSave,
                    style: AppTheme.primaryButtonStyle(),
                    child: _isSaving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(_isEditing ? 'Save Changes' : 'Save Category'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
