import 'package:flutter/material.dart';

/// The reader's Visual mode (frame 88): the material's mind map. A stub until
/// task 6.7 builds it.
class ReaderVisualView extends StatelessWidget {
  const ReaderVisualView({super.key, required this.materialId});

  final String materialId;

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Visual'));
  }
}
