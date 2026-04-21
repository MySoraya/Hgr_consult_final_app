import 'package:flutter/material.dart';

class SecurityPage extends StatelessWidget {
  const SecurityPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sécurité')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.lock),
            title: const Text('Changer le mot de passe'),
            onTap: () {
              // Rediriger vers la page de changement de mot de passe
            },
          ),
          ListTile(
            leading: const Icon(Icons.security),
            title: const Text('Activer l’authentification à 2 facteurs'),
            onTap: () {
              // Ajouter l'option pour activer la 2FA
            },
          ),
        ],
      ),
    );
  }
}
