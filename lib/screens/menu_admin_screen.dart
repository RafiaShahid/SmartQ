import 'dart:convert';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../models/menu_item.dart';
import '../providers/auth_provider.dart';
import '../providers/org_provider.dart';
import '../theme.dart';
import '../widgets/app_layout.dart';

class MenuAdminScreen extends ConsumerWidget {
  final String orgId;
  const MenuAdminScreen(this.orgId, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuAsync =
        ref.watch(menuProvider((orgId: orgId, availableOnly: false)));

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Menu')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: coral,
        foregroundColor: Colors.white,
        onPressed: () => showDialog(
          context: context,
          builder: (_) => _ItemForm(orgId),
        ),
        label: const Text('Add item'),
        icon: const Icon(Icons.add),
      ),
      body: menuAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) => Page(
          children: [
            if (items.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No menu items yet.'),
                ),
              ),
            for (final m in items)
              Card(
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: m.photo.isEmpty
                        ? const IconBadge(icon: Icons.fastfood_rounded, size: 52)
                        : Image.memory(
                            base64Decode(m.photo),
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                          ),
                  ),
                  title: Text(m.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${m.category} • Rs ${m.price}${m.available ? '' : ' (unavailable)'}',
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                  onTap: () => showDialog(
                    context: context,
                    builder: (_) => _ItemForm(orgId, item: m),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: coralDark),
                    onPressed: () => runAction(
                      context,
                      () => ref
                          .read(firestoreServiceProvider)
                          .deleteMenuItem(orgId, m.id),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

class _ItemForm extends ConsumerStatefulWidget {
  final String orgId;
  final MenuItem? item;
  const _ItemForm(this.orgId, {this.item});

  @override
  ConsumerState<_ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends ConsumerState<_ItemForm> {
  late final name = TextEditingController(text: widget.item?.name);
  late final price =
      TextEditingController(text: widget.item?.price.toString() ?? '');
  late String? photo = widget.item?.photo;
  late String category = widget.item?.category ?? 'Food';
  late bool available = widget.item?.available ?? true;

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    super.dispose();
  }

  Future<void> pickPhoto() async {
    final f = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 60);
    if (f == null) return;
    final bytes = await f.readAsBytes();
    if (bytes.length > 200 * 1024) throw 'Photo too large, choose a smaller one';
    setState(() => photo = base64Encode(bytes));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(widget.item == null ? 'Add menu item' : 'Edit menu item'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (photo != null && photo!.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.memory(base64Decode(photo!), height: 110),
                ),
              TextButton.icon(
                onPressed: () => runAction(context, pickPhoto),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Choose photo'),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Item name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: price,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Price (Rs)'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                key: ValueKey('menu-cat-$category'),
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final c in menuCategories)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => category = v);
                },
              ),
              SwitchListTile(
                title: const Text('Available'),
                value: available,
                onChanged: (v) => setState(() => available = v),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 42)),
            onPressed: () => runAction(context, () async {
              final p = int.tryParse(price.text);
              if (name.text.trim().isEmpty ||
                  p == null ||
                  photo == null ||
                  photo!.isEmpty) {
                throw 'Add name, price and photo';
              }
              await ref.read(firestoreServiceProvider).saveMenuItem(
                    orgId: widget.orgId,
                    itemId: widget.item?.id,
                    name: name.text.trim(),
                    price: p,
                    photo: photo!,
                    available: available,
                    category: category,
                  );
              if (context.mounted) Navigator.pop(context);
            }),
            child: const Text('Save'),
          ),
        ],
      );
}
