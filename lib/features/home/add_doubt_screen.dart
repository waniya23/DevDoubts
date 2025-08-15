import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AddDoubtScreen extends StatefulWidget {
  const AddDoubtScreen({super.key});

  @override
  State<AddDoubtScreen> createState() => _AddDoubtScreenState();
}

class _AddDoubtScreenState extends State<AddDoubtScreen>
    with SingleTickerProviderStateMixin {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();

  final _titleNode = FocusNode();
  final _descNode = FocusNode();
  final _tagNode = FocusNode();

  final List<String> _tags = [];
  bool _saving = false;

  late final AnimationController _anim;
  late final Animation<Offset> _slideIn;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _slideIn = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward();
  }

  @override
  void dispose() {
    _anim.dispose();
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

    // Support comma separated input: "flutter, firebase, Bloc"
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

      await FirebaseFirestore.instance.collection('doubts').add({
        'title': title,
        'description': description, // may be empty string
        'tags': _tags,              // already lowercase
        'uid': uid,
        'isSolved': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      _showSnack('Doubt added!');
      Navigator.pop(context); // return to HomeScreen
    } catch (e) {
      _showSnack('Failed to save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final cardColor = theme.brightness == Brightness.dark
        ? cs.surface.withOpacity(0.6)
        : cs.surface;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Doubt'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _anim,
          builder: (context, _) {
            return FadeTransition(
              opacity: _anim,
              child: SlideTransition(
                position: _slideIn,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                  children: [
                    // TITLE
                    _SectionLabel('Title', theme),
                    const SizedBox(height: 8),
                    _ThemedTextField(
                      controller: _titleCtrl,
                      focusNode: _titleNode,
                      hintText: 'e.g. Null check operator used on a null value',
                      maxLines: 1,
                    ),
                    const SizedBox(height: 20),

                    // TAGS
                    _SectionLabel('Tags (required)', theme),
                    const SizedBox(height: 8),
                    _ThemedTextField(
                      controller: _tagCtrl,
                      focusNode: _tagNode,
                      hintText:
                      'Add tags to find later… e.g. flutter, firebase, null-safety',
                      maxLines: 1,
                      textInputAction: TextInputAction.done,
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

                    // DESCRIPTION
                    _SectionLabel('Description (optional)', theme),
                    const SizedBox(height: 8),
                    _ThemedTextField(
                      controller: _descCtrl,
                      focusNode: _descNode,
                      hintText:
                      'How you solved it… steps, links, code notes (optional)',
                      maxLines: 6,
                    ),
                    const SizedBox(height: 16),

                    // INFO
                    Container(
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: cs.primary.withOpacity(0.15),
                        ),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, color: cs.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Title and at least one tag are required. '
                                  'Description can be added later when you fix it.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),

      // Floating Save Button with subtle glow
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _saving
          ? FloatingActionButton.extended(
        onPressed: () {},
        label: const Text('Saving…'),
      )
          : Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: cs.primary.withOpacity(0.35),
              blurRadius: 24,
              spreadRadius: 2,
            ),
          ],
          borderRadius: BorderRadius.circular(28),
        ),
        child: FloatingActionButton.extended(
          onPressed: _save,
          label: const Text('Save Doubt'),
          icon: const Icon(Icons.check),
        ),
      ),
    );
  }
}

/* ---------- Small UI helpers ---------- */

class _SectionLabel extends StatelessWidget {
  final String text;
  final ThemeData theme;
  const _SectionLabel(this.text, this.theme);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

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
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
            (t) => AnimatedContainer(
          duration: const Duration(milliseconds: 250),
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
