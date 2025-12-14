import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/matrix_api.dart';
import '../widgets/connection_status.dart';
import 'animation_builder_screen.dart';
import 'saved_animations_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);
  
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MatrixApi api = MatrixApi();
  bool isConnected = false;
  String? currentHost;
  double brightness = 8;
  List<String> presets = [];
  
  @override
  void initState() {
    super.initState();
    _loadLastHost();
  }
  
  Future<void> _loadLastHost() async {
    final prefs = await SharedPreferences.getInstance();
    final host = prefs.getString('lastHost');
    if (host != null) {
      _connectToHost(host);
    }
  }
  
  Future<void> _connectToHost(String host) async {
    api.setHost(host);
    
    try {
      final connected = await api.testConnection();
      if (connected) {
        final status = await api.getStatus();
        setState(() {
          isConnected = true;
          currentHost = host;
          presets = List<String>.from(status['presets'] ?? []);
        });
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('lastHost', host);
      }
    } catch (e) {
      setState(() {
        isConnected = false;
      });
    }
  }
  
  Future<void> _showConnectionDialog() async {
    final controller = TextEditingController(
      text: currentHost ?? 'matrix.local',
    );
    
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connect to Matrix'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Host (IP or mDNS)',
            hintText: 'e.g. 192.168.1.100 or matrix.local',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _connectToHost(controller.text);
            },
            child: const Text('Connect'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _showBrightnessDialog() async {
    double tempBrightness = brightness;
    
    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(
                tempBrightness < 5 
                  ? Icons.brightness_low 
                  : tempBrightness < 10 
                    ? Icons.brightness_medium 
                    : Icons.brightness_high,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text('Brightness: ${tempBrightness.round()}'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Slider(
                value: tempBrightness,
                min: 0,
                max: 15,
                divisions: 15,
                label: tempBrightness.round().toString(),
                onChanged: (value) {
                  setDialogState(() {
                    tempBrightness = value;
                  });
                },
              ),
              Text(
                tempBrightness == 0 ? 'Off' :
                tempBrightness < 5 ? 'Low' :
                tempBrightness < 10 ? 'Medium' :
                tempBrightness < 15 ? 'High' : 'Maximum',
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
              onPressed: () async {
                setState(() {
                  brightness = tempBrightness;
                });
                await api.setBrightness(tempBrightness.round());
                if (context.mounted) {
                  Navigator.pop(context);
                }
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LED Matrix'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          // Brightness button
          IconButton(
            onPressed: !isConnected ? null : _showBrightnessDialog,
            icon: Icon(
              brightness < 5 
                ? Icons.brightness_low 
                : brightness < 10 
                  ? Icons.brightness_medium 
                  : Icons.brightness_high,
            ),
            tooltip: 'Brightness: ${brightness.round()}',
          ),
          // Connection status
          ConnectionStatus(
            isConnected: isConnected,
            host: currentHost,
            onTap: _showConnectionDialog,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Control Buttons
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Controls',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: !isConnected ? null : () async {
                            await api.stop();
                          },
                          icon: const Icon(Icons.stop),
                          label: const Text('Stop'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: !isConnected ? null : () async {
                            await api.clear();
                          },
                          icon: const Icon(Icons.clear),
                          label: const Text('Clear'),
                        ),
                        ElevatedButton.icon(
                          onPressed: !isConnected ? null : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AnimationBuilderScreen(api: api),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('New Animation'),
                        ),
                        ElevatedButton.icon(
                          onPressed: !isConnected ? null : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SavedAnimationsScreen(api: api),
                              ),
                            );
                          },
                          icon: const Icon(Icons.folder),
                          label: const Text('Saved Animations'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Presets
            if (presets.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Presets',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: presets.map((preset) {
                          IconData icon = Icons.star;
                          Color color = Colors.blue;
                          
                          if (preset.contains('heart')) {
                            icon = Icons.favorite;
                            color = Colors.red;
                          } else if (preset.contains('success') || preset.contains('check')) {
                            icon = Icons.check_circle;
                            color = Colors.green;
                          } else if (preset.contains('failure') || preset.contains('x')) {
                            icon = Icons.cancel;
                            color = Colors.red;
                          } else if (preset.contains('config')) {
                            icon = Icons.settings;
                            color = Colors.orange;
                          } else if (preset.contains('connecting')) {
                            icon = Icons.wifi;
                            color = Colors.blue;
                          }
                          
                          return ElevatedButton.icon(
                            onPressed: !isConnected ? null : () async {
                              await api.playPreset(preset);
                            },
                            icon: Icon(icon),
                            label: Text(preset),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: color.withOpacity(0.2),
                              foregroundColor: color,
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}