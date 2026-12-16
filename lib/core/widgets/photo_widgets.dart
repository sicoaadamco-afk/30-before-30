import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../services/image_storage_service.dart';
import 'feedback.dart';

/// Displays a locally stored photo by name.
class AppImage extends StatelessWidget {
  const AppImage(this.name, {super.key, this.fit = BoxFit.cover, this.width, this.height, this.radius = 14});

  final String name;
  final BoxFit fit;
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ImageStorageService>().image(name);
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image(
        image: width == null
            ? provider
            : ResizeImage.resizeIfNeeded((width! * MediaQuery.devicePixelRatioOf(context)).round(), null, provider),
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, _, _) => Container(
          width: width,
          height: height,
          color: scheme.surfaceContainerHigh,
          child: Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// Asks where to pick photos from and stores them. Returns stored names.
Future<List<String>> pickPhotos(BuildContext context, {bool multiple = true}) async {
  final storage = context.read<ImageStorageService>();
  final source = await showModalBottomSheet<PhotoSource>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(context, PhotoSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(context, PhotoSource.camera),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (source == null) return const [];
  try {
    if (source == PhotoSource.gallery && multiple) return await storage.pickMultiple();
    final name = await storage.pick(source);
    return name == null ? const [] : [name];
  } catch (_) {
    if (context.mounted) AppFeedback.error(context, 'Could not add that photo. Check app permissions.');
    return const [];
  }
}

/// Horizontal strip of photos with optional add / remove controls.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({super.key, required this.photos, this.onChanged, this.size = 96});

  final List<String> photos;

  /// When null the strip is read-only.
  final ValueChanged<List<String>>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final editable = onChanged != null;
    if (!editable && photos.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: size,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final photo in photos)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Stack(
                children: [
                  GestureDetector(
                    onTap: () => _open(context, photo),
                    child: AppImage(photo, width: size, height: size),
                  ),
                  if (editable)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: InkWell(
                        onTap: () => onChanged!([...photos]..remove(photo)),
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.black54,
                          child: const Icon(Icons.close, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (editable)
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final added = await pickPhotos(context);
                if (added.isNotEmpty) onChanged!([...photos, ...added]);
              },
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: scheme.outlineVariant),
                  color: scheme.surfaceContainerLow,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined, color: scheme.primary),
                    const SizedBox(height: 4),
                    Text('Add', style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _open(BuildContext context, String photo) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        backgroundColor: Colors.transparent,
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: InteractiveViewer(child: AppImage(photo, fit: BoxFit.contain)),
        ),
      ),
    );
  }
}
