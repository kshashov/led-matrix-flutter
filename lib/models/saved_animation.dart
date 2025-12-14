import 'animation_command.dart';

class SavedAnimation {
  final String id;
  final String name;
  final DateTime createdAt;
  final List<AnimationCommand> commands;
  final bool stopBeforePlay; // Новое поле
  
  SavedAnimation({
    String? id,
    required this.name,
    DateTime? createdAt,
    required this.commands,
    this.stopBeforePlay = true, // По умолчанию включено
  }) : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
       createdAt = createdAt ?? DateTime.now();
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.toIso8601String(),
    'stopBeforePlay': stopBeforePlay,
    'commands': commands.map((cmd) => cmd.toJson()).toList(),
  };
  
  factory SavedAnimation.fromJson(Map<String, dynamic> json) {
    List<AnimationCommand> commands = [];
    
    for (var cmdJson in json['commands']) {
      String type = cmdJson['type'];
      Map<String, dynamic> params = {};
      
      switch (type) {
        case 'pattern':
          params = {'data': List<int>.from(cmdJson['data'])};
          break;
        case 'delay':
          params = {'ms': cmdJson['ms']};
          break;
        case 'loop':
          params = {'count': cmdJson['count'] ?? -1};
          break;
        case 'brightness':
          params = {'value': cmdJson['value']};
          break;
        case 'angle':
          params = {'value': cmdJson['value']};
          break;
        case 'loop_end':
        case 'clear':
          break;
      }
      
      commands.add(AnimationCommand(type: type, params: params));
    }
    
    return SavedAnimation(
      id: json['id'],
      name: json['name'],
      createdAt: DateTime.parse(json['createdAt']),
      stopBeforePlay: json['stopBeforePlay'] ?? true,
      commands: commands,
    );
  }
}