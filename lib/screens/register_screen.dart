// lib/screens/register_screen.dart
//
// Uses AuthService.register() — no manual Firestore writes,
// no password hashing, no email uniqueness checks (Firebase handles it).
//
import 'package:flutter/material.dart';
import '../providers/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // ── Form key + controllers ─────────────────────────────────────────
  final _formKey         = GlobalKey<FormState>();
  final _prenomCtrl      = TextEditingController();
  final _nomCtrl         = TextEditingController();
  final _telCtrl         = TextEditingController();
  final _loginCtrl       = TextEditingController();
  final _passwordCtrl    = TextEditingController();

  bool    _obscure      = true;
  String? _selectedVille;
  bool    _isLoading    = false;

  static const Color kPurple = Color(0xFF6200EE);

  final List<String> _villesMaroc = [
    'Agadir', 'Casablanca', 'Fès', 'Marrakech', 'Rabat', 'Tanger',
    'Meknès', 'Oujda', 'Kénitra', 'Tetouan', 'Safi', 'Beni Mellal', 'Khouribga',
  ];

  @override
  void dispose() {
    _prenomCtrl.dispose();
    _nomCtrl.dispose();
    _telCtrl.dispose();
    _loginCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedVille == null) {
      _snack('Veuillez choisir votre ville', Colors.orange);
      return;
    }

    setState(() => _isLoading = true);

    // AuthService handles everything: Firebase Auth + Firestore profile
    final result = await AuthService.instance.register(
      email:     _loginCtrl.text,
      password:  _passwordCtrl.text,
      prenom:    _prenomCtrl.text,
      nom:       _nomCtrl.text,
      tel:       _telCtrl.text,
      nomVille:  _selectedVille!,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result.success) {
      _snack(result.errorMessage!, Colors.red);
      return;
    }

    _snack('Compte créé ! Vérifiez votre email. 📧', Colors.green);
    Navigator.pop(context);
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Header
              Container(
                height: 220,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF8E24AA), kPurple],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(bottomLeft: Radius.circular(100)),
                ),
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.person_add_outlined, size: 60, color: Colors.white),
                      SizedBox(height: 10),
                      Text(
                        'Inscription',
                        style: TextStyle(
                          color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
                child: Column(
                  children: [
                    // Prénom + Nom
                    Row(children: [
                      Expanded(child: _cardField(_prenomCtrl, 'Prénom', Icons.badge_outlined,
                        validator: (v) => v!.trim().isEmpty ? 'Requis' : null)),
                      const SizedBox(width: 12),
                      Expanded(child: _cardField(_nomCtrl, 'Nom', Icons.person_outline,
                        validator: (v) => v!.trim().isEmpty ? 'Requis' : null)),
                    ]),
                    const SizedBox(height: 15),

                    _cardField(
                      _telCtrl, 'Téléphone (06/07...)', Icons.phone_android_outlined,
                      type: TextInputType.phone,
                      validator: (v) {
                        if (!RegExp(r'^(06|07)[0-9]{8}$').hasMatch(v ?? '')) {
                          return '06XXXXXXXX ou 07XXXXXXXX';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 15),

                    // Ville
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      decoration: _cardDeco(),
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedVille,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          icon: Icon(Icons.location_on_outlined, color: kPurple),
                        ),
                        hint: const Text('Choisir votre ville'),
                        items: _villesMaroc
                            .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                            .toList(),
                        onChanged: (val) => setState(() => _selectedVille = val),
                      ),
                    ),
                    const SizedBox(height: 15),

                    _cardField(
                      _loginCtrl, 'Email', Icons.email_outlined,
                      type: TextInputType.emailAddress,
                      validator: (v) {
                        if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v ?? '')) {
                          return 'Email invalide';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 15),

                    // Password
                    Container(
                      decoration: _cardDeco(),
                      child: TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscure,
                        validator: (v) {
                          if ((v?.length ?? 0) < 6) return '6 caractères minimum';
                          if (!RegExp(r'[A-Z]').hasMatch(v!)) return 'Ajoutez une majuscule';
                          if (!RegExp(r'[0-9]').hasMatch(v)) return 'Ajoutez un chiffre';
                          return null;
                        },
                        decoration: _inputDeco('Mot de passe (maj + chiffre)', Icons.lock_outline)
                            .copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure ? Icons.visibility_off : Icons.visibility,
                              color: Colors.grey,
                            ),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),

                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPurple,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          elevation: 5,
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text(
                                'CRÉER LE COMPTE',
                                style: TextStyle(
                                  color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDeco() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(15),
    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 5))],
  );

  InputDecoration _inputDeco(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, color: kPurple),
    border: InputBorder.none,
    contentPadding: const EdgeInsets.symmetric(vertical: 15),
  );

  Widget _cardField(
    TextEditingController ctrl,
    String hint,
    IconData icon, {
    TextInputType type = TextInputType.text,
    String? Function(String?)? validator,
  }) =>
      Container(
        decoration: _cardDeco(),
        child: TextFormField(
          controller: ctrl,
          keyboardType: type,
          validator: validator,
          decoration: _inputDeco(hint, icon),
        ),
      );
}