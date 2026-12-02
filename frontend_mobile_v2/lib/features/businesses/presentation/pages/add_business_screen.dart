import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/prefs/prefs_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../catalog/catalog.dart';
import '../../domain/usecases/create_business_usecase.dart';
import '../../presentation/state/add_business_controller.dart';

/// Submit a new business for review — members only (handoff rule #1:
/// guests get the sign-in sheet from wherever they tapped, and the
/// action resumes after signing in).
///
/// One scrollable form: the three server-required fields (name,
/// category, city) come first, everything else is optional. Submitting
/// shows `AddBusinessLoading` on the button; 422 `errors[]` land on the
/// matching fields through `AddBusinessError.fieldErrors`.
class AddBusinessScreen extends ConsumerStatefulWidget {
  const AddBusinessScreen({super.key});

  @override
  ConsumerState<AddBusinessScreen> createState() => _AddBusinessScreenState();
}

class _AddBusinessScreenState extends ConsumerState<AddBusinessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _nameEn = TextEditingController();
  final _shortDescription = TextEditingController();
  final _address = TextEditingController();
  final _district = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _website = TextEditingController();
  final _email = TextEditingController();

  int? _categoryId;
  int? _subCategoryId;
  int? _cityId;
  int? _priceRange;
  bool _isOwner = true;

  @override
  void initState() {
    super.initState();
    // Preselect the saved city — most submissions are local.
    _cityId = int.tryParse(ref.read(defaultCityIdProvider) ?? '');
    // A previous success/error must not leak into a fresh form.
    // NEVER inside initState directly: that runs during the build phase
    // and Riverpod forbids modifying a provider there (the red screen).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(addBusinessControllerProvider.notifier).reset();
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _nameEn.dispose();
    _shortDescription.dispose();
    _address.dispose();
    _district.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _website.dispose();
    _email.dispose();
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final value = c.text.trim();
    return value.isEmpty ? null : value;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    ref.read(addBusinessControllerProvider.notifier).submit(
          CreateBusinessParams(
            name: _name.text,
            categoryId: _categoryId!,
            cityId: _cityId!,
            subCategoryId: _subCategoryId,
            nameEn: _text(_nameEn),
            shortDescription: _text(_shortDescription),
            address: _text(_address),
            district: _text(_district),
            phone: _text(_phone),
            whatsapp: _text(_whatsapp),
            website: _text(_website),
            email: _text(_email),
            priceRange: _priceRange,
            isOwner: _isOwner,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(addBusinessControllerProvider);
    final loading = state is AddBusinessLoading;
    final error = state is AddBusinessError ? state : null;

    ref.listen(addBusinessControllerProvider, (prev, next) {
      if (next == prev) return;
      final messenger = ScaffoldMessenger.of(context);
      if (next is AddBusinessError) {
        messenger.showSnackBar(SnackBar(
          content: Text(next.message),
          backgroundColor: AppColors.error,
        ));
      } else if (next is AddBusinessSuccess) {
        messenger.showSnackBar(const SnackBar(
          content: Text('تم استلام نشاطك — يظهر بعد مراجعة المدير'),
          backgroundColor: AppColors.success,
        ));
        context.go(AppRoutes.home);
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('أضف نشاطك')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              // ── what the submit means ──
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.rate_review_outlined,
                        color: AppColors.primary, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'يُراجع نشاطك قبل النشر — عادةً خلال يوم عمل. '
                        'ستبقى بياناتك محفوظة حتى لو طُلبت بعض التعديلات.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── required: name ──
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                maxLength: 255,
                decoration: InputDecoration(
                  labelText: 'اسم النشاط *',
                  hintText: 'مثال: عيادة د. أحمد · فندق الشام · مكتب أبو قاسم',
                  counterText: '',
                  errorText: error?.fieldErrors['name'],
                ),
                validator: (v) => (v == null || v.trim().length < 2)
                    ? 'أدخل اسماً من حرفين فأكثر'
                    : null,
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _nameEn,
                textInputAction: TextInputAction.next,
                maxLength: 255,
                decoration: InputDecoration(
                  labelText: 'الاسم بالإنجليزية (اختياري)',
                  hintText: 'Dr. Ahmad Eye Clinic',
                  counterText: '',
                  errorText: error?.fieldErrors['nameEn'],
                ),
              ),
              const SizedBox(height: 14),

              // ── required: category + sub-category ──
              _CategoryFields(
                categoryId: _categoryId,
                subCategoryId: _subCategoryId,
                fieldError: error?.fieldErrors['categoryId'],
                subFieldError: error?.fieldErrors['subCategoryId'],
                onCategoryChanged: (id) => setState(() {
                  _categoryId = id;
                  _subCategoryId = null; // subs belong to the old category
                }),
                onSubChanged: (id) => setState(() => _subCategoryId = id),
              ),
              const SizedBox(height: 14),

              // ── required: city ──
              _CityField(
                cityId: _cityId,
                fieldError: error?.fieldErrors['cityId'],
                onChanged: (id) => setState(() => _cityId = id),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _shortDescription,
                maxLength: 300,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'وصف مختصر (اختياري)',
                  hintText: 'سطر واحد يظهر مع النشاط في القوائم',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _address,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'العنوان',
                        hintText: 'شارع بغداد، بناء 12',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _district,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'الحي'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'هاتف',
                        errorText: error?.fieldErrors['phone'],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _whatsapp,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'واتساب',
                        errorText: error?.fieldErrors['whatsapp'],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _website,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'الموقع الإلكتروني',
                        hintText: 'https://example.com',
                        errorText: error?.fieldErrors['website'],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'البريد الإلكتروني',
                        errorText: error?.fieldErrors['email'],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // ── price: $ … $$$$ (same rendering as the web) ──
              Text('نطاق السعر (اختياري)',
                  style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final level in const [1, 2, 3, 4])
                    ChoiceChip(
                      label: Text('\$' * level),
                      selected: _priceRange == level,
                      onSelected: (_) => setState(() =>
                          _priceRange = _priceRange == level ? null : level),
                      selectedColor:
                          AppColors.primary.withValues(alpha: 0.14),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // ── ownership: owner (editable later) vs suggestion ──
              SwitchListTile(
                value: _isOwner,
                onChanged: (v) => setState(() => _isOwner = v),
                contentPadding: EdgeInsets.zero,
                title: const Text('أنا صاحب هذا النشاط'),
                subtitle: Text(
                  _isOwner
                      ? 'يُربط النشاط بحسابك — تقدر تعدّله وترفع صوره لاحقاً'
                      : 'اقتراح للإدارة دون ربطه بحسابك',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 16),

              FilledButton(
                onPressed: loading ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white),
                      )
                    : const Text('إرسال للمراجعة'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── category / sub-category ─────────────────────

class _CategoryFields extends ConsumerWidget {
  const _CategoryFields({
    required this.categoryId,
    required this.subCategoryId,
    required this.fieldError,
    required this.subFieldError,
    required this.onCategoryChanged,
    required this.onSubChanged,
  });

  final int? categoryId;
  final int? subCategoryId;
  final String? fieldError;
  final String? subFieldError;
  final ValueChanged<int?> onCategoryChanged;
  final ValueChanged<int?> onSubChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(categoriesProvider);
    final categories = async.valueOrNull ?? const <Category>[];

    // Guard: a stale selection must never outlive its items or the
    // DropdownButton assertion fires.
    final known = categories.any((c) => c.id == categoryId);
    final selectedId = known ? categoryId : null;

    Category? selected;
    for (final c in categories) {
      if (c.id == selectedId) {
        selected = c;
        break;
      }
    }
    final subs = selected?.subCategories ?? const <SubCategory>[];
    final knownSub = subs.any((s) => s.id == subCategoryId);

    return Column(
      children: [
        DropdownButtonFormField<int>(
          key: ValueKey('cat-${async.hasValue}'),
          initialValue: selectedId,
          decoration: InputDecoration(
            labelText: 'التصنيف *',
            errorText: fieldError ??
                (async.hasError ? 'تعذّر جلب التصنيفات — أعد المحاولة' : null),
          ),
          items: [
            for (final c in categories)
              DropdownMenuItem(value: c.id, child: Text(c.name)),
          ],
          onChanged: async.hasValue ? onCategoryChanged : null,
          validator: (v) => v == null ? 'اختر التصنيف' : null,
        ),
        if (subs.isNotEmpty) ...[
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            key: ValueKey('sub-$selectedId'),
            initialValue: knownSub ? subCategoryId : -1,
            decoration: InputDecoration(
              labelText: 'الفرع (اختياري)',
              errorText: subFieldError,
            ),
            items: [
              const DropdownMenuItem(value: -1, child: Text('بدون تحديد')),
              for (final s in subs)
                DropdownMenuItem(value: s.id, child: Text(s.name)),
            ],
            onChanged: (v) => onSubChanged(v == -1 ? null : v),
          ),
        ],
      ],
    );
  }
}

// ───────────────────────────── city ─────────────────────────────

class _CityField extends ConsumerWidget {
  const _CityField({
    required this.cityId,
    required this.fieldError,
    required this.onChanged,
  });

  final int? cityId;
  final String? fieldError;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(citiesProvider);
    final cities = async.valueOrNull ?? const <City>[];
    final known = cities.any((c) => c.id == cityId?.toString());
    final selectedId = known ? cityId : null;

    return DropdownButtonFormField<int>(
      key: ValueKey('city-${async.hasValue}'),
      initialValue: selectedId,
      decoration: InputDecoration(
        labelText: 'المدينة *',
        errorText: fieldError ??
            (async.hasError ? 'تعذّر جلب المدن — أعد المحاولة' : null),
      ),
      items: [
        for (final c in cities)
          DropdownMenuItem(value: int.parse(c.id), child: Text(c.name)),
      ],
      onChanged: async.hasValue ? onChanged : null,
      validator: (v) => v == null ? 'اختر المدينة' : null,
    );
  }
}
