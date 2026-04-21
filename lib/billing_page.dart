import 'package:flutter/material.dart';

class BillingPage extends StatelessWidget {
  const BillingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Facturation"),
        backgroundColor: Colors.blue[900],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: 3, // Exemple de données
        itemBuilder: (context, index) {
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: ListTile(
              leading: const Icon(Icons.receipt, color: Colors.blue),
              title: Text("Facture ${index + 1}"),
              subtitle: const Text("Montant : 100€"),
              trailing: ElevatedButton(
                onPressed: () {
                  // Voir les détails de la facture
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[900],
                ),
                child: const Text("Détails"),
              ),
            ),
          );
        },
      ),
    );
  }
}
