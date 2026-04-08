import 'package:flutter/material.dart';

class AppConstants {
  static const Color primaryColor = Colors.green;
  static const Color accentColor = Colors.orange;
  static const Color backgroundColor = Colors.white;
  static const Color cardBackgroundColor = Colors.white;

  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  static const double cardBorderRadius = 12.0;
  static const double imageHeight = 200.0;

  static const Duration animationDuration = Duration(milliseconds: 300);

  static const String appTitle = 'Кулинарная книга';
  static const String noRecipes = 'Нет рецептов';
  static const String addRecipe = 'Добавить рецепт';
  static const String editRecipe = 'Редактировать рецепт';
  static const String deleteRecipe = 'Удалить рецепт';
  static const String favorites = 'Избранное';
  static const String share = 'Поделиться';

  static const String confirmDelete = 'Вы уверены, что хотите удалить этот рецепт?';
  static const String recipeDeleted = 'Рецепт удален';
  static const String recipeSaved = 'Рецепт сохранен';
  static const String fillAllFields = 'Пожалуйста, заполните все обязательные поля';
}