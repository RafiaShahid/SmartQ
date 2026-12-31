// Represents a user document in /users/{uid}
class AppUser {
  final String uid;
  final String email;
  final String role; // 'customer', 'staff', or 'admin'
  final String orgId; // Admin/staff org ID; empty for customers or unassigned staff
  final String status; // 'approved', 'pending', or 'rejected'

  const AppUser({
    required this.uid,
    required this.email,
    required this.role,
    required this.orgId,
    required this.status,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      email: (data['email'] ?? '') as String,
      role: (data['role'] ?? 'customer') as String,
      orgId: (data['orgId'] ?? '') as String,
      status: (data['status'] ?? 'pending') as String,
    );
  }

  bool get isCustomer => role == 'customer';
  bool get isStaff => role == 'staff';
  bool get isAdmin => role == 'admin';
  bool get isApproved => status == 'approved';
}
