// Represents a service document in /orgs/{orgId}/services/{serviceId}
class ServiceItem {
  final String id;
  final String name;
  final int limit;

  const ServiceItem({
    required this.id,
    required this.name,
    required this.limit,
  });

  factory ServiceItem.fromMap(String id, Map<String, dynamic> data) {
    return ServiceItem(
      id: id,
      name: (data['name'] ?? '') as String,
      limit: ((data['limit'] ?? 50) as num).toInt(),
    );
  }
}
