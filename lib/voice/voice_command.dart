/// Voice records everything the live-screen buttons can. Say a jersey number,
/// then what happened ("10 value 2", "9 kill"); "their …" / "… rival" for the
/// opponent; and a few plain words for the rest ("ace", "undo").
sealed class VoiceCommand {
  const VoiceCommand(this.heard);

  /// The words this command was parsed from, for feedback.
  final String heard;
}

/// "10 value 2". [player] is null when only "value" was heard; [rating] is null
/// when it was not heard or was above 3.
class ReceptionCommand extends VoiceCommand {
  const ReceptionCommand(super.heard, {required this.player, this.rating});
  final int? player;
  final int? rating;
}

/// "9 in play". [player] is null when the attacker was not heard.
class AttackAttemptCommand extends VoiceCommand {
  const AttackAttemptCommand(super.heard, {required this.player});
  final int? player;
}

/// How a rally ended. The point type also depends on who serves (ace, serve
/// error) and, for "error", on whether we are receiving.
enum VoicePoint { kill, error, block, fault, ace, serveError, blockOut }

/// "9 kill", "9 15 block", "their error", "ace". [players] are jersey numbers.
class PointCommand extends VoiceCommand {
  const PointCommand(
    super.heard,
    this.point, {
    this.players = const [],
    this.opponent = false,
  });
  final VoicePoint point;
  final List<int> players;
  final bool opponent;

  /// Our kills, errors, blocks and faults name who did it.
  bool get namesPlayers =>
      !opponent &&
      const {
        VoicePoint.kill,
        VoicePoint.error,
        VoicePoint.block,
        VoicePoint.fault,
      }.contains(point);
}

/// "change 3 for 23": #3 leaves, #23 comes in.
class SubstitutionCommand extends VoiceCommand {
  const SubstitutionCommand(super.heard, {this.playerOut, this.playerIn});
  final int? playerOut;
  final int? playerIn;
}

/// "swap 15 9": two players on court trade positions.
class SwapCommand extends VoiceCommand {
  const SwapCommand(super.heard, {this.first, this.second});
  final int? first;
  final int? second;
}

class UndoCommand extends VoiceCommand {
  const UndoCommand(super.heard);
}

/// "end set": only once the set is won.
class EndSetCommand extends VoiceCommand {
  const EndSetCommand(super.heard);
}

/// A number with nothing after it.
class UnknownCommand extends VoiceCommand {
  const UnknownCommand(super.heard);
}

enum _K {
  number,
  value,
  rating,
  inPlay,
  point,
  opponent,
  sub,
  swap,
  undo,
  endSet,
}

/// Matched before single words, longest first.
const _phrases = <(String, _K, VoicePoint?)>[
  ('still in play', _K.inPlay, null),
  ('ball in play', _K.inPlay, null),
  ('in play', _K.inPlay, null),
  ('and play', _K.inPlay, null),
  ('in place', _K.inPlay, null),
  ('no point', _K.inPlay, null),
  ('sin punto', _K.inPlay, null),
  ('en juego', _K.inPlay, null),
  ('serve error', _K.point, VoicePoint.serveError),
  ('service error', _K.point, VoicePoint.serveError),
  ('serving error', _K.point, VoicePoint.serveError),
  ('serve out', _K.point, VoicePoint.serveError),
  ('error de saque', _K.point, VoicePoint.serveError),
  ('error del saque', _K.point, VoicePoint.serveError),
  ('error saque', _K.point, VoicePoint.serveError),
  ('saque fuera', _K.point, VoicePoint.serveError),
  ('block out', _K.point, VoicePoint.blockOut),
  ('blocked out', _K.point, VoicePoint.blockOut),
  ('bloqueo fuera', _K.point, VoicePoint.blockOut),
  ('bloque fuera', _K.point, VoicePoint.blockOut),
  ('end set', _K.endSet, null),
  ('end of set', _K.endSet, null),
  ('end the set', _K.endSet, null),
  ('set over', _K.endSet, null),
  ('fin de set', _K.endSet, null),
  ('fin del set', _K.endSet, null),
  ('fin set', _K.endSet, null),
  ('terminar set', _K.endSet, null),
];

const _inPlayWords = {
  'inplay',
  'implay',
  'sigue',
  'sigues',
  'continues',
  'continua',
};

/// "value" / "valor" and what the recogniser writes instead of them.
const _valueWords = {
  'value',
  'values',
  'valued',
  'valley',
  'volume',
  'rating',
  'valor',
  'valores',
  'balor',
  'calor',
  'nota',
};

/// "10 good", "10 buena": the rating said as a word. "error" is a [VoicePoint].
const _ratingWords = <String, int>{
  'perfect': 3,
  'excellent': 3,
  'good': 2,
  'poor': 1,
  'bad': 1,
  'perfecta': 3,
  'perfecto': 3,
  'buena': 2,
  'bueno': 2,
  'mala': 1,
  'malo': 1,
};

const _pointWords = <String, VoicePoint>{
  'kill': VoicePoint.kill,
  'kills': VoicePoint.kill,
  'killed': VoicePoint.kill,
  'punto': VoicePoint.kill,
  'error': VoicePoint.error,
  'errors': VoicePoint.error,
  'fallo': VoicePoint.error,
  'block': VoicePoint.block,
  'blocks': VoicePoint.block,
  'blocked': VoicePoint.block,
  'bloqueo': VoicePoint.block,
  'bloqueos': VoicePoint.block,
  'bloque': VoicePoint.block,
  'fault': VoicePoint.fault,
  'faults': VoicePoint.fault,
  'falta': VoicePoint.fault,
  'faltas': VoicePoint.fault,
  'ace': VoicePoint.ace,
  'aces': VoicePoint.ace,
  'ase': VoicePoint.ace,
};

/// English marks the opponent before the action ("their kill"), Spanish after ("punto rival").
const _opponentBefore = {
  'their',
  'there',
  'theyre',
  'they',
  'opponent',
  'opponents',
};
const _opponentAfter = {'rival', 'rivals', 'rivales'};
const _subWords = {
  'change',
  'sub',
  'substitution',
  'substitute',
  'cambio',
  'cambia',
  'cambiar',
};
const _swapWords = {
  'swap',
  'swapped',
  'intercambio',
  'intercambia',
  'intercambiar',
};
const _undoWords = {'undo', 'deshacer', 'deshaz', 'deshace'};

/// Homophones of a small rating, only read as one right after "value".
const _ratingSoundsLike = <String, int>{
  'to': 2,
  'too': 2,
  'won': 1,
  'tree': 3,
  'free': 3,
};

const _units = <String, int>{
  'zero': 0,
  'oh': 0,
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
  'eleven': 11,
  'twelve': 12,
  'thirteen': 13,
  'fourteen': 14,
  'fifteen': 15,
  'sixteen': 16,
  'seventeen': 17,
  'eighteen': 18,
  'nineteen': 19,
  'ate': 8,
  'sex': 6,
  'fife': 5,
  'nein': 9,
  'fore': 4,
  'cero': 0,
  'uno': 1,
  'una': 1,
  'un': 1,
  'dos': 2,
  'tres': 3,
  'cuatro': 4,
  'cinco': 5,
  'seis': 6,
  'siete': 7,
  'ocho': 8,
  'nueve': 9,
  'diez': 10,
  'once': 11,
  'doce': 12,
  'trece': 13,
  'catorce': 14,
  'quince': 15,
  'dieciseis': 16,
  'diecisiete': 17,
  'dieciocho': 18,
  'diecinueve': 19,
  'veinte': 20,
  'veintiuno': 21,
  'veintiun': 21,
  'veintidos': 22,
  'veintitres': 23,
  'veinticuatro': 24,
  'veinticinco': 25,
  'veintiseis': 26,
  'veintisiete': 27,
  'veintiocho': 28,
  'veintinueve': 29,
};

const _tens = <String, int>{
  'twenty': 20,
  'thirty': 30,
  'forty': 40,
  'fifty': 50,
  'sixty': 60,
  'seventy': 70,
  'eighty': 80,
  'ninety': 90,
  'treinta': 30,
  'cuarenta': 40,
  'cincuenta': 50,
  'sesenta': 60,
  'setenta': 70,
  'ochenta': 80,
  'noventa': 90,
};

class _Token {
  const _Token(this.kind, this.word, {this.number, this.point});
  final _K kind;
  final String word;
  final int? number;
  final VoicePoint? point;
}

String _normalize(String text) {
  const accents = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };
  final lower = text.toLowerCase().split('').map((c) => accents[c] ?? c).join();
  return lower
      .replaceAllMapped(RegExp(r'(\d)([a-z])'), (m) => '${m[1]} ${m[2]}')
      .replaceAllMapped(RegExp(r'([a-z])(\d)'), (m) => '${m[1]} ${m[2]}')
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();
}

/// Numbers and the command words; anything else ("reception", "player",
/// "attack", "the", "for") is filler.
List<_Token> _tokenize(String text) {
  final words = _normalize(text).split(' ').where((w) => w.isNotEmpty).toList();
  final phrases = [..._phrases]
    ..sort((a, b) => b.$1.split(' ').length.compareTo(a.$1.split(' ').length));
  final tokens = <_Token>[];
  var i = 0;
  while (i < words.length) {
    final phrase = phrases.where((p) {
      final parts = p.$1.split(' ');
      return i + parts.length <= words.length &&
          words.sublist(i, i + parts.length).join(' ') == p.$1;
    }).firstOrNull;
    if (phrase case (final said, final kind, final point)) {
      tokens.add(_Token(kind, said, point: point));
      i += said.split(' ').length;
      continue;
    }
    final w = words[i];
    final tens = _tens[w];
    if (int.tryParse(w) case final n?) {
      tokens.add(_Token(_K.number, w, number: n));
    } else if (tens != null) {
      // "twenty one", "treinta y uno"
      final skip = i + 1 < words.length && words[i + 1] == 'y' ? 2 : 1;
      final unit = i + skip < words.length ? _units[words[i + skip]] : null;
      if (unit != null && unit < 10) {
        tokens.add(
          _Token(
            _K.number,
            '$w ${words.sublist(i + 1, i + skip + 1).join(' ')}',
            number: tens + unit,
          ),
        );
        i += skip + 1;
        continue;
      }
      tokens.add(_Token(_K.number, w, number: tens));
    } else if (_units[w] case final n?) {
      tokens.add(_Token(_K.number, w, number: n));
    } else if (_ratingSoundsLike[w] case final n?
        when tokens.lastOrNull?.kind == _K.value) {
      tokens.add(_Token(_K.number, w, number: n));
    } else if (_valueWords.contains(w)) {
      tokens.add(_Token(_K.value, w));
    } else if (_ratingWords[w] case final n?) {
      tokens.add(_Token(_K.rating, w, number: n));
    } else if (_inPlayWords.contains(w)) {
      tokens.add(_Token(_K.inPlay, w));
    } else if (_pointWords[w] case final p?) {
      tokens.add(_Token(_K.point, w, point: p));
    } else if (_opponentBefore.contains(w) || _opponentAfter.contains(w)) {
      tokens.add(_Token(_K.opponent, w));
    } else if (_subWords.contains(w)) {
      tokens.add(_Token(_K.sub, w));
    } else if (_swapWords.contains(w)) {
      tokens.add(_Token(_K.swap, w));
    } else if (_undoWords.contains(w)) {
      tokens.add(_Token(_K.undo, w));
    }
    i++;
  }
  return tokens;
}

/// Splits one utterance into commands. Player actions put the number first
/// ("10 value 2", "9 15 block"); substitutions and swaps put it after
/// ("change 3 for 23"). "10 value 2 9 in play 4 kill" gives three commands.
List<VoiceCommand> parseVoiceCommands(String text) {
  final tokens = _tokenize(text);
  final commands = <VoiceCommand>[];
  // Numbers said before the action they belong to.
  final numbers = <_Token>[];

  /// Numbers with nothing after them; [keep] stay for the next action.
  void notUnderstood([int keep = 0]) {
    while (numbers.length > keep) {
      commands.add(UnknownCommand(numbers.removeAt(0).word));
    }
  }

  /// The player of a one-player action is the last number said.
  (int?, String) player(String action) {
    notUnderstood(1);
    final t = numbers.isEmpty ? null : numbers.removeLast();
    return (t?.number, [?t?.word, action].join(' '));
  }

  for (var i = 0; i < tokens.length; i++) {
    final t = tokens[i];
    _Token? next() => i + 1 < tokens.length ? tokens[i + 1] : null;
    switch (t.kind) {
      case _K.number:
        numbers.add(t);
      case _K.opponent:
        break;
      case _K.value:
        final n = next();
        int? rating;
        var said = t.word;
        // A bigger number is the next player, not a rating: "15 value 9 in play".
        if (n != null && n.kind == _K.number && n.number! <= 3) {
          rating = n.number;
          said += ' ${n.word}';
          i++;
        } else if (n != null && n.kind == _K.rating) {
          rating = n.number;
          said += ' ${n.word}';
          i++;
        }
        final (p, heard) = player(said);
        commands.add(ReceptionCommand(heard, player: p, rating: rating));
      case _K.rating:
        final (p, heard) = player(t.word);
        commands.add(ReceptionCommand(heard, player: p, rating: t.number));
      case _K.inPlay:
        final (p, heard) = player(t.word);
        commands.add(AttackAttemptCommand(heard, player: p));
      case _K.point:
        var said = t.word;
        // "their kill" in English, "punto rival" in Spanish.
        final before = i > 0 ? tokens[i - 1] : null;
        var opponent = before != null && _opponentBefore.contains(before.word);
        if (opponent) said = '${before.word} $said';
        if (next() case final after? when _opponentAfter.contains(after.word)) {
          opponent = true;
          said += ' ${after.word}';
          i++;
        }
        final command = PointCommand(said, t.point!, opponent: opponent);
        if (!command.namesPlayers) {
          // "10 ace": the server is known anyway.
          numbers.clear();
          commands.add(command);
        } else if (command.point == VoicePoint.block) {
          final heard = [...numbers.map((n) => n.word), said].join(' ');
          final players = {for (final n in numbers) n.number!}.toList();
          numbers.clear();
          commands.add(PointCommand(heard, VoicePoint.block, players: players));
        } else {
          final (p, heard) = player(said);
          commands.add(PointCommand(heard, command.point, players: [?p]));
        }
      case _K.sub || _K.swap:
        notUnderstood();
        final said = [t.word];
        final picked = <int>[];
        while (picked.length < 2 && next()?.kind == _K.number) {
          i++;
          said.add(tokens[i].word);
          picked.add(tokens[i].number!);
        }
        // "change 3 for 23" can come out as "change 3 4 23".
        if (picked.length == 2 && picked[1] == 4 && next()?.kind == _K.number) {
          i++;
          said.add(tokens[i].word);
          picked[1] = tokens[i].number!;
        }
        final (a, b) = (picked.elementAtOrNull(0), picked.elementAtOrNull(1));
        commands.add(
          t.kind == _K.sub
              ? SubstitutionCommand(said.join(' '), playerOut: a, playerIn: b)
              : SwapCommand(said.join(' '), first: a, second: b),
        );
      case _K.undo:
        notUnderstood();
        commands.add(UndoCommand(t.word));
      case _K.endSet:
        notUnderstood();
        commands.add(EndSetCommand(t.word));
    }
  }
  notUnderstood();
  return commands;
}

/// The recogniser returns several guesses, best first; the right one is often
/// not the first in a noisy room. Picks the guess whose commands are most
/// complete and name players that are on court ([onCourt] jersey numbers).
({String heard, List<VoiceCommand> commands}) parseBestVoiceCommands(
  List<String> guesses, {
  Set<int> onCourt = const {},
}) {
  ({String heard, List<VoiceCommand> commands})? best;
  var bestScore = -1 << 30;
  for (final heard in guesses) {
    final commands = parseVoiceCommands(heard);
    var score = commands.isEmpty ? -5 : 0;
    for (final c in commands) {
      final (complete, players) = switch (c) {
        ReceptionCommand(:final player, :final rating) => (
          player != null && rating != null,
          [?player],
        ),
        AttackAttemptCommand(:final player) => (player != null, [?player]),
        PointCommand(:final players) when c.namesPlayers => (
          players.isNotEmpty,
          players,
        ),
        PointCommand() ||
        UndoCommand() ||
        EndSetCommand() => (true, const <int>[]),
        SubstitutionCommand(:final playerOut, :final playerIn) => (
          playerOut != null && playerIn != null,
          [?playerOut],
        ),
        SwapCommand(:final first, :final second) => (
          first != null && second != null,
          [?first, ?second],
        ),
        UnknownCommand() => (false, const <int>[]),
      };
      score += c is UnknownCommand
          ? -3
          : complete
          ? 3
          : 1;
      for (final p in players) {
        score += onCourt.isEmpty || onCourt.contains(p) ? 1 : -1;
      }
    }
    if (score > bestScore) {
      best = (heard: heard, commands: commands);
      bestScore = score;
    }
  }
  return best ?? (heard: '', commands: const []);
}
