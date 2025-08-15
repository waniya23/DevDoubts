// doubt_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
class DoubtDetailScreen extends StatelessWidget {
  final Map<String, dynamic> doubt;

  const DoubtDetailScreen({super.key, required this.doubt});

  @override
  Widget build(BuildContext context) {
    final createdAt = (doubt['createdAt'] as Timestamp).toDate();

    return Scaffold(
      appBar: AppBar(
        title: Text(doubt['title']),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              doubt['description'] ?? 'No description',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              children: (doubt['tags'] as List).map((tag) =>
                  Chip(label: Text(tag))
              ).toList(),
            ),
            const SizedBox(height: 20),
            Text(
              'Created: ${DateFormat('dd MMM yyyy, hh:mm a').format(createdAt)}',
              style: const TextStyle(color: Colors.grey),
            ),
            if (doubt['updatedAt'] != null)
              Text(
                'Updated: ${DateFormat('dd MMM yyyy, hh:mm a').format((doubt['updatedAt'] as Timestamp).toDate())}',
                style: const TextStyle(color: Colors.grey),
              ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text('Status: '),
                Chip(
                  label: Text(
                    doubt['isSolved'] ? 'Solved' : 'Unsolved',
                    style: TextStyle(
                      color: doubt['isSolved'] ? Colors.green : Colors.orange,
                    ),
                  ),
                  backgroundColor: doubt['isSolved']
                      ? Colors.green.withOpacity(0.2)
                      : Colors.orange.withOpacity(0.2),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}