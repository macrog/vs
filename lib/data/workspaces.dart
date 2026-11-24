import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/team.dart';

class InvalidInvitationException implements Exception {}

class ClubWorkspace {
  const ClubWorkspace({
    required this.id,
    required this.name,
    required this.role,
  });

  final String id;
  final String name;
  final String role;

  bool get isOwner => role == 'owner';
}

class ClubInvitation {
  const ClubInvitation({
    required this.id,
    required this.clubId,
    required this.clubName,
    required this.createdAt,
  });

  final String id;
  final String clubId;
  final String clubName;
  final DateTime? createdAt;
}

class ClubMember {
  const ClubMember({
    required this.uid,
    required this.role,
    this.email,
    this.displayName,
  });

  final String uid;
  final String role;
  final String? email;
  final String? displayName;
}

/// Firebase membership, workspace, and invitation operations.
class Workspaces {
  Workspaces(this.uid) : _db = FirebaseFirestore.instance;

  final String uid;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userWorkspace(String clubId) =>
      _db.collection('users').doc(uid).collection('workspaces').doc(clubId);

  DocumentReference<Map<String, dynamic>> _member(String clubId) =>
      _db.collection('clubs').doc(clubId).collection('members').doc(uid);

  Future<String> role(String clubId) async {
    final snapshot = await _member(clubId).get();
    final role = snapshot.data()?['role'] as String?;
    if (role == null) {
      throw StateError('You are no longer a member of this club.');
    }
    return role;
  }

  Future<String?> activeWorkspaceId() async {
    final user = await _db.collection('users').doc(uid).get();
    final activeId = user.data()?['activeWorkspaceId'] as String?;
    if (activeId == null) return null;
    final membership = await _userWorkspace(activeId).get();
    return membership.exists ? activeId : null;
  }

  Future<void> setActiveWorkspace(String? clubId) =>
      _db.collection('users').doc(uid).set({
        'activeWorkspaceId': clubId ?? FieldValue.delete(),
      }, SetOptions(merge: true));

  Future<List<ClubWorkspace>> list() async {
    final result = await _db
        .collection('users')
        .doc(uid)
        .collection('workspaces')
        .get();
    return [
      for (final doc in result.docs)
        ClubWorkspace(
          id: doc.id,
          name: doc.data()['name'] as String,
          role: doc.data()['role'] as String,
        ),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<String> create(String name) async {
    final existing = await list();
    if (existing.isNotEmpty &&
        !existing.any((workspace) => workspace.isOwner)) {
      throw StateError('Only club owners can create another club.');
    }
    final club = _db.collection('clubs').doc();
    final batch = _db.batch();
    batch.set(club, {
      'name': name,
      'ownerUid': uid,
      'createdAt': FieldValue.serverTimestamp(),
      'categories': [
        for (final category in AgeCategory.defaults()) category.toJson(),
      ],
    });
    batch.set(club.collection('members').doc(uid), {
      'role': 'owner',
      'joinedAt': FieldValue.serverTimestamp(),
      'email': FirebaseAuth.instance.currentUser?.email,
      'displayName': FirebaseAuth.instance.currentUser?.displayName,
    });
    batch.set(_userWorkspace(club.id), {'name': name, 'role': 'owner'});
    await batch.commit();
    return club.id;
  }

  Future<String> createInvitation(String clubId, String clubName) async {
    final invitation = _db
        .collection('clubs')
        .doc(clubId)
        .collection('invitations')
        .doc();
    await invitation.set({
      'clubId': clubId,
      'clubName': clubName,
      'createdBy': uid,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return '$clubId:${invitation.id}';
  }

  Future<List<ClubInvitation>> pendingInvitations(String clubId) async {
    final result = await _db
        .collection('clubs')
        .doc(clubId)
        .collection('invitations')
        .where('status', isEqualTo: 'pending')
        .get();
    return [
      for (final doc in result.docs)
        ClubInvitation(
          id: doc.id,
          clubId: clubId,
          clubName: doc.data()['clubName'] as String,
          createdAt: (doc.data()['createdAt'] as Timestamp?)?.toDate(),
        ),
    ];
  }

  Future<List<ClubMember>> members(String clubId) async {
    final result = await _db
        .collection('clubs')
        .doc(clubId)
        .collection('members')
        .get();
    return [
      for (final doc in result.docs)
        ClubMember(
          uid: doc.id,
          role: doc.data()['role'] as String,
          email: doc.data()['email'] as String?,
          displayName: doc.data()['displayName'] as String?,
        ),
    ];
  }

  Future<void> revokeInvitation(String clubId, String invitationId) => _db
      .collection('clubs')
      .doc(clubId)
      .collection('invitations')
      .doc(invitationId)
      .delete();

  Future<ClubWorkspace> acceptInvitation(String code) async {
    final parts = code.trim().split(':');
    if (parts.length != 2 || parts.any((part) => part.isEmpty)) {
      throw const FormatException('Enter the club code in the format shown.');
    }
    final clubId = parts[0];
    final invitationId = parts[1];
    final club = _db.collection('clubs').doc(clubId);
    final invitation = club.collection('invitations').doc(invitationId);
    DocumentSnapshot<Map<String, dynamic>> invitationSnapshot;
    try {
      invitationSnapshot = await invitation.get();
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied' || error.code == 'not-found') {
        throw InvalidInvitationException();
      }
      rethrow;
    }
    final data = invitationSnapshot.data();
    if (data == null || data['status'] != 'pending') {
      throw InvalidInvitationException();
    }

    final member = _member(clubId);
    final clubName = data['clubName'] as String;
    final batch = _db.batch();
    batch.set(member, {
      'role': 'member',
      'joinedAt': FieldValue.serverTimestamp(),
      'invitationId': invitationId,
      'email': FirebaseAuth.instance.currentUser?.email,
      'displayName': FirebaseAuth.instance.currentUser?.displayName,
    });
    batch.set(_userWorkspace(clubId), {'name': clubName, 'role': 'member'});
    batch.set(_db.collection('users').doc(uid), {
      'activeWorkspaceId': clubId,
      'memberClubId': clubId,
    }, SetOptions(merge: true));
    batch.update(invitation, {'status': 'accepted', 'acceptedBy': uid});
    await batch.commit();
    return ClubWorkspace(id: clubId, name: clubName, role: 'member');
  }

  Future<void> removeMember(String clubId, String memberUid) async {
    final batch = _db.batch();
    batch.delete(
      _db.collection('clubs').doc(clubId).collection('members').doc(memberUid),
    );
    batch.delete(
      _db
          .collection('users')
          .doc(memberUid)
          .collection('workspaces')
          .doc(clubId),
    );
    await batch.commit();
  }

  Future<void> transferOwnership(String clubId, String newOwnerUid) async {
    if (newOwnerUid == uid) {
      throw StateError('The current owner already owns this club.');
    }
    final club = _db.collection('clubs').doc(clubId);
    final oldMember = _member(clubId);
    final newMember = club.collection('members').doc(newOwnerUid);
    final batch = _db.batch();
    batch.update(club, {'ownerUid': newOwnerUid});
    batch.update(oldMember, {'role': 'member'});
    batch.update(newMember, {'role': 'owner'});
    batch.update(_userWorkspace(clubId), {'role': 'member'});
    batch.set(_db.collection('users').doc(uid), {
      'memberClubId': clubId,
    }, SetOptions(merge: true));
    batch.set(_db.collection('users').doc(newOwnerUid), {
      'memberClubId': FieldValue.delete(),
    }, SetOptions(merge: true));
    batch.update(
      _db
          .collection('users')
          .doc(newOwnerUid)
          .collection('workspaces')
          .doc(clubId),
      {'role': 'owner'},
    );
    await batch.commit();
  }
}
