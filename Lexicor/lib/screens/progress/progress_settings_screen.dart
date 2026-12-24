import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/models.dart';
import '../../repositories/repository.dart';
import '../../services/audio_service.dart';

class ProgressSettingsScreen extends StatefulWidget {
  final String currentLanguage;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final bool showPronunciation;
  final ValueChanged<bool> onShowPronunciationChanged;
  final VoidCallback? onProfileUpdated;
  final VoidCallback? onOpenGuide;

  const ProgressSettingsScreen({
    super.key,
    required this.currentLanguage,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.showPronunciation,
    required this.onShowPronunciationChanged,
    this.onProfileUpdated,
    this.onOpenGuide,
  });

  @override
  State<ProgressSettingsScreen> createState() => _ProgressSettingsScreenState();
}

class _ProgressSettingsScreenState extends State<ProgressSettingsScreen> {
  final SupabaseRepository _repo = SupabaseRepository();
  final ImagePicker _picker = ImagePicker();
  UserProfile? _profile;
  String _displayName = '';
  String _avatarUrl = '';
  bool _avatarLoadFailed = false;
  int _cachedAudioCount = 0;
  bool _isLoading = true;
  bool _isUpdatingProfile = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final profileMap = await _repo.getUserProfile();
      final authUser = Supabase.instance.client.auth.currentUser;
      final meta = authUser?.userMetadata ?? {};
      final p = UserProfile.fromJson(profileMap);

      final metaName = (meta['full_name'] as String?)?.trim() ??
          (meta['name'] as String?)?.trim() ??
          '';
      final metaAvatar = (meta['avatar_url'] as String?)?.trim() ??
          (meta['picture'] as String?)?.trim() ??
          '';

      final cachedCount = await AudioService().getCachedClipCount();
      if (mounted) {
        setState(() {
          _profile = p;
          _displayName = metaName.isNotEmpty ? metaName : p.displayName;
          _avatarUrl = metaAvatar;
          _avatarLoadFailed = false;
          _cachedAudioCount = cachedCount;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _editDisplayName() async {
    final ctrl = TextEditingController(text: _displayName);
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Name'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Your Name'),
          onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (saved == null || saved.isEmpty) return;

    setState(() => _isUpdatingProfile = true);
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(data: {'full_name': saved}),
      );
      if (mounted) {
        setState(() => _displayName = saved);
        _showSnack('Profile name updated!');
      }
    } catch (_) {
      _showSnack('Could not update name. Please try again.');
    } finally {
      if (mounted) setState(() => _isUpdatingProfile = false);
    }
  }

  bool _isValidImageBytes(List<int> bytes) {
    if (bytes.length < 12) return false;
    // JPEG: FF D8 FF
    final isJpeg = bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
    // PNG: 89 50 4E 47
    final isPng = bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;
    // WebP: RIFF....WEBP
    final isWebp = bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50;
    return isJpeg || isPng || isWebp;
  }

  Future<void> _pickAvatarPhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 75,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (bytes.length > 250 * 1024) {
        _showSnack('Image is too large. Please choose a smaller photo.');
        return;
      }
      if (!_isValidImageBytes(bytes)) {
        _showSnack('Unsupported image format. Please choose a JPEG, PNG, or WebP image.');
        return;
      }

      setState(() => _isUpdatingProfile = true);
      final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';

      await Supabase.instance.client.auth.updateUser(
        UserAttributes(data: {'avatar_url': dataUri}),
      );
      if (mounted) {
        setState(() {
          _avatarUrl = dataUri;
          _avatarLoadFailed = false;
        });
        _showSnack('Profile picture updated!');
      }
    } catch (_) {
      _showSnack('Could not update photo. Please try again.');
    } finally {
      if (mounted) setState(() => _isUpdatingProfile = false);
    }
  }

  Future<void> _changeDailyGoal(int delta) async {
    final current = _profile?.dailyGoal ?? 20;
    final next = (current + delta).clamp(5, 100);
    if (next == current) return;
    await _repo.updateDailyGoal(next);
    await _loadData();
    widget.onProfileUpdated?.call();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
  }

  ImageProvider? _buildAvatarImage() {
    if (_avatarUrl.isEmpty) return null;
    if (_avatarUrl.startsWith('data:image')) {
      try {
        final comma = _avatarUrl.indexOf(',');
        if (comma != -1) {
          final bytes = base64Decode(_avatarUrl.substring(comma + 1));
          return MemoryImage(bytes);
        }
      } catch (_) {
        return null;
      }
    }
    if (_avatarUrl.startsWith('https://')) {
      return NetworkImage(_avatarUrl);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final authUser = Supabase.instance.client.auth.currentUser;
    final email = authUser?.email ?? _profile?.email ?? 'Guest account';
    final goal = _profile?.dailyGoal ?? 20;
    final isDark = widget.themeMode == ThemeMode.dark;
    final avatarImage = _buildAvatarImage();
    final initial = _displayName.isNotEmpty ? _displayName[0].toUpperCase() : 'L';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            const Text(
              'Profile',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),

            // Profile Identity Card (Name + Picture)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        GestureDetector(
                          onTap: _isUpdatingProfile ? null : _pickAvatarPhoto,
                          child: CircleAvatar(
                            radius: 36,
                            backgroundColor: cs.primary,
                            backgroundImage: _avatarLoadFailed ? null : avatarImage,
                            onBackgroundImageError: (avatarImage != null && !_avatarLoadFailed)
                                ? (_, _) {
                                    if (mounted) {
                                      setState(() => _avatarLoadFailed = true);
                                    }
                                  }
                                : null,
                            child: (avatarImage == null || _avatarLoadFailed)
                                ? Text(
                                    initial,
                                    style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700,
                                      color: cs.onPrimary,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: GestureDetector(
                            onTap: _isUpdatingProfile ? null : _pickAvatarPhoto,
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: cs.surface,
                                shape: BoxShape.circle,
                                border: Border.all(color: cs.outline),
                              ),
                              child: Icon(Icons.camera_alt_outlined, size: 14, color: cs.primary),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _displayName.isNotEmpty ? _displayName : 'Learner',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                onPressed: _isUpdatingProfile ? null : _editDisplayName,
                                tooltip: 'Edit name',
                                visualDensity: VisualDensity.compact,
                                icon: Icon(Icons.edit_outlined, size: 18, color: cs.onSurfaceVariant),
                              ),
                            ],
                          ),
                          Text(
                            email,
                            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _isUpdatingProfile ? null : _pickAvatarPhoto,
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            ),
                            icon: const Icon(Icons.photo_library_outlined, size: 16),
                            label: Text(
                              _isUpdatingProfile ? 'Saving...' : 'Change Photo',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Settings',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),

            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  // Daily Target
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    title: const Text('Daily Study Target', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('Number of cards to review per day'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton.outlined(
                          onPressed: () => _changeDailyGoal(-5),
                          icon: const Icon(Icons.remove, size: 18),
                          visualDensity: VisualDensity.compact,
                        ),
                        SizedBox(
                          width: 40,
                          child: Text(
                            '$goal',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: () => _changeDailyGoal(5),
                          icon: const Icon(Icons.add, size: 18),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                  const Divider(),

                  // Pronunciation Subtitles
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: const Text('Pronunciation Subtitles', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('Show English-readable pronunciation for every language'),
                    value: widget.showPronunciation,
                    onChanged: widget.onShowPronunciationChanged,
                  ),
                  const Divider(),

                  // Light / Dark Mode
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(isDark ? 'Dark theme active' : 'Clean Google Light theme active'),
                    value: isDark,
                    onChanged: (v) => widget.onThemeModeChanged(v ? ThemeMode.dark : ThemeMode.light),
                  ),
                  const Divider(),

                  // Interactive App Guide
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    title: const Text('Interactive App Guide', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('Replay the guided walkthrough anytime'),
                    trailing: OutlinedButton(
                      onPressed: widget.onOpenGuide,
                      child: const Text('Open Guide'),
                    ),
                    onTap: widget.onOpenGuide,
                  ),
                  const Divider(),

                  // Client-side Audio Cache
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    title: const Text('Audio Cache', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      _cachedAudioCount == 0
                          ? 'No audio clips stored on this device'
                          : '$_cachedAudioCount recent clips cached on this device for fast replay',
                    ),
                    trailing: OutlinedButton(
                      onPressed: _cachedAudioCount == 0
                          ? null
                          : () async {
                              await AudioService().clearCache();
                              if (mounted) {
                                setState(() => _cachedAudioCount = 0);
                                _showSnack('Audio cache cleared');
                              }
                            },
                      child: const Text('Clear'),
                    ),
                  ),
                  const Divider(),

                  // Sign Out
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    title: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('Log out of your account on this device'),
                    trailing: OutlinedButton(
                      onPressed: () => Supabase.instance.client.auth.signOut(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cs.error,
                        side: BorderSide(color: cs.error.withValues(alpha: 0.4)),
                      ),
                      child: const Text('Sign Out'),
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
