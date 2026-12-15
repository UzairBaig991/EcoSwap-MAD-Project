import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_exception.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_utils.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/listing_model.dart';
import '../../data/providers.dart';

/// A photo that is either already saved (a URL) or newly picked (bytes).
class _Photo {
  final String? saved;
  final Uint8List? bytes;
  const _Photo.saved(String this.saved) : bytes = null;
  const _Photo.picked(Uint8List this.bytes) : saved = null;
}

/// Create a new listing, or edit an existing one when [listingId] is given.
class ListingFormScreen extends ConsumerStatefulWidget {
  final String? listingId;
  const ListingFormScreen({super.key, this.listingId});

  @override
  ConsumerState<ListingFormScreen> createState() => _ListingFormScreenState();
}

class _ListingFormScreenState extends ConsumerState<ListingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _photosKey = GlobalKey();
  final _categoryKey = GlobalKey();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _swapFor = TextEditingController();
  final _address = TextEditingController();

  final List<_Photo> _photos = [];
  String? _category;
  String _condition = 'Good';
  String _type = AppConstants.typeFree;

  ListingModel? _original;
  bool _loadingOriginal = false;
  Object? _loadError;
  bool _saving = false;
  bool _pickingPhotos = false;
  bool _submitted = false;
  String _initialSnapshot = '';

  bool get _isEdit => widget.listingId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _loadOriginal();
    } else {
      _address.text = ref.read(currentUserProvider).value?.city ?? '';
      _initialSnapshot = _snapshot();
    }
  }

  /// A fingerprint of the form, used to warn before discarding edits.
  String _snapshot() => [
    _title.text,
    _description.text,
    _price.text,
    _swapFor.text,
    _address.text,
    _category,
    _condition,
    _type,
    for (final p in _photos) p.saved ?? identityHashCode(p.bytes),
  ].join('|');

  bool get _hasChanges => _snapshot() != _initialSnapshot;

  Future<void> _close() async {
    if (_saving) return;
    if (_hasChanges) {
      final discard = await confirmDialog(
        context,
        title: _isEdit ? 'Discard your changes?' : 'Discard this item?',
        message: _isEdit
            ? 'Your edits have not been saved yet.'
            : 'The details and photos you added will be lost.',
        confirmLabel: 'Discard',
        destructive: true,
      );
      if (!discard || !mounted) return;
    }
    context.pop();
  }

  Future<void> _loadOriginal() async {
    setState(() => _loadingOriginal = true);
    try {
      final listing = await ref.read(listingProvider(widget.listingId!).future);
      if (listing == null) throw Exception('This item no longer exists.');
      if (listing.ownerId != ref.read(currentUidProvider)) {
        throw const AppException('You can only edit items you posted.');
      }
      if (listing.isCompleted) {
        throw const AppException('This item has already been swapped and can no longer be edited.');
      }
      _original = listing;
      _title.text = listing.title;
      _description.text = listing.description;
      _price.text = listing.price == null
          ? ''
          : listing.price!.toStringAsFixed(listing.price! % 1 == 0 ? 0 : 2);
      _swapFor.text = listing.swapFor;
      _address.text = listing.address;
      _category = AppConstants.categories.any((c) => c.name == listing.category) ? listing.category : 'Other';
      _condition = AppConstants.conditions.contains(listing.condition) ? listing.condition : 'Good';
      _type = AppConstants.listingTypes.contains(listing.type) ? listing.type : AppConstants.typeFree;
      _photos.addAll(listing.images.map(_Photo.saved));
      _initialSnapshot = _snapshot();
    } catch (e) {
      _loadError = e;
    }
    if (mounted) setState(() => _loadingOriginal = false);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _swapFor.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    final remaining = AppConstants.maxListingImages - _photos.length;
    if (remaining <= 0) return;
    final camera = await choosePhotoSource(context, cameraAvailable: ImageUtils.supportsCamera);
    if (camera == null || !mounted) return;
    setState(() => _pickingPhotos = true);
    try {
      final picked = await ImageUtils.pickListingPhotos(limit: remaining, camera: camera);
      if (mounted) setState(() => _photos.addAll(picked.map(_Photo.picked)));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _pickingPhotos = false);
    }
  }

  /// Brings the part of the form that needs attention into view.
  void _scrollTo(BuildContext? target) {
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      alignment: 0.15,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    final invalid = _formKey.currentState!.validateGranularly();
    if (_photos.isEmpty) {
      _scrollTo(_photosKey.currentContext);
      showError(context, 'Add at least one photo so people can see your item.');
      return;
    }
    if (invalid.isNotEmpty) {
      _scrollTo(invalid.first.context);
      showError(context, 'Please check the highlighted fields.');
      return;
    }
    if (_category == null) {
      _scrollTo(_categoryKey.currentContext);
      showError(context, 'Please choose a category.');
      return;
    }
    final me = ref.read(currentUserProvider).value;
    if (me == null) {
      showError(context, 'Your profile is still loading. Please try again in a moment.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final draft = ListingModel(
      id: _original?.id ?? '',
      ownerId: _original?.ownerId ?? me.uid,
      ownerName: _original?.ownerName ?? me.displayName,
      ownerPhotoUrl: (me.photoUrl?.startsWith('http') ?? false) ? me.photoUrl : null,
      title: _title.text.trim(),
      description: _description.text.trim(),
      category: _category!,
      condition: _condition,
      type: _type,
      price: _type == AppConstants.typePaid ? double.tryParse(_price.text.trim()) : null,
      swapFor: _type == AppConstants.typeSwap ? _swapFor.text.trim() : '',
      address: _address.text.trim(),
      createdAt: _original?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final newPhotos = _photos.where((p) => p.bytes != null).map((p) => p.bytes!).toList();
    final repo = ref.read(listingRepositoryProvider);

    try {
      if (_isEdit) {
        await repo.updateListing(
          draft,
          keptImages: _photos.where((p) => p.saved != null).map((p) => p.saved!).toList(),
          newPhotos: newPhotos,
        );
        if (!mounted) return;
        _initialSnapshot = _snapshot();
        showSnack(context, 'Changes saved');
        context.pop();
      } else {
        final id = await repo.createListing(draft, newPhotos);
        if (!mounted) return;
        _initialSnapshot = _snapshot();
        HapticFeedback.mediumImpact();
        showSnack(
          context,
          'Your item is live! +${AppConstants.pointsPerListingCreated} eco points',
          icon: Icons.eco_rounded,
        );
        context.pushReplacement('/listing/$id');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loadingOriginal) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit item')),
        body: const LoadingView(),
      );
    }
    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit item')),
        body: ErrorView(error: _loadError!),
      );
    }

    final category = _category == null ? null : AppConstants.categoryOf(_category!);

    return PopScope(
      canPop: !_saving && !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEdit ? 'Edit item' : 'Post an item'),
          leading: IconButton(tooltip: 'Close', icon: const Icon(Icons.close_rounded), onPressed: _close),
        ),
        body: Form(
          key: _formKey,
          autovalidateMode: _submitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
          onChanged: () => setState(() {}),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              // Not a lazy ListView: fields scrolled off screen must still be validated.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SectionLabel(
                      'Photos',
                      key: _photosKey,
                      trailing: '${_photos.length}/${AppConstants.maxListingImages}',
                    ),
                    const SizedBox(height: 10),
                    _PhotoStrip(
                      photos: _photos,
                      picking: _pickingPhotos,
                      onAdd: _photos.length < AppConstants.maxListingImages ? _addPhotos : null,
                      onRemove: (i) => setState(() => _photos.removeAt(i)),
                      onMakeCover: (i) => setState(() => _photos.insert(0, _photos.removeAt(i))),
                    ),
                    if (_photos.length > 1) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Tap a photo to make it the cover.',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                    if (_submitted && _photos.isEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Add at least one photo',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                      ),
                    ],
                    const SizedBox(height: 24),
                    const _SectionLabel('How do you want to share it?'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final t in AppConstants.listingTypes) ...[
                          Expanded(
                            child: _TypeOption(
                              type: t,
                              selected: _type == t,
                              onTap: () => setState(() => _type = t),
                            ),
                          ),
                          if (t != AppConstants.listingTypes.last) const SizedBox(width: 10),
                        ],
                      ],
                    ),
                    const SizedBox(height: 24),
                    const _SectionLabel('Details'),
                    const SizedBox(height: 10),
                    TextFormField(
                      key: const ValueKey('title'),
                      controller: _title,
                      maxLength: 60,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        hintText: 'e.g. Wooden bookshelf',
                      ),
                      validator: (v) => (v == null || v.trim().length < 3) ? 'Please enter a title' : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('description'),
                      controller: _description,
                      maxLines: 5,
                      minLines: 3,
                      maxLength: 800,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'Size, age, any defects, pickup times…',
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (_type == AppConstants.typePaid) ...[
                      const SizedBox(height: 8),
                      TextFormField(
                        key: const ValueKey('price'),
                        controller: _price,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                        decoration: const InputDecoration(
                          labelText: 'Price',
                          prefixIcon: Icon(Icons.attach_money_rounded),
                        ),
                        validator: (v) {
                          final p = double.tryParse(v?.trim() ?? '');
                          if (p == null || p <= 0) return 'Please enter a price';
                          return null;
                        },
                      ),
                    ],
                    if (_type == AppConstants.typeSwap) ...[
                      const SizedBox(height: 8),
                      TextFormField(
                        key: const ValueKey('swapFor'),
                        controller: _swapFor,
                        maxLength: 100,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'What would you like in return?',
                          hintText: 'e.g. Plants, books, or anything useful',
                          prefixIcon: Icon(Icons.swap_horiz_rounded),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('address'),
                      controller: _address,
                      maxLength: 60,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Pickup area',
                        hintText: 'Neighbourhood or city',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Let people know where to pick it up' : null,
                    ),
                    const SizedBox(height: 16),
                    _SectionLabel('Category', key: _categoryKey),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in AppConstants.categories)
                          ChoiceChip(
                            avatar: Icon(c.icon, size: 18),
                            label: Text(c.name),
                            selected: _category == c.name,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => _category = c.name);
                            },
                          ),
                      ],
                    ),
                    if (_submitted && category == null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Please choose a category',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                      ),
                    ],
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: category == null
                          ? const SizedBox(width: double.infinity)
                          : Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(top: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.eco_rounded, color: theme.colorScheme.primary),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Reusing ${category.name.toLowerCase()} saves about '
                                      '${Fmt.co2(category.co2Kg)} CO₂. Nice!',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: theme.colorScheme.onPrimaryContainer,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 24),
                    const _SectionLabel('Condition'),
                    const SizedBox(height: 10),
                    SegmentedButton<String>(
                      segments: [
                        for (final c in AppConstants.conditions) ButtonSegment(value: c, label: Text(c)),
                      ],
                      selected: {_condition},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) => setState(() => _condition = s.first),
                    ),
                    const SizedBox(height: 32),
                    LoadingButton(
                      label: _isEdit ? 'Save changes' : 'Post item',
                      icon: _isEdit ? Icons.check_rounded : Icons.publish_rounded,
                      loading: _saving,
                      onPressed: _submit,
                    ),
                    if (!_isEdit) ...[
                      const SizedBox(height: 12),
                      Text(
                        'By posting you agree to meet in safe, public places and to describe items honestly.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final String? trailing;
  const _SectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(child: Text(text, style: theme.textTheme.titleSmall)),
        if (trailing != null)
          Text(
            trailing!,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
      ],
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  final List<_Photo> photos;
  final bool picking;
  final VoidCallback? onAdd;
  final ValueChanged<int> onRemove;
  final ValueChanged<int> onMakeCover;

  const _PhotoStrip({
    required this.photos,
    required this.picking,
    required this.onAdd,
    required this.onRemove,
    required this.onMakeCover,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 110,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          if (onAdd != null)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: InkWell(
                onTap: picking ? null : onAdd,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 110,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.primary.withValues(alpha: 0.5), width: 1.5),
                  ),
                  child: picking
                      ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined, color: scheme.primary, size: 30),
                            const SizedBox(height: 6),
                            Text(
                              'Add photos',
                              style: TextStyle(
                                color: scheme.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          for (var i = 0; i < photos.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Stack(
                children: [
                  GestureDetector(
                    onTap: i == 0 ? null : () => onMakeCover(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: i == 0 ? scheme.primary : Colors.transparent, width: 2.5),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13.5),
                        child: SizedBox(
                          width: 105,
                          height: 105,
                          child: photos[i].bytes != null
                              ? Image.memory(photos[i].bytes!, fit: BoxFit.cover, cacheWidth: 300)
                              : AppImage(photos[i].saved, cacheWidth: 300),
                        ),
                      ),
                    ),
                  ),
                  if (i == 0)
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Cover photo',
                          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: const CircleBorder(),
                      child: Tooltip(
                        message: 'Remove photo',
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => onRemove(i),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.close_rounded, size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TypeOption extends StatelessWidget {
  final String type;
  final bool selected;
  final VoidCallback onTap;

  const _TypeOption({required this.type, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.forType(type);
    final (icon, hint) = switch (type) {
      AppConstants.typeSwap => (Icons.swap_horiz_rounded, 'Trade it'),
      AppConstants.typePaid => (Icons.sell_outlined, 'Set a price'),
      _ => (Icons.volunteer_activism_outlined, 'Give away'),
    };

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.1) : scheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? color : scheme.outline, width: selected ? 1.8 : 1),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? color : scheme.onSurfaceVariant),
            const SizedBox(height: 6),
            Text(
              AppConstants.typeLabel(type),
              style: TextStyle(fontWeight: FontWeight.w800, color: selected ? color : scheme.onSurface),
            ),
            Text(hint, style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
