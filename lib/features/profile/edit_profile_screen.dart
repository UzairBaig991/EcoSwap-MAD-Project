import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/image_utils.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/models/user_model.dart';
import '../../data/providers.dart';

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return user.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(error: e),
      ),
      data: (u) =>
          u == null ? Scaffold(appBar: AppBar(), body: const LoadingView()) : _EditProfileForm(user: u),
    );
  }
}

class _EditProfileForm extends ConsumerStatefulWidget {
  final UserModel user;
  const _EditProfileForm({required this.user});

  @override
  ConsumerState<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends ConsumerState<_EditProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.displayName);
  late final _city = TextEditingController(text: widget.user.city);
  late final _bio = TextEditingController(text: widget.user.bio);

  Uint8List? _newPhoto;
  bool _removePhoto = false;
  bool _saving = false;
  bool _picking = false;

  bool get _hasChanges =>
      _newPhoto != null ||
      _removePhoto ||
      _name.text.trim() != widget.user.displayName ||
      _city.text.trim() != widget.user.city ||
      _bio.text.trim() != widget.user.bio;

  Future<void> _close() async {
    if (_saving) return;
    if (_hasChanges) {
      final discard = await confirmDialog(
        context,
        title: 'Discard your changes?',
        message: 'Your profile edits have not been saved yet.',
        confirmLabel: 'Discard',
        destructive: true,
      );
      if (!discard || !mounted) return;
    }
    context.pop();
  }

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_picking) return;
    final camera = await choosePhotoSource(context, cameraAvailable: ImageUtils.supportsCamera);
    if (camera == null || !mounted) return;
    setState(() => _picking = true);
    try {
      final bytes = await ImageUtils.pickAvatar(camera: camera);
      if (bytes != null && mounted) {
        setState(() {
          _newPhoto = bytes;
          _removePhoto = false;
        });
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_hasChanges) {
      context.pop();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final photoChanged = _newPhoto != null || _removePhoto;
      await ref
          .read(userRepositoryProvider)
          .updateProfile(
            uid: widget.user.uid,
            displayName: _name.text.trim(),
            bio: _bio.text.trim(),
            city: _city.text.trim(),
            photoChanged: photoChanged,
            photoUrl: _newPhoto != null ? ImageUtils.toDataUrl(_newPhoto!) : null,
          );
      if (!mounted) return;
      showSnack(context, 'Profile updated');
      context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasPhoto = !_removePhoto && (_newPhoto != null || widget.user.photoUrl != null);

    return PopScope(
      canPop: !_saving && !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit profile'),
          leading: IconButton(tooltip: 'Back', icon: const Icon(Icons.arrow_back_rounded), onPressed: _close),
        ),
        body: Form(
          key: _formKey,
          onChanged: () => setState(() {}),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              // Not a lazy ListView: fields scrolled off screen must still be validated.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Stack(
                        children: [
                          GestureDetector(
                            onTap: _pickPhoto,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: scheme.primary.withValues(alpha: 0.4), width: 2),
                              ),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                child: _picking
                                    ? SizedBox(
                                        key: const ValueKey('loading'),
                                        width: 112,
                                        height: 112,
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            color: scheme.primary,
                                            strokeWidth: 2.5,
                                          ),
                                        ),
                                      )
                                    : _newPhoto != null
                                    ? CircleAvatar(
                                        key: ValueKey(identityHashCode(_newPhoto)),
                                        radius: 56,
                                        backgroundImage: MemoryImage(_newPhoto!),
                                      )
                                    : UserAvatar(
                                        key: ValueKey('avatar-$_removePhoto'),
                                        photoUrl: _removePhoto ? null : widget.user.photoUrl,
                                        name: _name.text.trim().isEmpty
                                            ? widget.user.displayName
                                            : _name.text,
                                        size: 112,
                                      ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Material(
                              color: scheme.primary,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: _pickPhoto,
                                child: Padding(
                                  padding: const EdgeInsets.all(9),
                                  child: Icon(Icons.photo_camera_rounded, size: 20, color: scheme.onPrimary),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        'Tap your photo to change it',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    if (hasPhoto)
                      Center(
                        child: TextButton(
                          onPressed: () => setState(() {
                            _newPhoto = null;
                            _removePhoto = true;
                          }),
                          child: const Text('Remove photo'),
                        ),
                      ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const ValueKey('name'),
                      controller: _name,
                      maxLength: 40,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Please enter your name' : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('city'),
                      controller: _city,
                      maxLength: 40,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'City or neighbourhood',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('bio'),
                      controller: _bio,
                      maxLength: 160,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'About you',
                        hintText: 'What do you like to swap?',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 24),
                    LoadingButton(
                      label: 'Save changes',
                      icon: Icons.check_rounded,
                      loading: _saving,
                      onPressed: _save,
                    ),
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
