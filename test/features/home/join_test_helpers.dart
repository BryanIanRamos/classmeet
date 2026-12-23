import 'dart:async';

import 'package:classmeet/data/fakes/fake_class_repository.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/class_samples.dart';
import 'package:classmeet/data/models/study_class.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/class_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// The code that finds and joins the sample class (ITE16).
const sampleClassCode = joinableClassCode;

/// A class repository whose calls can be held at a gate, to keep a request
/// in flight, and that records the codes it was asked about.
class GatedClasses implements ClassRepository {
  GatedClasses({this.failJoin = false})
    : _inner = FakeClassRepository(FakeConfig.instant);

  final FakeClassRepository _inner;

  /// Joining fails (after the gate).
  bool failJoin;

  /// While set, [findClassByCode] / [joinClass] wait for it.
  Completer<void>? lookupGate;
  Completer<void>? joinGate;

  final lookedUp = <String>[];
  final joined = <String>[];

  /// Puts the student in the class without it counting as a [joinClass] call.
  Future<void> joinQuietly(String code) => _inner.joinClass(code);

  @override
  Future<List<StudyClass>> fetchClasses() => _inner.fetchClasses();

  @override
  Future<StudyClass> fetchClass(String classId) => _inner.fetchClass(classId);

  @override
  Future<StudyClass> findClassByCode(String code) async {
    lookedUp.add(code);
    await lookupGate?.future;
    return _inner.findClassByCode(code);
  }

  @override
  Future<StudyClass> joinClass(String code) async {
    joined.add(code);
    await joinGate?.future;
    if (failJoin) throw const RepositoryException('join failed');
    return _inner.joinClass(code);
  }
}

Override usingClasses(ClassRepository repo) =>
    classRepositoryProvider.overrideWithValue(repo);
