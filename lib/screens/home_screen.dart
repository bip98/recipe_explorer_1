import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../services/meal_api.dart';
import '../widgets/meal_card.dart';
import '../widgets/status_views.dart';
import 'area_screen.dart';
import 'meal_detail_screen.dart';
import 'meal_list_screen.dart';

/// Home tab: all meal categories in a grid.
/// At the top there are two bonus buttons: a random meal and browse by country.
class HomeScreen extends StatefulWidget {
  final MealApi api;

  HomeScreen({super.key, MealApi? api}) : api = api ?? MealApi();

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Category> _categories = [];
  bool _isLoading = true;
  String? _errorMessage;

  /// True while the random meal is being fetched (disables the button).
  bool _isLoadingRandom = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    await _fetchCategories();
  }

  /// Also used by pull-to-refresh.
  Future<void> _fetchCategories() async {
    try {
      final categories = await widget.api.fetchCategories();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _openCategory(Category category) {
    // Pass the category name to the next screen (like in the BMI app).
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            MealListScreen(category: category.name, api: widget.api),
      ),
    );
  }

  void _openAreas() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AreaScreen(api: widget.api)),
    );
  }

  /// Bonus: load one random meal, then open its detail screen.
  Future<void> _openRandomMeal() async {
    setState(() {
      _isLoadingRandom = true;
    });
    try {
      final meal = await widget.api.fetchRandomMeal();
      if (!mounted) return;
      if (meal != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MealDetailScreen(
              mealId: meal.id,
              mealName: meal.name,
              api: widget.api,
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingRandom = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isLoadingRandom ? null : _openRandomMeal,
                  icon: _isLoadingRandom
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 4),
                        )
                      : const Icon(Icons.shuffle),
                  label: const Text('Random meal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openAreas,
                  icon: const Icon(Icons.public),
                  label: const Text('By country'),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const LoadingView();
    }
    if (_errorMessage != null) {
      return ErrorView(message: _errorMessage!, onRetry: _loadCategories);
    }
    if (_categories.isEmpty) {
      return const EmptyView(
        icon: Icons.category,
        message: 'No categories found.',
      );
    }

    // Bonus: pull down to refresh.
    return RefreshIndicator(
      onRefresh: _fetchCategories,
      child: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1,
        ),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          return _CategoryTile(
            category: category,
            onTap: () => _openCategory(category),
          );
        },
      ),
    );
  }
}

/// One item of the grid: the category image with its name below.
class _CategoryTile extends StatelessWidget {
  final Category category;
  final VoidCallback onTap;

  const _CategoryTile({required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: NetworkThumbnail(url: category.thumbnailUrl, size: 140),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                category.name,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
