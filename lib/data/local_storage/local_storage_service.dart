import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/construction_project.dart';

class LocalStorageService {
  static const String _keyProjects = 'construction_projects_v1';

  Future<void> saveProjects(List<ConstructionProject> projects) async {
    final prefs = await SharedPreferences.getInstance();
    final encodedData = jsonEncode(
      projects.map((project) => project.toJson()).toList(),
    );
    await prefs.setString(_keyProjects, encodedData);
  }

  Future<List<ConstructionProject>> loadProjects() async {
    final prefs = await SharedPreferences.getInstance();
    final encodedData = prefs.getString(_keyProjects);

    if (encodedData == null) {
      return [];
    }

    try {
      final decodedData = jsonDecode(encodedData);
      if (decodedData is! List) {
        return [];
      }

      return decodedData
          .whereType<Map>()
          .map(
            (item) =>
                ConstructionProject.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }
}
