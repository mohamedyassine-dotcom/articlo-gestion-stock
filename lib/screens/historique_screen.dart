// lib/screens/historique_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../model/mouvement_model.dart';
import '../services/mouvement_service.dart';
import '../providers/theme_provider.dart';
import 'package:intl/intl.dart';

class HistoriqueScreen extends StatefulWidget {
  final String uid; // Firebase Auth UID — never email
  const HistoriqueScreen({super.key, required this.uid});

  @override
  State<HistoriqueScreen> createState() => _HistoriqueScreenState();
}

// ✅ CORRIGÉ : `with SingleTickerProviderStateMixin` et l'AnimationController
// associé ont été retirés — ils étaient créés et démarrés (`.forward()`)
// mais n'étaient reliés à aucun widget de l'écran (aucune Animation/
// AnimatedBuilder ne les utilisait). Code mort sans impact fonctionnel,
// nettoyé ici. Les animations d'apparition des cartes utilisent déjà
// TweenAnimationBuilder plus bas, indépendamment de ce controller.
class _HistoriqueScreenState extends State<HistoriqueScreen> {
  String _filterType = 'tous';
  String _searchText = '';
  Key _streamKey = UniqueKey();

  static const Color kPurple = Color(0xFF6200EE);

  Future<void> _onRefresh() async {
    setState(() => _streamKey = UniqueKey());
    await Future.delayed(const Duration(milliseconds: 600));
  }

  // ── Color & Icon helpers ──────────────────────────────────
  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'entree':
        return const Color(0xFF00C853); // vivid green
      case 'sortie':
        return const Color(0xFFFF6D00); // vivid orange
      case 'suppression':
        return const Color(0xFFD50000); // vivid red
      case 'modification':
        return const Color(0xFF2979FF); // vivid blue
      default:
        return Colors.blueAccent;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'entree':
        return Icons.arrow_downward_rounded;
      case 'sortie':
        return Icons.arrow_upward_rounded;
      case 'suppression':
        return Icons.delete_forever_rounded;
      case 'modification':
        return Icons.edit_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  String _getTypeLabel(String type) {
    switch (type.toLowerCase()) {
      case 'entree':
        return 'ENTRÉE';
      case 'sortie':
        return 'SORTIE';
      case 'suppression':
        return 'SUPPRESSION';
      case 'modification':
        return 'MODIFICATION';
      default:
        return type.toUpperCase();
    }
  }

  // ── Build ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final bg = isDark ? const Color(0xFF0E0E14) : const Color(0xFFF4F3FA);
    final headerBg = isDark ? const Color(0xFF1A1A2E) : kPurple;

    return Scaffold(
      backgroundColor: bg,
      body: CustomScrollView(
        slivers: [
          // ── SliverAppBar (collapsible header) ────────────
          SliverAppBar(
            expandedHeight: 140,
            floating: false,
            pinned: true,
            backgroundColor: headerBg,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete_sweep_rounded, color: Colors.white),
                tooltip: "Vider l'historique",
                onPressed: _confirmClear,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 60, bottom: 16),
              title: const Text(
                "Historique des Stocks",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1A1A2E), const Color(0xFF16213E)]
                        : [const Color(0xFF8E24AA), kPurple],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 20, bottom: 50),
                    child: Icon(
                      Icons.history_rounded,
                      size: 70,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Search bar ───────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _buildSearchBar(isDark),
            ),
          ),

          // ── Filter chips ─────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: _buildFilterRow(isDark),
            ),
          ),

          // ── Stream content ───────────────────────────────
          SliverFillRemaining(
            child: RefreshIndicator(
              color: kPurple,
              onRefresh: _onRefresh,
              child: StreamBuilder<List<MouvementModel>>(
                key: _streamKey,
                stream: MouvementService.instance.stream(widget.uid),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _buildError();
                  }
                  // ✅ CORRIGÉ : `!snapshot.hasData` au lieu de
                  // `connectionState == ConnectionState.waiting` — couvre
                  // aussi le cas (rare mais possible) où l'état est déjà
                  // `active` sans qu'aucune donnée n'ait encore été reçue,
                  // évitant un `snapshot.data!` sur une valeur null.
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: kPurple),
                    );
                  }

                  final allMouvements = snapshot.data!;

                  // Filter by type
                  var filtered = _filterType == 'tous'
                      ? allMouvements
                      : allMouvements
                          .where((m) => m.type == _filterType)
                          .toList();

                  // Filter by search text
                  if (_searchText.isNotEmpty) {
                    filtered = filtered
                        .where((m) =>
                            m.articleNom.toLowerCase().contains(_searchText))
                        .toList();
                  }

                  if (filtered.isEmpty) {
                    return _buildEmptyState(isDark);
                  }

                  // Group by date
                  final grouped = _groupByDate(filtered);

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: grouped.length,
                    itemBuilder: (context, index) {
                      final entry = grouped[index];
                      if (entry['isHeader'] == true) {
                        return _buildDateHeader(entry['label'], isDark);
                      }
                      final mouv = entry['mouvement'] as MouvementModel;
                      return _buildMouvCard(mouv, isDark, index);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Search bar ────────────────────────────────────────────
  Widget _buildSearchBar(bool isDark) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        onChanged: (v) => setState(() => _searchText = v.toLowerCase()),
        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        decoration: InputDecoration(
          hintText: "Rechercher un article...",
          hintStyle: TextStyle(
            color: isDark ? Colors.grey[500] : Colors.grey[400],
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: isDark ? Colors.grey[400] : kPurple,
          ),
          suffixIcon: _searchText.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 20),
                  color: Colors.grey,
                  onPressed: () => setState(() => _searchText = ''),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  // ── Filter chips row ──────────────────────────────────────
  //
  // ✅ CORRIGÉ : le filtre "Modifications" était absent alors que
  // MouvementModel gère bien ce 4ᵉ type (couleur bleue, icône crayon,
  // libellé "MODIFICATION" déjà prévus dans les helpers ci-dessus). Un
  // mouvement de modification restait donc consultable uniquement via
  // "Tous", sans pouvoir l'isoler.
  Widget _buildFilterRow(bool isDark) {
    final filters = [
      {'key': 'tous', 'label': 'Tous', 'icon': Icons.list_rounded},
      {'key': 'entree', 'label': 'Entrées', 'icon': Icons.arrow_downward_rounded},
      {'key': 'sortie', 'label': 'Sorties', 'icon': Icons.arrow_upward_rounded},
      {'key': 'modification', 'label': 'Modifiés', 'icon': Icons.edit_rounded},
      {'key': 'suppression', 'label': 'Supprimés', 'icon': Icons.delete_rounded},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final isSelected = _filterType == f['key'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              child: FilterChip(
                avatar: Icon(
                  f['icon'] as IconData,
                  size: 16,
                  color: isSelected ? Colors.white : kPurple,
                ),
                label: Text(
                  f['label'] as String,
                  style: TextStyle(
                    color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                selected: isSelected,
                onSelected: (_) => setState(() => _filterType = f['key'] as String),
                selectedColor: kPurple,
                backgroundColor: isDark ? const Color(0xFF1E1E2E) : Colors.white,
                checkmarkColor: Colors.white,
                showCheckmark: false,
                elevation: isSelected ? 4 : 1,
                shadowColor: kPurple.withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected ? kPurple : Colors.transparent,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Group movements by date ────────────────────────────────
  List<Map<String, dynamic>> _groupByDate(List<MouvementModel> mouvements) {
    final result = <Map<String, dynamic>>[];
    String? lastDate;

    for (final mouv in mouvements) {
      final dateLabel = _formatDateHeader(mouv.date);

      if (dateLabel != lastDate) {
        result.add({'isHeader': true, 'label': dateLabel});
        lastDate = dateLabel;
      }
      result.add({'isHeader': false, 'mouvement': mouv});
    }
    return result;
  }

  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final d = DateTime(date.year, date.month, date.day);

    if (d == today) return "Aujourd'hui";
    if (d == yesterday) return "Hier";
    return DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(date);
  }

  // ── Date section header ───────────────────────────────────
  Widget _buildDateHeader(String label, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Divider(
              color: isDark ? Colors.grey[800] : Colors.grey[300],
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }

  // ── Movement card ─────────────────────────────────────────
  Widget _buildMouvCard(MouvementModel m, bool isDark, int index) {
    final color = _getTypeColor(m.type);
    final icon = _getTypeIcon(m.type);
    final label = _getTypeLabel(m.type);
    final type = m.type.toLowerCase();
    final time = DateFormat('HH:mm').format(m.date);

    // ✅ CORRIGÉ : avant, seul 'entree' affichait '+', et TOUT le reste
    // (y compris 'modification') affichait '-'. Or pour une modification,
    // `quantite` représente la quantité résultante après édition (pas une
    // quantité retirée) — afficher "-12" laissait croire à une sortie de
    // stock alors que le stock pouvait très bien avoir augmenté. On
    // n'affiche donc un signe que pour les vraies variations (entrée /
    // sortie / suppression) ; les modifications affichent la quantité
    // sans signe trompeur.
    String qtyPrefix;
    switch (type) {
      case 'entree':
        qtyPrefix = '+';
        break;
      case 'sortie':
      case 'suppression':
        qtyPrefix = '-';
        break;
      default:
        qtyPrefix = '';
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + (index % 10) * 40),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: child,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            left: BorderSide(color: color, width: 4),
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Icon bubble
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),

              const SizedBox(width: 12),

              // Main info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.articleNom,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              color: color,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.access_time_rounded,
                          size: 11,
                          color: isDark ? Colors.grey[500] : Colors.grey[400],
                        ),
                        const SizedBox(width: 3),
                        Text(
                          time,
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? Colors.grey[500] : Colors.grey[400],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Quantity badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
                ),
                child: Text(
                  "$qtyPrefix${m.quantite}",
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Empty state ───────────────────────────────────────────
  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history_rounded,
            size: 80,
            color: isDark ? Colors.grey[700] : Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            _searchText.isNotEmpty
                ? "Aucun résultat pour \"$_searchText\""
                : "Aucun mouvement trouvé",
            style: TextStyle(
              color: isDark ? Colors.white54 : Colors.black38,
              fontSize: 16,
            ),
          ),
          if (_filterType != 'tous')
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton(
                onPressed: () => setState(() => _filterType = 'tous'),
                child: const Text(
                  "Afficher tous les mouvements",
                  style: TextStyle(color: kPurple),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.red, size: 60),
          const SizedBox(height: 12),
          const Text("Erreur de chargement"),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _onRefresh,
            child: const Text("Réessayer"),
          ),
        ],
      ),
    );
  }

  // ── Confirm clear dialog ──────────────────────────────────
  void _confirmClear() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text("Vider l'historique"),
          ],
        ),
        content: const Text(
          "Cette action est irréversible. Toutes les traces seront supprimées définitivement.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              _clearAll();
              Navigator.pop(ctx);
            },
            child: const Text(
              "Vider tout",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAll() async {
    await MouvementService.instance.clearAll(widget.uid);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text("Historique vidé avec succès"),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }
}