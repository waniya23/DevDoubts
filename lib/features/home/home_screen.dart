import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import 'add_doubt_screen.dart';
import 'edit_doubt_screen.dart';
import 'doubt_detail_screen.dart';
enum SolvedFilter { all, solved, unsolved }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();
  SolvedFilter _filter = SolvedFilter.all;
  String _query = '';
  Timer? _debounce;

  Stream<QuerySnapshot<Map<String, dynamic>>> _getUserDoubts() {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final base = FirebaseFirestore.instance
        .collection('doubts')
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .orderBy('__name__', descending: true)
        .withConverter<Map<String, dynamic>>(
      fromFirestore: (snap, _) => snap.data() ?? {},
      toFirestore: (data, _) => data,
    );

    // We’ll do lightweight client-side filtering for search; server filter for solved is optional.
    switch (_filter) {
      case SolvedFilter.solved:
        return base.where('isSolved', isEqualTo: true).snapshots();
      case SolvedFilter.unsolved:
        return base.where('isSolved', isEqualTo: false).snapshots();
      case SolvedFilter.all:
      default:
        return base.snapshots();
    }
  }

  void _onSearchChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      setState(() => _query = text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Doubts',style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold
        ),),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search by title or tags…',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: cs.surfaceVariant.withOpacity(
                  theme.brightness == Brightness.dark ? 0.25 : 0.6,
                ),
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: cs.outline.withOpacity(0.2)),
                ),
              ),
            ),
          ),

          // Filters
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Wrap(
              spacing: 8,
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _filter == SolvedFilter.all,
                  onTap: () => setState(() => _filter = SolvedFilter.all),
                ),
                _FilterChip(
                  label: 'Solved',
                  selected: _filter == SolvedFilter.solved,
                  onTap: () => setState(() => _filter = SolvedFilter.solved),
                ),
                _FilterChip(
                  label: 'Unsolved',
                  selected: _filter == SolvedFilter.unsolved,
                  onTap: () => setState(() => _filter = SolvedFilter.unsolved),
                ),
              ],
            ),
          ),

          // List
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _getUserDoubts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const _EmptyState();
                }

                // client-side search (case-insensitive)
                final docs = snapshot.data!.docs.where((doc) {
                  if (_query.isEmpty) return true;
                  final data = doc.data();
                  final title = (data['title'] ?? '').toString().toLowerCase();
                  final tags =
                  List<String>.from(data['tags'] ?? []).map((e) => e.toString().toLowerCase());
                  final inTitle = title.contains(_query);
                  final inTags = tags.any((t) => t.contains(_query));
                  return inTitle || inTags;
                }).toList();

                if (docs.isEmpty) {
                  return const _NoResults();
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 100),
                  itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data();
                      final title = (data['title'] ?? '').toString();
                      final tags = List<String>.from(data['tags'] ?? []);
                      final isSolved = (data['isSolved'] ?? false) as bool;
                      final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
                      final dateString = createdAt != null
                          ? DateFormat('dd MMM yyyy, hh:mm a').format(createdAt)
                          : '';

                      final cardColor = index.isOdd
                          ? Colors.deepPurple.withOpacity(0.15)
                          : Colors.black.withOpacity(
                          theme.brightness == Brightness.dark ? 0.6 : 0.8);

                      return InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DoubtDetailScreen(doubt: data),
                          ),
                        ),
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 300),
                          opacity: 1,
                          child: Card(
                            color: cardColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Title + actions
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Edit',
                                        icon: const Icon(Icons.edit, color: Colors.white70),
                                        onPressed: () async {
                                          await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => EditDoubtScreen(doubtId: doc.id),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  // Tags
                                  Wrap(
                                    spacing: 6,
                                    children: tags
                                        .map((tag) => Chip(
                                      label: Text(tag),
                                      backgroundColor: Colors.deepPurple,
                                      labelStyle: const TextStyle(
                                          color: Colors.white, fontSize: 15),
                                    ))
                                        .toList(),
                                  ),
                                  const SizedBox(height: 8),
                                  // Date + Solved toggle
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        dateString,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          const Text(
                                            'Solved',
                                            style: TextStyle(
                                                color: Colors.white70, fontSize: 12),
                                          ),
                                          const SizedBox(width: 6),
                                          Switch(
                                            value: isSolved,
                                            activeColor: Colors.lightGreenAccent,
                                            onChanged: (val) async {
                                              await FirebaseFirestore.instance
                                                  .collection('doubts')
                                                  .doc(doc.id)
                                                  .update({
                                                'isSolved': val,
                                                'updatedAt': FieldValue.serverTimestamp(),
                                              });
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddDoubtScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'No doubts yet.\nTap + to add your first one!',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'No results match your search.',
        style: TextStyle(fontSize: 16),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? cs.primary.withOpacity(0.20)
              : cs.surfaceVariant.withOpacity(
              theme.brightness == Brightness.dark ? 0.25 : 0.6),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected
                ? cs.primary.withOpacity(0.6)
                : cs.outline.withOpacity(0.15),
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
