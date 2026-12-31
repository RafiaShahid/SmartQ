// Represents an organization document in /orgs/{orgId}
class Org {
  final String id;
  final String name;
  final String branch;
  final String category;

  const Org({
    required this.id,
    required this.name,
    required this.branch,
    required this.category,
  });

  factory Org.fromMap(String id, Map<String, dynamic> data) {
    return Org(
      id: id,
      name: (data['name'] ?? '') as String,
      branch: (data['branch'] ?? '') as String,
      category: (data['category'] ?? 'Other services') as String,
    );
  }

  bool get isCafe => category == 'Cafés';
}
