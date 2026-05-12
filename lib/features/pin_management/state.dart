import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../data/local_storage/local_storage_service.dart';
import '../../data/models/construction_project.dart';
import '../../data/models/plan_point.dart';

class ProjectProvider extends ChangeNotifier {
  final LocalStorageService _storageService = LocalStorageService();

  List<ConstructionProject> _projects = [];
  String? _activeProjectId;
  String? _activeFloorId;
  bool _isLoading = true;
  String? _errorMessage;
  String? _selectedRecordId;
  int _currentPage = 1;
  int _documentVersion = 0;

  ProjectProvider() {
    _loadProjects();
  }

  List<ConstructionProject> get projects => _projects;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get selectedRecordId => _selectedRecordId;
  int get currentPage => _currentPage;
  int get documentVersion => _documentVersion;

  ConstructionProject? get activeProject {
    for (final project in _projects) {
      if (project.id == _activeProjectId) {
        return project;
      }
    }

    return _projects.isEmpty ? null : _projects.first;
  }

  FloorPlan? get activeFloor {
    final project = activeProject;
    if (project == null || project.floors.isEmpty) {
      return null;
    }

    for (final floor in project.floors) {
      if (floor.id == _activeFloorId) {
        return floor;
      }
    }

    return project.floors.first;
  }

  List<PlanPoint> get activeFloorRecords {
    final floor = activeFloor;
    if (floor == null) {
      return [];
    }

    return recordsForFloor(floor);
  }

  Future<void> _loadProjects() async {
    _isLoading = true;
    notifyListeners();

    _projects = await _storageService.loadProjects();
    if (_projects.isNotEmpty) {
      _activeProjectId = _projects.first.id;
      _activeFloorId = _projects.first.floors.isNotEmpty
          ? _projects.first.floors.first.id
          : null;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> createProject({
    required String name,
    required int floorCount,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || floorCount <= 0) {
      _errorMessage = 'Proje adı ve kat sayısı zorunlu.';
      notifyListeners();
      return;
    }

    final projectId = DateTime.now().microsecondsSinceEpoch.toString();
    final floors = List.generate(floorCount, (index) {
      final floorNumber = index + 1;
      return FloorPlan(
        id: '${projectId}_floor_$floorNumber',
        floorNumber: floorNumber,
        name: _defaultFloorName(floorNumber),
      );
    });

    final project = ConstructionProject(
      id: projectId,
      name: trimmedName,
      floorCount: floorCount,
      floors: floors,
    );

    _projects = [..._projects, project];
    _activeProjectId = project.id;
    _activeFloorId = floors.first.id;
    _errorMessage = null;
    _selectedRecordId = null;
    _currentPage = 1;
    _documentVersion++;
    await _save();
    notifyListeners();
  }

  void selectProject(String projectId) {
    if (_activeProjectId == projectId) {
      return;
    }

    final project = _projects.where((item) => item.id == projectId).firstOrNull;
    if (project == null) {
      return;
    }

    _activeProjectId = project.id;
    _activeFloorId = project.floors.isNotEmpty ? project.floors.first.id : null;
    _selectedRecordId = null;
    _currentPage = 1;
    _documentVersion++;
    notifyListeners();
  }

  void selectFloor(String floorId) {
    if (_activeFloorId == floorId) {
      return;
    }

    _activeFloorId = floorId;
    _selectedRecordId = null;
    _currentPage = 1;
    _documentVersion++;
    notifyListeners();
  }

  Future<void> pickPdfForActiveFloor({bool replaceExisting = false}) async {
    final floor = activeFloor;
    if (floor == null) {
      return;
    }

    if (floor.hasPdf && !replaceExisting) {
      _errorMessage =
          'Bu kat için zaten bir PDF planı var. Değiştirmek için ayrı PDF değiştir butonunu kullanın.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        withData: kIsWeb,
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      final file = result.files.single;
      final bytes = file.bytes;
      if (file.path == null && bytes == null) {
        _errorMessage = 'PDF dosyası okunamadı.';
        return;
      }

      final updatedFloor = floor.copyWith(
        pdfPath: file.path,
        pdfBase64: file.path == null && bytes != null
            ? base64Encode(bytes)
            : null,
        pdfFileName: file.name,
        pdfDocumentId: DateTime.now().microsecondsSinceEpoch.toString(),
        clearPdfPath: file.path == null,
        clearPdfBase64: file.path != null,
      );

      await _replaceActiveFloor(updatedFloor);
      _selectedRecordId = null;
      _currentPage = 1;
      _documentVersion++;
    } catch (error) {
      _errorMessage = 'PDF seçilemedi: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addRecord(PlanPoint record) async {
    final floor = activeFloor;
    final project = activeProject;
    if (project == null || floor == null) {
      return;
    }

    final updatedRecord = PlanPoint(
      id: record.id,
      projectId: project.id,
      floorId: floor.id,
      pdfDocumentId: floor.pdfDocumentId,
      xRelative: record.xRelative,
      yRelative: record.yRelative,
      page: record.page,
      title: record.title,
      workType: record.workType,
      description: record.description,
      beforeImageBase64: record.beforeImageBase64,
      afterImageBase64: record.afterImageBase64,
      createdAt: record.createdAt,
      updatedAt: DateTime.now(),
    );

    await _replaceActiveFloor(
      floor.copyWith(records: [...floor.records, updatedRecord]),
    );
    notifyListeners();
  }

  Future<void> updateRecord(PlanPoint record) async {
    final floor = _floorById(record.floorId);
    if (floor == null) {
      return;
    }

    final records = floor.records
        .map((item) => item.id == record.id ? record : item)
        .toList();
    await _replaceFloor(floor.copyWith(records: records));
    notifyListeners();
  }

  Future<void> removeRecord(PlanPoint record) async {
    final floor = _floorById(record.floorId);
    if (floor == null) {
      return;
    }

    final records = floor.records
        .where((item) => item.id != record.id)
        .toList();
    await _replaceFloor(floor.copyWith(records: records));
    if (_selectedRecordId == record.id) {
      _selectedRecordId = null;
    }
    notifyListeners();
  }

  List<PlanPoint> recordsForPage(int page) {
    return activeFloorRecords.where((record) => record.page == page).toList();
  }

  List<PlanPoint> recordsForFloor(FloorPlan floor) {
    return floor.records.where((record) {
      if (!floor.hasPdf) {
        return false;
      }

      if (floor.pdfDocumentId == null) {
        return record.pdfDocumentId == null;
      }

      return record.pdfDocumentId == floor.pdfDocumentId;
    }).toList();
  }

  int recordCountForFloor(FloorPlan floor) {
    return recordsForFloor(floor).length;
  }

  int completedRecordCountForFloor(FloorPlan floor) {
    return recordsForFloor(floor).where((record) => record.isCompleted).length;
  }

  int recordCountForProject(ConstructionProject project) {
    return project.floors.fold(
      0,
      (total, floor) => total + recordCountForFloor(floor),
    );
  }

  int completedRecordCountForProject(ConstructionProject project) {
    return project.floors.fold(
      0,
      (total, floor) => total + completedRecordCountForFloor(floor),
    );
  }

  void selectRecord(String? recordId) {
    if (_selectedRecordId == recordId) {
      return;
    }

    _selectedRecordId = recordId;
    notifyListeners();
  }

  void setCurrentPage(int page) {
    if (_currentPage == page) {
      return;
    }

    _currentPage = page;
    notifyListeners();
  }

  void setError(Object error) {
    _errorMessage = 'PDF yüklenirken bir hata oluştu: $error';
    notifyListeners();
  }

  Future<void> _replaceActiveFloor(FloorPlan updatedFloor) {
    return _replaceFloor(updatedFloor);
  }

  Future<void> _replaceFloor(FloorPlan updatedFloor) async {
    final project = _projects
        .where(
          (item) => item.floors.any((floor) => floor.id == updatedFloor.id),
        )
        .firstOrNull;

    if (project == null) {
      return;
    }

    final updatedFloors = project.floors
        .map((floor) => floor.id == updatedFloor.id ? updatedFloor : floor)
        .toList();
    final updatedProject = project.copyWith(floors: updatedFloors);

    _projects = _projects
        .map((item) => item.id == updatedProject.id ? updatedProject : item)
        .toList();
    await _save();
  }

  FloorPlan? _floorById(String floorId) {
    for (final project in _projects) {
      for (final floor in project.floors) {
        if (floor.id == floorId) {
          return floor;
        }
      }
    }

    return null;
  }

  Future<void> _save() {
    return _storageService.saveProjects(_projects);
  }

  String _defaultFloorName(int floorNumber) {
    if (floorNumber == 1) {
      return 'Zemin Kat';
    }

    return '${floorNumber - 1}. Kat';
  }
}
