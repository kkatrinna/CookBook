import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../models/category.dart';
import '../models/recipe.dart';
import '../services/supabase_service.dart';
import '../utils/constants.dart';

class AddEditRecipeScreen extends StatefulWidget {
  final Recipe? recipe;

  const AddEditRecipeScreen({super.key, this.recipe});

  @override
  State<AddEditRecipeScreen> createState() => _AddEditRecipeScreenState();
}

class _AddEditRecipeScreenState extends State<AddEditRecipeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _ingredientsController = TextEditingController();
  final _stepsController = TextEditingController();
  final _websiteUrlController = TextEditingController();

  RecipeType _selectedRecipeType = RecipeType.regular;
  MealCategory? _selectedCategory;
  File? _imageFile;
  File? _videoFile;
  VideoPlayerController? _videoController;

  final SupabaseService _supabaseService = SupabaseService();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.recipe != null) {
      _titleController.text = widget.recipe!.title;
      _ingredientsController.text = widget.recipe!.ingredients.join('\n');
      _stepsController.text = widget.recipe!.steps.join('\n');
      _selectedCategory = MealCategory.values.firstWhere(
            (c) => c.displayName == widget.recipe!.category,
        orElse: () => MealCategory.hot,
      );
      _selectedRecipeType = widget.recipe!.recipeType;

      if (widget.recipe!.websiteUrl != null) {
        _websiteUrlController.text = widget.recipe!.websiteUrl!;
      }

      if (widget.recipe!.videoPath != null) {
        _videoFile = File(widget.recipe!.videoPath!);
        _initVideoPlayer();
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _ingredientsController.dispose();
    _stepsController.dispose();
    _websiteUrlController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _initVideoPlayer() async {
    if (_videoFile != null) {
      _videoController = VideoPlayerController.file(_videoFile!);
      await _videoController!.initialize();
      if (mounted) setState(() {});
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked != null && mounted) {
      setState(() => _imageFile = File(picked.path));
    }
  }

  Future<void> _pickVideo() async {
    final picker = ImagePicker();
    final picked = await picker.pickVideo(source: ImageSource.gallery);
    if (picked != null && mounted) {
      setState(() {
        _videoFile = File(picked.path);
      });
      await _initVideoPlayer();
    }
  }

  Future<void> _removeImage() async {
    if (mounted) setState(() => _imageFile = null);
  }

  Future<void> _removeVideo() async {
    if (mounted) {
      setState(() {
        _videoFile = null;
        _videoController?.dispose();
        _videoController = null;
      });
    }
  }

  Future<void> _saveRecipe() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Заполните обязательные поля')),
        );
      }
      return;
    }

    if (_selectedCategory == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Выберите категорию')),
        );
      }
      return;
    }

    if (_selectedRecipeType == RecipeType.link && _websiteUrlController.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Введите ссылку на рецепт')),
        );
      }
      return;
    }

    if (_selectedRecipeType == RecipeType.video && _videoFile == null && widget.recipe?.videoPath == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Добавьте видео')),
        );
      }
      return;
    }

    setState(() => _isSaving = true);

    try {
      final ingredients = (_selectedRecipeType == RecipeType.regular || _selectedRecipeType == RecipeType.video)
          ? _ingredientsController.text
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .toList()
          .cast<String>()
          : <String>[];

      final steps = _selectedRecipeType == RecipeType.regular
          ? _stepsController.text
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .toList()
          .cast<String>()
          : <String>[];

      if (_selectedRecipeType == RecipeType.regular) {
        if (ingredients.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Добавьте хотя бы один ингредиент')),
            );
            setState(() => _isSaving = false);
          }
          return;
        }

        if (steps.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Добавьте хотя бы один шаг приготовления')),
            );
            setState(() => _isSaving = false);
          }
          return;
        }
      }

      final recipe = Recipe(
        id: widget.recipe?.id,
        title: _titleController.text.trim(),
        imagePath: widget.recipe?.imagePath,
        videoPath: widget.recipe?.videoPath,
        websiteUrl: _selectedRecipeType == RecipeType.link
            ? _websiteUrlController.text.trim()
            : null,
        description: '',
        ingredients: ingredients,
        steps: steps,
        category: _selectedCategory!.displayName,
        isFavorite: widget.recipe?.isFavorite ?? false,
        createdAt: widget.recipe?.createdAt,
        recipeType: _selectedRecipeType,
      );

      Recipe? savedRecipe;

      print('📝 Saving recipe: ${recipe.title}');
      print('📝 Recipe type: ${recipe.recipeType}');
      print('📝 Ingredients: ${ingredients.length}');

      if (widget.recipe == null) {
        savedRecipe = await _supabaseService.addRecipe(
          recipe,
          imageFile: _selectedRecipeType == RecipeType.regular ? _imageFile : null,
          videoFile: _selectedRecipeType == RecipeType.video ? _videoFile : null,
        );
      } else {
        savedRecipe = await _supabaseService.updateRecipe(
          recipe,
          imageFile: _selectedRecipeType == RecipeType.regular ? _imageFile : null,
          videoFile: _selectedRecipeType == RecipeType.video ? _videoFile : null,
        );
      }

      if (savedRecipe != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Рецепт успешно сохранён!'),
            backgroundColor: Colors.green,
          ),
        );
        await Future.delayed(const Duration(milliseconds: 300));
        if (mounted) {
          Navigator.pop(context, savedRecipe);
        }
      } else if (mounted) {
        throw Exception('Не удалось сохранить рецепт');
      }
    } catch (e) {
      print('❌ Save recipe error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка сохранения: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.recipe == null ? 'Новый рецепт' : 'Редактирование'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.defaultPadding),
          children: [
            // Тип рецепта
            const Text(
              'Тип рецепта',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SegmentedButton<RecipeType>(
              segments: const [
                ButtonSegment(
                    value: RecipeType.regular,
                    label: Text('📖 Обычный'),
                    icon: Icon(Icons.menu_book)
                ),
                ButtonSegment(
                    value: RecipeType.video,
                    label: Text('🎬 Видео'),
                    icon: Icon(Icons.videocam)
                ),
                ButtonSegment(
                    value: RecipeType.link,
                    label: Text('🔗 Ссылка'),
                    icon: Icon(Icons.link)
                ),
              ],
              selected: {_selectedRecipeType},
              onSelectionChanged: (Set<RecipeType> selection) {
                setState(() {
                  _selectedRecipeType = selection.first;
                  if (_selectedRecipeType != RecipeType.regular) {
                    _imageFile = null;
                  }
                  if (_selectedRecipeType != RecipeType.video) {
                    _videoFile = null;
                  }
                });
              },
            ),
            const SizedBox(height: AppConstants.defaultPadding),

            if (_selectedRecipeType == RecipeType.regular) ...[
              const Text(
                'Фото',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(AppConstants.cardBorderRadius),
                    image: _imageFile != null
                        ? DecorationImage(
                      image: FileImage(_imageFile!),
                      fit: BoxFit.cover,
                    )
                        : (widget.recipe?.imagePath != null && _imageFile == null && _selectedRecipeType == RecipeType.regular
                        ? DecorationImage(
                      image: FileImage(File(widget.recipe!.imagePath!)),
                      fit: BoxFit.cover,
                    )
                        : null),
                  ),
                  child: (_imageFile == null && (widget.recipe?.imagePath == null || _selectedRecipeType != RecipeType.regular))
                      ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate,
                        size: 50,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Нажмите для добавления фото',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  )
                      : Stack(
                    children: [
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.white),
                          onPressed: _removeImage,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.defaultPadding),
            ],

            if (_selectedRecipeType == RecipeType.video) ...[
              const Text(
                'Видео *',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickVideo,
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(AppConstants.cardBorderRadius),
                  ),
                  child: _videoFile != null && _videoController != null && _videoController!.value.isInitialized
                      ? Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppConstants.cardBorderRadius),
                        child: VideoPlayer(_videoController!),
                      ),
                      Center(
                        child: IconButton(
                          icon: Icon(
                            _videoController!.value.isPlaying ? Icons.pause : Icons.play_arrow,
                            size: 50,
                            color: Colors.white,
                          ),
                          onPressed: () {
                            setState(() {
                              _videoController!.value.isPlaying
                                  ? _videoController!.pause()
                                  : _videoController!.play();
                            });
                          },
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.white),
                          onPressed: _removeVideo,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  )
                      : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.videocam,
                        size: 50,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Нажмите для добавления видео',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.defaultPadding),
            ],

            if (_selectedRecipeType == RecipeType.link) ...[
              TextFormField(
                controller: _websiteUrlController,
                decoration: const InputDecoration(
                  labelText: 'Ссылка на рецепт *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.link),
                  hintText: 'https://example.com/recipe',
                ),
                keyboardType: TextInputType.url,
                validator: (value) {
                  if (_selectedRecipeType == RecipeType.link && (value == null || value.trim().isEmpty)) {
                    return 'Введите ссылку';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppConstants.defaultPadding),
            ],

            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Название рецепта *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.restaurant),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите название рецепта';
                }
                return null;
              },
            ),

            const SizedBox(height: AppConstants.defaultPadding),

            DropdownButtonFormField<MealCategory>(
              value: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Категория *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category),
              ),
              items: MealCategory.values.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Row(
                    children: [
                      Icon(category.icon, size: 20),
                      const SizedBox(width: 8),
                      Text(category.displayName),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                setState(() => _selectedCategory = value);
              },
              validator: (value) {
                if (value == null) {
                  return 'Выберите категорию';
                }
                return null;
              },
            ),

            if (_selectedRecipeType == RecipeType.regular || _selectedRecipeType == RecipeType.video) ...[
              const SizedBox(height: AppConstants.defaultPadding),
              TextFormField(
                controller: _ingredientsController,
                decoration: InputDecoration(
                  labelText: _selectedRecipeType == RecipeType.regular
                      ? 'Ингредиенты (каждый на новой строке) *'
                      : 'Ингредиенты (каждый на новой строке)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.shopping_cart),
                  alignLabelWithHint: true,
                  helperText: _selectedRecipeType == RecipeType.regular
                      ? 'Пример:\nМука - 500г\nЯйца - 3 шт\nМолоко - 200мл'
                      : 'Необязательно. Каждый ингредиент на новой строке',
                ),
                maxLines: 6,
                validator: (value) {
                  if (_selectedRecipeType == RecipeType.regular) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Введите ингредиенты';
                    }
                    final lines = value.split('\n').where((l) => l.trim().isNotEmpty).toList();
                    if (lines.isEmpty) {
                      return 'Введите хотя бы один ингредиент';
                    }
                  }
                  return null;
                },
              ),
            ],

            if (_selectedRecipeType == RecipeType.regular) ...[
              const SizedBox(height: AppConstants.defaultPadding),
              TextFormField(
                controller: _stepsController,
                decoration: const InputDecoration(
                  labelText: 'Приготовление (каждый шаг на новой строке) *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.kitchen),
                  alignLabelWithHint: true,
                  helperText: 'Пример:\nРазогреть духовку\nСмешать ингредиенты\nВыпекать 30 минут',
                ),
                maxLines: 8,
                validator: (value) {
                  if (_selectedRecipeType == RecipeType.regular) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Введите шаги приготовления';
                    }
                    final lines = value.split('\n').where((l) => l.trim().isNotEmpty).toList();
                    if (lines.isEmpty) {
                      return 'Введите хотя бы один шаг приготовления';
                    }
                  }
                  return null;
                },
              ),
            ],

            const SizedBox(height: AppConstants.largePadding),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: const Text('Отмена'),
                  ),
                ),
                const SizedBox(width: AppConstants.defaultPadding),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveRecipe,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                        : const Text(
                      'Сохранить',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}