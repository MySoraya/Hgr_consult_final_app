import 'package:flutter/material.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Notifications"),
        backgroundColor: Colors.blue[900],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: 5, // Exemple de données
        itemBuilder: (context, index) {
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: ListTile(
              leading: const Icon(Icons.notifications, color: Colors.blue),
              title: Text("Notification ${index + 1}"),
              subtitle: const Text("Votre rendez-vous est confirmé."),
              trailing: Icon(Icons.arrow_forward, color: Colors.blue),
              onTap: () {
                // Rediriger vers les détails de la notification
              },
            ),
          );
        },
      ),
    );
  }
}
