import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hgr_consult/admin_register_doctor_page.dart';
import 'package:share_plus/share_plus.dart';
import 'package:hgr_consult/admin_register_doctor_page.dart';

class UsersListScreen extends StatefulWidget {
  const UsersListScreen({super.key});

  @override
  State<UsersListScreen> createState() => _UsersListScreenState();
}

class _UsersListScreenState extends State<UsersListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _sortField = 'name';
  bool _sortAscending = true;
  int _itemsPerPage = 10;
  DocumentSnapshot? _lastDocument;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _roleFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
      _lastDocument = null;
      _hasMore = true;
    });
  }

  void _onSort(String field) {
    setState(() {
      if (_sortField == field) {
        _sortAscending = !_sortAscending;
      } else {
        _sortField = field;
        _sortAscending = true;
      }
      _lastDocument = null;
      _hasMore = true;
    });
  }

  void _onRoleFilterChanged(String? role) {
    setState(() {
      _roleFilter = role;
      _lastDocument = null;
      _hasMore = true;
    });
  }

  Future<void> _loadMoreUsers() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);

    final query = _buildQuery();
    final snapshot = await query.get();

    if (snapshot.docs.isEmpty) {
      setState(() {
        _isLoadingMore = false;
        _hasMore = false;
      });
      return;
    }

    _lastDocument = snapshot.docs.last;
    setState(() => _isLoadingMore = false);
  }

  Query _buildQuery() {
    Query query = FirebaseFirestore.instance
        .collection('users')
        .orderBy(_sortField, descending: !_sortAscending)
        .limit(_itemsPerPage);

    if (_searchQuery.isNotEmpty) {
      query = query.where('searchKeywords', arrayContains: _searchQuery);
    }

    if (_roleFilter != null) {
      query = query.where('role', isEqualTo: _roleFilter);
    }

    if (_lastDocument != null) {
      query = query.startAfterDocument(_lastDocument!);
    }

    return query;
  }

  Future<void> _deleteUser(String userId, String email) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: const Text('Voulez-vous vraiment supprimer cet utilisateur ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .delete();

        final doctorsQuery = await FirebaseFirestore.instance
            .collection('doctors')
            .where('email', isEqualTo: email)
            .limit(1)
            .get();

        if (doctorsQuery.docs.isNotEmpty) {
          await doctorsQuery.docs.first.reference.delete();
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Utilisateur supprimé avec succès')),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: ${e.toString()}')),
        );
      }
    }
  }

  void _editUser(DocumentSnapshot user) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RegistrationScreen(
          isEditing: true,
          userData: {
            'uid': user.id,
            'name': user['name'],
            'email': user['email'],
            'telephone': user['telephone'] ?? '',
            'role': user['role'],
          },
        ),
      ),
    ).then((_) => setState(() {}));
  }

  Future<void> _exportToCSV() async {
    try {
      setState(() => _isLoadingMore = true);
      final query = FirebaseFirestore.instance.collection('users');
      final snapshot = await query.get();

      String csvData = "Nom,Email,Téléphone,Rôle,Date d'inscription\n";
      for (var doc in snapshot.docs) {
        final user = doc.data() as Map<String, dynamic>;
        final date = user['createdAt'] != null
            ? (user['createdAt'] as Timestamp).toDate().toString().split(' ')[0]
            : 'Inconnue';

        csvData +=
            '"${user['name']}","${user['email']}","${user['telephone'] ?? ''}",'
            '"${user['role']}","$date"\n';
      }

      final tempFile = XFile.fromData(
        Uint8List.fromList(csvData.codeUnits),
        name: 'utilisateurs.csv',
        mimeType: 'text/csv',
      );

      await Share.shareXFiles([tempFile], subject: 'Export des utilisateurs');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur export: ${e.toString()}')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  void _showUserDetails(DocumentSnapshot user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(user['name']),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow(Icons.email, user['email']),
              _buildDetailRow(
                  Icons.phone, user['telephone'] ?? 'Non renseigné'),
              _buildDetailRow(Icons.people, user['role']),
              if (user['createdAt'] != null)
                _buildDetailRow(
                  Icons.calendar_today,
                  'Inscrit le ${(user['createdAt'] as Timestamp).toDate().toString().split(' ')[0]}',
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          const SizedBox(width: 10),
          Flexible(child: Text(text)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Gestion des utilisateurs',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download, color: Colors.white),
            onPressed: _exportToCSV,
            tooltip: 'Exporter en CSV',
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.3,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(100),
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: 800,
                maxHeight: MediaQuery.of(context).size.height * 0.9,
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              margin: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.1),
                    blurRadius: 8,
                    spreadRadius: 3,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.blue,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.3),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child:
                        const Icon(Icons.people, size: 40, color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Liste des Utilisateurs",
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Rechercher par nom, email...',
                      prefixIcon: const Icon(Icons.search, color: Colors.blue),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.blue),
                              onPressed: () {
                                _searchController.clear();
                                _onSearch('');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: _onSearch,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _roleFilter,
                          hint: Text('Tous les rôles',
                              style: GoogleFonts.poppins(fontSize: 14)),
                          items: const [
                            DropdownMenuItem(
                                value: null, child: Text('Tous les rôles')),
                            DropdownMenuItem(
                                value: "Patient", child: Text("Patient")),
                            DropdownMenuItem(
                                value: "Médecin", child: Text("Médecin")),
                            DropdownMenuItem(
                                value: "Admin", child: Text("Admin")),
                          ],
                          onChanged: _onRoleFilterChanged,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.grey[100],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton(
                        icon: Icon(
                          _sortAscending
                              ? Icons.arrow_upward
                              : Icons.arrow_downward,
                          color: Colors.blue,
                        ),
                        onPressed: () =>
                            setState(() => _sortAscending = !_sortAscending),
                        tooltip: 'Ordre de tri',
                      ),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.sort, color: Colors.blue),
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'name',
                            child: Text('Trier par nom'),
                          ),
                          PopupMenuItem(
                            value: 'role',
                            child: Text('Trier par rôle'),
                          ),
                          PopupMenuItem(
                            value: 'createdAt',
                            child: Text('Trier par date'),
                          ),
                        ],
                        onSelected: _onSort,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (scrollNotification) {
                        if (scrollNotification.metrics.pixels ==
                                scrollNotification.metrics.maxScrollExtent &&
                            !_isLoadingMore) {
                          _loadMoreUsers();
                        }
                        return false;
                      },
                      child: StreamBuilder<QuerySnapshot>(
                        stream: _buildQuery().snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                                child: CircularProgressIndicator(
                                    color: Colors.blue));
                          }

                          if (snapshot.hasError) {
                            return Center(
                                child: Text('Erreur: ${snapshot.error}'));
                          }

                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return const Center(
                                child: Text('Aucun utilisateur trouvé'));
                          }

                          return ListView.builder(
                            itemCount:
                                snapshot.data!.docs.length + (_hasMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= snapshot.data!.docs.length) {
                                return Container();
                              }

                              var user = snapshot.data!.docs[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => _showUserDetails(user),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: Colors.blue[100],
                                          child: Icon(
                                            _getRoleIcon(user['role']),
                                            color: Colors.blue,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                user['name'],
                                                style: GoogleFonts.poppins(
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                user['email'],
                                                style: TextStyle(
                                                    color: Colors.grey[600]),
                                              ),
                                              const SizedBox(height: 4),
                                              Chip(
                                                label: Text(
                                                  user['role'],
                                                  style: const TextStyle(
                                                      color: Colors.white),
                                                ),
                                                backgroundColor:
                                                    _getRoleColor(user['role']),
                                              ),
                                            ],
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          icon: const Icon(Icons.more_vert,
                                              color: Colors.blue),
                                          itemBuilder: (context) => const [
                                            PopupMenuItem(
                                              value: 'edit',
                                              child: ListTile(
                                                leading: Icon(Icons.edit,
                                                    color: Colors.blue),
                                                title: Text('Modifier'),
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'delete',
                                              child: ListTile(
                                                leading: Icon(Icons.delete,
                                                    color: Colors.red),
                                                title: Text('Supprimer'),
                                              ),
                                            ),
                                          ],
                                          onSelected: (value) {
                                            if (value == 'edit') {
                                              _editUser(user);
                                            } else if (value == 'delete') {
                                              _deleteUser(
                                                  user.id, user['email']);
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  if (_isLoadingMore)
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.blue),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      DropdownButton<int>(
                        value: _itemsPerPage,
                        items: const [
                          DropdownMenuItem(
                              value: 5, child: Text('5 éléments/page')),
                          DropdownMenuItem(
                              value: 10, child: Text('10 éléments/page')),
                          DropdownMenuItem(
                              value: 20, child: Text('20 éléments/page')),
                          DropdownMenuItem(
                              value: 50, child: Text('50 éléments/page')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _itemsPerPage = value!;
                            _lastDocument = null;
                            _hasMore = true;
                          });
                        },
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          "Retour",
                          style: GoogleFonts.poppins(
                            color: Colors.blue,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getRoleIcon(String role) {
    switch (role) {
      case 'Médecin':
        return Icons.medical_services;
      case 'Admin':
        return Icons.admin_panel_settings;
      default:
        return Icons.person;
    }
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'Médecin':
        return Colors.green;
      case 'Admin':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }
}
