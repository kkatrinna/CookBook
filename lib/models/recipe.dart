import 'package:uuid/uuid.dart';

enum RecipeType {
  regular,
  video,
  link;

  String get displayName {
    switch (this) {
      case RecipeType.regular:
        return 'Обычный рецепт';
      case RecipeType.video:
        return 'Видеорецепт';
      case RecipeType.link:
        return 'Рецепт по ссылке';
    }
  }

  String get asString => toString().split('.').last;

  static RecipeType fromString(String value) {
    return RecipeType.values.firstWhere(
          (e) => e.asString == value,
      orElse: () => RecipeType.regular,
    );
  }
}

class Recipe {
  final String id;
  final String title;
  final String? imagePath;
  final String? videoPath;
  final String? websiteUrl;
  final String description;
  final List<String> ingredients;
  final List<String> steps;
  final String category;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final RecipeType recipeType;
  final String? userId;
  final String? userEmail;
  final String? userName;

  Recipe({
    String? id,
    required this.title,
    this.imagePath,
    this.videoPath,
    this.websiteUrl,
    required this.description,
    required this.ingredients,
    required this.steps,
    required this.category,
    this.isFavorite = false,
    DateTime? createdAt,
    this.updatedAt,
    this.recipeType = RecipeType.regular,
    this.userId,
    this.userEmail,
    this.userName,
  }) : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toSupabase() => {
    'id': id,
    'title': title,
    'image_url': imagePath,
    'video_url': videoPath,
    'website_url': websiteUrl,
    'description': description,
    'ingredients': ingredients,
    'steps': steps,
    'category': category,
    'is_favorite': isFavorite,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
    'recipe_type': recipeType.asString,
    'user_id': userId,
    'user_email': userEmail,
    'user_name': userName,
  };

  factory Recipe.fromSupabase(Map<String, dynamic> json) => Recipe(
    id: json['id'],
    title: json['title'] ?? '',
    imagePath: json['image_url'],
    videoPath: json['video_url'],
    websiteUrl: json['website_url'],
    description: json['description'] ?? '',
    ingredients: List<String>.from(json['ingredients'] ?? []),
    steps: List<String>.from(json['steps'] ?? []),
    category: json['category'] ?? '',
    isFavorite: json['is_favorite'] ?? false,
    createdAt: json['created_at'] != null
        ? DateTime.parse(json['created_at'])
        : DateTime.now(),
    updatedAt: json['updated_at'] != null
        ? DateTime.parse(json['updated_at'])
        : null,
    recipeType: RecipeType.fromString(json['recipe_type'] ?? 'regular'),
    userId: json['user_id'],
    userEmail: json['user_email'],
    userName: json['user_name'],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'imagePath': imagePath,
    'videoPath': videoPath,
    'websiteUrl': websiteUrl,
    'description': description,
    'ingredients': ingredients,
    'steps': steps,
    'category': category,
    'isFavorite': isFavorite,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
    'recipeType': recipeType.index,
    'userId': userId,
    'userEmail': userEmail,
    'userName': userName,
  };

  factory Recipe.fromJson(Map<String, dynamic> json) => Recipe(
    id: json['id'],
    title: json['title'],
    imagePath: json['imagePath'],
    videoPath: json['videoPath'],
    websiteUrl: json['websiteUrl'],
    description: json['description'],
    ingredients: List<String>.from(json['ingredients']),
    steps: List<String>.from(json['steps']),
    category: json['category'],
    isFavorite: json['isFavorite'] ?? false,
    createdAt: DateTime.parse(json['createdAt']),
    updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
    recipeType: RecipeType.values[json['recipeType'] ?? 0],
    userId: json['userId'],
    userEmail: json['userEmail'],
    userName: json['userName'],
  );

  Recipe copyWith({
    String? title,
    String? imagePath,
    String? videoPath,
    String? websiteUrl,
    String? description,
    List<String>? ingredients,
    List<String>? steps,
    String? category,
    bool? isFavorite,
    RecipeType? recipeType,
    DateTime? updatedAt,
    String? userId,
    String? userEmail,
    String? userName,
  }) {
    return Recipe(
      id: id,
      title: title ?? this.title,
      imagePath: imagePath ?? this.imagePath,
      videoPath: videoPath ?? this.videoPath,
      websiteUrl: websiteUrl ?? this.websiteUrl,
      description: description ?? this.description,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      category: category ?? this.category,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      recipeType: recipeType ?? this.recipeType,
      userId: userId ?? this.userId,
      userEmail: userEmail ?? this.userEmail,
      userName: userName ?? this.userName,
    );
  }

  Recipe copyWithFavorite({required bool isFavorite}) {
    return Recipe(
      id: id,
      title: title,
      imagePath: imagePath,
      videoPath: videoPath,
      websiteUrl: websiteUrl,
      description: description,
      ingredients: ingredients,
      steps: steps,
      category: category,
      isFavorite: isFavorite,
      createdAt: createdAt,
      updatedAt: updatedAt,
      recipeType: recipeType,
      userId: userId,
      userEmail: userEmail,
      userName: userName,
    );
  }
}