

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../model/mouvement_model.dart';

enum MouvType {
  entree,
  sortie,
  modification,
  suppression,
}

extension MouvTypeExt on MouvType {
  String get value => name;
}

class MouvementService {
  MouvementService._();

  static final MouvementService instance = MouvementService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String uid) {
    return _db
        .collection('Vendeurs')
        .doc(uid)
        .collection('mouvements');
  }

  // ─────────────────────────────────────────────────────────────
  // Ajouter un mouvement dans l'historique
  // ─────────────────────────────────────────────────────────────
  Future<void> log({
    required String uid,
    required MouvType type,
    required String articleNom,
    required int quantite,
    String? articleId,
    String? note,
  }) async {
    try {
      await _col(uid).add({
        'type': type.value,
        'articleNom': articleNom,
        'quantite': quantite,
        'date': FieldValue.serverTimestamp(),
        'articleId': articleId,
        'note': note,
      });
    } catch (e) {
      debugPrint(
        '[MouvementService.log] Échec écriture mouvement : $e',
      );
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Stream de tous les mouvements
  // ─────────────────────────────────────────────────────────────
  Stream<List<MouvementModel>> stream(String uid) {
    return _col(uid)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => MouvementModel.fromMap(
                  doc.data(),
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  // ─────────────────────────────────────────────────────────────
  // Supprimer tout l'historique
  // ─────────────────────────────────────────────────────────────
  Future<void> clearAll(String uid) async {
    final snap = await _col(uid).get();

    final batch = _db.batch();

    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }
}
