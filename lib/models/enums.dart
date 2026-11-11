enum AppThemeKind { classic, soft, highContrast }

enum PlayerRole {
  setter,
  outsideHitter,
  oppositeHitter,
  middleBlocker,
  libero,
  defensiveSpecialist,
}

enum Side {
  us,
  them;

  Side get other => this == Side.us ? Side.them : Side.us;
}

/// [attack] is an attack attempt that kept the ball in play (no point).
/// [positionSwap] corrects a wrong lineup: two on-court players trade positions.
enum EventKind {
  reception,
  point,
  substitution,
  liberoSubstitution,
  attack,
  positionSwap,
  timeout,
  card,
}

enum CardType { yellow, red, expulsion, disqualification }

/// How players are attributed to a point type.
enum PlayerPick { none, single, multi, server }

enum PointType {
  // Won by my team
  attackKill(Side.us, PlayerPick.single),
  blockPoint(Side.us, PlayerPick.multi),
  serviceAce(Side.us, PlayerPick.server),
  oppAttackError(Side.us, PlayerPick.none),
  oppServiceError(Side.us, PlayerPick.none),
  oppOtherError(Side.us, PlayerPick.none),
  unknownWon(Side.us, PlayerPick.none),
  // Won by the opponent
  oppAttackKill(Side.them, PlayerPick.none),
  oppBlockPoint(Side.them, PlayerPick.none),

  /// Their attack touched our block and went out.
  blockOut(Side.them, PlayerPick.none),
  oppServiceAce(Side.them, PlayerPick.none),
  attackError(Side.them, PlayerPick.single),
  serviceError(Side.them, PlayerPick.server),
  receptionError(Side.them, PlayerPick.single),
  otherError(Side.them, PlayerPick.single),
  unknownLost(Side.them, PlayerPick.none);

  const PointType(this.winner, this.pick);

  final Side winner;
  final PlayerPick pick;

  /// Serve-related types are only possible for the team that is serving.
  bool isAvailable({required Side serving, required bool rallyInProgress}) {
    switch (this) {
      case PointType.serviceAce:
      case PointType.serviceError:
        return serving == Side.us;
      case PointType.oppServiceAce:
      case PointType.oppServiceError:
        return serving == Side.them;
      case PointType.receptionError:
        return serving == Side.them && !rallyInProgress;
      default:
        return true;
    }
  }
}
