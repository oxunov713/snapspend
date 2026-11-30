import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/router.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../ai/ai_repository.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> with WidgetsBindingObserver {
  CameraController? _camera;
  bool _cameraFailed = false;
  bool _busy = false;
  bool _flash = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  // The camera must be released when the app goes to the background
  // and opened again when it comes back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      camera.dispose();
      _camera = null;
    } else if (state == AppLifecycleState.resumed) {
      _startCamera();
    }
  }

  Future<void> _startCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', 'no camera');
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(back, ResolutionPreset.high, enableAudio: false, imageFormatGroup: ImageFormatGroup.jpeg);
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _camera = controller);
    } catch (e) {
      debugPrint('camera unavailable: $e');
      if (mounted) setState(() => _cameraFailed = true);
    }
  }

  Future<void> _toggleFlash() async {
    final camera = _camera;
    if (camera == null) return;
    _flash = !_flash;
    await camera.setFlashMode(_flash ? FlashMode.torch : FlashMode.off);
    setState(() {});
  }

  Future<void> _takePhoto() async {
    final camera = _camera;
    if (camera == null || _busy || camera.value.isTakingPicture) return;
    final file = await camera.takePicture();
    await _process(await file.readAsBytes());
  }

  Future<void> _pickFromGallery() async {
    if (_busy) return;
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2400);
    if (file == null) return;
    await _process(await file.readAsBytes());
  }

  /// Shrink the photo to ~1600px JPEG (a few hundred KB instead of several MB),
  /// send it to the server and open the review screen with what AI read.
  Future<void> _process(Uint8List bytes) async {
    setState(() => _busy = true);
    try {
      Uint8List jpeg;
      try {
        jpeg = await FlutterImageCompress.compressWithList(bytes, minWidth: 1600, minHeight: 1600, quality: 80);
      } catch (_) {
        jpeg = bytes; // compression isn't available on every platform; the server accepts up to 6 MB
      }
      final draft = await ref.read(aiRepositoryProvider).scanReceipt(jpeg);
      if (mounted) context.pushReplacement(Routes.review, extra: draft);
    } catch (e) {
      if (mounted) context.showMessage(describeError(e, context.l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final camera = _camera;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F17),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      _DarkButton(icon: Icons.close, tooltip: l10n.close, onTap: () => context.pop()),
                      Expanded(
                        child: Text(l10n.scanTitle, textAlign: TextAlign.center, style: displayStyle(17, color: Colors.white)),
                      ),
                      _DarkButton(
                        icon: _flash ? Icons.flash_on : Icons.flash_off,
                        tooltip: l10n.toggleFlash,
                        onTap: camera == null ? null : _toggleFlash,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: _cameraFailed
                        ? _NoCamera(onPick: _pickFromGallery)
                        : camera == null
                            ? const Center(child: CircularProgressIndicator(color: Colors.white))
                            : Stack(
                                fit: StackFit.expand,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(18),
                                    child: FittedBox(
                                      fit: BoxFit.cover,
                                      clipBehavior: Clip.hardEdge,
                                      child: SizedBox(
                                        width: camera.value.previewSize?.height ?? 1080,
                                        height: camera.value.previewSize?.width ?? 1920,
                                        child: CameraPreview(camera),
                                      ),
                                    ),
                                  ),
                                  const _ScanFrame(),
                                ],
                              ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
                  child: Text(l10n.holdReceipt, style: const TextStyle(color: Colors.white, fontSize: 13)),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.fromLTRB(48, 0, 48, 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _DarkButton(icon: Icons.photo_library_outlined, tooltip: l10n.gallery, onTap: _pickFromGallery, square: true),
                      Semantics(
                        button: true,
                        label: l10n.takePhoto,
                        child: GestureDetector(
                          onTap: camera == null ? null : _takePhoto,
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 4),
                            ),
                            padding: const EdgeInsets.all(5),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: camera == null ? Colors.white24 : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      _DarkButton(
                        icon: Icons.edit_outlined,
                        tooltip: l10n.enterManually,
                        onTap: () => context.pushReplacement(Routes.add),
                        square: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_busy)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.65),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const AiBadge(size: 56),
                      const SizedBox(height: 20),
                      Text(l10n.readingReceipt, style: displayStyle(18, color: Colors.white)),
                      const SizedBox(height: 16),
                      const SizedBox(width: 160, child: LinearProgressIndicator(color: AppColors.amber, backgroundColor: Colors.white24)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DarkButton extends StatelessWidget {
  const _DarkButton({required this.icon, required this.tooltip, required this.onTap, this.square = false});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final size = square ? 52.0 : 44.0;
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 22),
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.12),
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white38,
        fixedSize: Size(size, size),
        shape: square ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)) : const CircleBorder(),
      ),
    );
  }
}

/// The four blue corners over the camera picture.
class _ScanFrame extends StatelessWidget {
  const _ScanFrame();

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: Color(0xFF4F7BFF), width: 4);
    Widget corner(Alignment a, Border border, BorderRadius radius) => Align(
          alignment: a,
          child: Container(width: 36, height: 36, decoration: BoxDecoration(border: border, borderRadius: radius)),
        );
    const r = Radius.circular(14);
    return IgnorePointer(
      child: Stack(
        children: [
          corner(Alignment.topLeft, const Border(left: side, top: side), const BorderRadius.only(topLeft: r)),
          corner(Alignment.topRight, const Border(right: side, top: side), const BorderRadius.only(topRight: r)),
          corner(Alignment.bottomLeft, const Border(left: side, bottom: side), const BorderRadius.only(bottomLeft: r)),
          corner(Alignment.bottomRight, const Border(right: side, bottom: side), const BorderRadius.only(bottomRight: r)),
        ],
      ),
    );
  }
}

class _NoCamera extends StatelessWidget {
  const _NoCamera({required this.onPick});

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.no_photography_outlined, color: Colors.white54, size: 48),
          const SizedBox(height: 16),
          Text(l10n.cameraUnavailable, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.4)),
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(200, 52)),
            onPressed: onPick,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(l10n.choosePhoto),
          ),
        ],
      ),
    );
  }
}
