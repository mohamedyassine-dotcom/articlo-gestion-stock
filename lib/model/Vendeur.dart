class Vendeur {
  String login;
  String nom;
  String prenom;
  String tel;
  String psw;
  String nomVille;

  Vendeur({
    required this.login,
    required this.nom,
    required this.prenom,
    required this.tel,
    required this.psw,
    required this.nomVille,
  });

  // تحويل البيانات لـ Map باش Firebase يفهمها
  Map<String, dynamic> toMap() {
    return {
      'login': login,
      'nom': nom,
      'prenom': prenom,
      'tel': tel,
      'psw': psw,
      'nomVille': nomVille,
    };
  }
}