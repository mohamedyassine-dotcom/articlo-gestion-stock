

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../providers/auth_service.dart';
import '../services/article_service.dart';
import '../model/article_model.dart';
import '../screens/profile_screen.dart';
import 'historique_screen.dart';

class HomeScreen extends StatefulWidget {
  final String uid; // Firebase Auth UID — never email
  const HomeScreen({super.key, required this.uid});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // ✅ CORRIGÉ : ces deux champs étaient déclarés `final` dans le fichier
  // d'origine, ce qui les rendait impossibles à modifier après la première
  // construction du widget. La recherche et le filtre par catégorie ne
  // pouvaient donc jamais changer, quoi que l'utilisateur fasse.
  String _searchText = '';
  String _selectedCategory = 'Tous';

  final TextEditingController _searchCtrl = TextEditingController();

  static const Color kPurple = Color(0xFF6200EE);

  final List<String> _categories = const [
    'Tous', 'Général', 'Électronique', 'Informatique',
    'Accessoires', 'Audio', 'Réseau', 'Autre',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    await AuthService.instance.signOut();
    // AuthGate in main.dart automatically navigates to LoginScreen
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  // ══════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF5F7FA),
      drawer: _buildDrawer(isDark),
      appBar: AppBar(
        title: const Text('Gestion de Stock',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : kPurple,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      // ── Main body: real-time stream from ArticleService ────────────
      body: StreamBuilder<List<ArticleModel>>(
        stream: ArticleService.instance.streamByUser(widget.uid),
        builder: (context, snapshot) {
          // ✅ AJOUTÉ : le fichier d'origine ne gérait pas snapshot.hasError.
          // Sans index composite Firestore (voir firebase/firestore.indexes.json),
          // cette requête échoue et affichait un spinner infini.
          if (snapshot.hasError) {
            return _buildStreamError(isDark, '${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: kPurple));
          }

          final allArticles = snapshot.data!;

          // Stats
          double totalValue = 0;
          int lowStockCount = 0;
          for (final a in allArticles) {
            totalValue += a.prix * a.quantite;
            if (a.quantite <= 5) lowStockCount++;
          }

          // Filter
          final filtered = allArticles.where((a) {
            final matchSearch = _searchText.isEmpty ||
                a.description.toLowerCase().contains(_searchText.toLowerCase());
            final matchCat = _selectedCategory == 'Tous' ||
                a.categorie == _selectedCategory;
            return matchSearch && matchCat;
          }).toList();

          return Column(
            children: [
              _buildStatsRow(totalValue, lowStockCount, allArticles.length, isDark),
              _buildSearchBar(isDark),
              _buildCategoryChips(isDark),
              const SizedBox(height: 4),
              Expanded(
                child: filtered.isEmpty
                    ? _buildEmptyState(isDark, allArticles.isEmpty)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) =>
                            _buildArticleCard(filtered[index], isDark),
                      ),
              ),
            ],
          );
        },
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDialog(isDark),
        backgroundColor: kPurple,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Ajouter', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // STATS ROW
  // ══════════════════════════════════════════════════════════════════
  Widget _buildStatsRow(double totalValue, int lowStockCount, int totalArticles, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: _statCard(
              icon: Icons.inventory_2_rounded,
              label: 'Valeur totale',
              value: '${totalValue.toStringAsFixed(2)} DH',
              color: kPurple,
              isDark: isDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _statCard(
              icon: Icons.warning_amber_rounded,
              label: 'Stock faible',
              value: '$lowStockCount article${lowStockCount > 1 ? 's' : ''}',
              color: lowStockCount > 0 ? Colors.orange : Colors.green,
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(
              fontWeight: FontWeight.bold, fontSize: 16,
              color: isDark ? Colors.white : Colors.black87)),
          Text(label, style: TextStyle(
              fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600])),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // SEARCH + CATEGORY FILTER
  // ══════════════════════════════════════════════════════════════════
  Widget _buildSearchBar(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _searchText = v),
        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        decoration: InputDecoration(
          hintText: 'Rechercher un article...',
          hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
          prefixIcon: Icon(Icons.search, color: isDark ? Colors.grey[400] : Colors.grey[600]),
          suffixIcon: _searchText.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _searchText = '');
                  },
                )
              : null,
          filled: true,
          fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChips(bool isDark) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final selected = cat == _selectedCategory;
          return ChoiceChip(
            label: Text(cat),
            selected: selected,
            onSelected: (_) => setState(() => _selectedCategory = cat),
            selectedColor: kPurple,
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            labelStyle: TextStyle(
              color: selected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: selected ? kPurple : Colors.grey.withValues(alpha: 0.3)),
            ),
          );
        },
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // ARTICLE CARD
  // ══════════════════════════════════════════════════════════════════
  Widget _buildArticleCard(ArticleModel a, bool isDark) {
    final lowStock = a.quantite <= 5;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: lowStock ? Border.all(color: Colors.orange.withValues(alpha: 0.5)) : null,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.description,
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15,
                            color: isDark ? Colors.white : Colors.black87)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: kPurple.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(a.categorie,
                          style: const TextStyle(color: kPurple, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: isDark ? Colors.white70 : Colors.grey[700]),
                onSelected: (value) {
                  if (value == 'edit') _showEditDialog(a, isDark);
                  if (value == 'delete') _confirmDelete(a);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Modifier')),
                  PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('${a.prix.toStringAsFixed(2)} DH',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15,
                      color: isDark ? Colors.white : Colors.black87)),
              const Spacer(),
              // ── Quick stock adjust ──
              _qtyButton(Icons.remove, () => _adjustStock(a, -1)),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: (lowStock ? Colors.orange : kPurple).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: (lowStock ? Colors.orange : kPurple).withValues(alpha: 0.3)),
                ),
                child: Text('${a.quantite}',
                    style: TextStyle(fontWeight: FontWeight.bold,
                        color: lowStock ? Colors.orange : kPurple)),
              ),
              _qtyButton(Icons.add, () => _adjustStock(a, 1)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: kPurple.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: kPurple),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // EMPTY / ERROR STATES
  // ══════════════════════════════════════════════════════════════════
  Widget _buildEmptyState(bool isDark, bool noArticlesAtAll) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 72, color: isDark ? Colors.grey[700] : Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            noArticlesAtAll
                ? "Aucun article pour le moment.\nAppuyez sur « Ajouter » pour commencer."
                : "Aucun article ne correspond à votre recherche",
            textAlign: TextAlign.center,
            style: TextStyle(color: isDark ? Colors.white54 : Colors.black38, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildStreamError(bool isDark, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.red, size: 56),
            const SizedBox(height: 12),
            const Text("Impossible de charger le stock",
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(error, textAlign: TextAlign.center,
                style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 12)),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // ACTIONS : ajouter / modifier / supprimer / ajuster le stock
  //
  // Toutes passent par les méthodes *WithLog d'ArticleService, qui
  // écrivent l'article ET le mouvement d'historique dans un seul batch
  // atomique (voir article_service.dart) — le stock et l'historique
  // restent donc toujours synchronisés, même en cas de coupure réseau.
  // ══════════════════════════════════════════════════════════════════
  Future<void> _adjustStock(ArticleModel a, int delta) async {
    if (a.id == null) return;
    if (delta < 0 && a.quantite <= 0) return; // déjà à 0, rien à retirer
    try {
      await ArticleService.instance.adjustStockWithLog(
        id: a.id!,
        vendeurUid: widget.uid,
        articleNom: a.description,
        delta: delta,
      );
    } catch (e) {
      if (mounted) _snack('Erreur : $e', Colors.red);
    }
  }

  void _confirmDelete(ArticleModel a) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Supprimer l'article"),
        content: Text('Voulez-vous vraiment supprimer "${a.description}" ?\nCette action est irréversible.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              if (a.id == null) return;
              try {
                await ArticleService.instance.deleteWithLog(
                  id: a.id!,
                  vendeurUid: widget.uid,
                  articleNom: a.description,
                  derniereQuantite: a.quantite,
                );
                if (mounted) _snack('Article supprimé', Colors.green);
              } catch (e) {
                if (mounted) _snack('Erreur : $e', Colors.red);
              }
            },
            child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAddDialog(bool isDark) {
    _showArticleForm(isDark: isDark, existing: null);
  }

  void _showEditDialog(ArticleModel article, bool isDark) {
    _showArticleForm(isDark: isDark, existing: article);
  }

  /// Formulaire commun pour l'ajout et la modification d'un article.
  void _showArticleForm({required bool isDark, ArticleModel? existing}) {
    final isEdit = existing != null;
    final formKey = GlobalKey<FormState>();
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final prixCtrl = TextEditingController(text: existing != null ? existing.prix.toString() : '');
    final qteCtrl = TextEditingController(text: existing != null ? existing.quantite.toString() : '');
    String selectedCat = existing?.categorie ?? _categories.firstWhere((c) => c != 'Tous');
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(isEdit ? "Modifier l'article" : "Ajouter un article"),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Description'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: prixCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Prix (DH)'),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').replaceAll(',', '.'));
                      if (n == null || n < 0) return 'Prix invalide';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: qteCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantité'),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n == null || n < 0) return 'Quantité invalide';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCat,
                    decoration: const InputDecoration(labelText: 'Catégorie'),
                    items: _categories
                        .where((c) => c != 'Tous')
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) => setDialogState(() => selectedCat = val ?? selectedCat),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: kPurple),
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);

                      final desc = descCtrl.text.trim();
                      final prix = double.parse(prixCtrl.text.replaceAll(',', '.'));
                      final qte = int.parse(qteCtrl.text);

                      try {
                        if (isEdit) {
                          await ArticleService.instance.updateWithLog(
                            id: existing.id!,
                            vendeurUid: widget.uid,
                            fields: {
                              'description': desc,
                              'prix': prix,
                              'quantite': qte,
                              'categorie': selectedCat,
                            },
                            articleNom: desc,
                            quantiteApres: qte,
                          );
                        } else {
                          final article = ArticleModel(
                            description: desc,
                            prix: prix,
                            quantite: qte,
                            categorie: selectedCat,
                            vendeurUid: widget.uid, // ← uid, not email
                          );
                          await ArticleService.instance.addWithLog(article);
                        }

                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          _snack(isEdit ? 'Article modifié' : 'Article ajouté', Colors.green);
                        }
                      } catch (e) {
                        setDialogState(() => saving = false);
                        if (mounted) _snack('Erreur : $e', Colors.red);
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(isEdit ? 'Enregistrer' : 'Ajouter', style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // DRAWER
  // ══════════════════════════════════════════════════════════════════
  Widget _buildDrawer(bool isDark) {
    return Drawer(
      child: Column(children: [
        // ✅ CORRIGÉ : `stream: null` dans le fichier d'origine — un
        // StreamBuilder avec un stream null ne se met jamais à jour et
        // affichait "Chargement..." en permanence. Il écoute maintenant
        // réellement le document du profil.
        StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('Vendeurs').doc(widget.uid).snapshots(),
          builder: (ctx, snap) {
            String nomComplet = 'Chargement...';
            String email = widget.uid;
            String photoUrl = '';

            if (snap.hasData && snap.data!.exists) {
              final d = snap.data!.data() as Map<String, dynamic>;
              final prenom = d['prenom'] ?? '';
              final nom = d['nom'] ?? '';
              nomComplet = ('$prenom $nom').trim();
              if (nomComplet.isEmpty) nomComplet = 'Vendeur';
              email = d['email'] ?? widget.uid;
              photoUrl = d['photoUrl'] ?? '';
            }

            return UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF8E24AA), kPurple]),
              ),
              accountName: Text(nomComplet),
              accountEmail: Text(email),
              currentAccountPicture: CircleAvatar(
                backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                child: photoUrl.isEmpty ? const Icon(Icons.person) : null,
              ),
            );
          },
        ),

        ListTile(
          leading: const Icon(Icons.person_outline),
          title: const Text('Mon Profil'),
          onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(
              builder: (_) => ProfileScreen(uid: widget.uid),
            ));
          },
        ),

        ListTile(
          leading: const Icon(Icons.history_rounded),
          title: const Text('Historique'),
          onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(
              builder: (_) => HistoriqueScreen(uid: widget.uid),
            ));
          },
        ),

        const Spacer(),
        const Divider(),

        ListTile(
          leading: const Icon(Icons.logout_rounded, color: Colors.red),
          title: const Text('Déconnexion', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          onTap: _signOut,
        ),
        const SizedBox(height: 20),
      ]),
    );
  }
}