import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class EditDoubtScreen extends StatefulWidget {
  final String doubtId;
  const EditDoubtScreen({super.key, required this.doubtId});

  @override
  State<EditDoubtScreen> createState() => _EditDoubtScreenState();
}

class _EditDoubtScreenState extends State<EditDoubtScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();

  final _titleNode = FocusNode();
  final _descNode = FocusNode();
  final _tagNode = FocusNode();

  List<String> _tags = [];
  bool _saving = false;
  bool _loading = true;
  bool _isSolved = false;

  @override
  void initState() {
    super.initState();
    _loadDoc();
  }

  Future<void> _loadDoc() async {
    final doc = await FirebaseFirestore.instance
        .collection('doubts')
        .doc(widget.doubtId)
        .get();
    final data = doc.data() as Map<String, dynamic>?;

    if (data != null) {
      _titleCtrl.text = (data['title'] ?? '').toString();
      _descCtrl.text = (data['description'] ?? '').toString();
      _tags = List<String>.from(data['tags'] ?? []);
      _isSolved = (data['isSolved'] ?? false) as bool;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _tagCtrl.dispose();
    _titleNode.dispose();
    _descNode.dispose();
    _tagNode.dispose();
    super.dispose();
  }

  void _addTagFromInput() {
    final raw = _tagCtrl.text.trim();
    if (raw.isEmpty) return;
    final parts = raw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty);
    bool changed = false;
    for (final p in parts) {
      final tag = p.toLowerCase();
      if (!_tags.contains(tag)) {
        _tags.add(tag);
        changed = true;
      }
    }
    if (changed) setState(() {});
    _tagCtrl.clear();
    _tagNode.requestFocus();
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final description = _descCtrl.text.trim();

    if (title.isEmpty) {
      _showSnack('Please enter a title');
      _titleNode.requestFocus();
      return;
    }
    if (_tags.isEmpty) {
      _showSnack('Please add at least one tag');
      _tagNode.requestFocus();
      return;
    }

    setState(() => _saving = true);

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;

      await FirebaseFirestore.instance
          .collection('doubts')
          .doc(widget.doubtId)
          .update({
        'title': title,
        'description': description,
        'tags': _tags, // lowercase
        'uid': uid,    // (kept same, but safe to set)
        'isSolved': _isSolved,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      _showSnack('Updated!');
      Navigator.pop(context);
    } catch (e) {
      _showSnack('Failed to update: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Doubt')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Doubt'),
        actions: [
          Row(
            children: [
              const Text('Solved '),
              Switch(
                value: _isSolved,
                onChanged: (v) => setState(() => _isSolved = v),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          Text(
            'Title',
            style:
            theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _ThemedTextField(
            controller: _titleCtrl,
            focusNode: _titleNode,
            hintText: 'e.g. Bad state: field does not exist…',
          ),
          const SizedBox(height: 20),

          Text(
            'Tags (required)',
            style:
            theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _ThemedTextField(
            controller: _tagCtrl,
            focusNode: _tagNode,
            hintText: 'flutter, firebase, null-safety',
            onSubmitted: (_) => _addTagFromInput(),
            onEditingComplete: _addTagFromInput,
            suffix: IconButton(
              onPressed: _addTagFromInput,
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'Add tag',
            ),
          ),
          const SizedBox(height: 10),
          _TagWrap(
            tags: _tags,
            onDelete: (t) => setState(() => _tags.remove(t)),
          ),
          const SizedBox(height: 20),

          Text(
            'Description (optional)',
            style:
            theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _ThemedTextField(
            controller: _descCtrl,
            focusNode: _descNode,
            hintText: 'How you solved it… steps, links, code notes (optional)',
            maxLines: 6,
          ),
        ],
      ),

      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _saving
          ? FloatingActionButton.extended(
        onPressed: () {},
        label: const Text('Saving…'),
      )
          : FloatingActionButton.extended(
        onPressed: _save,
        label: const Text('Save Changes'),
        icon: const Icon(Icons.check),
      ),
    );
  }
}

/* --- UI helpers (same look as Add screen) --- */

class _ThemedTextField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hintText;
  final int maxLines;
  final TextInputAction? textInputAction;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  const _ThemedTextField({
    required this.controller,
    required this.hintText,
    this.focusNode,
    this.maxLines = 1,
    this.textInputAction,
    this.onEditingComplete,
    this.onSubmitted,
    this.suffix,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      maxLines: maxLines,
      textInputAction: textInputAction,
      onEditingComplete: onEditingComplete,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        hintText: hintText,
        suffixIcon: suffix,
        filled: true,
        fillColor: cs.surfaceVariant.withOpacity(
          theme.brightness == Brightness.dark ? 0.3 : 0.6,
        ),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.outline.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.primary.withOpacity(0.8), width: 1.5),
        ),
      ),
    );
  }
}

class _TagWrap extends StatelessWidget {
  final List<String> tags;
  final ValueChanged<String> onDelete;

  const _TagWrap({required this.tags, required this.onDelete, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (tags.isEmpty) {
      return Text(
        'No tags yet. Add at least one.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tags
          .map(
            (t) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                cs.primary.withOpacity(0.18),
                cs.secondary.withOpacity(0.18),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: cs.primary.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () => onDelete(t),
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.all(2.0),
                  child: Icon(Icons.close_rounded, size: 16),
                ),
              ),
            ],
          ),
        ),
      )
          .toList(),
    );
  }
}
