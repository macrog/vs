import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/team.dart';
import 'store_backend.dart';

/// Keeps a signed-in user's data in Firestore under `users/{uid}`.
///
/// Firestore keeps a copy on the phone, so saving works offline and syncs later.
class FirestoreBackend implements StoreBackend {
  FirestoreBackend(String uid)
      : _user = FirebaseFirestore.instance.collection('users').doc(uid);

  static const _serverTimeout = Duration(seconds: 5);

  final DocumentReference<Map<String, dynamic>> _user;

  late final _collections = {
    'players': _user.collection('players'),
    'teams': _user.collection('teams'),
  };
  CollectionReference<Map<String, dynamic>> get _matches => _user.collection('matches');

  /// What is already stored, so only changed players and teams are written.
  final _written = <String, Map<String, String>>{'players': {}, 'teams': {}};
  String? _writtenCategories;

  /// Whether the last [load] came from the server rather than the phone's copy.
  bool fromServer = false;

  /// The server has nothing for this user yet.
  bool isNewAccount = false;

  /// Field order differs between what is written and what is read back.
  static String _canonical(Object? json) =>
      jsonEncode(json is Map<String, dynamic> ? SplayTreeMap.of(json) : json);

  /// Firestore's maps and lists, turned into the plain JSON the models expect.
  static Map<String, dynamic> _plain(Map<String, dynamic> data) =>
      jsonDecode(jsonEncode(data)) as Map<String, dynamic>;

  static void _report(Future<void> write) => unawaited(
      write.catchError((Object e) => debugPrint('Cloud save failed: $e')));

  @override
  Future<StoreData> load() async {
    try {
      return await _read(Source.server).timeout(_serverTimeout);
    } catch (e) {
      // Wrong security rules must not look like an empty account.
      if (e is FirebaseException && e.code == 'permission-denied') rethrow;
      debugPrint('Using the copy on the phone: $e');
      return _read(Source.cache);
    }
  }

  Future<StoreData> _read(Source source) async {
    final options = GetOptions(source: source);
    final results = await Future.wait<Object?>([
      _collections['players']!.get(options),
      _collections['teams']!.get(options),
      _matches.get(options),
      _user.get(options).then(
            (d) => d.data(),
            // Reading the phone's copy fails if the document was never downloaded.
            onError: (Object e) => source == Source.cache ? null : throw e,
          ),
    ]);
    final [players, teams, matches] = [
      for (final r in results.take(3)) r as QuerySnapshot<Map<String, dynamic>>,
    ];
    final user = results[3] as Map<String, dynamic>?;
    final lists = {
      'players': [for (final d in players.docs) _plain(d.data())],
      'teams': [for (final d in teams.docs) _plain(d.data())],
    };
    final settings = user == null ? <String, dynamic>{} : _plain(user);
    final categories = settings.remove('categories') as List?;

    for (final MapEntry(:key, :value) in lists.entries) {
      _written[key] = {for (final j in value) j['id'] as String: _canonical(j)};
    }
    _writtenCategories = categories == null ? null : _canonical(categories);
    fromServer = source == Source.server;
    isNewAccount = fromServer && user == null;

    final hasClub = categories != null || lists.values.any((l) => l.isNotEmpty);
    return StoreData(
      club: hasClub
          ? {
              ...lists,
              'categories':
                  categories ?? [for (final c in AgeCategory.defaults()) c.toJson()],
            }
          : null,
      settings: settings,
      matches: [for (final d in matches.docs) _plain(d.data())],
    );
  }

  @override
  void saveClub(Map<String, dynamic> club) {
    final batch = _user.firestore.batch();
    var changed = false;
    for (final MapEntry(key: name, value: ref) in _collections.entries) {
      final written = _written[name]!;
      final current = {
        for (final j in club[name] as List) (j as Map<String, dynamic>)['id'] as String: j,
      };
      for (final id in written.keys.where((id) => !current.containsKey(id)).toList()) {
        batch.delete(ref.doc(id));
        written.remove(id);
        changed = true;
      }
      for (final MapEntry(key: id, value: data) in current.entries) {
        final json = _canonical(data);
        if (written[id] == json) continue;
        batch.set(ref.doc(id), data);
        written[id] = json;
        changed = true;
      }
    }
    final categories = _canonical(club['categories']);
    if (categories != _writtenCategories) {
      batch.set(_user, {'categories': club['categories']}, SetOptions(merge: true));
      _writtenCategories = categories;
      changed = true;
    }
    if (changed) _report(batch.commit());
  }

  @override
  void saveMatch(String id, Map<String, dynamic> match) => _report(_matches.doc(id).set(match));

  @override
  void deleteMatch(String id) => _report(_matches.doc(id).delete());

  @override
  void saveSetting(String key, Object? value) =>
      _report(_user.set({key: value ?? FieldValue.delete()}, SetOptions(merge: true)));

  /// Whether everything saved so far reached the server.
  static Future<bool> flush({Duration timeout = const Duration(seconds: 10)}) =>
      FirebaseFirestore.instance
          .waitForPendingWrites()
          .timeout(timeout)
          .then((_) => true, onError: (Object _) => false);

  /// Whether the server has every listed document, read back from the server itself.
  Future<bool> hasOnServer({
    required Iterable<String> players,
    required Iterable<String> teams,
    required Iterable<String> matches,
  }) async {
    Future<bool> has(CollectionReference<Map<String, dynamic>> ref, Iterable<String> ids) async {
      final docs = (await ref.get(const GetOptions(source: Source.server))).docs;
      final stored = {for (final d in docs) d.id};
      return ids.every(stored.contains);
    }

    try {
      return await has(_collections['players']!, players) &&
          await has(_collections['teams']!, teams) &&
          await has(_matches, matches);
    } catch (e) {
      debugPrint('Could not check the upload: $e');
      return false;
    }
  }

  /// Removes everything stored for this user. Needs a connection.
  Future<void> deleteAll() async {
    for (final ref in [..._collections.values, _matches]) {
      final docs = (await ref.get(const GetOptions(source: Source.server))).docs;
      // A batch holds at most 500 writes.
      for (var i = 0; i < docs.length; i += 500) {
        final batch = _user.firestore.batch();
        for (final d in docs.skip(i).take(500)) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }
    await _user.delete();
  }
}
