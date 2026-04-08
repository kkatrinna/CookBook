import 'package:flutter/material.dart';

enum MealCategory {
  hot,
  salad,
  soup,
  snacks,
  baking,
  dessert,
  drinks,
  preserves,
  sauces;

  String get displayName {
    switch (this) {
      case MealCategory.hot:
        return 'Горячее';
      case MealCategory.salad:
        return 'Салат';
      case MealCategory.soup:
        return 'Суп';
      case MealCategory.snacks:
        return 'Закуски';
      case MealCategory.baking:
        return 'Выпечка';
      case MealCategory.dessert:
        return 'Десерты';
      case MealCategory.drinks:
        return 'Напитки';
      case MealCategory.preserves:
        return 'Заготовки';
      case MealCategory.sauces:
        return 'Соусы';
    }
  }

  IconData get icon {
    switch (this) {
      case MealCategory.hot:
        return Icons.restaurant;
      case MealCategory.salad:
        return Icons.emoji_food_beverage;
      case MealCategory.soup:
        return Icons.free_breakfast;
      case MealCategory.snacks:
        return Icons.lunch_dining;
      case MealCategory.baking:
        return Icons.bakery_dining;
      case MealCategory.dessert:
        return Icons.cake;
      case MealCategory.drinks:
        return Icons.local_drink;
      case MealCategory.preserves:
        return Icons.kitchen;
      case MealCategory.sauces:
        return Icons.science;
    }
  }
}