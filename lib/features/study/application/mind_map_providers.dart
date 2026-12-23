import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/material.dart';
import '../../../data/models/reader.dart';
import '../../../data/providers.dart';

/// What the mind map view (CS9) shows: the material (its title heads the
/// page) and its mind map.
typedef MindMapView = ({StudyMaterial material, MindMap map});

/// The mind map view of one material, loaded together. Read again each time
/// the page opens.
final mindMapViewProvider = FutureProvider.autoDispose
    .family<MindMapView, String>((ref, materialId) async {
      final (material, map) = await (
        ref.watch(materialRepositoryProvider).fetchMaterial(materialId),
        ref.watch(readerRepositoryProvider).fetchMindMap(materialId),
      ).wait;
      return (material: material, map: map);
    });
