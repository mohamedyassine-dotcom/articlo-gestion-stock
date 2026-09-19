
import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/article_model.dart';
import 'mouvement_service.dart';

class ArticleService {
  ArticleService._();

  static final ArticleService instance = ArticleService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String uid) {
    return _db
        .collection('Vendeurs')
        .doc(uid)
        .collection('articles');
  }

  // ─────────────────────────────────────────────────────────────
  // Récupérer les articles d'un utilisateur en temps réel
  // ─────────────────────────────────────────────────────────────
  Stream<List<ArticleModel>> streamByUser(String uid) {
    return _col(uid).snapshots().map(
      (snapshot) {
        return snapshot.docs
            .map(
              (doc) => ArticleModel.fromMap(
                doc.data(),
                doc.id,
              ),
            )
            .toList();
      },
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Ajouter un article + historique
  // ─────────────────────────────────────────────────────────────
  Future<void> addWithLog(ArticleModel article) async {
    final docRef = await _col(article.vendeurUid).add(
      article.toMap(),
    );

    await MouvementService.instance.log(
      uid: article.vendeurUid,
      type: MouvType.entree,
      articleNom: article.description,
      quantite: article.quantite,
      articleId: docRef.id,
      note: 'Ajout de l’article',
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Modifier le stock + historique
  // ─────────────────────────────────────────────────────────────
  Future<void> adjustStockWithLog({
    required String id,
    required String vendeurUid,
    required String articleNom,
    required int delta,
  }) async {
    final docRef = _col(vendeurUid).doc(id);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);

      if (!snapshot.exists) {
        throw Exception('Article introuvable');
      }

      final data = snapshot.data() as Map<String, dynamic>;

      final int currentQuantity =
          (data['quantite'] ?? 0).toInt();

      final int newQuantity = currentQuantity + delta;

      if (newQuantity < 0) {
        throw Exception('Stock insuffisant');
      }

      transaction.update(
        docRef,
        {
          'quantite': newQuantity,
        },
      );
    });

    await MouvementService.instance.log(
      uid: vendeurUid,
      type: delta >= 0 ? MouvType.entree : MouvType.sortie,
      articleNom: articleNom,
      quantite: delta.abs(),
      articleId: id,
      note: delta >= 0
          ? 'Entrée de stock'
          : 'Sortie de stock',
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Modifier un article + historique
  // ─────────────────────────────────────────────────────────────
  Future<void> updateWithLog({
    required String id,
    required String vendeurUid,
    required Map<String, dynamic> fields,
    required String articleNom,
    required int quantiteApres,
  }) async {
    await _col(vendeurUid).doc(id).update(fields);

    await MouvementService.instance.log(
      uid: vendeurUid,
      type: MouvType.modification,
      articleNom: articleNom,
      quantite: quantiteApres,
      articleId: id,
      note: 'Modification de l’article',
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Supprimer un article + historique
  // ─────────────────────────────────────────────────────────────
  Future<void> deleteWithLog({
    required String id,
    required String vendeurUid,
    required String articleNom,
    required int derniereQuantite,
  }) async {
    await _col(vendeurUid).doc(id).delete();

    await MouvementService.instance.log(
      uid: vendeurUid,
      type: MouvType.suppression,
      articleNom: articleNom,
      quantite: derniereQuantite,
      articleId: id,
      note: 'Suppression de l’article',
    );
  }
}
