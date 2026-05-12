import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../../../core/constants.dart';
import '../../../core/theme.dart';
import '../../../data/models/construction_project.dart';
import '../../../data/models/plan_point.dart';

class PdfEmptyStateWidget extends StatelessWidget {
  final VoidCallback onPickPdf;

  const PdfEmptyStateWidget({super.key, required this.onPickPdf});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.picture_as_pdf_outlined,
            size: 80,
            color: Colors.grey,
          ),
          const SizedBox(height: AppSizes.paddingMedium),
          const Text(
            AppStrings.emptyTitle,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: AppSizes.paddingSmall),
          const Text(
            AppStrings.emptyDescription,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: AppSizes.paddingLarge),
          ElevatedButton.icon(
            onPressed: onPickPdf,
            icon: const Icon(Icons.upload_file),
            label: const Text(AppStrings.pickPdf),
          ),
        ],
      ),
    );
  }
}

class FloorPlanEmptyState extends StatelessWidget {
  final String floorName;
  final VoidCallback onPickPdf;

  const FloorPlanEmptyState({
    super.key,
    required this.floorName,
    required this.onPickPdf,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.paddingLarge),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.architecture_outlined,
                size: 76,
                color: Colors.grey,
              ),
              const SizedBox(height: AppSizes.paddingMedium),
              Text(
                '$floorName planı bekliyor',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSizes.paddingSmall),
              const Text(
                'AutoCAD’den alınan kat planı PDF’ini içeri aktarın. İş kayıtları bu plan üzerindeki gerçek konumlarına pinlenir.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSizes.paddingLarge),
              ElevatedButton.icon(
                onPressed: onPickPdf,
                icon: const Icon(Icons.upload_file),
                label: const Text('Bu Kata PDF Aktar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FloorPlanToolbar extends StatelessWidget {
  final FloorPlan floor;
  final int recordCount;
  final int completedRecordCount;
  final VoidCallback onReplacePdf;

  const FloorPlanToolbar({
    super.key,
    required this.floor,
    required this.recordCount,
    required this.completedRecordCount,
    required this.onReplacePdf,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.paddingMedium,
          vertical: AppSizes.paddingSmall,
        ),
        child: Row(
          children: [
            const Icon(Icons.layers_outlined),
            const SizedBox(width: AppSizes.paddingSmall),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    floor.name,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${floor.pdfFileName ?? 'PDF plan'} · $recordCount pin · $completedRecordCount tamamlandı',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: onReplacePdf,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('PDF Değiştir'),
            ),
          ],
        ),
      ),
    );
  }
}

class PdfPageWithPins extends StatelessWidget {
  final Future<PdfPageImage> pageImage;
  final int pageNumber;
  final Size pageSize;
  final Size viewportSize;
  final GlobalKey pageKey;
  final PhotoViewController controller;
  final List<PlanPoint> pins;
  final String? selectedPinId;
  final ValueChanged<Size> onPageSizeKnown;
  final ValueChanged<PlanPoint> onPinTap;

  const PdfPageWithPins({
    super.key,
    required this.pageImage,
    required this.pageNumber,
    required this.pageSize,
    required this.viewportSize,
    required this.pageKey,
    required this.controller,
    required this.pins,
    required this.selectedPinId,
    required this.onPageSizeKnown,
    required this.onPinTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: pageKey,
      width: pageSize.width,
      height: pageSize.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FutureBuilder<PdfPageImage>(
            future: pageImage,
            builder: (context, snapshot) {
              final image = snapshot.data;
              if (image == null) {
                return const ColoredBox(
                  color: Colors.white,
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final imageWidth = image.width?.toDouble();
              final imageHeight = image.height?.toDouble();
              if (imageWidth != null && imageHeight != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  onPageSizeKnown(Size(imageWidth, imageHeight));
                });
              }

              return Image.memory(
                image.bytes,
                fit: BoxFit.fill,
                gaplessPlayback: true,
                errorBuilder: (context, error, stackTrace) {
                  return const ColoredBox(
                    color: Colors.white,
                    child: Center(child: Icon(Icons.broken_image_outlined)),
                  );
                },
              );
            },
          ),
          StreamBuilder<PhotoViewControllerValue>(
            stream: controller.outputStateStream,
            initialData: controller.value,
            builder: (context, snapshot) {
              final scale = _currentScale(snapshot.data);
              final visiblePins = _shouldShowPins(scale)
                  ? pins
                  : pins.where((point) => point.id == selectedPinId).toList();

              if (visiblePins.isEmpty) {
                return const SizedBox.shrink();
              }

              return Stack(
                children: [
                  for (final point in visiblePins)
                    PlanPinMarker(
                      point: point,
                      pageSize: pageSize,
                      markerSize: _markerSize(scale),
                      selected: point.id == selectedPinId,
                      onTap: () => onPinTap(point),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  double _baseScale() {
    if (pageSize.width <= 0 || pageSize.height <= 0) {
      return 1;
    }

    return math.min(
      viewportSize.width / pageSize.width,
      viewportSize.height / pageSize.height,
    );
  }

  double _currentScale(PhotoViewControllerValue? controllerValue) {
    return controllerValue?.scale ?? _baseScale();
  }

  double _markerSize(double scale) {
    final safeScale = scale <= 0 ? _baseScale() : scale;
    return (AppSizes.pinSize / safeScale).clamp(8.0, 90.0).toDouble();
  }

  bool _shouldShowPins(double scale) {
    if (pins.length < AppConfig.pinDeclutterThreshold) {
      return true;
    }

    return scale >= _baseScale() * AppConfig.pinVisibilityZoomFactor;
  }
}

class PlanPinMarker extends StatefulWidget {
  final PlanPoint point;
  final Size pageSize;
  final double markerSize;
  final bool selected;
  final VoidCallback onTap;

  const PlanPinMarker({
    super.key,
    required this.point,
    required this.pageSize,
    required this.markerSize,
    required this.selected,
    required this.onTap,
  });

  @override
  State<PlanPinMarker> createState() => _PlanPinMarkerState();
}

class _PlanPinMarkerState extends State<PlanPinMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final Animation<Color?> _colorAnimation = ColorTween(
    begin: Colors.purpleAccent,
    end: Colors.yellowAccent,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void initState() {
    super.initState();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant PlanPinMarker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      _syncAnimation();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncAnimation() {
    if (widget.selected) {
      _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveSize = widget.selected
        ? widget.markerSize * 1.18
        : widget.markerSize;
    final maxLeft = (widget.pageSize.width - effectiveSize).clamp(
      0.0,
      double.infinity,
    );
    final maxTop = (widget.pageSize.height - effectiveSize).clamp(
      0.0,
      double.infinity,
    );
    final left =
        ((widget.point.xRelative * widget.pageSize.width) - (effectiveSize / 2))
            .clamp(0.0, maxLeft)
            .toDouble();
    final top =
        ((widget.point.yRelative * widget.pageSize.height) - effectiveSize)
            .clamp(0.0, maxTop)
            .toDouble();

    return Positioned(
      left: left,
      top: top,
      width: effectiveSize,
      height: effectiveSize,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _colorAnimation,
          builder: (context, child) {
            final color = widget.selected
                ? _colorAnimation.value
                : widget.point.isCompleted
                ? Colors.green.shade700
                : AppTheme.secondaryColor;

            return Icon(
              Icons.location_on,
              color: color,
              size: effectiveSize,
              shadows: const [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 5.0,
                  offset: Offset(2, 2),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
