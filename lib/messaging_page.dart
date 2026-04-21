import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:hgr_consult/message_detail_page.dart';
import 'package:image_picker/image_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:giphy_picker/giphy_picker.dart'; // Pour l'intégration de Giphy
import 'package:record/record.dart'; // Pour l'enregistrement vocal
import 'dart:io';

class MessagingPage extends StatefulWidget {
  final String currentDoctorId;

  const MessagingPage({super.key, required this.currentDoctorId});

  @override
  _MessagingPageState createState() => _MessagingPageState();
}

class _MessagingPageState extends State<MessagingPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  /// Stream pour récupérer les utilisateurs
  Stream<QuerySnapshot> _fetchUsers() {
    return FirebaseFirestore.instance
        .collection('users')
        .orderBy('name')
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Messagerie'),
      ),
      body: Column(
        children: [
          // Barre de recherche
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Rechercher un utilisateur',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),

          // Liste des utilisateurs filtrée
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _fetchUsers(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final users = snapshot.data!.docs.where((user) {
                  final userName = user['name'].toString().toLowerCase();
                  return userName.contains(_searchQuery.toLowerCase());
                }).toList();

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index].data() as Map<String, dynamic>;
                    final userId = users[index].id;
                    final userName = user['name'];
                    final userPhoto =
                        user['photoUrl'] ?? 'https://via.placeholder.com/150';
                    final isOnline = user['isOnline'] ?? false;

                    return ListTile(
                      leading: Stack(
                        children: [
                          CircleAvatar(
                            backgroundImage: NetworkImage(userPhoto),
                          ),
                          if (isOnline)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      title: Text(userName),
                      subtitle: Text(isOnline ? 'En ligne' : 'Hors ligne'),
                      onTap: () {
                        // Naviguer vers la page de messagerie
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MessageDetailPage(
                              receiverId: userId,
                              receiverName: userName,
                              email: '',
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
