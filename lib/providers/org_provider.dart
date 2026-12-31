import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_user.dart';
import '../models/menu_item.dart';
import '../models/org.dart';
import '../models/service_item.dart';
import 'auth_provider.dart';

// StreamProvider for all organizations
final orgsProvider = StreamProvider<List<Org>>((ref) {
  return ref.watch(firestoreServiceProvider).watchOrgs();
});

// StreamProvider for one organization by ID
final orgProvider = StreamProvider.family<Org?, String>((ref, orgId) {
  return ref.watch(firestoreServiceProvider).watchOrg(orgId);
});

// StreamProvider for organizations filtered by category
final orgsByCategoryProvider =
    StreamProvider.family<List<Org>, String>((ref, category) {
  return ref.watch(firestoreServiceProvider).watchOrgs().map(
        (list) => list.where((o) => o.category == category).toList(),
      );
});

// StreamProvider for services inside an organization
final servicesProvider =
    StreamProvider.family<List<ServiceItem>, String>((ref, orgId) {
  return ref.watch(firestoreServiceProvider).watchServices(orgId);
});

// StreamProvider for an org's menu (pass availableOnly via record)
final menuProvider = StreamProvider.family<List<MenuItem>, ({String orgId, bool availableOnly})>(
  (ref, args) {
    return ref
        .watch(firestoreServiceProvider)
        .watchMenu(args.orgId, availableOnly: args.availableOnly);
  },
);

// StreamProvider for staff requests of an organization
final staffRequestsProvider =
    StreamProvider.family<List<AppUser>, String>((ref, orgId) {
  return ref.watch(firestoreServiceProvider).watchStaffRequests(orgId);
});
