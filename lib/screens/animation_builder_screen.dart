import 'package:flutter/material.dart';
import '../services/matrix_api.dart';
import '../services/storage_service.dart';
import '../models/animation_command.dart';
import '../models/saved_animation.dart';
import '../models/pattern.dart';
import '../widgets/matrix_grid.dart';

class AnimationBuilderScreen extends StatefulWidget {
  final MatrixApi api;
  final SavedAnimation? editAnimation;
  
  const AnimationBuilderScreen({
    Key? key, 
    required this.api,
    this.editAnimation,
  }) : super(key: key);
  
  @override
  State<AnimationBuilderScreen> createState() => _AnimationBuilderScreenState();
}

class _AnimationBuilderScreenState extends State<AnimationBuilderScreen> {
  List<AnimationCommand> commands = [];
  String animationName = '';
  bool hasChanges = false;
  bool isEditMode = false;
  String? editingId;
  bool stopBeforePlay = true;
  
  @override
  void initState() {
    super.initState();
    if (widget.editAnimation != null) {
      commands = List.from(widget.editAnimation!.commands);
      animationName = widget.editAnimation!.name;
      editingId = widget.editAnimation!.id;
      stopBeforePlay = widget.editAnimation!.stopBeforePlay;
      isEditMode = true;
    }
  }
  
  // Компактная кнопка
  Widget _buildCompactIconButton({
    required IconData icon,
    required VoidCallback onPressed,
    Color? color,
  }) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        icon: Icon(icon, size: 18),
        onPressed: onPressed,
        color: color,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  // Иконка для типа команды
  IconData _getCommandIcon(AnimationCommand cmd) {
    switch (cmd.type) {
      case 'pattern':
        return Icons.grid_4x4;
      case 'delay':
        return Icons.timer;
      case 'loop':
        return Icons.repeat;
      case 'loop_end':
        return Icons.repeat_on;
      case 'clear':
        return Icons.clear_all;
      case 'brightness':
        final level = cmd.params['value'] ?? 8;
        if (level < 5) return Icons.brightness_low;
        if (level < 10) return Icons.brightness_medium;
        return Icons.brightness_high;
      case 'angle':
        return Icons.rotate_right;
      default:
        return Icons.help_outline;
    }
  }

  // Цвет для типа команды
  Color _getCommandColor(AnimationCommand cmd) {
    switch (cmd.type) {
      case 'pattern':
        return Colors.blue;
      case 'delay':
        return Colors.orange;
      case 'loop':
        return Colors.purple;
      case 'loop_end':
        return Colors.purple.shade300;
      case 'clear':
        return Colors.grey;
      case 'brightness':
        return Colors.amber;
      case 'angle':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  // Текст описания команды (без эмодзи)
  String _getCommandText(AnimationCommand cmd) {
    switch (cmd.type) {
      case 'pattern':
        int activePixels = 0;
        if (cmd.params['data'] != null) {
          for (int byte in cmd.params['data']) {
            for (int i = 0; i < 8; i++) {
              if ((byte & (1 << i)) != 0) activePixels++;
            }
          }
        }
        return 'Pattern ($activePixels px)';
      case 'delay':
        final ms = cmd.params['ms'] ?? 0;
        if (ms >= 1000) {
          return 'Wait ${(ms / 1000).toStringAsFixed(1)}s';
        }
        return 'Wait ${ms}ms';
      case 'loop':
        final count = cmd.params['count'] ?? -1;
        return count == -1 ? 'Loop forever' : 'Loop ${count}x';
      case 'loop_end':
        return 'End loop';
      case 'clear':
        return 'Clear display';
      case 'brightness':
        return 'Brightness: ${cmd.params['value']}/15';
      case 'angle':
        return 'Rotate ${cmd.params['value']}°';
      default:
        return cmd.type;
    }
  }

  void _addPattern() async {
    List<List<bool>>? bits = await _showPatternDialog();
    if (bits != null) {
      final pattern = Pattern.fromBits(bits);
      setState(() {
        commands.add(AnimationCommand.pattern(pattern.data));
        hasChanges = true;
      });
    }
  }
  
  void _editPattern(int index) async {
    final cmd = commands[index];
    if (cmd.type != 'pattern') return;
    
    final existingPattern = Pattern(data: List<int>.from(cmd.params['data']));
    List<List<bool>> bits = existingPattern.toBits();
    
    List<List<bool>>? newBits = await _showPatternDialog(initialBits: bits);
    if (newBits != null) {
      final pattern = Pattern.fromBits(newBits);
      setState(() {
        commands[index] = AnimationCommand.pattern(pattern.data);
        hasChanges = true;
      });
    }
  }
  
  void _addDelay() async {
    final ms = await _showNumberDialog('Delay (ms)', 100, 10000, 500);
    if (ms != null) {
      setState(() {
        commands.add(AnimationCommand.delay(ms));
        hasChanges = true;
      });
    }
  }
  
  void _editDelay(int index) async {
    final cmd = commands[index];
    if (cmd.type != 'delay') return;
    
    final ms = await _showNumberDialog(
      'Delay (ms)', 
      100, 
      10000, 
      cmd.params['ms']
    );
    if (ms != null) {
      setState(() {
        commands[index] = AnimationCommand.delay(ms);
        hasChanges = true;
      });
    }
  }
  
  void _addLoop() async {
    final count = await _showNumberDialog('Loop Count (-1 for infinite)', -1, 100, -1);
    if (count != null) {
      setState(() {
        commands.add(AnimationCommand.loop(count));
        hasChanges = true;
      });
    }
  }
  
  void _editLoop(int index) async {
    final cmd = commands[index];
    if (cmd.type != 'loop') return;
    
    // Получаем текущее значение count
    final currentCount = cmd.params['count'] ?? -1;
    
    final count = await _showNumberDialog(
      'Loop Count (-1 for infinite)', 
      -1, 
      100, 
      currentCount
    );
    
    if (count != null) {
      setState(() {
        commands[index] = AnimationCommand.loop(count);
        hasChanges = true;
      });
    }
  }
  
  void _addBrightness() async {
    final value = await _showBrightnessDialog();
    if (value != null) {
      setState(() {
        commands.add(AnimationCommand.brightness(value));
        hasChanges = true;
      });
    }
  }
  
  void _editBrightness(int index) async {
    final cmd = commands[index];
    if (cmd.type != 'brightness') return;
    
    // Получаем текущее значение brightness
    final currentValue = cmd.params['value'] ?? 8;
    
    final value = await _showBrightnessDialog(initial: currentValue);
    if (value != null) {
      setState(() {
        commands[index] = AnimationCommand.brightness(value);
        hasChanges = true;
      });
    }
  }
  
  void _addAngle() async {
    final angle = await _showAngleDialog();
    if (angle != null) {
      setState(() {
        commands.add(AnimationCommand.angle(angle));
        hasChanges = true;
      });
    }
  }
  
  void _editAngle(int index) async {
    final cmd = commands[index];
    if (cmd.type != 'angle') return;
    
    // Получаем текущее значение angle
    final currentAngle = cmd.params['value'] ?? 0;
    
    final angle = await _showAngleDialog(initial: currentAngle);
    if (angle != null) {
      setState(() {
        commands[index] = AnimationCommand.angle(angle);
        hasChanges = true;
      });
    }
  }
  
  void _addCommand(String type) {
    setState(() {
      switch (type) {
        case 'loop_end':
          commands.add(AnimationCommand.loopEnd());
          break;
        case 'clear':
          commands.add(AnimationCommand.clear());
          break;
      }
      hasChanges = true;
    });
  }
  
  Future<int?> _showBrightnessDialog({int initial = 8}) async {
    int value = initial;
    
    return showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Set Brightness'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Визуальная индикация яркости
              Container(
                height: 60,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black,
                      Colors.grey.shade800,
                      Theme.of(context).colorScheme.primary,
                    ],
                    stops: [0.0, 0.5 - (value / 30), 1.0],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '$value',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: value < 8 ? Colors.white : Colors.black,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.brightness_low, color: Colors.grey.shade600),
                  Expanded(
                    child: Slider(
                      value: value.toDouble(),
                      min: 0,
                      max: 15,
                      divisions: 15,
                      label: value.toString(),
                      onChanged: (newValue) {
                        setState(() {
                          value = newValue.round();
                        });
                      },
                    ),
                  ),
                  Icon(Icons.brightness_high, color: Colors.yellow.shade700),
                ],
              ),
              Text(
                value == 0 ? 'Off' :
                value < 5 ? 'Low' :
                value < 10 ? 'Medium' :
                value < 15 ? 'High' : 'Maximum',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, value),
              child: const Text('Set'),
            ),
          ],
        ),
      ),
    );
  }
  
  Future<int?> _showAngleDialog({int initial = 0}) async {
    int angle = initial;
    
    return showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Set Rotation Angle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Visual rotation indicator
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Transform.rotate(
                  angle: angle * 3.14159 / 180,
                  child: Icon(
                    Icons.arrow_upward_rounded,
                    size: 50,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SegmentedButton<int>(
                direction: Axis.vertical,
                segments: const [
                  ButtonSegment(
                    value: 0,
                    label: Text('0°'),
                    icon: Icon(Icons.stay_current_portrait),
                  ),
                  ButtonSegment(
                    value: 90,
                    label: Text('90°'),
                    icon: Icon(Icons.rotate_right),
                  ),
                  ButtonSegment(
                    value: 180,
                    label: Text('180°'),
                    icon: Icon(Icons.flip),
                  ),
                  ButtonSegment(
                    value: 270,
                    label: Text('270°'),
                    icon: Icon(Icons.rotate_left),
                  ),
                ],
                selected: {angle},
                onSelectionChanged: (Set<int> selection) {
                  setState(() {
                    angle = selection.first;
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, angle),
              child: const Text('Set'),
            ),
          ],
        ),
      ),
    );
  }
  
  Future<void> _saveAnimation() async {
    if (commands.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add some commands first!')),
      );
      return;
    }
    
    if (animationName.isEmpty) {
      final name = await _showTextDialog('Animation Name', 'My Animation');
      if (name == null || name.isEmpty) return;
      animationName = name;
    }
    
    final animation = SavedAnimation(
      id: editingId,
      name: animationName,
      commands: commands,
      stopBeforePlay: stopBeforePlay, // Сохраняем настройку
    );
    
    if (isEditMode) {
      await StorageService.updateAnimation(animation);
    } else {
      await StorageService.addAnimation(animation);
    }
    
    setState(() {
      hasChanges = false;
      if (!isEditMode) {
        editingId = animation.id;
        isEditMode = true;
      }
    });
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Animation "$animationName" saved!')),
      );
    }
  }
  
  Future<List<List<bool>>?> _showPatternDialog({List<List<bool>>? initialBits}) async {
  List<List<bool>> bits = initialBits ?? 
    List.generate(8, (_) => List.filled(8, false));
  
  return showDialog<List<List<bool>>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Draw Pattern'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 280,
                height: 280,
                child: MatrixGrid(
                  bits: bits,
                  size: 280,
                  onTap: (row, col) {
                    setState(() {
                      bits[row][col] = !bits[row][col];
                    });
                  },
                ),
              ),
              const SizedBox(height: 16),
              
              // Инструменты
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.clear),
                    tooltip: 'Clear',
                    onPressed: () {
                      setState(() {
                        bits = List.generate(8, (_) => List.filled(8, false));
                      });
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.format_color_fill),
                    tooltip: 'Fill',
                    onPressed: () {
                      setState(() {
                        bits = List.generate(8, (_) => List.filled(8, true));
                      });
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.invert_colors),
                    tooltip: 'Invert',
                    onPressed: () {
                      setState(() {
                        for (int i = 0; i < 8; i++) {
                          for (int j = 0; j < 8; j++) {
                            bits[i][j] = !bits[i][j];
                          }
                        }
                      });
                    },
                  ),
                ],
              ),Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.folder_open),
                    tooltip: 'Load Pattern',
                    onPressed: () async {
                      final loaded = await _showLoadPatternDialog();
                      if (loaded != null) {
                        setState(() {
                          bits = loaded;
                        });
                      }
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.save),
                    tooltip: 'Save Pattern',
                    onPressed: () async {
                      final savedPatterns = await StorageService.loadPatterns();
                      final name = await _showTextDialog(
                        'Save Pattern As',
                        'Pattern ${savedPatterns.length + 1}'
                      );
                      if (name != null && name.isNotEmpty) {
                        await StorageService.savePattern(
                          name,
                          Pattern.fromBits(bits)
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Pattern "$name" saved')),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
                ],
                ),
              
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, bits),
            child: const Text('Add'),
          ),
        ],
      ),
    ),
  );
}

// Диалог загрузки сохраненных паттернов
Future<List<List<bool>>?> _showLoadPatternDialog() async {
  final patterns = await StorageService.loadPatterns();
  
  if (patterns.isEmpty) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No saved patterns')),
      );
    }
    return null;
  }
  
  return showDialog<List<List<bool>>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Row(
          children: [
            const Expanded(child: Text('Saved Patterns')),
            Text(
              '${patterns.length}',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.85,
            ),
            itemCount: patterns.length,
            itemBuilder: (context, index) {
              final name = patterns.keys.elementAt(index);
              final pattern = patterns[name]!;
              final bits = pattern.toBits();
              
              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.pop(context, bits),
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.all(8),
                          child: CustomPaint(
                            painter: _MiniPatternPainter(bits),
                            size: const Size(64, 64),
                          ),
                        ),
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                        color: Theme.of(context).colorScheme.surfaceVariant,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: IconButton(
                                icon: const Icon(Icons.delete, size: 14),
                                padding: EdgeInsets.zero,
                                color: Colors.red.shade400,
                                onPressed: () async {
                                  final confirm = await _showDeleteConfirmDialog(name);
                                  if (confirm) {
                                    await StorageService.deletePattern(name);
                                    patterns.remove(name);
                                    setState(() {});
                                    
                                    if (patterns.isEmpty && context.mounted) {
                                      Navigator.pop(context);
                                    }
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    ),
  );
}

// Подтверждение удаления
Future<bool> _showDeleteConfirmDialog(String name) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete Pattern?'),
      content: Text('Delete "$name"?'),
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
  return result ?? false;
}

// Диалог управления сохраненными паттернами
Future<void> _showManagePatternsDialog(Map<String, Pattern> patterns) async {
  await showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Manage Patterns'),
        content: SizedBox(
          width: double.maxFinite,
          child: patterns.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No saved patterns'),
                ),
              )
            : ListView.builder(
                shrinkWrap: true,
                itemCount: patterns.length,
                itemBuilder: (context, index) {
                  final name = patterns.keys.elementAt(index);
                  final pattern = patterns[name]!;
                  
                  return ListTile(
                    leading: SizedBox(
                      width: 32,
                      height: 32,
                      child: CustomPaint(
                        painter: _MiniPatternPainter(pattern.toBits()),
                      ),
                    ),
                    title: Text(name),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete Pattern?'),
                            content: Text('Delete "$name"?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                ),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );
                        
                        if (confirm == true) {
                          await StorageService.deletePattern(name);
                          patterns.remove(name);
                          setState(() {});
                          
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Pattern "$name" deleted')),
                            );
                          }
                        }
                      },
                    ),
                  );
                },
              ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    ),
  );
}
  
Future<int?> _showNumberDialog(String title, int min, int max, int initial) async {
  final controller = TextEditingController(text: initial.toString());
  String? errorText;
  
  return showDialog<int>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'Enter value ($min to $max)',
                errorText: errorText,
              ),
              onChanged: (text) {
                final value = int.tryParse(text);
                setState(() {
                  if (value == null) {
                    errorText = 'Please enter a valid number';
                  } else if (value < min || value > max) {
                    errorText = 'Value must be between $min and $max';
                  } else {
                    errorText = null;
                  }
                });
              },
            ),
            const SizedBox(height: 16),
            // Quick select buttons
            Wrap(
              spacing: 8,
              children: [
                if (min == -1)
                  ActionChip(
                    label: const Text('Infinite'),
                    onPressed: () {
                      controller.text = '-1';
                      setState(() {
                        errorText = null;
                      });
                    },
                  ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: errorText == null ? () {
              final value = int.tryParse(controller.text);
              if (value != null && value >= min && value <= max) {
                Navigator.pop(context, value);
              }
            } : null,
            child: const Text('OK'),
          ),
        ],
      ),
    ),
  );
}
  
  Future<String?> _showTextDialog(String title, String initial) async {
    final controller = TextEditingController(text: initial);
    
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter name',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _playAnimation() async {
    if (commands.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add some commands first!')),
      );
      return;
    }
    
    if (hasChanges && animationName.isNotEmpty) {
      await _saveAnimation();
    }
    
    try {
      await widget.api.playAnimation(
        commands, 
        stopBefore: stopBeforePlay // Используем настройку
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Animation started!')),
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
  
  // Обновленная функция для иконок команд
  String _getCommandDescription(AnimationCommand cmd) {
    switch (cmd.type) {
      case 'pattern':
        // Подсчитываем количество активных пикселей
        int activePixels = 0;
        if (cmd.params['data'] != null) {
          for (int byte in cmd.params['data']) {
            for (int i = 0; i < 8; i++) {
              if ((byte & (1 << i)) != 0) activePixels++;
            }
          }
        }
        return '🎨 Pattern ($activePixels pixels)';
      case 'delay':
        final ms = cmd.params['ms'] ?? 0;
        if (ms >= 1000) {
          return '⏱️ Delay ${(ms / 1000).toStringAsFixed(1)}s';
        }
        return '⏱️ Delay ${ms}ms';
      case 'loop':
        final count = cmd.params['count'] ?? -1;
        return '🔄 Loop ${count == -1 ? '∞' : '${count}x'}';
      case 'loop_end':
        return '🔚 Loop End';
      case 'clear':
        return '⬜ Clear';
      case 'brightness':
        final level = cmd.params['value'] ?? 0;
        String icon = level < 5 ? '🌑' : level < 10 ? '🌓' : '🌕';
        return '$icon Brightness: $level/15';
      case 'angle':
        final degrees = cmd.params['value'] ?? 0;
        String arrow = degrees == 0 ? '⬆️' : degrees == 90 ? '➡️' : degrees == 180 ? '⬇️' : '⬅️';
        return '$arrow Rotate ${degrees}°';
      default:
        return cmd.type;
    }
  }
  
  void _deleteCommand(int index) {
    if (index < 0 || index >= commands.length) return;
    
    final cmd = commands[index];
    final deletedIndex = index;
    
    setState(() {
      commands.removeAt(index);
      hasChanges = true;
    });
    
    // Показываем Snackbar с возможностью отмены
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Command deleted'),
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            setState(() {
              if (deletedIndex <= commands.length) {
                commands.insert(deletedIndex, cmd);
                hasChanges = true;
              }
            });
          },
        ),
      ),
    );
  }

  // Проверка, можно ли редактировать команду
  bool _canEditCommand(AnimationCommand cmd) {
    return ['pattern', 'delay', 'loop', 'brightness', 'angle'].contains(cmd.type);
  }
  
  // Обработчик редактирования команды
  void _editCommand(int index) {
    final cmd = commands[index];
    switch (cmd.type) {
      case 'pattern':
        _editPattern(index);
        break;
      case 'delay':
        _editDelay(index);
        break;
      case 'loop':
        _editLoop(index);
        break;
      case 'brightness':
        _editBrightness(index);
        break;
      case 'angle':
        _editAngle(index);
        break;
    }
  }
  
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
  
  Future<bool> _onWillPop() async {
    if (!hasChanges) return true;
    
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save Changes?'),
        content: const Text('You have unsaved changes. Do you want to save them?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _saveAnimation();
              if (context.mounted) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    
    return result ?? false;
  }
  
  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isEditMode && animationName.isNotEmpty
              ? animationName
              : 'New Animation'
          ),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          actions: [
            if (hasChanges)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.circle, color: Colors.orange, size: 12),
              ),
            IconButton(
              onPressed: _saveAnimation,
              icon: const Icon(Icons.save),
              tooltip: 'Save Animation',
            ),
            IconButton(
              onPressed: commands.isEmpty ? null : _playAnimation,
              icon: const Icon(Icons.play_arrow),
              tooltip: 'Play Animation',
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (value) async {
                if (value == 'clear') {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Clear All?'),
                      content: const Text('Remove all commands from the timeline?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            setState(() {
                              commands.clear();
                              hasChanges = true;
                            });
                          },
                          child: const Text('Clear'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  );
                } else if (value == "rename") {
                  final newName = await _showTextDialog(
                                  'Rename Animation',
                                  animationName,
                                );
                                if (newName != null && newName.isNotEmpty) {
                                  setState(() {
                                    animationName = newName;
                                    hasChanges = true;
                                  });
                                }
                }
              },
              itemBuilder: (context) => [
                if (animationName.isNotEmpty) const PopupMenuItem(
                  value: 'rename',
                  child: ListTile(
                    leading: Icon(Icons.edit),
                    title: Text('Rename'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ), const PopupMenuItem(
                  value: 'clear',
                  child: ListTile(
                    leading: Icon(Icons.delete_sweep, color: Colors.red),
                    title: Text('Clear All'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
          // Список команд    
          Expanded(
              child: commands.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.animation, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No commands yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Tap buttons below to add commands',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: commands.length,
                    onReorder: (oldIndex, newIndex) {
                      setState(() {
                        if (newIndex > oldIndex) {
                          newIndex -= 1;
                        }
                        final item = commands.removeAt(oldIndex);
                        commands.insert(newIndex, item);
                        hasChanges = true;
                      });
                    },
                    proxyDecorator: (child, index, animation) {
                      return AnimatedBuilder(
                        animation: animation,
                        builder: (context, child) {
                          return Material(
                            elevation: 4,
                            borderRadius: BorderRadius.circular(12),
                            child: child,
                          );
                        },
                        child: child,
                      );
                    },
                    itemBuilder: (context, index) {
                      final cmd = commands[index];
                      final canEdit = _canEditCommand(cmd);
                      
                      return Card(
                        key: ValueKey('cmd_$index'),
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        child: InkWell(
                          onTap: canEdit ? () => _editCommand(index) : null,
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                // Drag handle
                                ReorderableDragStartListener(
                                  index: index,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.drag_handle,
                                      size: 20,
                                      color: Theme.of(context).colorScheme.outline,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                
                                // Номер команды
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: _getCommandColor(cmd).withOpacity(0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${index + 1}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: _getCommandColor(cmd),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                
                                // Иконка команды
                                Icon(
                                  _getCommandIcon(cmd),
                                  size: 18,
                                  color: _getCommandColor(cmd),
                                ),
                                const SizedBox(width: 8),
                                
                                // Описание
                                Expanded(
                                  child: Text(
                                    _getCommandText(cmd),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                
                                // Кнопки
                                if (canEdit)
                                  _buildCompactIconButton(
                                    icon: Icons.edit,
                                    color: Theme.of(context).colorScheme.primary,
                                    onPressed: () => _editCommand(index),
                                  ),
                                _buildCompactIconButton(
                                  icon: Icons.close,
                                  color: Colors.red.shade400,
                                  onPressed: () => _deleteCommand(index),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
            ),
            
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Stop before play
                  // Row(mainAxisAlignment: MainAxisAlignment.center,
                  //         children: [
                  //           Checkbox(
                  //             value: stopBeforePlay,
                  //             onChanged: (value) {
                  //               setState(() {
                  //                 stopBeforePlay = value ?? true;
                  //                 hasChanges = true;
                  //               });
                  //             },
                  //           ),
                  //           const Text('Stop previous'),
                  //           const SizedBox(width: 8)
                  //         ],
                  //       ),
                  //       const SizedBox(height: 8),

                  // main commands
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _addPattern,
                        icon: const Icon(Icons.grid_4x4, size: 18),
                        label: const Text('Pattern'),
                      ),
                      ElevatedButton.icon(
                        onPressed: _addDelay,
                        icon: const Icon(Icons.timer, size: 18),
                        label: const Text('Delay'),
                      ),
                      ElevatedButton.icon(
                        onPressed: _addLoop,
                        icon: const Icon(Icons.repeat, size: 18),
                        label: const Text('Loop'),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _addCommand('loop_end'),
                        icon: const Icon(Icons.repeat_on, size: 18),
                        label: const Text('End Loop'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Second row - control commands
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _addCommand('clear'),
                        icon: const Icon(Icons.clear, size: 18),
                        label: const Text('Clear'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _addBrightness,
                        icon: const Icon(Icons.brightness_6, size: 18),
                        label: const Text('Brightness'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _addAngle,
                        icon: const Icon(Icons.rotate_right, size: 18),
                        label: const Text('Rotate'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
}

// Мини-превью паттерна
class _MiniPatternPainter extends CustomPainter {
  final List<List<bool>> bits;
  
  _MiniPatternPainter(this.bits);
  
  @override
  void paint(Canvas canvas, Size size) {
    final cellSize = size.width / 8;
    final paint = Paint();
    
    for (int row = 0; row < 8; row++) {
      for (int col = 0; col < 8; col++) {
        paint.color = (row < bits.length && col < bits[row].length && bits[row][col])
          ? Colors.blue
          : Colors.grey.shade800;
        
        canvas.drawRect(
          Rect.fromLTWH(
            col * cellSize,
            row * cellSize,
            cellSize - 0.5,
            cellSize - 0.5,
          ),
          paint,
        );
      }
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}