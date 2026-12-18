import 'package:material_ui/material_ui.dart';

import '../models/meal.dart';
import '../services/favorites_storage.dart';
import '../services/meal_api.dart';
import '../widgets/meal_card.dart';
import '../widgets/status_views.dart';
import 'meal_detail_screen.dart';

class FavoritesScreen extends StatefulWidget {
  final MealApi api;
  final ValueChanged<int>? onCountChanged;

  FavoritesScreen({
    super.key,
    MealApi? api,
    this.onCountChanged,
  }) : api = api ?? MealApi();

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final FavoritesStorage _storage = FavoritesStorage();

  List<Meal> _favorites = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  // Load favorite meals.
  Future<void> _loadFavorites() async {
    final favorites = await _storage.loadFavorites();

    if (!mounted) return;

    setState(() {
      _favorites = favorites;
      _isLoading = false;
    });

    widget.onCountChanged?.call(_favorites.length);
  }

  // Open meal details.
  Future<void> _openMeal(Meal meal) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MealDetailScreen(
          mealId: meal.id,
          mealName: meal.name,
          api: widget.api,
        ),
      ),
    );

    await _loadFavorites();
  }

  // Remove favorite meal.
  Future<void> _removeMeal(Meal meal) async {
    await _storage.removeFavorite(meal.id);

    if (!mounted) return;

    await _loadFavorites();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${meal.name} removed from favorites'),
      ),
    );
  }

  Widget _buildTitleHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      color: Theme.of(context).colorScheme.primaryContainer.withAlpha(50),
      child: Text(
        'My favourate : ${_favorites.length}',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
        textAlign: TextAlign.center,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const LoadingView();
    }
    if (_favorites.isEmpty) {
      return Column(
        children: [
          _buildTitleHeader(),
          const Expanded(
            child: EmptyView(
              icon: Icons.favorite_border,
              message:
                  'No favorites yet.\nTap the heart on a recipe to save it.',
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        _buildTitleHeader(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 6),
            itemCount: _favorites.length,
            itemBuilder: (context, index) {
              final meal = _favorites[index];

              return MealCard(
                meal: meal,
                onTap: () => _openMeal(meal),
                trailing: IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(
                    Icons.favorite,
                    color: Colors.red,
                  ),
                  onPressed: () => _removeMeal(meal),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}