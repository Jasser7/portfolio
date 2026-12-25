import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';

class MembersScreen extends StatelessWidget {
  final AppState state;
  const MembersScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: state.members.isEmpty
              ? const EmptyState(
                  icon: Icons.group_outlined,
                  message: 'مفيش أعضاء لسه.\nضيف أول عضو من تحت.')
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.members.length,
                  itemBuilder: (context, i) {
                    final m = state.members[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading:
                            CircleAvatar(child: Text(m.name.characters.first)),
                        title: Text(m.name),
                        trailing: IconButton(
                          tooltip: 'حذف العضو',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (await confirmDelete(context, m.name)) {
                              state.deleteMember(m.id);
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: () => _showAddMember(context),
            icon: const Icon(Icons.person_add),
            label: const Text('إضافة عضو'),
          ),
        ),
      ],
    );
  }

  Future<void> _showAddMember(BuildContext context) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('عضو جديد'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'الاسم'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(context, ctrl.text.trim()),
              child: const Text('إضافة')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) state.addMember(name);
  }
}
