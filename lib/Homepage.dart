import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'map.dart';
import 'screens/profile_screen.dart';
import 'screens/chatbot_screen.dart';
import 'widgets/shimmer_loading.dart';
import 'widgets/error_overlay.dart';
import 'screens/product_details_screen.dart';

Color _colorFromString(String? str) {
  if (str == null) return Colors.orange;

  switch (str.toLowerCase()) {
    case 'orange':
      return Colors.orange;
    case 'deeporange':
      return Colors.deepOrange;
    case 'brown':
      return Colors.brown;
    case 'green':
      return Colors.green;
    case 'blueaccent':
      return Colors.blueAccent;
    case 'red':
      return Colors.red;
    case 'amber':
      return Colors.amber;
    case 'lime':
      return Colors.lime;
    case 'teal':
      return Colors.teal;
    case 'deeppurple':
      return Colors.deepPurple;
    default:
      return Colors.orange;
  }
}

IconData _iconFromString(String? str) {
  if (str == null) return Icons.lunch_dining;

  switch (str.toLowerCase()) {
    case 'lunch_dining':
      return Icons.lunch_dining;
    case 'ramen_dining':
      return Icons.ramen_dining;
    case 'fastfood':
      return Icons.fastfood;
    case 'local_drink':
      return Icons.local_drink;
    case 'local_cafe':
      return Icons.local_cafe;
    case 'soup_kitchen':
      return Icons.soup_kitchen;
    case 'set_meal':
      return Icons.set_meal;
    case 'bubble_chart':
      return Icons.bubble_chart;
    case 'breakfast_dining':
      return Icons.breakfast_dining;
    default:
      return Icons.lunch_dining;
  }
}

class FoodItem {
  final String id;
  final String shopName;
  final String subtitle;
  final String rating;
  final String distance;
  final Color imageColor;
  final IconData imageIcon;
  final String price;
  final String category;

  FoodItem({
    required this.id,
    required this.shopName,
    required this.subtitle,
    required this.rating,
    required this.distance,
    required this.imageColor,
    required this.imageIcon,
    required this.price,
    required this.category,
  });

  factory FoodItem.fromMap(String id, Map<String, dynamic> data) {
    return FoodItem(
      id: id,
      shopName: data['shopName'] as String? ?? '',
      subtitle: data['subtitle'] as String? ?? '',
      rating: data['rating']?.toString() ?? '0.0',
      distance: data['distance'] as String? ?? '',
      imageColor: _colorFromString(data['imageColor'] as String?),
      imageIcon: _iconFromString(data['imageIcon'] as String?),
      price: data['price'] as String? ?? '',
      category: data['category'] as String? ?? '',
    );
  }
}

class HomePage extends StatefulWidget {
  final String? universityId;

  const HomePage({super.key, this.universityId});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedNav = 0;
  int _selectedCategoryIndex = 0;
  bool _showAll = false;
  bool _showAllCategories = false;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<Map<String, dynamic>> categories = const [
    {'label': 'All', 'icon': Icons.apps},
    {'label': 'Samosa', 'icon': Icons.lunch_dining},
    {'label': 'Chaat', 'icon': Icons.ramen_dining},
    {'label': 'Pakora', 'icon': Icons.fastfood},
    {'label': 'Juice', 'icon': Icons.local_drink},
    {'label': 'Lassi', 'icon': Icons.local_cafe},
    {'label': 'Burger', 'icon': Icons.lunch_dining},
    {'label': 'Dahi Bhare', 'icon': Icons.soup_kitchen},
    {'label': 'Bhel Puri', 'icon': Icons.set_meal},
    {'label': 'Pani Puri', 'icon': Icons.bubble_chart},
    {'label': 'Kachori', 'icon': Icons.breakfast_dining},
  ];

  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();

    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot> _foodItemsStream() {
    Query query = FirebaseFirestore.instance.collection('food_items');

    if (widget.universityId != null) {
      query = query.where('universityId', isEqualTo: widget.universityId);
    }

    return query.snapshots();
  }

  Stream<QuerySnapshot> _favoritesStream(String uid) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .snapshots();
  }

  List<FoodItem> _filterItems(List<FoodItem> items) {
    List<FoodItem> filtered = items;

    if (_selectedCategoryIndex != 0) {
      final String selected =
          categories[_selectedCategoryIndex]['label'] as String;

      filtered = filtered.where((item) => item.category == selected).toList();
    }

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((item) {
        return item.shopName.toLowerCase().contains(_searchQuery) ||
            item.subtitle.toLowerCase().contains(_searchQuery) ||
            item.category.toLowerCase().contains(_searchQuery);
      }).toList();
    }

    return filtered;
  }

  Widget _buildHomeContent(List<FoodItem> allFoodItems, Set<String> favIds) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Row(
                children: [
                  Icon(Icons.location_on, color: Color(0xFFFF6600)),
                  SizedBox(width: 5),
                  Text(
                    'Karachi',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Icon(Icons.notifications_none_outlined),
            ],
          ),

          const SizedBox(height: 20),

          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search for food... (samosa, lassi)',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => _searchController.clear(),
                    )
                  : null,
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 25),

          Builder(
            builder: (context) {
              final List<Map<String, dynamic>> visibleCats = _showAllCategories
                  ? categories
                  : categories.take(6).toList();

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ...visibleCats.asMap().entries.map((entry) {
                    final int index = entry.key;
                    final Map<String, dynamic> cat = entry.value;
                    final bool isSelected = _selectedCategoryIndex == index;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCategoryIndex = index;
                          _showAll = false;
                        });
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: isSelected
                                ? const Color(0xFFFF6600)
                                : Colors.grey[100],
                            child: Icon(
                              cat['icon'] as IconData,
                              color: isSelected ? Colors.white : Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            cat['label'] as String,
                            style: TextStyle(
                              fontSize: 11,
                              color: isSelected
                                  ? const Color(0xFFFF6600)
                                  : Colors.black54,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _showAllCategories = !_showAllCategories;
                      });
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.grey[100],
                          child: Icon(
                            _showAllCategories
                                ? Icons.expand_less
                                : Icons.more_horiz,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _showAllCategories ? 'Less' : 'More',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 25),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Popular Near You',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _showAll = !_showAll;
                  });
                },
                child: Text(
                  _showAll ? 'Show Less' : 'See All',
                  style: const TextStyle(
                    color: Color(0xFFFF6600),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          ..._buildFoodList(allFoodItems, favIds),

          if (_filterItems(allFoodItems).isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.only(top: 40),
                child: Text(
                  'Koi item nahi mili.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildFoodList(List<FoodItem> allFoodItems, Set<String> favIds) {
    final List<FoodItem> items = _filterItems(allFoodItems);
    final List<FoodItem> displayed = _showAll ? items : items.take(4).toList();

    final List<Widget> widgets = displayed
        .map((item) => _buildFoodCard(item, favIds))
        .toList();

    if (!_showAll && items.length > 4) {
      widgets.add(
        Center(
          child: TextButton.icon(
            onPressed: () {
              setState(() {
                _showAll = true;
              });
            },
            icon: const Icon(Icons.expand_more, color: Color(0xFFFF6600)),
            label: const Text(
              'More',
              style: TextStyle(
                color: Color(0xFFFF6600),
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
        ),
      );
    }

    return widgets;
  }

  Widget _buildFoodCard(FoodItem item, Set<String> favIds) {
    final bool isFav = favIds.contains(item.id);

    return GestureDetector(
      onTap: () => _openProductReviewScreen(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.grey[200]!,
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 80,
              width: 80,
              decoration: BoxDecoration(
                color: item.imageColor,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(item.imageIcon, color: Colors.white, size: 36),
            ),

            const SizedBox(width: 15),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.shopName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    item.subtitle,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.star, size: 16, color: Colors.amber),
                      Text(
                        ' ${item.rating} ',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const Text(
                        ' • ',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Open',
                        style: TextStyle(
                          color: Colors.green[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text('  '),
                      const Icon(
                        Icons.location_on,
                        size: 14,
                        color: Colors.grey,
                      ),
                      Text(
                        item.distance,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.price,
                    style: const TextStyle(
                      color: Color(0xFFFF6600),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            GestureDetector(
              onTap: () => _toggleFavorite(item.id, favIds),
              child: Icon(
                isFav ? Icons.favorite : Icons.favorite_border,
                color: isFav ? const Color(0xFFFF6600) : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleFavorite(String id, Set<String> favIds) async {
    final String? uid = _userId;

    if (uid == null) return;

    final bool isFav = favIds.contains(id);

    final DocumentReference ref = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .doc(id);

    if (isFav) {
      await ref.delete();
    } else {
      await ref.set({'addedAt': FieldValue.serverTimestamp()});
    }
  }

  void _openProductReviewScreen(FoodItem item) {
    final productData = FoodItemData(
      id: item.id,
      shopName: item.shopName,
      subtitle: item.subtitle,
      rating: item.rating,
      distance: item.distance,
      imageColor: item.imageColor,
      imageIcon: item.imageIcon,
      price: item.price,
      category: item.category,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailsScreen(product: productData),
      ),
    );
  }

  Widget _buildFavoritesContent(
    List<FoodItem> allFoodItems,
    Set<String> favIds,
  ) {
    final List<FoodItem> favItems = allFoodItems
        .where((item) => favIds.contains(item.id))
        .toList();

    if (favItems.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border, size: 60, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Koi favorite nahi hai abhi.',
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
            SizedBox(height: 8),
            Text(
              'Home se dil pasand items save karein!',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Meri Favorites',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ...favItems.map((item) => _buildFoodCard(item, favIds)),
      ],
    );
  }

  Widget _buildCurrentTab(List<FoodItem> allFoodItems, Set<String> favIds) {
    return IndexedStack(
      index: _selectedNav,
      children: [
        RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          color: const Color(0xFFFF6600),
          child: _buildHomeContent(allFoodItems, favIds),
        ),
        FoodMapScreen(),
        _buildFavoritesContent(allFoodItems, favIds),
        const ProfileScreen(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? uid = _userId;

    return Scaffold(
      backgroundColor: Colors.white,

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedNav,
        onTap: (int index) {
          setState(() {
            _selectedNav = index;
          });
        },
        selectedItemColor: const Color(0xFFFF6600),
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.map_outlined), label: 'Map'),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite_border),
            label: 'Favorites',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ChatBotScreen()),
          );
        },
        backgroundColor: const Color(0xFFFF6600),
        child: const Icon(Icons.chat_bubble_outline),
      ),

      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: _foodItemsStream(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ErrorOverlay(
                message: snapshot.error.toString(),
                onRetry: () {
                  setState(() {});
                },
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return _selectedNav == 0
                  ? const ShimmerList()
                  : const Center(child: CircularProgressIndicator());
            }

            final List<FoodItem> allFoodItems =
                snapshot.data?.docs.map((doc) {
                  return FoodItem.fromMap(
                    doc.id,
                    doc.data() as Map<String, dynamic>,
                  );
                }).toList() ??
                [];

            if (uid == null) {
              return _buildCurrentTab(allFoodItems, <String>{});
            }

            return StreamBuilder<QuerySnapshot>(
              stream: _favoritesStream(uid),
              builder: (context, favSnapshot) {
                final Set<String> favIds =
                    favSnapshot.data?.docs.map((doc) => doc.id).toSet() ??
                    <String>{};

                return _buildCurrentTab(allFoodItems, favIds);
              },
            );
          },
        ),
      ),
    );
  }
}
