import 'package:flutter/material.dart';
import '../services/matrix_api.dart';
import '../models/pattern.dart';
import '../widgets/matrix_grid.dart';

class PatternEditorScreen extends StatefulWidget {
  final MatrixApi api;
  
  const PatternEditorScreen({Key? key, required this.api}) : super(key: key);
  
  @override
  State<PatternEditorScreen> createState() => _PatternEditorScreenState();
}

class _PatternEditorScreenState extends State<PatternEditorScreen> {
  List<List<bool>> bits = List.generate(8, (_) => List.filled(8, false));
  bool isDrawing = true;
  
  void _toggleBit(int row, int col) {
    setState(() {
      bits[row][col] = isDrawing ? true : !bits[row][col];
    });
  }
  
  void _clear() {
    setState(() {
      bits = List.generate(8, (_) => List.filled(8, false));
    });
  }
  
  void _fill() {
    setState(() {
      bits = List.generate(8, (_) => List.filled(8, true));
    });
  }
  
  void _invert() {
    setState(() {
      for (int i = 0; i < 8; i++) {
        for (int j = 0; j < 8; j++) {
          bits[i][j] = !bits[i][j];
        }
      }
    });
  }
  
  Future<void> _sendPattern() async {
    try {
      final pattern = Pattern.fromBits(bits);
      await widget.api.showPattern(pattern);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pattern sent!')),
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
  
  // Предустановленные паттерны
  void _loadPreset(String name) {
    setState(() {
      switch (name) {
        case 'heart':
          bits = [
            [false, false, false, false, false, false, false, false],
            [false, true, true, false, false, true, true, false],
            [true, true, true, true, true, true, true, true],
            [true, true, true, true, true, true, true, true],
            [true, true, true, true, true, true, true, true],
            [false, true, true, true, true, true, true, false],
            [false, false, true, true, true, true, false, false],
            [false, false, false, true, true, false, false, false],
          ];
          break;
        case 'smile':
          bits = [
            [false, false, true, true, true, true, false, false],
            [false, true, false, false, false, false, true, false],
            [true, false, true, false, false, true, false, true],
            [true, false, false, false, false, false, false, true],
            [true, false, true, false, false, true, false, true],
            [true, false, false, true, true, false, false, true],
            [false, true, false, false, false, false, true, false],
            [false, false, true, true, true, true, false, false],
          ];
          break;
        case 'arrow':
          bits = [
            [false, false, false, true, true, false, false, false],
            [false, false, true, true, true, true, false, false],
            [false, true, true, true, true, true, true, false],
            [true, true, true, true, true, true, true, true],
            [false, false, false, true, true, false, false, false],
            [false, false, false, true, true, false, false, false],
            [false, false, false, true, true, false, false, false],
            [false, false, false, true, true, false, false, false],
          ];
          break;
      }
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pattern Editor'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            onPressed: _sendPattern,
            icon: const Icon(Icons.send),
            tooltip: 'Send to Matrix',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Matrix Grid
            Center(
              child: MatrixGrid(
                bits: bits,
                onTap: _toggleBit,
                size: MediaQuery.of(context).size.width - 32,
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Drawing Mode
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: true,
                  label: Text('Draw'),
                  icon: Icon(Icons.edit),
                ),
                ButtonSegment(
                  value: false,
                  label: Text('Toggle'),
                  icon: Icon(Icons.touch_app),
                ),
              ],
              selected: {isDrawing},
              onSelectionChanged: (Set<bool> selection) {
                setState(() {
                  isDrawing = selection.first;
                });
              },
            ),
            
            const SizedBox(height: 16),
            
            // Tools
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _clear,
                  icon: const Icon(Icons.clear),
                  label: const Text('Clear'),
                ),
                ElevatedButton.icon(
                  onPressed: _fill,
                  icon: const Icon(Icons.format_color_fill),
                  label: const Text('Fill'),
                ),
                ElevatedButton.icon(
                  onPressed: _invert,
                  icon: const Icon(Icons.invert_colors),
                  label: const Text('Invert'),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Presets
            const Text(
              'Presets',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => _loadPreset('heart'),
                  child: const Text('❤️ Heart'),
                ),
                OutlinedButton(
                  onPressed: () => _loadPreset('smile'),
                  child: const Text('😊 Smile'),
                ),
                OutlinedButton(
                  onPressed: () => _loadPreset('arrow'),
                  child: const Text('⬆️ Arrow'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}