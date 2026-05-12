import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../core/theme.dart';
import '../../../core/utils.dart';
import '../../../data/models/construction_project.dart';
import '../../../data/models/plan_point.dart';
import '../../pin_management/presentation/dialogs.dart';
import '../../pin_management/state.dart';
import 'widgets.dart';

class PdfViewerScreen extends StatefulWidget {
  const PdfViewerScreen({super.key});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  PdfController? _pdfController;
  String? _loadedDocumentKey;
  final Map<int, Size> _pageSizes = {};
  final Map<int, GlobalKey> _pageKeys = {};
  final Map<int, PhotoViewController> _photoControllers = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPdfController(context.watch<ProjectProvider>());
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    for (final controller in _photoControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _syncPdfController(ProjectProvider provider) {
    final floor = provider.activeFloor;
    final documentKey = _documentKeyFor(floor, provider.documentVersion);

    if (documentKey == null || floor == null) {
      _loadedDocumentKey = null;
      _pdfController?.dispose();
      _pdfController = null;
      _clearPageState();
      return;
    }

    if (_loadedDocumentKey == documentKey && _pdfController != null) {
      return;
    }

    final oldController = _pdfController;
    _pdfController = PdfController(document: _openFloorDocument(floor));
    _loadedDocumentKey = documentKey;
    oldController?.dispose();
    _clearPageState();
  }

  String? _documentKeyFor(FloorPlan? floor, int version) {
    if (floor == null || !floor.hasPdf) {
      return null;
    }

    return '${floor.id}:${floor.pdfDocumentId ?? floor.pdfPath ?? floor.pdfBase64.hashCode}:$version';
  }

  Future<PdfDocument> _openFloorDocument(FloorPlan floor) {
    final pdfBase64 = floor.pdfBase64;
    final pdfPath = floor.pdfPath;

    if (pdfBase64 != null) {
      return PdfDocument.openData(base64Decode(pdfBase64));
    }

    if (pdfPath != null) {
      return PdfDocument.openFile(pdfPath);
    }

    throw StateError('Bu kat için PDF planı seçilmedi.');
  }

  void _clearPageState() {
    _pageSizes.clear();
    _pageKeys.clear();
    for (final controller in _photoControllers.values) {
      controller.dispose();
    }
    _photoControllers.clear();
  }

  Size _pageSizeFor(int page) {
    return _pageSizes[page] ?? const Size(1000, 1414);
  }

  GlobalKey _pageKeyFor(int page) {
    return _pageKeys.putIfAbsent(page, GlobalKey.new);
  }

  PhotoViewController _photoControllerFor(int page) {
    return _photoControllers.putIfAbsent(page, PhotoViewController.new);
  }

  void _rememberPageSize(int page, Size size) {
    if (!mounted || _pageSizes[page] == size) {
      return;
    }

    setState(() => _pageSizes[page] = size);
  }

  void _handlePageTap({
    required Offset globalPosition,
    required int page,
    required double scale,
  }) {
    final pageContext = _pageKeys[page]?.currentContext;
    final renderObject = pageContext?.findRenderObject();
    if (renderObject is! RenderBox) {
      return;
    }

    final localPosition = renderObject.globalToLocal(globalPosition);
    final pageSize = renderObject.size;

    if (localPosition.dx < 0 ||
        localPosition.dy < 0 ||
        localPosition.dx > pageSize.width ||
        localPosition.dy > pageSize.height) {
      return;
    }

    if (_isExistingRecordHit(localPosition, pageSize, page, scale)) {
      return;
    }

    final relativeOffset = CoordinateUtils.getRelativeCoordinates(
      localPosition,
      pageSize,
    );

    showDialog<void>(
      context: context,
      builder: (_) => AddWorkRecordDialog(
        xRel: relativeOffset.dx,
        yRel: relativeOffset.dy,
        page: page,
      ),
    );
  }

  bool _isExistingRecordHit(
    Offset localPosition,
    Size pageSize,
    int page,
    double scale,
  ) {
    final safeScale = scale <= 0 ? 1.0 : scale;
    final hitRadius = (AppSizes.pinSize / safeScale).clamp(8.0, 90.0);
    final records = context.read<ProjectProvider>().recordsForPage(page);

    return records.any((record) {
      final pinTip = Offset(
        record.xRelative * pageSize.width,
        record.yRelative * pageSize.height,
      );

      return (pinTip - localPosition).distance <= hitRadius;
    });
  }

  void _focusRecord(PlanPoint record) {
    final provider = context.read<ProjectProvider>();
    provider.selectRecord(record.id);

    if (_pdfController != null && provider.currentPage != record.page) {
      _pdfController!.animateToPage(
        record.page,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProjectProvider>();
    final project = provider.activeProject;

    return Scaffold(
      drawer: ProjectDrawer(
        provider: provider,
        onCreateProject: () => _showCreateProjectDialog(context),
      ),
      appBar: AppBar(
        title: Text(project?.name ?? AppStrings.appTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_business_outlined),
            tooltip: 'Yeni proje',
            onPressed: () => _showCreateProjectDialog(context),
          ),
        ],
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : project == null
          ? const ProjectSetupView()
          : _ProjectWorkspace(
              provider: provider,
              viewer: _buildPlanViewer(context, provider),
              onRecordSelected: _focusRecord,
            ),
    );
  }

  Widget _buildPlanViewer(BuildContext context, ProjectProvider provider) {
    final floor = provider.activeFloor;
    if (floor == null) {
      return const Center(child: Text('Bu projede kat planı bulunmuyor.'));
    }

    if (!floor.hasPdf) {
      return FloorPlanEmptyState(
        floorName: floor.name,
        onPickPdf: provider.pickPdfForActiveFloor,
      );
    }

    if (_pdfController == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        FloorPlanToolbar(
          floor: floor,
          recordCount: provider.recordCountForFloor(floor),
          completedRecordCount: provider.completedRecordCountForFloor(floor),
          onReplacePdf: () => _confirmReplacePdf(context),
        ),
        if (provider.errorMessage != null)
          MaterialBanner(
            content: Text(provider.errorMessage!),
            actions: [
              TextButton(
                onPressed: () => _confirmReplacePdf(context),
                child: const Text('PDF Değiştir'),
              ),
            ],
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final viewerSize = Size(
                constraints.maxWidth,
                constraints.maxHeight,
              );
              final floorRecords = provider.activeFloorRecords;

              return PdfView(
                controller: _pdfController!,
                scrollDirection: Axis.vertical,
                pageSnapping: false,
                onPageChanged: provider.setCurrentPage,
                onDocumentError: provider.setError,
                builders: PdfViewBuilders<DefaultBuilderOptions>(
                  options: const DefaultBuilderOptions(),
                  documentLoaderBuilder: (_) {
                    return const Center(child: CircularProgressIndicator());
                  },
                  pageLoaderBuilder: (_) {
                    return const Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (_, error) {
                    return Center(
                      child: Text('${AppStrings.errorPdfLoad}\n$error'),
                    );
                  },
                  pageBuilder: (context, pageImage, index, document) {
                    final pageNumber = index + 1;
                    final pageSize = _pageSizeFor(pageNumber);
                    final pageRecords = floorRecords
                        .where((record) => record.page == pageNumber)
                        .toList();
                    final photoController = _photoControllerFor(pageNumber);

                    return PhotoViewGalleryPageOptions.customChild(
                      childSize: pageSize,
                      minScale: PhotoViewComputedScale.contained,
                      initialScale: PhotoViewComputedScale.contained,
                      maxScale:
                          PhotoViewComputedScale.contained *
                          AppConfig.maxZoomScale,
                      controller: photoController,
                      gestureDetectorBehavior: HitTestBehavior.translucent,
                      onTapUp: (_, details, value) {
                        _handlePageTap(
                          globalPosition: details.globalPosition,
                          page: pageNumber,
                          scale: value.scale ?? 1.0,
                        );
                      },
                      child: PdfPageWithPins(
                        pageImage: pageImage,
                        pageNumber: pageNumber,
                        pageSize: pageSize,
                        viewportSize: viewerSize,
                        pageKey: _pageKeyFor(pageNumber),
                        controller: photoController,
                        pins: pageRecords,
                        selectedPinId: provider.selectedRecordId,
                        onPageSizeKnown: (size) {
                          _rememberPageSize(pageNumber, size);
                        },
                        onPinTap: (record) {
                          provider.selectRecord(record.id);
                          showDialog<void>(
                            context: context,
                            builder: (_) => WorkRecordDialog(record: record),
                          );
                        },
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showCreateProjectDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => const CreateProjectDialog(),
    );
  }

  Future<void> _confirmReplacePdf(BuildContext context) async {
    final provider = context.read<ProjectProvider>();
    final floor = provider.activeFloor;
    if (floor == null) {
      return;
    }

    final shouldReplace = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${floor.name} PDF planını değiştir'),
        content: const Text(
          'Bu işlem seçili katın aktif PDF planını değiştirir. Eski PDF dosyasına bağlı pinler yeni planda görünmez; yeni planda yalnızca yeni PDF için oluşturulan pinler kullanılır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancelButton),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('PDF Seç'),
          ),
        ],
      ),
    );

    if (shouldReplace == true && mounted) {
      await provider.pickPdfForActiveFloor(replaceExisting: true);
    }
  }
}

class ProjectSetupView extends StatelessWidget {
  const ProjectSetupView({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.paddingLarge),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: const Padding(
              padding: EdgeInsets.all(AppSizes.paddingLarge),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Yeni Proje Kaydı',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: AppSizes.paddingSmall),
                  Text(
                    'İnşaat adını ve kat sayısını girerek başlayın. Sonraki adımda her kat için AutoCAD’den alınan PDF planlarını içeri aktarabilirsiniz.',
                  ),
                  SizedBox(height: AppSizes.paddingLarge),
                  CreateProjectForm(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProjectDrawer extends StatelessWidget {
  final ProjectProvider provider;
  final VoidCallback onCreateProject;

  const ProjectDrawer({
    super.key,
    required this.provider,
    required this.onCreateProject,
  });

  @override
  Widget build(BuildContext context) {
    final activeProject = provider.activeProject;

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSizes.paddingMedium),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'İnşaat Projeleri',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Yeni proje',
                    onPressed: () {
                      Navigator.pop(context);
                      onCreateProject();
                    },
                    icon: const Icon(Icons.add_business_outlined),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: provider.projects.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSizes.paddingLarge),
                        child: Text(
                          'Henüz proje yok. Yeni proje oluşturarak başlayın.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSizes.paddingMedium),
                      itemBuilder: (context, index) {
                        final project = provider.projects[index];
                        final selected = activeProject?.id == project.id;

                        return ListTile(
                          selected: selected,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          leading: const Icon(Icons.apartment_outlined),
                          title: Text(project.name),
                          subtitle: Text(
                            '${project.floorCount} kat · ${provider.recordCountForProject(project)} kayıt',
                          ),
                          onTap: () {
                            provider.selectProject(project.id);
                            Navigator.pop(context);
                          },
                        );
                      },
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSizes.paddingSmall),
                      itemCount: provider.projects.length,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class CreateProjectDialog extends StatelessWidget {
  const CreateProjectDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yeni Proje'),
      content: const SizedBox(width: 420, child: CreateProjectForm()),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(AppStrings.cancelButton),
        ),
      ],
    );
  }
}

class CreateProjectForm extends StatefulWidget {
  const CreateProjectForm({super.key});

  @override
  State<CreateProjectForm> createState() => _CreateProjectFormState();
}

class _CreateProjectFormState extends State<CreateProjectForm> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _floorCountController = TextEditingController(
    text: '3',
  );

  @override
  void dispose() {
    _nameController.dispose();
    _floorCountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'İnşaat / proje adı',
            hintText: 'Örn. Mavi Apartmanı A Blok',
          ),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSizes.paddingMedium),
        TextField(
          controller: _floorCountController,
          decoration: const InputDecoration(
            labelText: 'Kat sayısı',
            hintText: 'Örn. 8',
          ),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: AppSizes.paddingLarge),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.check),
            label: const Text('Projeyi Oluştur'),
            onPressed: () async {
              final navigator = Navigator.of(context);
              final floorCount =
                  int.tryParse(_floorCountController.text.trim()) ?? 0;
              await context.read<ProjectProvider>().createProject(
                name: _nameController.text,
                floorCount: floorCount,
              );
              if (mounted && navigator.canPop()) {
                navigator.pop();
              }
            },
          ),
        ),
      ],
    );
  }
}

class _ProjectWorkspace extends StatelessWidget {
  final ProjectProvider provider;
  final Widget viewer;
  final ValueChanged<PlanPoint> onRecordSelected;

  const _ProjectWorkspace({
    required this.provider,
    required this.viewer,
    required this.onRecordSelected,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 980) {
          return Column(
            children: [
              _ProjectSummaryBar(provider: provider),
              SizedBox(height: 116, child: _FloorStrip(provider: provider)),
              Expanded(child: viewer),
              SizedBox(
                height: 260,
                child: _FloorRecordSection(
                  provider: provider,
                  onRecordSelected: onRecordSelected,
                ),
              ),
            ],
          );
        }

        return Row(
          children: [
            SizedBox(width: 320, child: _ProjectSidebar(provider: provider)),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: viewer),
                  const Divider(height: 1),
                  SizedBox(
                    height: 260,
                    child: _FloorRecordSection(
                      provider: provider,
                      onRecordSelected: onRecordSelected,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProjectSidebar extends StatelessWidget {
  final ProjectProvider provider;

  const _ProjectSidebar({required this.provider});

  @override
  Widget build(BuildContext context) {
    final project = provider.activeProject!;

    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: ListView(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        children: [
          _ProjectSummaryBar(provider: provider),
          const SizedBox(height: AppSizes.paddingMedium),
          const Text(
            'Kat Planları',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSizes.paddingSmall),
          for (final floor in project.floors)
            _FloorTile(provider: provider, floor: floor),
        ],
      ),
    );
  }
}

class _ProjectSummaryBar extends StatelessWidget {
  final ProjectProvider provider;

  const _ProjectSummaryBar({required this.provider});

  @override
  Widget build(BuildContext context) {
    final project = provider.activeProject!;
    final recordCount = provider.recordCountForProject(project);
    final completedRecordCount = provider.completedRecordCountForProject(
      project,
    );
    final progress = recordCount == 0
        ? 0.0
        : completedRecordCount / recordCount;

    return Padding(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            project.name,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '${project.floorCount} kat · $recordCount kayıt · $completedRecordCount tamamlandı',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSizes.paddingSmall),
          LinearProgressIndicator(value: progress == 0 ? null : progress),
        ],
      ),
    );
  }
}

class _FloorStrip extends StatelessWidget {
  final ProjectProvider provider;

  const _FloorStrip({required this.provider});

  @override
  Widget build(BuildContext context) {
    final floors = provider.activeProject!.floors;

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingMedium),
      itemBuilder: (context, index) {
        return SizedBox(
          width: 220,
          child: _FloorTile(provider: provider, floor: floors[index]),
        );
      },
      separatorBuilder: (_, _) => const SizedBox(width: AppSizes.paddingSmall),
      itemCount: floors.length,
    );
  }
}

class _FloorTile extends StatelessWidget {
  final ProjectProvider provider;
  final FloorPlan floor;

  const _FloorTile({required this.provider, required this.floor});

  @override
  Widget build(BuildContext context) {
    final selected = provider.activeFloor?.id == floor.id;
    final colorScheme = Theme.of(context).colorScheme;
    final recordCount = provider.recordCountForFloor(floor);
    final completedRecordCount = provider.completedRecordCountForFloor(floor);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.paddingSmall),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => provider.selectFloor(floor.id),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected
                ? colorScheme.primaryContainer
                : colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      floor.hasPdf
                          ? Icons.picture_as_pdf
                          : Icons.upload_file_outlined,
                      color: selected ? colorScheme.primary : null,
                    ),
                    const SizedBox(width: AppSizes.paddingSmall),
                    Expanded(
                      child: Text(
                        floor.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  floor.pdfFileName ?? 'PDF plan bekliyor',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                Text(
                  '$recordCount kayıt · $completedRecordCount tamamlandı',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloorRecordSection extends StatelessWidget {
  final ProjectProvider provider;
  final ValueChanged<PlanPoint> onRecordSelected;

  const _FloorRecordSection({
    required this.provider,
    required this.onRecordSelected,
  });

  @override
  Widget build(BuildContext context) {
    final floor = provider.activeFloor;
    final records = provider.activeFloorRecords;

    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    floor == null ? 'Kat Pinleri' : '${floor.name} Pinleri',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text('${records.length} pin'),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: records.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSizes.paddingLarge),
                      child: Text(
                        'PDF planında işlem yapılacak noktaya dokunarak ilk iş kaydını oluşturun.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSizes.paddingMedium),
                    itemBuilder: (context, index) {
                      final record = records[index];
                      return _RecordTile(
                        record: record,
                        selected: provider.selectedRecordId == record.id,
                        onSelected: () => onRecordSelected(record),
                      );
                    },
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSizes.paddingSmall),
                    itemCount: records.length,
                  ),
          ),
        ],
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  final PlanPoint record;
  final bool selected;
  final VoidCallback onSelected;

  const _RecordTile({
    required this.record,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = record.isCompleted
        ? Colors.green.shade700
        : AppTheme.secondaryColor;

    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onSelected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? colorScheme.primaryContainer : colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? colorScheme.primary : colorScheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.paddingMedium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      record.title.isEmpty ? 'İş kaydı' : record.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Icon(Icons.location_on, color: statusColor, size: 20),
                  IconButton(
                    tooltip: 'Kayıt detayı',
                    icon: const Icon(Icons.open_in_new, size: 18),
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (_) => WorkRecordDialog(record: record),
                      );
                    },
                  ),
                ],
              ),
              if (record.workType.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(record.workType),
              ],
              if (record.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  record.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                'Sayfa ${record.page}',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _StatusChip(
                    label: record.beforeImageBase64 == null
                        ? 'Öncesi eksik'
                        : 'Öncesi var',
                    icon: Icons.photo_camera_outlined,
                  ),
                  _StatusChip(
                    label: record.isCompleted
                        ? 'Sonrası var'
                        : 'Sonrası bekliyor',
                    icon: record.isCompleted
                        ? Icons.check_circle_outline
                        : Icons.pending_outlined,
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

class _StatusChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _StatusChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 16), const SizedBox(width: 5), Text(label)],
      ),
    );
  }
}
