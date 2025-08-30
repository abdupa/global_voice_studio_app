// lib/editor_screen.dart (UPDATED TO SHOW TRANSCRIPT & ERRORS)

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:typed_data';

class EditorScreen extends StatefulWidget {
  final String projectId;
  final String projectTitle;

  const EditorScreen({
    super.key,
    required this.projectId,
    required this.projectTitle,
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  DocumentReference get _projectRef {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('projects')
        .doc(widget.projectId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(widget.projectTitle),
        backgroundColor: Colors.white,
        foregroundColor: Colors.grey[800],
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _projectRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.data() == null) {
            return const Center(child: Text('Project not found.'));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final bool hasVideo = data.containsKey('videoFileName') && data['videoFileName'] != null;
          final String status = data['status'] ?? 'Unknown';
          final String transcript = data['transcript'] ?? '';
          final String error = data['error'] ?? 'An unknown error occurred.';

          if (hasVideo) {
            // Pass all relevant data to the editor UI
            return _VideoEditorUI(
              status: status,
              transcript: transcript,
              error: error,
            );
          } else {
            return _VideoUploader(projectRef: _projectRef);
          }
        },
      ),
    );
  }
}

// (The _VideoUploader widget remains the same)
class _VideoUploader extends StatefulWidget {
  final DocumentReference projectRef;
  const _VideoUploader({required this.projectRef});

  @override
  State<_VideoUploader> createState() => _VideoUploaderState();
}

class _VideoUploaderState extends State<_VideoUploader> {
  bool _isUploading = false;

  Future<void> _uploadVideo() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.video);
    if (result == null) return;

    final pickedFile = result.files.first;
    final userId = FirebaseAuth.instance.currentUser!.uid;

    setState(() {
      _isUploading = true;
    });

    try {
      await widget.projectRef.update({'status': 'Uploading...'});
      final storageRef = FirebaseStorage.instance.ref('uploads/$userId/${widget.projectRef.id}/${pickedFile.name}');
      await storageRef.putData(pickedFile.bytes!);
      await widget.projectRef.update({
        'videoFileName': pickedFile.name,
        'status': 'New',
      });
    } on FirebaseException catch (e) {
      await widget.projectRef.update({'status': 'Upload Failed', 'error': e.message});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: ${e.message}'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) {
        setState(() { _isUploading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _isUploading
          ? const CircularProgressIndicator()
          : ElevatedButton.icon(
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('Upload Video to Project'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                textStyle: const TextStyle(fontSize: 16),
              ),
              onPressed: _uploadVideo,
            ),
    );
  }
}

// UPDATED: The main editor UI now accepts status, transcript, and error
class _VideoEditorUI extends StatelessWidget {
  final String status;
  final String transcript;
  final String error;
  const _VideoEditorUI({required this.status, required this.transcript, required this.error});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Colors.black,
          width: double.infinity,
          height: 225,
          child: const Center(
            child: Icon(Icons.play_circle_fill, color: Colors.white54, size: 60),
          ),
        ),
        const _Toolbar(),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _Timeline(),
                const SizedBox(height: 16),
                Expanded(
                  child: _TranscriptArea(
                    status: status,
                    transcript: transcript,
                    error: error,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// (Toolbar and Timeline widgets remain the same)
class _Toolbar extends StatelessWidget {
  const _Toolbar();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      color: Colors.white,
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _ToolbarButton(icon: Icons.content_cut_rounded, label: 'Split'),
          _ToolbarButton(icon: Icons.translate_rounded, label: 'Translate'),
          _ToolbarButton(icon: Icons.volume_up_rounded, label: 'Volume'),
          _ToolbarButton(icon: Icons.delete_forever_rounded, label: 'Delete'),
        ],
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  final IconData icon;
  final String label;
  const _ToolbarButton({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.grey[700]),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 60,
            decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(8)),
            child: Row(
              children: [
                Expanded(flex: 2, child: Container(margin: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.indigo.shade200, borderRadius: BorderRadius.circular(4)))),
                Container(width: 2, color: Colors.white),
                Expanded(flex: 3, child: Container(margin: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.indigo.shade200, borderRadius: BorderRadius.circular(4)))),
              ],
            ),
          ),
          Container(width: 2, height: 80, color: Colors.red),
        ],
      ),
    );
  }
}

// UPDATED: The transcript area now handles different states
class _TranscriptArea extends StatelessWidget {
  final String status;
  final String transcript;
  final String error;
  const _TranscriptArea({required this.status, required this.transcript, required this.error});

  @override
  Widget build(BuildContext context) {
    Widget content;

    switch (status.toLowerCase()) {
      case 'completed':
        content = ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _TranscriptSegment(
              timestamp: '00:00 - End',
              text: transcript,
              isActive: true,
            ),
          ],
        );
        break;
      case 'transcribing...':
        content = const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Transcription in progress...'),
            ],
          ),
        );
        break;
      case 'transcription failed':
        content = Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Transcription Failed:\n$error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        );
        break;
      default:
        content = const Center(child: Text("Waiting for transcription to start..."));
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), spreadRadius: 1, blurRadius: 5)],
      ),
      child: content,
    );
  }
}

class _TranscriptSegment extends StatelessWidget {
  final String timestamp;
  final String text;
  final bool isActive;

  const _TranscriptSegment({
    required this.timestamp,
    required this.text,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isActive ? Colors.indigo.shade50 : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isActive ? Colors.indigo.shade200 : Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            timestamp,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isActive ? Colors.indigo.shade700 : Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: TextStyle(fontSize: 16, color: Colors.grey[800], height: 1.5),
          ),
        ],
      ),
    );
  }
}
