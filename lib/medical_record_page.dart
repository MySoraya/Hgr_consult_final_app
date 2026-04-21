import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';

class MedicalRecordPage extends StatefulWidget {
  const MedicalRecordPage({super.key});

  @override
  _MedicalRecordPageState createState() => _MedicalRecordPageState();
}

class _MedicalRecordPageState extends State<MedicalRecordPage> {
  bool _isUploading = false;
  String userRole =
      "patient"; // Remplacez cela par la logique d'authentification réelle
  List<String> _fileUrls = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  // Charger les fichiers au démarrage
  Future<void> _loadFiles() async {
    try {
      final files = await _getUploadedFiles();
      setState(() {
        _fileUrls = files;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _errorMessage = "Erreur lors du chargement des fichiers : $e";
      });
    }
  }

  // Fonction pour télécharger un fichier
  Future<void> _uploadFile() async {
    try {
      final result = await FilePicker.platform.pickFiles();
      if (result == null) return;

      final filePath = result.files.single.path!;
      setState(() {
        _isUploading = true;
      });

      final fileName = result.files.single.name;
      final storageRef =
          FirebaseStorage.instance.ref().child("documents/$fileName");

      await storageRef.putFile(File(filePath));

      setState(() {
        _isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fichier téléchargé avec succès!'),
          backgroundColor: Colors.green,
        ),
      );

      // Recharger les fichiers après un téléchargement réussi
      await _loadFiles();
    } catch (e) {
      setState(() {
        _isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du téléchargement du fichier: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Fonction pour récupérer les fichiers téléchargés
  Future<List<String>> _getUploadedFiles() async {
    try {
      final storageRef = FirebaseStorage.instance.ref().child("documents");
      final listResult = await storageRef.listAll();

      List<String> fileUrls = [];
      for (var item in listResult.items) {
        final url = await item.getDownloadURL();
        fileUrls.add(url);
      }

      return fileUrls;
    } catch (e) {
      throw "Impossible de récupérer les fichiers : $e";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Dossier Médical",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.blue[900],
        elevation: 0,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Section d'en-tête
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[900],
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.medical_services,
                    size: 50,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    userRole == "doctor"
                        ? "Gérer les dossiers médicaux"
                        : "Consulter vos dossiers médicaux",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Bouton pour envoyer un dossier (visible uniquement pour les médecins)
            if (userRole == "doctor") ...[
              ElevatedButton(
                onPressed: _uploadFile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[900],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 5,
                ),
                child: _isUploading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        "Envoyer un dossier médical",
                        style: TextStyle(fontSize: 16),
                      ),
              ),
              const SizedBox(height: 20),
            ],

            // Affichage des erreurs
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red, fontSize: 16),
              ),

            // Liste des fichiers téléchargés
            Expanded(
              child: _fileUrls.isEmpty
                  ? const Center(
                      child: Text(
                        "Aucun dossier disponible",
                        style: TextStyle(fontSize: 16),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _fileUrls.length,
                      itemBuilder: (context, index) {
                        final fileUrl = _fileUrls[index];
                        return Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          child: ListTile(
                            leading: const Icon(
                              Icons.folder,
                              color: Colors.blue,
                              size: 30,
                            ),
                            title: Text(
                              "Dossier ${index + 1}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            subtitle: Text(
                              fileUrl,
                              style: const TextStyle(fontSize: 14),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.download,
                                color: Colors.blue,
                                size: 30,
                              ),
                              onPressed: () async {
                                if (await canLaunch(fileUrl)) {
                                  await launch(fileUrl);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Impossible d\'ouvrir ce fichier'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
