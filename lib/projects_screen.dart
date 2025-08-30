// lib/projects_screen.dart (UPDATED WITH BACKEND DELETE CALL)

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:global_voice_studio/editor_screen.dart';
import 'package:global_voice_studio/main.dart';

// Imports for file picking and storage
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:typed_data'; // Required for web file data

// NEW: Import for calling Cloud Functions
import 'package:cloud_functions/cloud_functions.dart';


class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  // Dialog to add a new project
  Future<void> _showAddProjectDialog(BuildContext context, String userId) async {
    final TextEditingController titleController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    
    PlatformFile? pickedFile;
    bool isUploading = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('New Project'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: ListBody(
                    children: <Widget>[
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          hintText: 'Enter project title',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter a title';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.video_library_rounded),
                        label: Text(pickedFile?.name ?? 'Select Video (Optional)'),
                        onPressed: () async {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.video,
                          );
                          if (result != null) {
                            setState(() {
                              pickedFile = result.files.first;
                            });
                          }
                        },
                      ),
                      if (isUploading)
                        const Padding(
                          padding: EdgeInsets.only(top: 20),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: const Text('Cancel'),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
                ElevatedButton(
                  child: Text(pickedFile == null ? 'Create' : 'Create & Upload'),
                  onPressed: isUploading ? null : () async {
                    if (formKey.currentState!.validate()) {
                      setState(() {
                        isUploading = true;
                      });
                      
                      DocumentReference? projectDoc;

                      try {
                        projectDoc = await FirebaseFirestore.instance
                            .collection('users')
                            .doc(userId)
                            .collection('projects')
                            .add({
                          'title': titleController.text,
                          'date': 'August 20, 2025',
                          'status': pickedFile == null ? 'New' : 'Uploading...',
                          'createdAt': Timestamp.now(),
                        });

                        if (pickedFile != null) {
                          final storageRef = FirebaseStorage.instance.ref(
                              'uploads/$userId/${projectDoc.id}/${pickedFile!.name}');
                          
                          await storageRef.putData(pickedFile!.bytes!);

                          await projectDoc.update({
                            'status': 'New',
                            'videoFileName': pickedFile!.name,
                          });
                        }
                        
                        if(dialogContext.mounted) Navigator.of(dialogContext).pop();

                      } on FirebaseException catch (e) {
                        if (projectDoc != null) {
                          await projectDoc.update({'status': 'Upload Failed', 'error': e.message});
                        }

                        if(dialogContext.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Upload failed: ${e.message}'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          Navigator.of(dialogContext).pop();
                        }
                      }
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }
  
  // UPDATED: Dialog now calls the backend function
  Future<void> _showDeleteConfirmationDialog(BuildContext context, String projectId, String projectTitle) async {
    bool isDeleting = false;

    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Delete Project?'),
              content: Text('Are you sure you want to permanently delete "$projectTitle"? This action cannot be undone.'),
              actions: <Widget>[
                TextButton(
                  child: const Text('Cancel'),
                  onPressed: isDeleting ? null : () {
                    Navigator.of(dialogContext).pop();
                  },
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: isDeleting ? null : () async {
                    setState(() {
                      isDeleting = true;
                    });

                    try {
                      // Call the backend Cloud Function
                      HttpsCallable callable = FirebaseFunctions.instanceFor(region: 'asia-southeast1').httpsCallable('delete_project');
                      await callable.call({'projectId': projectId});
                      
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Project deleted successfully.'), backgroundColor: Colors.green),
                        );
                      }
                    } on FirebaseFunctionsException catch (e) {
                      print("Error deleting project: ${e.message}");
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: ${e.message}'), backgroundColor: Colors.red),
                        );
                      }
                    } finally {
                       if (dialogContext.mounted) {
                         setState(() {
                           isDeleting = false;
                         });
                       }
                    }
                  },
                  child: isDeleting 
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                      : const Text('Delete'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Error: No user logged in.'),
        ),
      );
    }

    final Stream<QuerySnapshot> projectsStream = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('projects')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: Stack(
          children: [
            StreamBuilder<QuerySnapshot>(
              stream: projectsStream,
              builder: (BuildContext context,
                  AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Something went wrong'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final String displayName = user.displayName ?? 'Welcome!';

                if (snapshot.data!.docs.isEmpty) {
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: _Header(displayName: displayName),
                      ),
                      const Expanded(
                        child: Center(
                          child: Text(
                            'No projects yet.\nTap the + button to add one!',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(24.0),
                  children: [
                    _Header(displayName: displayName),
                    const SizedBox(height: 24),
                    ...snapshot.data!.docs
                        .map((DocumentSnapshot document) {
                          Map<String, dynamic> data =
                              document.data()! as Map<String, dynamic>;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: _ProjectCard(
                              projectId: document.id,
                              title: data['title'] ?? 'No Title',
                              date: data['date'] ?? 'No Date',
                              status: data['status'] ?? 'No Status',
                              onDelete: () => _showDeleteConfirmationDialog(context, document.id, data['title'] ?? 'No Title'),
                            ),
                          );
                        })
                        .toList()
                        .cast(),
                  ],
                );
              },
            ),
            Positioned(
              bottom: 24,
              right: 24,
              child: FloatingActionButton(
                onPressed: () {
                  _showAddProjectDialog(context, user.uid);
                },
                backgroundColor: Colors.indigo[600],
                child: const Icon(Icons.add, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Private widget for the header
class _Header extends StatelessWidget {
  final String displayName;
  const _Header({required this.displayName});

  @override
  Widget build(BuildContext context) {
    final String initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Projects',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Welcome, ${displayName.split(' ')[0]}!',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ],
        ),
        Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: const Color(0xFFa78bfa),
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 20,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(Icons.logout, color: Colors.grey[600]),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (Route<dynamic> route) => false,
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

// Private widget for a single project card
class _ProjectCard extends StatelessWidget {
  final String projectId;
  final String title;
  final String date;
  final String status;
  final VoidCallback onDelete;

  const _ProjectCard({
    required this.projectId,
    required this.title,
    required this.date,
    required this.status,
    required this.onDelete,
  });

  Map<String, dynamic> _getStatusProperties(String status) {
    switch (status.toLowerCase()) {
      case 'new':
        return {'color': Colors.blue, 'icon': Icons.new_releases_rounded};
      case 'uploading...':
        return {'color': Colors.purple, 'icon': Icons.upload_file_rounded, 'processing': true};
      case 'completed':
        return {'color': Colors.green, 'icon': Icons.check_circle};
      case 'transcribing...':
        return {'color': Colors.orange, 'icon': Icons.hourglass_top_rounded, 'processing': true};
      case 'upload failed':
        return {'color': Colors.red, 'icon': Icons.error_outline_rounded};
      default:
        return {'color': Colors.grey, 'icon': Icons.help_outline_rounded};
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusProps = _getStatusProperties(status);
    final Color statusColor = statusProps['color'];
    final IconData statusIcon = statusProps['icon'];
    final bool isProcessing = statusProps['processing'] ?? false;

    return Card(
      elevation: 2,
      shadowColor: Colors.grey.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => EditorScreen(
                projectId: projectId,
                projectTitle: title,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                width: 80,
                height: 60,
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.movie_creation_outlined, size: 32, color: statusColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      date,
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isProcessing)
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(statusColor),
                              ),
                            )
                          else
                            Icon(statusIcon,
                                size: 14, color: statusColor),
                          const SizedBox(width: 6),
                          Text(
                            status,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.delete_forever, color: Colors.red.shade300),
                onPressed: onDelete,
                tooltip: 'Delete Project',
              )
            ],
          ),
        ),
      ),
    );
  }
}
