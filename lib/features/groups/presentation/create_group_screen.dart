import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../friends/presentation/friends_list_screen.dart';
import '../services/group_api_service.dart';
import '../../chat/providers/chat_providers.dart';

class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final Set<String> _selectedIds = {};
  final Map<String, String> _selectedNames = {};
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter a group name');
      return;
    }
    if (_selectedIds.isEmpty) {
      setState(() => _error = 'Add at least one friend to the group');
      return;
    }
    setState(() { _loading = true; _error = null; });

    try {
      final result = await ref.read(groupApiServiceProvider).createGroup(
        name: name,
        description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        memberIds: _selectedIds.toList(),
      );
      ref.invalidate(conversationsProvider);
      if (mounted) {
        context.pushReplacementNamed(
          'chat',
          pathParameters: {'id': result.conversationId},
        );
      }
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('New Group', style: TextStyle(color: Color(0xFFF5F5F5))),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Color(0xFFF5F5F5)),
          onPressed: () => context.pop(),
        ),
        actions: [
          TextButton(
            onPressed: _loading ? null : _create,
            child: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0095F6)),
                  )
                : const Text(
                    'Create',
                    style: TextStyle(color: Color(0xFF0095F6), fontWeight: FontWeight.w600),
                  ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Name + description fields
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTextField(_nameCtrl, 'Group Name *'),
                const SizedBox(height: 12),
                _buildTextField(_descCtrl, 'Description (optional)'),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: const TextStyle(color: Color(0xFFFF3040), fontSize: 13)),
                ],
              ],
            ),
          ),

          // Selected members chips
          if (_selectedIds.isNotEmpty)
            Container(
              height: 48,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: _selectedNames.entries.map((e) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Chip(
                    backgroundColor: const Color(0xFF1A1A1A),
                    label: Text(e.value, style: const TextStyle(color: Color(0xFFF5F5F5), fontSize: 13)),
                    deleteIcon: const Icon(Icons.close, size: 16, color: Color(0xFF5C5C5C)),
                    onDeleted: () => setState(() {
                      _selectedIds.remove(e.key);
                      _selectedNames.remove(e.key);
                    }),
                  ),
                )).toList(),
              ),
            ),

          // Section label
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                const Text(
                  'Add Friends',
                  style: TextStyle(color: Color(0xFF5C5C5C), fontSize: 13, fontWeight: FontWeight.w600),
                ),
                if (_selectedIds.isNotEmpty)
                  Text(
                    ' · ${_selectedIds.length} selected',
                    style: const TextStyle(color: Color(0xFF0095F6), fontSize: 13),
                  ),
              ],
            ),
          ),

          // Friends list with checkboxes
          Expanded(
            child: FriendPickerList(
              selectedIds: _selectedIds,
              onToggle: (id, name) => setState(() {
                if (_selectedIds.contains(id)) {
                  _selectedIds.remove(id);
                  _selectedNames.remove(id);
                } else {
                  _selectedIds.add(id);
                  _selectedNames[id] = name;
                }
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: Color(0xFFF5F5F5)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF5C5C5C)),
        filled: true,
        fillColor: const Color(0xFF1A1A1A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF333333)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF333333)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF0095F6)),
        ),
      ),
    );
  }
}
