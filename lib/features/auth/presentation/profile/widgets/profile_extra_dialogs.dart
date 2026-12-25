import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';
import '../../../../../core/network/api_exception.dart';
import '../../../../../shared/profile_validation.dart';
import '../../../providers/profile_provider.dart';
import '../../../services/auth_api_service.dart';

/// Human-readable labels for the approved gender options. A null stored
/// value means the account never chose one and reads as the neutral
/// placeholder.
String genderLabel(String? value) {
  switch (value) {
    case 'female':
      return 'Female';
    case 'male':
      return 'Male';
    case 'non_binary':
      return 'Non-binary';
    case 'prefer_not_to_say':
      return 'Prefer not to say';
    default:
      return 'Prefer not to say';
  }
}

String bannerKindLabel(String kind) {
  switch (kind) {
    case 'music':
      return 'Music';
    case 'profile':
      return 'Profile';
    default:
      return 'Other';
  }
}

IconData bannerKindIcon(String kind) {
  switch (kind) {
    case 'music':
      return Icons.music_note;
    case 'profile':
      return Icons.person_outline;
    default:
      return Icons.link;
  }
}

// --- Links -----------------------------------------------------------------

/// Opens the add/edit link dialog. A null [link] adds a new link; otherwise
/// the given link is edited. Persistence happens immediately on save.
Future<void> showLinkDialog(BuildContext context, {ProfileLink? link}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _LinkDialog(link: link),
  );
}

class _LinkDialog extends ConsumerStatefulWidget {
  final ProfileLink? link;

  const _LinkDialog({this.link});

  @override
  ConsumerState<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends ConsumerState<_LinkDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _urlCtrl;
  String? _titleError;
  String? _urlError;
  String? _serverError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.link?.title ?? '');
    _urlCtrl = TextEditingController(text: widget.link?.url ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _titleCtrl.text.trim();
    final url = _urlCtrl.text.trim();
    final titleError = ProfileValidation.linkTitleError(title);
    final urlError = ProfileValidation.profileUrlError(url);
    setState(() {
      _titleError = titleError;
      _urlError = urlError;
      _serverError = null;
    });
    if (titleError != null || urlError != null) return;

    setState(() => _saving = true);
    try {
      final notifier = ref.read(profileProvider.notifier);
      if (widget.link == null) {
        await notifier.addLink(title: title, url: url);
      } else {
        await notifier.editLink(widget.link!.id, title: title, url: url);
      }
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _serverError = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _serverError = 'Something went wrong. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: FluxColors.surface,
      title: Text(
        widget.link == null ? 'Add link' : 'Edit link',
        style: const TextStyle(color: FluxColors.textPrimary, fontSize: 17),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DialogField(
              controller: _titleCtrl,
              hint: 'Title',
              error: _titleError,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_titleError != null) setState(() => _titleError = null);
              },
            ),
            const SizedBox(height: Spacing.base),
            _DialogField(
              controller: _urlCtrl,
              hint: 'https://example.com',
              error: _urlError,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_urlError != null) setState(() => _urlError = null);
              },
              onSubmitted: (_) => _save(),
            ),
            if (_serverError != null) ...[
              const SizedBox(height: Spacing.base),
              Text(
                _serverError!,
                style: const TextStyle(color: FluxColors.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text(
            'Cancel',
            style: TextStyle(color: FluxColors.textSecondary),
          ),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: FluxColors.accent,
                  ),
                )
              : const Text(
                  'Save',
                  style: TextStyle(
                    color: FluxColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ],
    );
  }
}

// --- Banners ---------------------------------------------------------------

/// Opens the add/edit banner dialog. A null [banner] adds a new banner.
Future<void> showBannerDialog(BuildContext context, {ProfileBanner? banner}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _BannerDialog(banner: banner),
  );
}

class _BannerDialog extends ConsumerStatefulWidget {
  final ProfileBanner? banner;

  const _BannerDialog({this.banner});

  @override
  ConsumerState<_BannerDialog> createState() => _BannerDialogState();
}

class _BannerDialogState extends ConsumerState<_BannerDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _urlCtrl;
  late String _kind;
  String? _titleError;
  String? _urlError;
  String? _serverError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _kind = widget.banner?.kind ?? ProfileValidation.bannerKinds.first;
    _titleCtrl = TextEditingController(text: widget.banner?.title ?? '');
    _urlCtrl = TextEditingController(text: widget.banner?.url ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _titleCtrl.text.trim();
    final url = _urlCtrl.text.trim();
    final titleError = ProfileValidation.linkTitleError(title);
    final urlError = ProfileValidation.profileUrlError(url);
    setState(() {
      _titleError = titleError;
      _urlError = urlError;
      _serverError = null;
    });
    if (titleError != null || urlError != null) return;

    setState(() => _saving = true);
    try {
      final notifier = ref.read(profileProvider.notifier);
      if (widget.banner == null) {
        await notifier.addBanner(kind: _kind, title: title, url: url);
      } else {
        await notifier.editBanner(
          widget.banner!.id,
          kind: _kind,
          title: title,
          url: url,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _serverError = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _serverError = 'Something went wrong. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: FluxColors.surface,
      title: Text(
        widget.banner == null ? 'Add banner' : 'Edit banner',
        style: const TextStyle(color: FluxColors.textPrimary, fontSize: 17),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: Spacing.sm,
              children: [
                for (final kind in ProfileValidation.bannerKinds)
                  ChoiceChip(
                    label: Text(bannerKindLabel(kind)),
                    selected: _kind == kind,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _kind = kind),
                    selectedColor: FluxColors.accent,
                    backgroundColor: FluxColors.surfaceVariant,
                    labelStyle: TextStyle(
                      color: _kind == kind
                          ? Colors.white
                          : FluxColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    side: const BorderSide(color: FluxColors.borderDark),
                  ),
              ],
            ),
            const SizedBox(height: Spacing.base),
            _DialogField(
              controller: _titleCtrl,
              hint: 'Title',
              error: _titleError,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_titleError != null) setState(() => _titleError = null);
              },
            ),
            const SizedBox(height: Spacing.base),
            _DialogField(
              controller: _urlCtrl,
              hint: 'https://example.com',
              error: _urlError,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_urlError != null) setState(() => _urlError = null);
              },
              onSubmitted: (_) => _save(),
            ),
            if (_serverError != null) ...[
              const SizedBox(height: Spacing.base),
              Text(
                _serverError!,
                style: const TextStyle(color: FluxColors.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text(
            'Cancel',
            style: TextStyle(color: FluxColors.textSecondary),
          ),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: FluxColors.accent,
                  ),
                )
              : const Text(
                  'Save',
                  style: TextStyle(
                    color: FluxColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ],
    );
  }
}

// --- Gender ----------------------------------------------------------------

/// Opens the gender selector. Choosing an option saves immediately; the
/// current value is checked, and a null stored value simply has no check.
Future<void> showGenderPicker(BuildContext context, WidgetRef ref) async {
  final current = ref.read(profileProvider).profile?.gender;
  final selected = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: FluxColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radius.modal),
    ),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: Spacing.sm),
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: FluxColors.borderDark,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: Spacing.md),
          const Padding(
            padding: EdgeInsets.symmetric(
              horizontal: Spacing.screenPadding,
              vertical: Spacing.sm,
            ),
            child: Text(
              'Gender',
              style: TextStyle(
                color: FluxColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          for (final option in ProfileValidation.genderOptions)
            ListTile(
              title: Text(
                genderLabel(option),
                style: const TextStyle(
                  color: FluxColors.textPrimary,
                  fontSize: 15,
                ),
              ),
              trailing: option == current
                  ? const Icon(Icons.check, color: FluxColors.accent, size: 20)
                  : null,
              onTap: () => Navigator.of(sheetContext).pop(option),
            ),
          const SizedBox(height: Spacing.sm),
        ],
      ),
    ),
  );

  if (selected == null || selected == current || !context.mounted) return;

  try {
    await ref.read(profileProvider.notifier).setGender(selected);
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not update gender. Please try again.'),
      ),
    );
  }
}

// --- Shared dialog field ---------------------------------------------------

class _DialogField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final String? error;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const _DialogField({
    required this.controller,
    required this.hint,
    this.error,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: const TextStyle(color: FluxColors.textPrimary, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: FluxColors.textSecondary),
        errorText: error,
        errorStyle: const TextStyle(color: FluxColors.error, fontSize: 12),
        filled: true,
        fillColor: FluxColors.surfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Spacing.base,
          vertical: Spacing.base,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radius.input),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
