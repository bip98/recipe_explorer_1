import 'package:material_ui/material_ui.dart';

import 'app_info.dart';
import 'screens/about_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/home_screen.dart';
import 'screens/search_screen.dart';
import 'services/favorites_storage.dart';
import 'services/meal_api.dart';
import 'services/settings_storage.dart';

void main() {
  runApp(RecipeApp());
}

/// The root of the app. It is a StatefulWidget because it remembers
/// whether dark mode is on (bonus feature).
class RecipeApp extends StatefulWidget {
  /// One MealApi for the whole app. Tests can pass a fake one.
  final MealApi api;

  RecipeApp({super.key, MealApi? api}) : api = api ?? MealApi();

  @override
  State<RecipeApp> createState() => _RecipeAppState();
}

class _RecipeAppState extends State<RecipeApp> {
  final SettingsStorage _settings = SettingsStorage();
  bool _isDarkMode = false;

  /// The main color of the app. Every other color is made from it.
  static const Color _seedColor = Color(0xFFE65100); // deep orange

  @override
  void initState() {
    super.initState();
    _loadDarkMode();
  }

  Future<void> _loadDarkMode() async {
    final isDark = await _settings.loadDarkMode();
    if (!mounted) return;
    setState(() {
      _isDarkMode = isDark;
    });
  }

  Future<void> _setDarkMode(bool isDark) async {
    setState(() {
      _isDarkMode = isDark;
    });
    await _settings.saveDarkMode(isDark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppInfo.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _seedColor),
        appBarTheme: const AppBarTheme(
          backgroundColor: _seedColor,
          foregroundColor: Colors.white,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: MainShell(
        api: widget.api,
        isDarkMode: _isDarkMode,
        onDarkModeChanged: _setDarkMode,
      ),
    );
  }
}

/// The screen with the app bar and the bottom navigation bar.
/// It shows one of the three tabs: Home, Search or Favorites.
class MainShell extends StatefulWidget {
  final MealApi api;
  final bool isDarkMode;
  final ValueChanged<bool> onDarkModeChanged;

  const MainShell({
    super.key,
    required this.api,
    required this.isDarkMode,
    required this.onDarkModeChanged,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final FavoritesStorage _favoritesStorage = FavoritesStorage();

  /// 0 = Home, 1 = Search, 2 = Favorites
  int _selectedIndex = 0;
  int _favoritesCount = 0;

  @override
  void initState() {
    super.initState();
    _loadFavoritesCount();
  }

  Future<void> _loadFavoritesCount() async {
    final favorites = await _favoritesStorage.loadFavorites();
    if (!mounted) return;
    setState(() {
      _favoritesCount = favorites.length;
    });
  }

  Widget _buildTab() {
    switch (_selectedIndex) {
      case 1:
        return SearchScreen(api: widget.api);
      case 2:
        // Built again every time the tab is opened, so the list is fresh.
        return FavoritesScreen(
          api: widget.api,
          onCountChanged: (count) {
            if (_favoritesCount != count) {
              setState(() {
                _favoritesCount = count;
              });
            }
          },
        );
      default:
        return HomeScreen(api: widget.api);
    }
  }

  String get _appBarTitle {
    if (_selectedIndex == 2) {
      return 'My favourate : $_favoritesCount';
    }
    return AppInfo.appName;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_appBarTitle),
        actions: [
          IconButton(
            tooltip: widget.isDarkMode ? 'Light mode' : 'Dark mode',
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => widget.onDarkModeChanged(!widget.isDarkMode),
          ),
          IconButton(
            tooltip: 'About',
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              );
            },
          ),
        ],
      ),
      body: _buildTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
          if (index == 2) {
            _loadFavoritesCount();
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite),
            label: 'Favorites',
          ),
        ],
      ),
    );
  }
}
