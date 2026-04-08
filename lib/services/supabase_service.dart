import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/recipe.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  final SupabaseClient _client = Supabase.instance.client;
  BuildContext? _mountedContext;

  Stream<AuthState> get authState => _client.auth.onAuthStateChange;

  Session? get currentSession => _client.auth.currentSession;

  User? get currentUser => _client.auth.currentUser;

  void setContext(BuildContext context) {
    _mountedContext = context;
  }

  Future<User?> signUp(String email, String password, String displayName) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'display_name': displayName},
      );
      print('✅ SignUp successful for: $email');
      return response.user;
    } catch (e) {
      print('❌ SignUp error: $e');
      _showError('Ошибка регистрации: $e');
      return null;
    }
  }

  Future<User?> signIn(String email, String password) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      print('✅ SignIn successful for: $email');
      return response.user;
    } catch (e) {
      print('❌ SignIn error: $e');
      _showError('Ошибка входа: $e');
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
      print('✅ SignOut successful');
    } catch (e) {
      print('❌ SignOut error: $e');
      rethrow;
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
      print('✅ Reset password email sent to: $email');
    } catch (e) {
      print('❌ Reset password error: $e');
      _showError('Ошибка сброса пароля: $e');
      rethrow;
    }
  }

  Future<void> sendEmailVerification() async {
    try {
      final user = currentUser;
      if (user != null && user.email != null) {
        await _client.auth.resend(
          type: OtpType.email,
          email: user.email!,
        );
        print('✅ Verification email sent to: ${user.email}');
      }
    } catch (e) {
      print('❌ Send email verification error: $e');
      _showError('Ошибка отправки письма: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getUserData() async {
    final user = currentUser;
    if (user == null) return null;
    return user.userMetadata;
  }

  Future<List<Recipe>> getRecipes() async {
    try {
      final response = await _client
          .from('recipes')
          .select()
          .order('created_at', ascending: false);

      print('✅ Loaded ${response.length} recipes from DB');

      final List<Recipe> recipes = [];
      for (var data in response) {
        recipes.add(Recipe.fromSupabase(data));
      }

      return recipes;
    } catch (e) {
      print('❌ Get recipes error: $e');
      _showError('Ошибка загрузки рецептов: $e');
      return [];
    }
  }

  Future<Recipe?> addRecipe(Recipe recipe, {File? imageFile, File? videoFile}) async {
    try {
      final user = currentUser;
      if (user == null) throw Exception('User not logged in');

      print('📝 Adding recipe: ${recipe.title}');

      String? imageUrl;
      String? videoUrl;

      if (imageFile != null && recipe.recipeType == RecipeType.regular) {
        final fileExt = imageFile.path.split('.').last;
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        final storagePath = '${user.id}/$fileName';
        await _client.storage.from('recipes').upload(storagePath, imageFile);
        imageUrl = _client.storage.from('recipes').getPublicUrl(storagePath);
      }

      if (videoFile != null && recipe.recipeType == RecipeType.video) {
        final fileExt = videoFile.path.split('.').last;
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        final storagePath = '${user.id}/$fileName';
        await _client.storage.from('videos').upload(storagePath, videoFile);
        videoUrl = _client.storage.from('videos').getPublicUrl(storagePath);
      }

      final Map<String, dynamic> data = {
        'title': recipe.title,
        'description': '',
        'ingredients': recipe.ingredients,
        'steps': recipe.steps,
        'category': recipe.category,
        'recipe_type': recipe.recipeType.asString,
        'is_favorite': recipe.isFavorite,
        'user_id': user.id,
        'user_email': user.email ?? '',
        'user_name': user.userMetadata?['display_name'] ?? user.email?.split('@').first ?? 'User',
        'created_at': DateTime.now().toIso8601String(),
      };

      if (imageUrl != null) data['image_url'] = imageUrl;
      if (videoUrl != null) data['video_url'] = videoUrl;
      if (recipe.websiteUrl != null) data['website_url'] = recipe.websiteUrl;

      final response = await _client.from('recipes').insert(data).select().single();
      print('✅ Recipe saved: ${response['id']}');

      return Recipe.fromSupabase(response);
    } catch (e) {
      print('❌ Add recipe error: $e');
      return null;
    }
  }

  Future<Recipe?> updateRecipe(Recipe recipe, {File? imageFile, File? videoFile}) async {
    try {
      final user = currentUser;
      if (user == null) throw Exception('User not logged in');

      print('📝 Updating recipe: ${recipe.title}');

      String? imageUrl;
      String? videoUrl;

      if (imageFile != null && recipe.recipeType == RecipeType.regular) {
        final fileExt = imageFile.path.split('.').last;
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        final storagePath = '${user.id}/$fileName';
        await _client.storage.from('recipes').upload(storagePath, imageFile);
        imageUrl = _client.storage.from('recipes').getPublicUrl(storagePath);
      }

      if (videoFile != null && recipe.recipeType == RecipeType.video) {
        final fileExt = videoFile.path.split('.').last;
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        final storagePath = '${user.id}/$fileName';
        await _client.storage.from('videos').upload(storagePath, videoFile);
        videoUrl = _client.storage.from('videos').getPublicUrl(storagePath);
      }

      final Map<String, dynamic> data = {
        'title': recipe.title,
        'description': '',
        'ingredients': recipe.ingredients,
        'steps': recipe.steps,
        'category': recipe.category,
        'recipe_type': recipe.recipeType.asString,
        'is_favorite': recipe.isFavorite,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (imageUrl != null) data['image_url'] = imageUrl;
      if (videoUrl != null) data['video_url'] = videoUrl;
      if (recipe.websiteUrl != null) data['website_url'] = recipe.websiteUrl;

      final response = await _client
          .from('recipes')
          .update(data)
          .match({'id': recipe.id})
          .select()
          .single();

      print('✅ Recipe updated');
      return Recipe.fromSupabase(response);
    } catch (e) {
      print('❌ Update error: $e');
      return null;
    }
  }

  // Delete recipe
  Future<void> deleteRecipe(String recipeId) async {
    try {
      print('🗑️ Deleting recipe: $recipeId');
      await _client.from('recipes').delete().match({'id': recipeId});
      print('✅ Recipe deleted');
    } catch (e) {
      print('❌ Delete error: $e');
      rethrow;
    }
  }

  // Toggle favorite
  Future<void> toggleFavorite(String recipeId, bool isFavorite) async {
    try {
      await _client
          .from('recipes')
          .update({'is_favorite': isFavorite})
          .match({'id': recipeId});
      print('✅ Favorite toggled');
    } catch (e) {
      print('❌ Toggle favorite error: $e');
    }
  }

  void _showError(String message) {
    print('⚠️ Error: $message');
    if (_mountedContext != null) {
      ScaffoldMessenger.of(_mountedContext!).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }
}