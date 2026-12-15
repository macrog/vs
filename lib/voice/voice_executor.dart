import '../data/app_store.dart';
import '../l10n/strings.dart';
import '../models/enums.dart';
import '../models/match.dart';
import '../models/team.dart';
import '../ui/widgets/event_tile.dart';
import 'voice_command.dart';

/// The part of a half-heard command the user finishes by tapping.
sealed class VoiceFollowUp {
  const VoiceFollowUp();
}

/// Reception sheet, with the player preselected when known.
class PickReception extends VoiceFollowUp {
  const PickReception(this.playerId);
  final String? playerId;
}

/// Player picker for an attack that stayed in play.
class PickAttacker extends VoiceFollowUp {
  const PickAttacker();
}

/// Player picker for a point type that names players ([type]'s pick).
class PickPlayers extends VoiceFollowUp {
  const PickPlayers(this.type);
  final PointType type;
}

/// Substitution sheet.
class PickSubstitution extends VoiceFollowUp {
  const PickSubstitution();
}

/// What happened to one spoken command, worded for the user.
class VoiceOutcome {
  const VoiceOutcome.done(this.message) : ok = true, followUp = null;
  const VoiceOutcome.failed(this.message) : ok = false, followUp = null;

  /// Not recorded yet: [followUp] says what to ask; [message] is shown if
  /// the user dismisses it.
  const VoiceOutcome.ask(this.message, VoiceFollowUp this.followUp)
    : ok = false;

  final bool ok;
  final String message;
  final VoiceFollowUp? followUp;
}

/// Numbers the recogniser confuses: "thirteen" / "thirty", "diecisiete" / "setenta".
Set<int> _soundAlikeNumbers(int n) => {
  if (n >= 13 && n <= 19) (n - 10) * 10,
  if (n >= 30 && n <= 90 && n % 10 == 0) n ~/ 10 + 10,
};

/// Applies [command] to the live match with the same rules as the buttons.
VoiceOutcome runVoiceCommand(
  AppStore store,
  VolleyMatch m,
  VoiceCommand command,
) {
  final club = store.club;
  final st = store.stateOf(m);

  /// A misheard number still finds the player when only one sound-alike is on court.
  Player? onCourt(int? number) {
    if (number == null) return null;
    final players = [for (final id in st.rotation) ?club.playerById(id)];
    final exact = players.where((p) => p.number == number).firstOrNull;
    if (exact != null) return exact;
    final alike = _soundAlikeNumbers(number);
    final candidates = players.where((p) => alike.contains(p.number)).toList();
    return candidates.length == 1 ? candidates.single : null;
  }

  VoiceOutcome recorded() => VoiceOutcome.done(
    describeEvent(
      m.events.last,
      club,
      teamName: store.teamName(m),
      opponent: m.opponent,
    ),
  );
  VoiceOutcome ask(VoiceFollowUp f) =>
      VoiceOutcome.ask(S.voiceNotRecorded(command.heard), f);
  VoiceOutcome notUnderstood() =>
      VoiceOutcome.failed(S.voiceNotUnderstood(command.heard));

  if (!store.canRecord(m)) return VoiceOutcome.failed(S.voiceSetClosed);
  // Once the set is won only undo, swap and "end set" are left, as with the buttons.
  final rally =
      command is! UndoCommand &&
      command is! EndSetCommand &&
      command is! SwapCommand;
  if (rally && !store.canRecordRally(m))
    return VoiceOutcome.failed(S.voiceSetClosed);

  switch (command) {
    case ReceptionCommand(:final player, :final rating):
      if (!st.canRecordReception)
        return VoiceOutcome.failed(S.voiceNoReceptionNow);
      final p = onCourt(player);
      if (p == null || rating == null) return ask(PickReception(p?.id));
      store.recordReception(m, p.id, rating);
      return recorded();
    case AttackAttemptCommand(:final player):
      final p = onCourt(player);
      if (p == null) return ask(const PickAttacker());
      store.recordAttackAttempt(m, p.id);
      return recorded();
    case PointCommand(:final point, :final players, :final opponent):
      final usServe = st.serving == Side.us;
      final type = switch (point) {
        VoicePoint.kill =>
          opponent ? PointType.oppAttackKill : PointType.attackKill,
        VoicePoint.block =>
          opponent ? PointType.oppBlockPoint : PointType.blockPoint,
        VoicePoint.fault =>
          opponent ? PointType.oppOtherError : PointType.otherError,
        VoicePoint.error =>
          opponent
              ? PointType.oppAttackError
              : st.canRecordReception
              ? PointType.receptionError
              : PointType.attackError,
        VoicePoint.ace =>
          usServe ? PointType.serviceAce : PointType.oppServiceAce,
        VoicePoint.serveError =>
          usServe ? PointType.serviceError : PointType.oppServiceError,
        VoicePoint.blockOut => PointType.blockOut,
      };
      if (type == PointType.receptionError) {
        final p = onCourt(players.lastOrNull);
        if (p == null) return ask(const PickReception(null));
        store.recordReception(m, p.id, 0);
        return recorded();
      }
      final found = [for (final n in players) onCourt(n)];
      switch (type.pick) {
        case PlayerPick.none:
          store.recordPoint(m, type);
        case PlayerPick.server:
          store.recordPoint(m, type, playerIds: [st.serverId]);
        case PlayerPick.single || PlayerPick.multi:
          if (found.isEmpty ||
              found.contains(null) ||
              (type.pick == PlayerPick.single && found.length > 1)) {
            return ask(PickPlayers(type));
          }
          store.recordPoint(
            m,
            type,
            playerIds: {for (final p in found) p!.id}.toList(),
          );
      }
      return recorded();
    case SubstitutionCommand(:final playerOut, :final playerIn):
      if (!store.canSubstitute(m)) {
        return VoiceOutcome.failed(
          st.rallyInProgress ? S.subDuringRally : S.subLimitReached,
        );
      }
      final out = onCourt(playerOut);
      final into = store
          .benchFor(m)
          .where((p) => p.number == playerIn)
          .firstOrNull;
      if (out == null || into == null) return ask(const PickSubstitution());
      store.substitute(m, outId: out.id, inId: into.id);
      return recorded();
    case SwapCommand(:final first, :final second):
      final a = onCourt(first);
      final b = onCourt(second);
      if (a == null || b == null || a == b) return notUnderstood();
      store.swapPositions(m, a.id, b.id);
      return recorded();
    case UndoCommand():
      if (!store.canUndo(m)) return VoiceOutcome.failed(S.voiceNothingToUndo);
      final e = store.undo(m);
      return VoiceOutcome.done(
        e == null
            ? S.setReopened
            : S.undone(
                describeEvent(
                  e,
                  club,
                  teamName: store.teamName(m),
                  opponent: m.opponent,
                ),
              ),
      );
    case EndSetCommand():
      if (store.currentSetWinner(m) == null)
        return VoiceOutcome.failed(S.voiceSetNotWon);
      store.endSet(m);
      return VoiceOutcome.done(
        S.setOver(m.currentSet.number, st.score.us, st.score.them),
      );
    case UnknownCommand():
      return notUnderstood();
  }
}
