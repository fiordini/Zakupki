
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';

class ListDetailsScreen extends StatefulWidget {
  final String listId;
  final String listName;
  final String userId;

  const ListDetailsScreen({
    super.key,
    required this.listId,
    required this.listName,
    required this.userId,
  });

  @override
  State<ListDetailsScreen> createState() => _ListDetailsScreenState();
}

class _ListDetailsScreenState extends State<ListDetailsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _itemController = TextEditingController();

  void _addItem() async {
    final text = _itemController.text.trim();
    if (text.isEmpty) return;

    _itemController.clear();

    // Na razie ilość = 1, jednostka = sztuki.
    await _firestoreService.addItem(
      widget.listId,
      text,
      widget.userId,
      1.0,
      'szt',
    );
  }

  @override
  void dispose() {
    _itemController.dispose();
    super.dispose();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'bought':
        return Colors.green;
      case 'inCart':
        return Colors.orange;
      case 'toBuy':
      default:
        return Colors.grey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'bought':
        return Icons.check_circle;
      case 'inCart':
        return Icons.shopping_cart;
      case 'toBuy':
      default:
        return Icons.radio_button_unchecked;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'bought':
        return 'Kupione';
      case 'inCart':
        return 'W koszyku';
      case 'toBuy':
      default:
        return 'Do kupienia';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.listName)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _itemController,
                    decoration: const InputDecoration(
                      hintText: 'Dodaj produkt...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _addItem(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestoreService.getListItems(widget.listId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Błąd pobierania produktów: ${snapshot.error}'),
                  );
                }

                final items = snapshot.data?.docs ?? [];

                if (items.isEmpty) {
                  return const Center(
                    child: Text('Lista jest pusta.'),
                  );
                }

                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final data = item.data() as Map<String, dynamic>;

                    final status = data['status'] ?? 'toBuy';
                    final isBought = status == 'bought';

                    return ListTile(
                      leading: IconButton(
                        icon: Icon(
                          _statusIcon(status),
                          color: _statusColor(status),
                        ),
                        tooltip: _statusLabel(status),
                        onPressed: () => _firestoreService.toggleItem(
                          widget.listId,
                          item.id,
                          status,
                        ),
                      ),
                      title: Text(
                        data['title'] ?? '',
                        style: TextStyle(
                          decoration: isBought
                              ? TextDecoration.lineThrough
                              : null,
                          color: isBought ? Colors.grey : null,
                        ),
                      ),
                      subtitle: Text(_statusLabel(status)),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () => _firestoreService.deleteItem(
                          widget.listId,
                          item.id,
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
    );
  }
}
