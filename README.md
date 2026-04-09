#  Кулинарная книга

Приложение для хранения и организации рецептов с поддержкой видео, изображений и ссылок.

##  Возможности

-  **Авторизация пользователей** — регистрация и вход через Supabase Auth
-  **Создание рецептов** — три типа рецептов:
    -  Обычный рецепт (с фото, ингредиентами и шагами)
    -  Видеорецепт (с видео файлом и ингредиентами)
    -  Рецепт по ссылке (внешняя ссылка)
-  **Избранное** — добавление рецептов в избранное
-  **Поиск** — поиск по названию, ингредиентам и категориям
- ️ **Категории** — фильтрация по категориям блюд
-  **Поделиться** — экспорт рецептов и шеринг
- ️ **Удаление** — удаление рецептов (долгое нажатие или через меню)
-  **Профиль** — информация о пользователе

## ️ Технологии

- **Flutter** — кросс-платформенная разработка
- **Supabase** — база данных, аутентификация и хранение файлов
- **Dart** — язык программирования

## Установка и запуск

### Требования
- Flutter SDK (последняя версия)
- Dart SDK
- Android Studio / VS Code
- Android SDK (для Android) или Xcode (для iOS)

### Шаги для запуска
#### Клонировать репозиторий

bash
git clone https://github.com/yourusername/cook_book.git
cd cook_book

#### Установить зависимости

bash
flutter pub get

#### Настроить Supabase

- Создайте проект в Supabase
- Выполните SQL скрипты для создания таблиц (см. ниже)
- Обновите URL и anonKey в lib/main.dart

#### Запустить приложение

bash
flutter run

#### Настройка базы данных Supabase
Таблица recipes
sql
CREATE TABLE recipes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  description TEXT DEFAULT '',
  ingredients TEXT[] DEFAULT '{}',
  steps TEXT[] DEFAULT '{}',
  category TEXT,
  image_url TEXT,
  video_url TEXT,
  website_url TEXT,
  is_favorite BOOLEAN DEFAULT FALSE,
  recipe_type TEXT DEFAULT 'regular',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE,
  user_id UUID,
  user_email TEXT,
  user_name TEXT
);
Storage buckets

Создайте два публичных бакета в Supabase Storage:
- **recipes** — для изображений
- **videos** — для видео файлов

### Сборка APK
Android
bash

#### Базовая сборка
flutter build apk --release

#### Раздельная сборка по архитектурам
flutter build apk --split-per-abi --release


## Лицензия
Этот проект создан в учебных целях.


## Устранение проблем
Проблема: Ошибка подключения к Supabase
Решение: Проверьте интернет-соединение и правильность URL в main.dart

Проблема: Видео не воспроизводится
Решение: Убедитесь, что видео загружено в Supabase Storage и URL сохранен в БД

Проблема: APK не собирается
Решение: Выполните flutter clean и flutter pub get, затем повторите сборку