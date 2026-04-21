import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:giphy_picker/giphy_picker.dart'; // Pour l'intégration de Giphy
import 'package:record/record.dart'; // Pour l'enregistrement vocal
import 'dart:io';

class MessageDetailPage extends StatefulWidget {
  final String receiverId;
  final String receiverName;

  const MessageDetailPage({
    super.key,
    required this.receiverId,
    required this.receiverName,
    required String email,
  });

  @override
  _MessageDetailPageState createState() => _MessageDetailPageState();
}

class _MessageDetailPageState extends State<MessageDetailPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  bool _isRecording = false;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioRecorder _audioRecorder = AudioRecorder();

  /// Stream pour récupérer les messages en temps réel
  Stream<QuerySnapshot> _fetchMessages() {
    String currentUserId =
        FirebaseAuth.instance.currentUser?.uid ?? 'default_user_id';
    return FirebaseFirestore.instance
        .collection('messages')
        .where('senderId', whereIn: [currentUserId, widget.receiverId])
        .where('receiverId', whereIn: [currentUserId, widget.receiverId])
        .orderBy('timestamp', descending: false)
        .snapshots();
  }

  /// Envoyer un message texte
  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    try {
      String currentUserId =
          FirebaseAuth.instance.currentUser?.uid ?? 'default_user_id';

      await FirebaseFirestore.instance.collection('messages').add({
        'senderId': currentUserId,
        'receiverId': widget.receiverId,
        'content': _messageController.text.trim(),
        'timestamp': Timestamp.now(),
        'isRead': false,
        'type': 'text', // Type de message
      });

      _messageController.clear();
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur lors de l\'envoi du message.')),
      );
    }
  }

  /// Envoyer une image
  Future<void> _sendImage(XFile image) async {
    try {
      String currentUserId =
          FirebaseAuth.instance.currentUser?.uid ?? 'default_user_id';
      final ref = FirebaseStorage.instance
          .ref()
          .child('messages/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putFile(File(image.path));
      final imageUrl = await ref.getDownloadURL();

      await FirebaseFirestore.instance.collection('messages').add({
        'senderId': currentUserId,
        'receiverId': widget.receiverId,
        'imageUrl': imageUrl,
        'timestamp': Timestamp.now(),
        'isRead': false,
        'type': 'image', // Type de message
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur lors de l\'envoi de l\'image.')),
      );
    }
  }

  /// Envoyer un message vocal
  Future<void> _sendAudioFile(File audioFile) async {
    try {
      String currentUserId =
          FirebaseAuth.instance.currentUser?.uid ?? 'default_user_id';
      final ref = FirebaseStorage.instance
          .ref()
          .child('messages/${DateTime.now().millisecondsSinceEpoch}.mp3');
      await ref.putFile(audioFile);
      final audioUrl = await ref.getDownloadURL();

      await FirebaseFirestore.instance.collection('messages').add({
        'senderId': currentUserId,
        'receiverId': widget.receiverId,
        'audioUrl': audioUrl,
        'timestamp': Timestamp.now(),
        'isRead': false,
        'type': 'audio', // Type de message
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Erreur lors de l\'envoi du message vocal.')),
      );
    }
  }

  /// Envoyer un GIF
  Future<void> _sendGif(String gifUrl) async {
    try {
      String currentUserId =
          FirebaseAuth.instance.currentUser?.uid ?? 'default_user_id';
      await FirebaseFirestore.instance.collection('messages').add({
        'senderId': currentUserId,
        'receiverId': widget.receiverId,
        'gifUrl': gifUrl,
        'timestamp': Timestamp.now(),
        'isRead': false,
        'type': 'gif', // Type de message
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur lors de l\'envoi du GIF.')),
      );
    }
  }

  /// Supprimer un message
  Future<void> _deleteMessage(String messageId) async {
    await FirebaseFirestore.instance
        .collection('messages')
        .doc(messageId)
        .delete();
  }

  /// Réagir à un message
  Future<void> _reactToMessage(String messageId, String reaction) async {
    await FirebaseFirestore.instance
        .collection('messages')
        .doc(messageId)
        .update({
      'reaction': reaction,
    });
  }

  /// Enregistrement vocal
  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        await _audioRecorder.start(
          const RecordConfig(), path: '', // Configuration de l'enregistrement
        );
        setState(() {
          _isRecording = true;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Permission d\'enregistrement refusée')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de l\'enregistrement vocal')),
      );
    }
  }

  Future<void> _stopRecording() async {
    try {
      final String? audioPath = await _audioRecorder.stop();
      if (audioPath != null) {
        final File audioFile = File(audioPath);
        await _sendAudioFile(audioFile);
      }
      setState(() {
        _isRecording = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de l\'arrêt de l\'enregistrement')),
      );
    }
  }

  /// Choisir un GIF
  Future<void> _pickGif() async {
    final gif = await GiphyPicker.pickGif(
      context: context,
      apiKey: 'TON_API_KEY_GIPHY', // Remplace par ta clé API Giphy
    );
    if (gif != null) {
      final original = gif.images.original;
      if (original != null && original.url != null) {
        await _sendGif(original.url!); // Utilise ! pour forcer le non-null
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.receiverName),
      ),
      body: Column(
        children: [
          // Affichage des messages en temps réel
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _fetchMessages(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Erreur: ${snapshot.error}'));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('Aucun message trouvé'));
                }

                final messages = snapshot.data!.docs;

                return ListView.builder(
                  controller: _scrollController,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message =
                        messages[index].data() as Map<String, dynamic>;
                    final isSentByMe = message['senderId'] ==
                        FirebaseAuth.instance.currentUser?.uid;

                    return Align(
                      alignment: isSentByMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin:
                            EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              isSentByMe ? Colors.blue[100] : Colors.grey[300],
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(12),
                            topRight: Radius.circular(12),
                            bottomLeft: isSentByMe
                                ? Radius.circular(12)
                                : Radius.circular(0),
                            bottomRight: isSentByMe
                                ? Radius.circular(0)
                                : Radius.circular(12),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (message['type'] == 'text')
                              Text(
                                message['content'],
                                style: TextStyle(fontSize: 16),
                              ),
                            if (message['type'] == 'image')
                              Image.network(message['imageUrl']),
                            if (message['type'] == 'audio')
                              IconButton(
                                icon: Icon(Icons.play_arrow),
                                onPressed: () => _audioPlayer
                                    .play(UrlSource(message['audioUrl'])),
                              ),
                            if (message['type'] == 'gif')
                              Image.network(message['gifUrl']),
                            if (message['reaction'] != null)
                              Text(
                                "Réaction: ${message['reaction']}",
                                style: TextStyle(fontSize: 12),
                              ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _formatTimestamp(message['timestamp']),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                if (isSentByMe)
                                  Icon(
                                    message['isRead']
                                        ? Icons.done_all
                                        : Icons.done,
                                    size: 16,
                                    color: message['isRead']
                                        ? Colors.blue
                                        : Colors.grey,
                                  ),
                                if (isSentByMe)
                                  IconButton(
                                    icon: Icon(Icons.delete, size: 16),
                                    onPressed: () =>
                                        _deleteMessage(messages[index].id),
                                  ),
                                IconButton(
                                  icon: Icon(Icons.thumb_up, size: 16),
                                  onPressed: () =>
                                      _reactToMessage(messages[index].id, '👍'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Zone de saisie du message
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.image, color: Colors.blue),
                  onPressed: () async {
                    final image = await ImagePicker()
                        .pickImage(source: ImageSource.gallery);
                    if (image != null) {
                      await _sendImage(image);
                    }
                  },
                ),
                IconButton(
                  icon: Icon(_isRecording ? Icons.stop : Icons.mic,
                      color: Colors.blue),
                  onPressed: () {
                    if (_isRecording) {
                      _stopRecording();
                    } else {
                      _startRecording();
                    }
                  },
                ),
                IconButton(
                  icon: Icon(Icons.gif, color: Colors.blue),
                  onPressed: _pickGif,
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      labelText: 'Message',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    maxLines: 2,
                    onChanged: (text) {
                      setState(() {
                        _isTyping = text.isNotEmpty;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(Icons.send, color: Colors.blue),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
          if (_isTyping)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                "Destinataire est en train d'écrire...",
                style: TextStyle(
                  color: Colors.grey[600],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Formater le timestamp pour l'affichage
  String _formatTimestamp(Timestamp timestamp) {
    final dateTime = timestamp.toDate();
    return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
