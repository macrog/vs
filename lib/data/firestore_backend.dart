import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/team.dart';
import 'store_backend.dart';

/// Keeps personal data under `users/{uid}` or shared data under `clubs/{clubId}`.
///
/// Firestore keeps a copy on the phone, so saving works offline and syncs later.
class FirestoreBackend implements StoreBackend {
  FirestoreBackend(this.uid, {this.workspaceId})
    : _user = FirebaseFirestore.instance.collection('users').doc(uid),
      _root = workspaceId == null
          ? FirebaseFirestore.instance.collection('users').doc(uid)
          : FirebaseFirestore.instance.collection('clubs').doc(workspaceId);

  static const _serverTimeout = Duration(seconds: 5);

  final String uid;
  final String? workspaceId;
  final DocumentReference<Map<String, dynamic>> _user;
  final DocumentReference<Map<String, dynamic>> _root;

  late final _collections = {
    'players': _root.collection('players'),
    'teams': _root.collection('teams'),
  };
  CollectionReference<Map<String, dynamic>> get _matches =>
      _root.collection('matches');

  /// What is already stored, so only changed players and teams are written.
  final _written = <String, Map<String, String>>{'players': {}, 'teams': {}};
  String? _writtenCategories;
  final _watchSubscriptions = <StreamSubscription<dynamic>>[];
  Timer? _watchTimer;
  bool _watchClosed = false;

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
    write.catchError((Object e) => debugPrint('Cloud save failed: $e')),
  );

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

  void watch({
    required void Function(StoreData data) onData,
    required void Function(Object error, StackTrace stackTrace) onError,
    VoidCallback? onAccessRevoked,
    void Function(String role)? onWorkspaceRoleChanged,
  }) {
    void changed(Object? _) {
      _watchTimer?.cancel();
      _watchTimer = Timer(const Duration(milliseconds: 150), () {
        if (_watchClosed) return;
        _read(Source.cache).then(
          (data) {
            if (!_watchClosed) onData(data);
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!_watchClosed) onError(error, stackTrace);
          },
        );
      });
    }

    for (final reference in _collections.values) {
      _watchSubscriptions.add(
        reference.snapshots().listen(changed, onError: onError),
      );
    }
    _watchSubscriptions.add(
      _matches.snapshots().listen(changed, onError: onError),
    );
    _watchSubscriptions.add(
      _root.snapshots().listen(changed, onError: onError),
    );
    if (workspaceId != null) {
      _watchSubscriptions.add(
        _user.snapshots().listen(changed, onError: onError),
      );
      var notifiedRevoked = false;
      void revoked() {
        if (notifiedRevoked || _watchClosed) return;
        notifiedRevoked = true;
        onAccessRevoked?.call();
      }

      _watchSubscriptions.add(
        _root
            .collection('members')
            .doc(uid)
            .snapshots()
            .listen(
              (snapshot) {
                final role = snapshot.data()?['role'];
                if (role is String) onWorkspaceRoleChanged?.call(role);
                if (!snapshot.exists && !snapshot.metadata.isFromCache) {
                  revoked();
                } else {
                  changed(snapshot);
                }
              },
              onError: (Object error, StackTrace stackTrace) {
                onError(error, stackTrace);
                if (error is FirebaseException &&
                    error.code == 'permission-denied') {
                  revoked();
                }
              },
            ),
      );
    }
  }

  void close() {
    _watchClosed = true;
    _watchTimer?.cancel();
    for (final subscription in _watchSubscriptions) {
      unawaited(subscription.cancel());
    }
  }

  Future<StoreData> _read(Source source) async {
    final options = GetOptions(source: source);
    final results = await Future.wait<Object?>([
      _collections['players']!.get(options),
      _collections['teams']!.get(options),
      _matches.get(options),
      _user
          .get(options)
          .then(
            (d) => d.data(),
            // Reading the phone's copy fails if the document was never downloaded.
            onError: (Object e) => source == Source.cache ? null : throw e,
          ),
      if (workspaceId != null)
        _root
            .get(options)
            .then(
              (d) => d.data(),
              onError: (Object e) => source == Source.cache ? null : throw e,
            ),
    ]);
    final [players, teams, matches] = [
      for (final r in results.take(3)) r as QuerySnapshot<Map<String, dynamic>>,
    ];
    final user = results[3] as Map<String, dynamic>?;
    final root = workspaceId == null
        ? user
        : results[4] as Map<String, dynamic>?;
    final lists = {
      'players': [for (final d in players.docs) _plain(d.data())],
      'teams': [for (final d in teams.docs) _plain(d.data())],
    };
    final settings = user == null ? <String, dynamic>{} : _plain(user);
    final storedCategories =
        (workspaceId == null ? settings : root)?['categories'] as List?;
    final categories =
        storedCategories ??
        [for (final category in AgeCategory.defaults()) category.toJson()];
    settings.remove('categories');

    for (final MapEntry(:key, :value) in lists.entries) {
      _written[key] = {for (final j in value) j['id'] as String: _canonical(j)};
    }
    _writtenCategories = storedCategories == null && workspaceId == null
        ? null
        : _canonical(categories);
    fromServer = source == Source.server;
    isNewAccount = fromServer && root == null;

    final hasClub =
        storedCategories != null || lists.values.any((l) => l.isNotEmpty);
    return StoreData(
      club: hasClub ? {...lists, 'categories': categories} : null,
      settings: settings,
      matches: [for (final d in matches.docs) _plain(d.data())],
    );
  }

  @override
  void saveClub(Map<String, dynamic> club) {
    final batch = _root.firestore.batch();
    var changed = false;
    for (final MapEntry(key: name, value: ref) in _collections.entries) {
      final written = _written[name]!;
      final current = {
        for (final j in club[name] as List)
          (j as Map<String, dynamic>)['id'] as String: j,
      };
      for (final id
          in written.keys.where((id) => !current.containsKey(id)).toList()) {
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
      batch.set(_root, {
        'categories': club['categories'],
      }, SetOptions(merge: true));
      _writtenCategories = categories;
      changed = true;
    }
    if (changed) _report(batch.commit());
  }

  @override
  void saveMatch(String id, Map<String, dynamic> match) =>
      _report(_matches.doc(id).set(match));

  @override
  void deleteMatch(String id) => _report(_matches.doc(id).delete());

  @override
  void saveSetting(String key, Object? value) => _report(
    _user.set({key: value ?? FieldValue.delete()}, SetOptions(merge: true)),
  );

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
    Iterable<String> categories = const [],
  }) async {
    Future<bool> has(
      CollectionReference<Map<String, dynamic>> ref,
      Iterable<String> ids,
    ) async {
      final docs = (await ref.get(const GetOptions(source: Source.server)))
          .docs;
      final stored = {for (final d in docs) d.id};
      return ids.every(stored.contains);
    }

    try {
      final hasRecords =
          await has(_collections['players']!, players) &&
          await has(_collections['teams']!, teams) &&
          await has(_matches, matches);
      if (!hasRecords) return false;
      final data = (await _root.get(const GetOptions(source: Source.server)))
          .data();
      final storedCategories = {
        for (final item in data?['categories'] as List? ?? const [])
          if (item is Map<String, dynamic>) item['id'] as String,
      };
      return categories.every(storedCategories.contains);
    } catch (e) {
      debugPrint('Could not check the upload: $e');
      return false;
    }
  }

  /// Removes everything stored for this user. Needs a connection.
  Future<void> deleteAll() async {
    close();
    if (workspaceId != null) {
      throw StateError(
        'A shared workspace cannot be deleted as personal data.',
      );
    }
    for (final ref in [..._collections.values, _matches]) {
      final docs = (await ref.get(const GetOptions(source: Source.server)))
          .docs;
      // A batch holds at most 500 writes.
      for (var i = 0; i < docs.length; i += 500) {
        final batch = _root.firestore.batch();
        for (final d in docs.skip(i).take(500)) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }
    await _user.delete();
  }

  /// Clears only the personal club data after it has been verified in a workspace.
  Future<void> clearClubData() async {
    if (workspaceId != null) {
      throw StateError('Only personal data can be moved from this backend.');
    }
    for (final ref in [..._collections.values, _matches]) {
      final docs = (await ref.get(const GetOptions(source: Source.server)))
          .docs;
      for (var i = 0; i < docs.length; i += 500) {
        final batch = _root.firestore.batch();
        for (final d in docs.skip(i).take(500)) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }
    await _root.set({
      'categories': FieldValue.delete(),
    }, SetOptions(merge: true));
  }
}
