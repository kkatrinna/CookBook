import 'package:flutter/material.dart';
import '../models/category.dart';
import '../models/recipe.dart';
import '../services/supabase_service.dart';
import '../services/share_service.dart';
import '../widgets/recipe_card.dart';
import '../utils/constants.dart';
import 'add_edit_recipe_screen.dart';
import 'favorites_screen.dart';
import 'recipe_detail_screen.dart';
import 'auth_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Recipe> _recipes = [];
  List<Recipe> _filteredRecipesList = [];
  MealCategory? _selectedCategory;
  final SupabaseService _supabaseService = SupabaseService();
  bool _isLoading = true;
  bool _isDeleting = false;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadRecipes();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.toLowerCase();
      _applyFilters();
    });
  }

  void _applyFilters() {
    List<Recipe> filtered = List.from(_recipes);

    if (_selectedCategory != null) {
      filtered = filtered
          .where((r) => r.category == _selectedCategory!.displayName)
          .toList();
    }

    // Фильтр по поиску
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((recipe) {
        return recipe.title.toLowerCase().contains(_searchQuery) ||
            recipe.ingredients.any((i) => i.toLowerCase().contains(_searchQuery)) ||
            recipe.category.toLowerCase().contains(_searchQuery);
      }).toList();
    }

    _filteredRecipesList = filtered;
  }

  Future<void> _loadRecipes() async {
    setState(() => _isLoading = true);

    try {
      final recipes = await _supabaseService.getRecipes();
      final uniqueMap = <String, Recipe>{};
      for (var recipe in recipes) {
        uniqueMap[recipe.id] = recipe;
      }
      _recipes = uniqueMap.values.toList();
      _applyFilters();
    } catch (e) {
      print('❌ Load error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Recipe> get _favoriteRecipes {
    return _recipes.where((r) => r.isFavorite).toList();
  }

  Future<void> _addOrEditRecipe({Recipe? recipe}) async {
    final result = await Navigator.push<Recipe>(
      context,
      MaterialPageRoute(builder: (context) => AddEditRecipeScreen(recipe: recipe)),
    );

    if (result != null) {
      await _loadRecipes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppConstants.recipeSaved)),
        );
      }
    }
  }

  void _showDeleteDialog(Recipe recipe) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удаление рецепта'),
        content: Text('Вы уверены, что хотите удалить рецепт "${recipe.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _deleteRecipe(recipe);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteRecipe(Recipe recipe) async {
    if (_isDeleting) return;
    _isDeleting = true;

    try {
      await _supabaseService.deleteRecipe(recipe.id);
      await _loadRecipes();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppConstants.recipeDeleted)),
        );
      }
    } catch (e) {
      print('❌ Delete error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка удаления: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      _isDeleting = false;
    }
  }

  Future<void> _toggleFavorite(Recipe recipe) async {
    final newFavoriteStatus = !recipe.isFavorite;
    await _supabaseService.toggleFavorite(recipe.id, newFavoriteStatus);
    // Обновляем локально
    setState(() {
      final index = _recipes.indexWhere((r) => r.id == recipe.id);
      if (index != -1) {
        _recipes[index] = recipe.copyWith(isFavorite: newFavoriteStatus);
      }
      _applyFilters();
    });
  }

  Future<void> _logout() async {
    await _supabaseService.signOut();
    if (mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const AuthScreen()));
    }
  }

  void _showProfileDialog() {
    final user = _supabaseService.currentUser;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Профиль'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(radius: 40, child: Icon(Icons.person, size: 50)),
            const SizedBox(height: 16),
            Text(user?.userMetadata?['display_name'] ?? 'Без имени'),
            const SizedBox(height: 8),
            Text(user?.email ?? ''),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Закрыть')),
        ],
      ),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _applyFilters();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appTitle),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.favorite),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => FavoritesScreen(
                    recipes: _favoriteRecipes,
                    onToggleFavorite: _toggleFavorite,
                  )),
                ),
              ),
              if (_favoriteRecipes.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '${_favoriteRecipes.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _recipes.isEmpty ? null : () => ShareService.exportAllRecipes(_recipes, context),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                color: AppConstants.primaryColor,
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _showProfileDialog,
                      child: const CircleAvatar(radius: 40, backgroundColor: Colors.white, child: Icon(Icons.person, size: 50)),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _supabaseService.currentUser?.userMetadata?['display_name'] ?? 'Пользователь',
                      style: const TextStyle(color: Colors.white, fontSize: 20),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.person),
                      title: const Text('Профиль'),
                      onTap: () { Navigator.pop(context); _showProfileDialog(); },
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: const Text('О приложении'),
                      onTap: () {
                        Navigator.pop(context);
                        _showAboutDialog();
                      },
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.logout, color: Colors.red),
                      title: const Text('Выйти', style: TextStyle(color: Colors.red)),
                      onTap: _logout,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadRecipes,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.defaultPadding),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Поиск рецептов...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: _clearSearch,
                  )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
            ),
            // Категории
            Container(
              height: 90,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppConstants.defaultPadding),
                itemCount: MealCategory.values.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return FilterChip(
                      label: const Text('Все'),
                      selected: _selectedCategory == null,
                      onSelected: (_) => setState(() {
                        _selectedCategory = null;
                        _applyFilters();
                      }),
                      backgroundColor: Colors.grey[200],
                      selectedColor: AppConstants.primaryColor.withValues(alpha: 0.2),
                      checkmarkColor: AppConstants.primaryColor,
                    );
                  }
                  final category = MealCategory.values[index - 1];
                  return FilterChip(
                    avatar: Icon(
                      category.icon,
                      size: 18,
                      color: _selectedCategory == category
                          ? AppConstants.primaryColor
                          : Colors.grey[600],
                    ),
                    label: Text(category.displayName),
                    selected: _selectedCategory == category,
                    onSelected: (_) => setState(() {
                      _selectedCategory = category;
                      _applyFilters();
                    }),
                    backgroundColor: Colors.grey[200],
                    selectedColor: AppConstants.primaryColor.withValues(alpha: 0.2),
                    checkmarkColor: AppConstants.primaryColor,
                  );
                },
              ),
            ),
            // Результат поиска
            Expanded(
              child: _filteredRecipesList.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _searchQuery.isNotEmpty ? Icons.search_off : Icons.restaurant_menu,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _searchQuery.isNotEmpty
                          ? 'Ничего не найдено по запросу\n"$_searchQuery"'
                          : AppConstants.noRecipes,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    if (_searchQuery.isNotEmpty)
                      ElevatedButton.icon(
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.clear),
                        label: const Text('Очистить поиск'),
                      )
                    else
                      ElevatedButton.icon(
                        onPressed: () => _addOrEditRecipe(),
                        icon: const Icon(Icons.add),
                        label: const Text(AppConstants.addRecipe),
                      ),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.all(AppConstants.defaultPadding),
                itemCount: _filteredRecipesList.length,
                itemBuilder: (context, index) {
                  final recipe = _filteredRecipesList[index];
                  return RecipeCard(
                    recipe: recipe,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RecipeDetailScreen(
                          recipe: recipe,
                          onFavoriteToggle: () => _toggleFavorite(recipe),
                          onEdit: () => _addOrEditRecipe(recipe: recipe),
                          onDelete: () => _deleteRecipe(recipe),
                        ),
                      ),
                    ),
                    onFavoriteToggle: () => _toggleFavorite(recipe),
                    onLongPress: () => _showDeleteDialog(recipe),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addOrEditRecipe(),
        child: const Icon(Icons.add),
        backgroundColor: AppConstants.primaryColor,
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('О приложении'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.restaurant, size: 48),
            SizedBox(height: 16),
            Text(
              'Кулинарная книга',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Приложение для хранения и организации рецептов',
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }
}