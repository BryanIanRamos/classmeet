import 'package:flutter/material.dart';

/// The reader's Listen mode (frame 89): the transcript with playback. A stub
/// until task 6.8 builds it.
class ReaderListenView extends StatelessWidget {
  const ReaderListenView({super.key, required this.materialId});

  final String materialId;

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Listen'));
  }
}
