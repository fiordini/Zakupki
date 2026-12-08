import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'list_details_screen.dart';

class HomeScreen extends StatelessWidget {
  final User user;
  HomeScreen({super.key, required this.user});

  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  void _showCreateListDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nowa lista zakupów'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Np. Biedronka, Weekend...'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Anuluj')),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await _firestoreService.createList(controller.text.trim(), user.uid);
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Utwórz'),
          ),
        ],
      ),
    );
  }

  void _showJoinListDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Dołącz do listy'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Wpisz 6-znakowy kod zaproszenia'),
          textCapitalization: TextCapitalization.characters,
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Anuluj')),
          ElevatedButton(
            onPressed: () async {
              final success = await _firestoreService.joinListByCode(controller.text, user.uid);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Dołączono do listy!' : 'Nie znaleziono listy o tym kodzie.'),
                  ),
                );
              }
            },
            child: const Text('Dołącz'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moje Listy'),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_add),
            tooltip: 'Dołącz kodem',
            onPressed: () => _showJoinListDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Wyloguj',
            onPressed: () => _authService.signOut(),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.getUserLists(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text('Brak list zakupów. Kliknij + aby utworzyć pierwszą.'),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final inviteCode = data['inviteCode'] ?? '';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text(data['name'] ?? 'Lista', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Kod zaproszenia: $inviteCode'),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy),
                    tooltip: 'Kopiuj kod',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: inviteCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Skopiowano kod: $inviteCode')),
                      );
                    },
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ListDetailsScreen(
                          listId: doc.id,
                          listName: data['name'] ?? 'Lista',
                          userId: user.uid,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateListDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}