import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../data/database_provider.dart';
import '../models/category_model.dart';

class CategoryRepository {
  final DatabaseProvider _db = DatabaseProvider();
  static const String _baseUrl = 'https://appskilltest.zybotech.in';

  Future<void> insertCategory(Category category) async {
    await _db.insertCategory(category.toMap());
  }

  Future<List<Category>> getCategories() async {
    final maps = await _db.getCategories();
    return maps.map((map) => Category.fromMap(map)).toList();
  }

  Future<void> softDeleteCategory(String id) async {
    await _db.softDeleteCategory(id);
  }

  Future<List<Category>> getUnsyncedCategories() async {
    final maps = await _db.getUnsyncedCategories();
    return maps.map((map) => Category.fromMap(map)).toList();
  }

  Future<List<Category>> getDeletedCategories() async {
    final maps = await _db.getDeletedCategories();
    return maps.map((map) => Category.fromMap(map)).toList();
  }

  Future<void> hardDeleteCategories(List<String> ids) async {
    if (ids.isEmpty) return;
    await _db.hardDeleteCategories(ids);
  }

  Future<void> markCategoriesSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    await _db.markCategoriesSynced(ids);
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<bool> syncCategoriesToCloud(List<Category> categories) async {
    if (categories.isEmpty) return true;
    final token = await _getToken();

    for (final category in categories) {
      final response = await http.post(
        Uri.parse('$_baseUrl/categories/add/'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Token $token',
        },
        body: jsonEncode(category.toJson()),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        return false;
      }
    }
    return true;
  }

  Future<bool> deleteFromCloud(List<String> ids) async {
    if (ids.isEmpty) return true;
    final token = await _getToken();

    final response = await http.delete(
      Uri.parse('$_baseUrl/categories/delete/'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
      body: jsonEncode({'ids': ids}),
    );

    return response.statusCode == 200;
  }

  Future<void> pullFromCloud() async {
    final token = await _getToken();

    final response = await http.get(
      Uri.parse('$_baseUrl/categories/'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
    );

    if (response.statusCode != 200) {
      return;
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final List<dynamic> categoriesJson =
        (decoded['categories'] as List<dynamic>? ?? const []);

    for (final item in categoriesJson) {
      final map = item as Map<String, dynamic>;
      final category = Category(
        id: map['id']?.toString() ?? '',
        name: map['name']?.toString() ?? '',
        isSynced: true,
        isDeleted: false,
      );
      if (category.id.isEmpty || category.name.isEmpty) continue;

      await _db.insertCategory(category.toMap());
    }
  }
}
