import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../core/utils.dart';
import '../../../data/models/plan_point.dart';
import '../state.dart';
import 'widgets.dart';

class AddWorkRecordDialog extends StatefulWidget {
  final double xRel;
  final double yRel;
  final int page;

  const AddWorkRecordDialog({
    super.key,
    required this.xRel,
    required this.yRel,
    required this.page,
  });

  @override
  State<AddWorkRecordDialog> createState() => _AddWorkRecordDialogState();
}

class _AddWorkRecordDialogState extends State<AddWorkRecordDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _workTypeController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  String? _beforeImageBase64;
  String? _afterImageBase64;
  String? _errorText;
  bool _isSaving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _workTypeController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProjectProvider>();
    final floor = provider.activeFloor;

    return AlertDialog(
      title: Text('${floor?.name ?? 'Kat'} İş Kaydı'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sayfa ${widget.page} üzerindeki seçili noktaya iş kaydı açılıyor.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSizes.paddingMedium),
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'İş başlığı',
                  hintText: 'Örn. Duvar kırımı, tesisat geçişi, sıva tamiri',
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppSizes.paddingMedium),
              TextField(
                controller: _workTypeController,
                decoration: const InputDecoration(
                  labelText: 'İmalat / ekip',
                  hintText: 'Örn. Elektrik, mekanik, kaba yapı',
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppSizes.paddingMedium),
              TextField(
                controller: _descController,
                decoration: const InputDecoration(
                  hintText: AppStrings.addNoteHint,
                ),
                maxLines: 3,
              ),
              const SizedBox(height: AppSizes.paddingLarge),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 520;

                  final before = PhotoCaptureSlot(
                    title: 'İşlem Öncesi',
                    imageBase64: _beforeImageBase64,
                    requiredPhoto: true,
                    onCamera: () => _pickBefore(ImageUtils.takePhoto),
                    onGallery: () =>
                        _pickBefore(ImageUtils.pickImageFromGallery),
                    onRemove: () => setState(() => _beforeImageBase64 = null),
                  );
                  final after = PhotoCaptureSlot(
                    title: 'İşlem Sonrası',
                    imageBase64: _afterImageBase64,
                    onCamera: () => _pickAfter(ImageUtils.takePhoto),
                    onGallery: () =>
                        _pickAfter(ImageUtils.pickImageFromGallery),
                    onRemove: () => setState(() => _afterImageBase64 = null),
                  );

                  if (compact) {
                    return Column(
                      children: [
                        before,
                        const SizedBox(height: AppSizes.paddingMedium),
                        after,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: before),
                      const SizedBox(width: AppSizes.paddingMedium),
                      Expanded(child: after),
                    ],
                  );
                },
              ),
              if (_errorText != null) ...[
                const SizedBox(height: AppSizes.paddingMedium),
                Text(
                  _errorText!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text(AppStrings.cancelButton),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _saveRecord,
          child: _isSaving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text(AppStrings.saveButton),
        ),
      ],
    );
  }

  Future<void> _pickBefore(Future<String?> Function() picker) async {
    final imageBase64 = await picker();
    if (!mounted || imageBase64 == null) {
      return;
    }

    setState(() => _beforeImageBase64 = imageBase64);
  }

  Future<void> _pickAfter(Future<String?> Function() picker) async {
    final imageBase64 = await picker();
    if (!mounted || imageBase64 == null) {
      return;
    }

    setState(() => _afterImageBase64 = imageBase64);
  }

  Future<void> _saveRecord() async {
    final provider = context.read<ProjectProvider>();
    final project = provider.activeProject;
    final floor = provider.activeFloor;

    if (project == null || floor == null) {
      return;
    }

    if (_beforeImageBase64 == null) {
      setState(() => _errorText = 'İşlem öncesi fotoğrafı ekleyin.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final navigator = Navigator.of(context);
    final record = PlanPoint(
      projectId: project.id,
      floorId: floor.id,
      xRelative: widget.xRel,
      yRelative: widget.yRel,
      page: widget.page,
      title: _titleController.text.trim(),
      workType: _workTypeController.text.trim(),
      description: _descController.text.trim(),
      beforeImageBase64: _beforeImageBase64,
      afterImageBase64: _afterImageBase64,
    );

    await provider.addRecord(record);

    if (!mounted) {
      return;
    }

    navigator.pop();
  }
}

class WorkRecordDialog extends StatefulWidget {
  final PlanPoint record;

  const WorkRecordDialog({super.key, required this.record});

  @override
  State<WorkRecordDialog> createState() => _WorkRecordDialogState();
}

class _WorkRecordDialogState extends State<WorkRecordDialog> {
  late PlanPoint _record = widget.record;
  bool _isUpdating = false;

  @override
  Widget build(BuildContext context) {
    final beforeImage = _record.beforeImageBytes;
    final afterImage = _record.afterImageBytes;

    return AlertDialog(
      title: Text(_record.title.isEmpty ? 'İş Kaydı' : _record.title),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoPill(label: 'Sayfa ${_record.page}'),
                  _InfoPill(
                    label: _record.isCompleted
                        ? 'Tamamlandı'
                        : 'Sonrası bekliyor',
                    color: _record.isCompleted
                        ? Colors.green.shade700
                        : Theme.of(context).colorScheme.secondary,
                  ),
                  if (_record.workType.isNotEmpty)
                    _InfoPill(label: _record.workType),
                ],
              ),
              if (_record.description.isNotEmpty) ...[
                const SizedBox(height: AppSizes.paddingMedium),
                Text(_record.description),
              ],
              const SizedBox(height: AppSizes.paddingLarge),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 540;
                  final before = RecordImagePanel(
                    title: 'İşlem Öncesi',
                    imageBytes: beforeImage,
                  );
                  final after = RecordImagePanel(
                    title: 'İşlem Sonrası',
                    imageBytes: afterImage,
                    emptyText: 'Sonrası fotoğrafı henüz eklenmedi.',
                    actions: [
                      IconButton(
                        tooltip: AppStrings.takePhoto,
                        onPressed: _isUpdating
                            ? null
                            : () => _updateAfterImage(ImageUtils.takePhoto),
                        icon: const Icon(Icons.camera_alt),
                      ),
                      IconButton(
                        tooltip: AppStrings.pickFromGallery,
                        onPressed: _isUpdating
                            ? null
                            : () => _updateAfterImage(
                                ImageUtils.pickImageFromGallery,
                              ),
                        icon: const Icon(Icons.photo_library),
                      ),
                    ],
                  );

                  if (compact) {
                    return Column(
                      children: [
                        before,
                        const SizedBox(height: AppSizes.paddingMedium),
                        after,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: before),
                      const SizedBox(width: AppSizes.paddingMedium),
                      Expanded(child: after),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isUpdating ? null : _deleteRecord,
          child: const Text(
            AppStrings.deleteButton,
            style: TextStyle(color: Colors.red),
          ),
        ),
        ElevatedButton(
          onPressed: _isUpdating ? null : () => Navigator.pop(context),
          child: const Text(AppStrings.closeButton),
        ),
      ],
    );
  }

  Future<void> _updateAfterImage(Future<String?> Function() picker) async {
    final imageBase64 = await picker();
    if (!mounted || imageBase64 == null) {
      return;
    }

    setState(() => _isUpdating = true);

    final updatedRecord = _record.copyWith(afterImageBase64: imageBase64);
    await context.read<ProjectProvider>().updateRecord(updatedRecord);

    if (!mounted) {
      return;
    }

    setState(() {
      _record = updatedRecord;
      _isUpdating = false;
    });
  }

  Future<void> _deleteRecord() async {
    final provider = context.read<ProjectProvider>();
    final navigator = Navigator.of(context);
    await provider.removeRecord(_record);
    navigator.pop();
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final Color? color;

  const _InfoPill({required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: TextStyle(color: foreground)),
    );
  }
}
