class Pattern {
  final List<int> data;
  
  Pattern({List<int>? data}) 
    : data = data ?? List.filled(8, 0);
  
  Pattern.fromBits(List<List<bool>> bits)
    : data = bits.map((row) {
        int byte = 0;
        for (int i = 0; i < 8; i++) {
          if (i < row.length && row[i]) {
            byte |= (1 << (7 - i));
          }
        }
        return byte;
      }).toList();
  
  List<List<bool>> toBits() {
    return data.map((byte) {
      List<bool> row = [];
      for (int i = 0; i < 8; i++) {
        row.add((byte & (1 << (7 - i))) != 0);
      }
      return row;
    }).toList();
  }
  
  Map<String, dynamic> toJson() => {'pattern': data};
}