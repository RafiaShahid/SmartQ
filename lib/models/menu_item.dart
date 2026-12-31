const menuCategories = ['Food', 'Drinks', 'Snacks'];

// Represents a menu item in /orgs/{orgId}/menu/{itemId}
class MenuItem {
  final String id;
  final String name;
  final int price;
  final String photo; // Base64-encoded image stored in Firestore
  final bool available;
  final String category; // 'Food', 'Drinks', or 'Snacks'

  const MenuItem({
    required this.id,
    required this.name,
    required this.price,
    required this.photo,
    required this.available,
    required this.category,
  });

  factory MenuItem.fromMap(String id, Map<String, dynamic> data) {
    final rawCat = (data['category'] ?? 'Food') as String;
    return MenuItem(
      id: id,
      name: (data['name'] ?? '') as String,
      price: ((data['price'] ?? 0) as num).toInt(),
      photo: (data['photo'] ?? '') as String,
      available: (data['available'] ?? true) as bool,
      category: menuCategories.contains(rawCat) ? rawCat : 'Food',
    );
  }
}
