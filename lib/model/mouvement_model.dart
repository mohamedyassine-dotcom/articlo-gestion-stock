// lib/model/mouvement_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class MouvementModel {
  final String id;
  final String type; // 'entree' | 'sortie' | 'modification' | 'suppression'
  final String articleNom;
  final int quantite; // ✅ FIX: was double, should be int
  final DateTime date;
  final String? note;
  final String? articleId;

  MouvementModel({
    required this.id,
    required this.type,
    required this.articleNom,
    required this.quantite,
    required this.date,
    this.note,
    this.articleId,
  });

  factory MouvementModel.fromMap(Map<String, dynamic> map, String id) {
    return MouvementModel(
      id: id,
      type: map['type'] ?? '',
      articleNom: map['articleNom'] ?? '',
      quantite: (map['quantite'] ?? 0).toInt(), // ✅ FIX: was .toDouble() which causes runtime error
      date: (map['date'] as Timestamp).toDate(),
      note: map['note'],
      articleId: map['articleId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'articleNom': articleNom,
      'quantite': quantite,
      'date': Timestamp.fromDate(date),
      'note': note,
      'articleId': articleId,
    };
  }
}