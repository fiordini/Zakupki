import 'dart:ffi';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String _generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random();
    return List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  // Strumień list zakupów, do których należy użytkownik
  Stream<QuerySnapshot> getUserLists(String uid) {
    return _db
        .collection('shopping_lists')
        .where('members', arrayContains: uid)
        .snapshots();
  }

  // Tworzenie nowej listy zakupów z kodem zaproszenia
  Future<void> createList(String name, String uid) async {
    await _db.collection('shopping_lists').add({
      'name': name,
      'ownerId': uid,
      'members': [uid],
      'inviteCode': _generateInviteCode(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Dołączanie do istniejącej listy za pomocą 6-znakowego kodu
  Future<bool> joinListByCode(String code, String uid) async {
    final query = await _db
        .collection('shopping_lists')
        .where('inviteCode', isEqualTo: code.trim().toUpperCase())
        .limit(1)
        .get();

    if (query.docs.isEmpty) return false;

    final docId = query.docs.first.id;
    await _db.collection('shopping_lists').doc(docId).update({
      'members': FieldValue.arrayUnion([uid]),
    });
    return true;
  }

  // Strumień produktów w wybranej liście
  Stream<QuerySnapshot> getListItems(String listId) {
    return _db
        .collection('shopping_lists')
        .doc(listId)
        .collection('items')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  // Dodawanie produktu do listy
  Future<void> addItem(String listId, String title, String uid, double quantity, String unit) async {
    await _db.collection('shopping_lists').doc(listId).collection('items').add({
      'title': title,
      'quantity': quantity,
      'unit': unit,
      'status': 'toBuy',
      'addedBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Zmiana statusu produktu
  Future<void> toggleItem(
      String listId,
      String itemId,
      String currentStatus,
      ) async {
    String newStatus;

    switch (currentStatus) {
      case 'toBuy':
        newStatus = 'inCart';
        break;
      case 'inCart':
        newStatus = 'bought';
        break;
      case 'bought':
        newStatus = 'toBuy';
        break;
      default:
        throw Exception('Nieznany status produktu: $currentStatus');
    }

    await _db
        .collection('shopping_lists')
        .doc(listId)
        .collection('items')
        .doc(itemId)
        .update({'status': newStatus});
  }

  // Usuwanie produktu
  Future<void> deleteItem(String listId, String itemId) async {
    await _db
        .collection('shopping_lists')
        .doc(listId)
        .collection('items')
        .doc(itemId)
        .delete();
  }
}