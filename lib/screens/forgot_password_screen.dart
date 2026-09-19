// lib/screens/forgot_password_screen.dart
//
// Firebase handles the reset email — one line of code does everything.
//
import 'package:flutter/material.dart';
import '../providers/auth_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _formKey   = GlobalKey<FormState>();
  bool  _isLoading = false;
  bool  _sent      = false;

  static const Color kPrimary = Color(0xFF6200EE);

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final result = await AuthService.instance.sendPasswordReset(_emailCtrl.text);

    if (!mounted) return;
    setState(() => _isLoading = false);

    // ✅ CORRIGÉ : avant, le résultat de sendPasswordReset() était ignoré et
    // l'écran affichait toujours "Email envoyé !", même dans les rares cas
    // où Firebase renvoie une vraie erreur exploitable (ex: 'invalid-email',
    // 'too-many-requests'). On distingue maintenant explicitement les deux cas.
    if (result.success) {
      setState(() => _sent = true);
    } else {
      _showSnackBar(result.errorMessage ?? 'Une erreur est survenue.');
    }
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: Colors.red,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mot de passe oublié', style: TextStyle(color: Colors.white)),
        backgroundColor: kPrimary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: _sent ? _successView() : _formView(),
      ),
    );
  }

  Widget _formView() => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Icon(Icons.lock_reset, size: 60, color: kPrimary),
        const SizedBox(height: 20),
        const Text(
          'Réinitialiser le mot de passe',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Entrez votre email et nous vous enverrons un lien de réinitialisation.',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 32),
        TextFormField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          validator: (v) => (v?.contains('@') ?? false) ? null : 'Email invalide',
          decoration: InputDecoration(
            labelText: 'Email',
            prefixIcon: const Icon(Icons.email_outlined, color: kPrimary),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: kPrimary, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _send,
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: _isLoading
                ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)
                : const Text(
                    'ENVOYER LE LIEN',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
          ),
        ),
      ],
    ),
  );

  Widget _successView() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.mark_email_read_outlined, size: 80, color: Colors.green),
        const SizedBox(height: 24),
        const Text('Email envoyé !', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Text(
          'Un lien de réinitialisation a été envoyé à ${_emailCtrl.text}.\nVérifiez votre boite spam si nécessaire.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.grey, fontSize: 15),
        ),
        const SizedBox(height: 32),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Retour à la connexion', style: TextStyle(color: kPrimary, fontSize: 15)),
        ),
      ],
    ),
  );
}