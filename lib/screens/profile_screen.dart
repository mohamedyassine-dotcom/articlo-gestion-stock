import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../providers/theme_provider.dart';
import '../providers/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  final String uid; // Firebase Auth UID — never email
  const ProfileScreen({super.key, required this.uid});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _uploadingPhoto = false;

  // ✅ AJOUTÉ : évite de déclencher la création du profil manquant à
  // chaque rebuild du StreamBuilder (sinon on spammerait Firestore).
  bool _profileCreationTriggered = false;

  // ── Changer la photo ──────────────────────────────────────
  Future<void> _changePhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );

    if (picked == null) return;

    setState(() => _uploadingPhoto = true);

    try {
      final file = File(picked.path);

      final ref = FirebaseStorage.instance
          .ref()
          .child('photos/${widget.uid}.jpg');

      await ref.putFile(file);
      final url = await ref.getDownloadURL();

      final uniqueUrl = "$url?t=${DateTime.now().millisecondsSinceEpoch}";

      await FirebaseFirestore.instance
          .collection('Vendeurs')
          .doc(widget.uid)
          .set({'photoUrl': uniqueUrl}, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Photo mise à jour !"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  // ── Mettre à jour un champ Firestore ─────────────────────
  Future<void> _updateField(String field, String newValue) async {
    try {
      // ✅ CORRIGÉ : .set(merge: true) au lieu de .update() — fonctionne
      // même si le document n'existe pas encore (voir ensureProfileDocument).
      await FirebaseFirestore.instance
          .collection('Vendeurs')
          .doc(widget.uid)
          .set({field: newValue}, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Mis à jour réussie !"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint("Erreur: $e");
    }
  }

  // ── Dialog édition ────────────────────────────────────────
  void _showEditDialog(String title, String field, String currentValue) {
    TextEditingController controller =
    TextEditingController(text: currentValue);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Modifier $title"),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: "Nouveau $title",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () {
              _updateField(field, controller.text.trim());
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6200EE),
            ),
            child: const Text(
              "Enregistrer",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Mon Profil",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF6200EE),
        centerTitle: true,
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('Vendeurs')
            .doc(widget.uid)
            .snapshots(),
        builder: (context, snapshot) {
          // ✅ AJOUTÉ : l'écran ne gérait pas du tout les erreurs de flux.
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded, color: Colors.red, size: 56),
                  const SizedBox(height: 12),
                  const Text("Impossible de charger le profil"),
                  const SizedBox(height: 8),
                  Text('${snapshot.error}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          // ✅ CORRIGÉ (bloquant avant) : si le document Vendeurs/{uid}
          // n'existe pas (profil supprimé, ou jamais créé suite à une
          // erreur réseau pendant l'inscription), l'écran restait bloqué
          // indéfiniment sur un indicateur de chargement. On déclenche
          // maintenant la recréation du profil (une seule fois), et le
          // StreamBuilder affichera automatiquement les données dès que le
          // document sera créé côté serveur.
          if (!snapshot.data!.exists) {
            if (!_profileCreationTriggered) {
              _profileCreationTriggered = true;
              AuthService.instance.ensureProfileDocument();
            }
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text("Création de votre profil..."),
                ],
              ),
            );
          }

          final userData = snapshot.data!.data() as Map<String, dynamic>;
          final String photoUrl = userData['photoUrl'] ?? "";
          final String prenom = userData['prenom'] ?? '';
          final String nom = userData['nom'] ?? '';
          final String email = userData['email'] ?? '';

          return SingleChildScrollView(
            child: Column(
              children: [
                // ── Header ────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  decoration: const BoxDecoration(
                    color: Color(0xFF6200EE),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(45),
                      bottomRight: Radius.circular(45),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Photo cliquable
                      GestureDetector(
                        onTap: _changePhoto,
                        child: Stack(
                          children: [
                            CircleAvatar(
                              radius: 60,
                              backgroundImage: photoUrl.isNotEmpty
                                  ? NetworkImage(photoUrl)
                                  : null,
                              child: photoUrl.isEmpty
                                  ? const Icon(Icons.person, size: 80)
                                  : null,
                            ),
                            if (_uploadingPhoto)
                              Positioned.fill(
                                child: CircleAvatar(
                                  radius: 60,
                                  backgroundColor: Colors.black45,
                                  child: const CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: Colors.orange,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        "$prenom $nom",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        email.isNotEmpty ? email : widget.uid,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildSettingsTile(
                        Icons.dark_mode,
                        "Mode Sombre",
                        isDark,
                            (val) => themeProvider.toggleTheme(),
                        isDark,
                      ),

                      const Divider(height: 30),

                      _buildEditableTile(
                          Icons.person, "Prénom", prenom, "prenom", isDark),
                      _buildEditableTile(
                          Icons.badge, "Nom", nom, "nom", isDark),
                      _buildEditableTile(Icons.phone, "Téléphone",
                          userData['tel'] ?? '', "tel", isDark),
                      _buildEditableTile(Icons.location_city, "Ville",
                          userData['nomVille'] ?? '', "nomVille", isDark),

                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF6200EE)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: const Text(
                            "RETOUR AU STOCK",
                            style: TextStyle(
                              color: Color(0xFF6200EE),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Dark mode tile ────────────────────────────────────────
  Widget _buildSettingsTile(
      IconData icon,
      String title,
      bool value,
      Function(bool) onChanged,
      bool isDark,
      ) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        leading: Icon(icon, color: Colors.orange),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: const Color(0xFF6200EE),
        ),
      ),
    );
  }

  // ── Editable tile ─────────────────────────────────────────
  Widget _buildEditableTile(
      IconData icon,
      String label,
      String value,
      String field,
      bool isDark,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF6200EE).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF6200EE), size: 25),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: isDark ? Colors.grey[400] : Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_note, color: Colors.orange, size: 28),
            onPressed: () => _showEditDialog(label, field, value),
          ),
        ],
      ),
    );
  }
}