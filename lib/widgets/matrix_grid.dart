import 'package:flutter/material.dart';

class MatrixGrid extends StatelessWidget {
  final List<List<bool>> bits;
  final Function(int row, int col)? onTap;
  final double size;
  
  const MatrixGrid({
    Key? key,
    required this.bits,
    this.onTap,
    this.size = 300,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    final cellSize = size / 8;
    
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade600, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 8,
          mainAxisSpacing: 1,
          crossAxisSpacing: 1,
        ),
        itemCount: 64,
        itemBuilder: (context, index) {
          final row = index ~/ 8;
          final col = index % 8;
          final isOn = row < bits.length && 
                       col < bits[row].length && 
                       bits[row][col];
          
          return GestureDetector(
            onTap: onTap != null ? () => onTap!(row, col) : null,
            child: Container(
              decoration: BoxDecoration(
                color: isOn ? Colors.red : Colors.grey.shade900,
                borderRadius: BorderRadius.circular(4),
                boxShadow: isOn ? [
                  BoxShadow(
                    color: Colors.red.withOpacity(0.6),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ] : null,
              ),
            ),
          );
        },
      ),
    );
  }
}