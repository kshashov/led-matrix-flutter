import 'package:flutter/material.dart';
import '../services/matrix_api.dart';
import '../services/storage_service.dart';
import '../models/saved_animation.dart';
import 'animation_builder_screen.dart';

class SavedAnimationsScreen extends StatefulWidget {
  final MatrixApi api;
  
  const SavedAnimationsScreen({Key? key, required this.api}) : super(key: key);
  
  @override
  State<SavedAnimationsScreen> createState() => _SavedAnimationsScreenState();
}

class _SavedAnimationsScreenState extends State<SavedAnimationsScreen> {
  List<SavedAnimation> animations = [];
  bool isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _loadAnimations();
  }
  
  Future<void> _loadAnimations() async {
    setState(() => isLoading = true);
    final loaded = await StorageService.loadAnimations();
    setState(() {
      animations = loaded;
      isLoading = false;
    });
  }
  
  Future<void> _playAnimation(SavedAnimation animation) async {
    try {
      await widget.api.playAnimation(
        animation.commands,
        stopBefore: animation.stopBeforePlay,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Playing: ${animation.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  Future<void> _deleteAnimation(SavedAnimation animation) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Animation?'),
        content: Text('Delete "${animation.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      await StorageService.deleteAnimation(animation.id);
      _loadAnimations();
    }
  }
  
  String _formatDate(DateTime date) {
    return '${date.day}.${date.month}.${date.year}';
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Animations'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : animations.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.folder_open, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No saved animations',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tap + to create one',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: animations.length,
              itemBuilder: (context, index) {
                final animation = animations[index];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: InkWell(
                    onTap: () => _playAnimation(animation),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          // Play button
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.play_arrow),
                              onPressed: () => _playAnimation(animation),
                              tooltip: 'Play',
                              padding: EdgeInsets.zero,
                            ),
                          ),
                          const SizedBox(width: 12),
                          
                          // Info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  animation.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.list,
                                      size: 14,
                                      color: Theme.of(context).colorScheme.outline,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${animation.commands.length}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(context).colorScheme.outline,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Icon(
                                      Icons.calendar_today,
                                      size: 14,
                                      color: Theme.of(context).colorScheme.outline,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _formatDate(animation.createdAt),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(context).colorScheme.outline,
                                      ),
                                    ),
                                    if (animation.stopBeforePlay) ...[
                                      const SizedBox(width: 12),
                                      Icon(
                                        Icons.stop_circle_outlined,
                                        size: 14,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          
                          // Action buttons
                          IconButton(
                            icon: const Icon(Icons.edit, size: 20),
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AnimationBuilderScreen(
                                    api: widget.api,
                                    editAnimation: animation,
                                  ),
                                ),
                              );
                              _loadAnimations();
                            },
                            tooltip: 'Edit',
                            visualDensity: VisualDensity.compact,
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, size: 20),
                            color: Colors.red,
                            onPressed: () => _deleteAnimation(animation),
                            tooltip: 'Delete',
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AnimationBuilderScreen(api: widget.api),
            ),
          );
          _loadAnimations();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}