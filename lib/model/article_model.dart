class ArticleModel {
  final String? id;
  final String description;
  final double prix;
  final int quantite;
  final String categorie;
  final String vendeurUid;

  ArticleModel({
    this.id,
    required this.description,
    required this.prix,
    required this.quantite,
    required this.categorie,
    required this.vendeurUid,
  });

  factory ArticleModel.fromMap(
    Map<String, dynamic> map,
    String id,
  ) {
    return ArticleModel(
      id: id,
      description: map['description'] ?? '',
      prix: (map['prix'] ?? 0).toDouble(),
      quantite: (map['quantite'] ?? 0).toInt(),
      categorie: map['categorie'] ?? 'Autre',
      vendeurUid: map['vendeurUid'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'description': description,
      'prix': prix,
      'quantite': quantite,
      'categorie': categorie,
      'vendeurUid': vendeurUid,
    };
  }
}
