import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../models/recipe.dart';

class ShareService {
  static Future<void> shareRecipe(Recipe recipe) async {
    final String ingredientsList = recipe.ingredients
        .map((i) => '• $i')
        .join('\n');

    final String stepsList = recipe.steps
        .asMap()
        .map((i, step) => MapEntry(i, '${i+1}. $step'))
        .values
        .join('\n');

    final String message = '''
 *${recipe.title}*

 Описание:
${recipe.description}

 Ингредиенты:
$ingredientsList

 Приготовление:
$stepsList

 Категория: ${recipe.category}
    ''';

    await Share.share(message, subject: 'Рецепт: ${recipe.title}');
  }

  static Future<void> exportAllRecipes(List<Recipe> recipes, BuildContext context) async {
    try {
      final jsonData = json.encode(recipes.map((r) => r.toJson()).toList());
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/recipes_export_${DateTime.now().millisecondsSinceEpoch}.json');
      await file.writeAsString(jsonData, encoding: utf8);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Мои рецепты из кулинарной книги',
        subject: 'Экспорт рецептов',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка экспорта: $e')),
        );
      }
    }
  }

  static Future<List<Recipe>?> importRecipesFromJson(String jsonString) async {
    try {
      final List<dynamic> decoded = json.decode(jsonString);
      return decoded.map((item) => Recipe.fromJson(item)).toList();
    } catch (e) {
      return null;
    }
  }
}