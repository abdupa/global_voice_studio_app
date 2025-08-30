// lib/editor_screen.dart (UPDATED WITH FULL UI)

import 'package:flutter/material.dart';

class EditorScreen extends StatelessWidget {
  final String projectId;
  final String projectTitle;

  const EditorScreen({
    super.key,
    required this.projectId,
    required this.projectTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(projectTitle, style: const TextStyle(fontSize: 18)),
            const Text('00:12 / 00:45', style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.grey[800],
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo[600],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Export'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Video Preview
          Container(
            color: Colors.black,
            width: double.infinity,
            height: 225, // Standard 16:9 aspect ratio
            child: const Center(
              child: Icon(Icons.play_circle_fill, color: Colors.white54, size: 60),
            ),
          ),
          
          // Toolbar
          const _Toolbar(),

          // Timeline Editor
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  _Timeline(),
                  const SizedBox(height: 16),
                  const Expanded(
                    child: _TranscriptArea(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Private widget for the toolbar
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

// Private widget for a single toolbar button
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
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey[700]),
        ),
      ],
    );
  }
}

// Private widget for the visual timeline
class _Timeline extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The track for the timeline clips
          Container(
            height: 60,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    margin: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.indigo.shade200,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Container(width: 2, color: Colors.white),
                Expanded(
                  flex: 3,
                  child: Container(
                    margin: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.indigo.shade200,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // The playhead
          Container(
            width: 2,
            height: 80,
            color: Colors.red,
          ),
        ],
      ),
    );
  }
}

// Private widget for the transcript area
class _TranscriptArea extends StatelessWidget {
  const _TranscriptArea();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
          )
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _TranscriptSegment(
            timestamp: '00:00 - 00:12',
            text: 'Okay guys, welcome back to the channel! Today, nandito tayo sa Roxas Night Market.',
            isActive: true,
          ),
          _TranscriptSegment(
            timestamp: '00:12 - 00:28',
            text: 'First stop, try natin itong barbecue. Wow, ang sarap! Super juicy and tender.',
          ),
        ],
      ),
    );
  }
}

// Private widget for a single transcript segment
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
        border: Border.all(
          color: isActive ? Colors.indigo.shade200 : Colors.grey.shade200,
        ),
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
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[800],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
