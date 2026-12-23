import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/material.dart';
import '../../../data/models/reader.dart';
import '../../../data/providers.dart';

/// What the reviewer's summary page (CS10) shows: the reviewer (its title
/// and week head the page) and its summary.
typedef ReaderSummaryView = ({StudyMaterial material, ReaderSummary summary});

/// The summary page of one reviewer, loaded together. Read again each time
/// the page opens.
final readerSummaryProvider = FutureProvider.autoDispose
    .family<ReaderSummaryView, String>((ref, materialId) async {
      final (material, summary) = await (
        ref.watch(materialRepositoryProvider).fetchMaterial(materialId),
        ref.watch(readerRepositoryProvider).fetchSummary(materialId),
      ).wait;
      return (material: material, summary: summary);
    });

/// What the worked example page (CS11) shows: the reviewer and its example,
/// null when it has none.
typedef WorkedExampleView = ({StudyMaterial material, WorkedExample? example});

/// The worked example page of one reviewer, loaded together. Read again each
/// time the page opens.
final workedExampleProvider = FutureProvider.autoDispose
    .family<WorkedExampleView, String>((ref, materialId) async {
      final (material, example) = await (
        ref.watch(materialRepositoryProvider).fetchMaterial(materialId),
        ref.watch(readerRepositoryProvider).fetchWorkedExample(materialId),
      ).wait;
      return (material: material, example: example);
    });

/// What the notes page (GAP-30) shows: the reviewer and the explanations
/// kept from it, newest first.
typedef ReaderNotesView = ({StudyMaterial material, List<SavedNote> notes});

/// The notes page of one reviewer, loaded together. Read again each time
/// the page opens, and after a note is deleted.
final readerNotesProvider = FutureProvider.autoDispose
    .family<ReaderNotesView, String>((ref, materialId) async {
      final (material, notes) = await (
        ref.watch(materialRepositoryProvider).fetchMaterial(materialId),
        ref.watch(readerRepositoryProvider).fetchNotes(materialId),
      ).wait;
      return (material: material, notes: notes);
    });
