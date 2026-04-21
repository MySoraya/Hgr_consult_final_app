import 'package:flutter/material.dart';

class AdminProfilePage extends StatelessWidget {
  const AdminProfilePage({super.key, required String adminId});

  @override
  Widget build(BuildContext context) {
    // Simuler des données de l'administrateur
    String adminName = "John Doe";
    String adminEmail = "admin@example.com";
    String adminRole = "Administrateur";

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Administrateur'),
        backgroundColor: Colors.indigoAccent,
        elevation: 8.0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image de profil avec une animation de transition
              Center(
                child: CircleAvatar(
                  radius: 60,
                  backgroundImage: NetworkImage(
                      'https://www.example.com/avatar.jpg'), // Remplacer par une vraie URL d'image
                  backgroundColor: Colors.grey.shade300,
                ),
              ),
              const SizedBox(height: 16),
              // Nom et Email
              Center(
                child: Text(
                  adminName,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.indigoAccent,
                  ),
                ),
              ),
              Center(
                child: Text(
                  adminEmail,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.grey,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Rôle - affiché dans une Card
              Card(
                elevation: 4,
                shadowColor: Colors.black,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(Icons.person, color: Colors.indigo),
                  title: const Text("Rôle"),
                  subtitle: Text(adminRole),
                ),
              ),
              const Divider(),
              // Notifications récentes
              Card(
                elevation: 4,
                shadowColor: Colors.black,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading:
                      const Icon(Icons.notifications, color: Colors.orange),
                  title: const Text("Notifications récentes"),
                  subtitle: const Text("Aucune notification pour l'instant."),
                  trailing:
                      const Icon(Icons.arrow_forward, color: Colors.indigo),
                  onTap: () {
                    // Action pour afficher les notifications
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Aucune nouvelle notification')),
                    );
                  },
                ),
              ),
              const Divider(),
              // Actions administratives
              _buildActionButton(
                context,
                label: "Modifier le profil",
                icon: Icons.edit,
                color: Colors.green,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Modification du profil')),
                  );
                },
              ),
              const SizedBox(height: 10),
              _buildActionButton(
                context,
                label: "Gérer les utilisateurs",
                icon: Icons.group,
                color: Colors.blue,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Gestion des utilisateurs')),
                  );
                },
              ),
              const SizedBox(height: 10),
              _buildActionButton(
                context,
                label: "Paramètres",
                icon: Icons.settings,
                color: Colors.orange,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Gestion des paramètres')),
                  );
                },
              ),
              const SizedBox(height: 20),
              // Section de logs (historique des actions administratives)
              Card(
                elevation: 4,
                shadowColor: Colors.black,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(Icons.history, color: Colors.purple),
                  title: const Text("Historique des actions"),
                  subtitle:
                      const Text("Voir les logs récents de l'administrateur."),
                  trailing:
                      const Icon(Icons.arrow_forward, color: Colors.indigo),
                  onTap: () {
                    // Action pour afficher les logs
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Accès à l\'historique des actions')),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Méthode générique pour créer un bouton d'action avec icône et label
  Widget _buildActionButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
        backgroundColor: color,
        elevation: 5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
