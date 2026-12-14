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

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final bytes = await ImageUtils.pickAvatar();
      if (bytes != null && mounted) {
        setState(() {
          _newPhoto = bytes;
          _removePhoto = false;
        });
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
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

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _formKey,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Center(
                  child: Stack(
                    children: [
                      _newPhoto != null
                          ? CircleAvatar(radius: 56, backgroundImage: MemoryImage(_newPhoto!))
                          : UserAvatar(
                              photoUrl: _removePhoto ? null : widget.user.photoUrl,
                              name: _name.text.isEmpty ? widget.user.displayName : _name.text,
                              size: 112,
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
                LoadingButton(label: 'Save changes', loading: _saving, onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
