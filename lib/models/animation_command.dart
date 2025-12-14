class AnimationCommand {
  final String type;
  final Map<String, dynamic> params;
  
  AnimationCommand({required this.type, Map<String, dynamic>? params}) 
    : params = params ?? {};
  
  Map<String, dynamic> toJson() {
    switch (type) {
      case 'pattern':
        return {'type': type, 'data': params['data']};
      case 'delay':
        return {'type': type, 'ms': params['ms']};
      case 'loop':
        return {'type': type, 'count': params['count'] ?? -1};
      case 'loop_end':
        return {'type': type};
      case 'clear':
        return {'type': type};
      case 'brightness':
        return {'type': type, 'value': params['value']};
      case 'angle':
        return {'type': type, 'value': params['value']};
      default:
        return {'type': type};
    }
  }
  
  factory AnimationCommand.pattern(List<int> data) => 
    AnimationCommand(
      type: 'pattern', 
      params: {'data': data}
    );
  
  factory AnimationCommand.delay(int ms) => 
    AnimationCommand(
      type: 'delay', 
      params: {'ms': ms}
    );
  
  factory AnimationCommand.loop([int count = -1]) => 
    AnimationCommand(
      type: 'loop', 
      params: {'count': count}
    );
  
  factory AnimationCommand.loopEnd() => 
    AnimationCommand(type: 'loop_end');
  
  factory AnimationCommand.clear() => 
    AnimationCommand(type: 'clear');
  
  factory AnimationCommand.brightness(int value) => 
    AnimationCommand(
      type: 'brightness', 
      params: {'value': value}
    );
  
  factory AnimationCommand.angle(int degrees) => 
    AnimationCommand(
      type: 'angle', 
      params: {'value': degrees}
    );
}