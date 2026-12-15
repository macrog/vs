import 'dart:ui' show PlatformDispatcher;

import '../models/enums.dart';

enum AppLanguage { en, es }

/// Device language when supported, otherwise Spanish.
AppLanguage deviceLanguage() =>
    PlatformDispatcher.instance.locale.languageCode == 'en'
    ? AppLanguage.en
    : AppLanguage.es;

/// All user-facing text, in English and Spanish. [lang] is set by the store.
class S {
  S._();

  static AppLanguage lang = AppLanguage.es;
  static bool get _es => lang == AppLanguage.es;
  static String _t(String en, String es) => _es ? es : en;

  static String get appTitle => 'Volleyball Statistics';
  static String get appShortName => 'VS';
  static String get defaultTeamName => _t('My Team', 'Mi equipo');
  static String get opponentDefault => _t('Opponent', 'Rival');
  static const dash = '–';

  // Navigation
  static String get navHome => _t('Home', 'Inicio');
  static String get navMatches => _t('Matches', 'Partidos');
  static String get navPlayers => _t('Players', 'Jugadores');
  static String get navTeams => _t('Teams', 'Equipos');
  static String get navSettings => _t('Settings', 'Ajustes');

  // Common
  static String get cancel => _t('Cancel', 'Cancelar');
  static String get save => _t('Save', 'Guardar');
  static String get delete => _t('Delete', 'Eliminar');
  static String get edit => _t('Edit', 'Editar');
  static String get clear => _t('Clear', 'Quitar');
  static String get notFound => _t('Not found', 'No encontrado');
  static String get update => _t('Update', 'Actualizar');

  // Players (bench)
  static String get addPlayer => _t('Add player', 'Añadir jugador');
  static String get editPlayer => _t('Edit player', 'Editar jugador');
  static String get playerName => _t('Name', 'Nombre');
  static String get jerseyNumber => _t('Jersey number', 'Dorsal');
  static String get birthYear => _t('Birth year', 'Año de nacimiento');
  static String get birthYearInvalid => _t(
    'Enter a valid year (e.g. 2015)',
    'Introduce un año válido (p. ej. 2015)',
  );
  static String get defaultPosition =>
      _t('Default starting position', 'Posición inicial habitual');
  static String get playerRole => _t('Player role', 'Rol del jugador');
  static String playerRoleName(PlayerRole role) => switch (role) {
    PlayerRole.setter => _t('Setter', 'Colocador/a'),
    PlayerRole.outsideHitter => _t('Outside hitter', 'Receptor/a-atacante'),
    PlayerRole.oppositeHitter => _t('Opposite hitter', 'Opuesto/a'),
    PlayerRole.middleBlocker => _t('Middle blocker', 'Central'),
    PlayerRole.libero => _t('Libero', 'Líbero'),
    PlayerRole.defensiveSpecialist => _t(
      'Defensive specialist',
      'Especialista defensivo/a',
    ),
  };
  static String playerRoleAbbreviation(PlayerRole role) => switch (role) {
    PlayerRole.setter => _t('S', 'C'),
    PlayerRole.outsideHitter => _t('OH', 'RA'),
    PlayerRole.oppositeHitter => _t('OP', 'O'),
    PlayerRole.middleBlocker => _t('MB', 'CE'),
    PlayerRole.libero => 'L',
    PlayerRole.defensiveSpecialist => _t('DS', 'ED'),
  };
  static String playerRoleDescription(PlayerRole role) => switch (role) {
    PlayerRole.setter => _t(
      'Offensive playmaker who delivers the second ball to attackers.',
      'Organiza el ataque y da el segundo toque a los atacantes.',
    ),
    PlayerRole.outsideHitter => _t(
      'Left-side attacker who also handles serve receive.',
      'Atacante por la izquierda que también recibe el saque.',
    ),
    PlayerRole.oppositeHitter => _t(
      'Right-side attacker who blocks the opponent’s outside hitter.',
      'Atacante por la derecha que bloquea al receptor-atacante rival.',
    ),
    PlayerRole.middleBlocker => _t(
      'Anchors the block at the net and runs quick attacks.',
      'Referente del bloqueo y atacante de primer tiempo.',
    ),
    PlayerRole.libero => _t(
      'Back-row defender focused on passing and digging.',
      'Defensor/a zaguero/a especializado/a en recepción y defensa.',
    ),
    PlayerRole.defensiveSpecialist => _t(
      'Back-row substitute used to strengthen passing and defense.',
      'Suplente zaguero/a para reforzar la recepción y la defensa.',
    ),
  };
  static String get none => _t('None', 'Ninguna');
  static String get nameRequired => _t('Enter a name', 'Introduce un nombre');
  static String get numberInvalid =>
      _t('Enter a jersey number', 'Introduce un dorsal');
  static String get noPlayers => _t(
    'No players yet. Add the players of your club.',
    'Aún no hay jugadores. Añade los jugadores de tu club.',
  );
  static String get searchPlayers => _t('Search players', 'Buscar jugadores');
  static String get searchPlayersHint =>
      _t('Search by name or number', 'Buscar por nombre o dorsal');
  static String get playerActions =>
      _t('Player actions', 'Acciones del jugador');
  static String activePlayersCount(int n) => _t('$n active', '$n en plantilla');
  static String allPlayersCount(int n) => _t('All ($n)', 'Todos ($n)');
  static String playersForCategoryCount(String category, int count) =>
      '$category ($count)';
  static String get noPlayersForFilter => _t(
    'No players match these filters.',
    'Ningún jugador coincide con estos filtros.',
  );
  static String get categoryValidationHint =>
      _t('Competition age categories', 'Categorías de edad de competición');
  static String get defaultPositionTag => _t('Default', 'Habitual');
  static String get archived => _t('(archived)', '(archivado)');
  static String get unknownPlayer =>
      _t('Unknown player', 'Jugador desconocido');
  static String get noCategory => _t('No category', 'Sin categoría');
  static String ageYears(int age) => _t('$age years', '$age años');
  static String removePlayerQ(String name) =>
      _t('Remove $name?', '¿Eliminar a $name?');
  static String get removePlayerUsed => _t(
    'This player appears in recorded matches, so they will be archived and their statistics kept.',
    'Este jugador aparece en partidos registrados, así que se archivará y se conservarán sus estadísticas.',
  );
  static String defaultPositionLabel(int? p) => p == null
      ? _t('No default position', 'Sin posición habitual')
      : _t('Default: ${positionName(p)}', 'Habitual: ${positionName(p)}');
  static String get updateCategories =>
      _t('Update categories', 'Actualizar categorías');
  static String get updateCategoriesQ => _t(
    'Update categories for all players?',
    '¿Actualizar la categoría de todos los jugadores?',
  );
  static String updateCategoriesBody(int year) => _t(
    'Each player\'s category will be recalculated as $year − birth year. Do this when the new season starts (usually September).',
    'La categoría de cada jugador se recalculará como $year − año de nacimiento. Hazlo al empezar la nueva temporada (normalmente en septiembre).',
  );
  static String categoriesUpdated(int n) => _t(
    'Categories updated: $n player(s) changed.',
    'Categorías actualizadas: $n jugador(es) cambiaron.',
  );
  static String categoriesYear(int year) =>
      _t('Categories assigned for $year', 'Categorías asignadas para $year');

  // Teams
  static String get newTeam => _t('New team', 'Nuevo equipo');
  static String get editTeam => _t('Edit team', 'Editar equipo');
  static String get teamName => _t('Team name', 'Nombre del equipo');
  static String get team => _t('Team', 'Equipo');
  static String get category => _t('Category', 'Categoría');
  static String get openCategory =>
      _t('No category (open)', 'Sin categoría (abierto)');
  static String get noTeams => _t(
    'No teams yet. Create a team and pick its players.',
    'Aún no hay equipos. Crea un equipo y elige sus jugadores.',
  );
  static String get teamsSubtitle =>
      _t('Manage your teams and rosters', 'Gestiona tus equipos y plantillas');
  static String teamCount(int n) => _t('$n teams', '$n equipos');
  static String teamPlayersCount(int n) => _t('$n players', '$n jugadores');
  static String get teamPlayers =>
      _t('Players in this team', 'Jugadores del equipo');
  static String get teamPlayersHint => _t(
    'Players can play in their own category or an older one, never a younger one.',
    'Un jugador puede jugar en su categoría o en una superior, nunca en una inferior.',
  );
  static String tooOldFor(String playerCategory) => _t(
    '$playerCategory – cannot play in a younger category',
    '$playerCategory – no puede jugar en una categoría inferior',
  );
  static String get noLongerEligible => _t(
    'No longer eligible for this category – will not be offered for matches',
    'Ya no es elegible para esta categoría – no aparecerá en los partidos',
  );
  static String deleteTeamQ(String name) =>
      _t('Delete team $name?', '¿Eliminar el equipo $name?');
  static String get teamHasMatches => _t(
    'This team has recorded matches and cannot be deleted.',
    'Este equipo tiene partidos registrados y no se puede eliminar.',
  );
  static String get needTeam => _t(
    'Create a team first in the Teams tab.',
    'Primero crea un equipo en la pestaña Equipos.',
  );
  static String needPlayers(int have, [int need = 6]) => _t(
    'This team needs at least $need eligible players for this match (it has $have).',
    'Este equipo necesita al menos $need jugadores elegibles para este partido (tiene $have).',
  );

  // Settings
  static String get language => _t('Language', 'Idioma');
  static String get deviceLanguageLabel =>
      _t('Device language', 'Idioma del dispositivo');
  static String languageName(AppLanguage l) => switch (l) {
    AppLanguage.en => 'English',
    AppLanguage.es => 'Español',
  };
  static String get theme => _t('Theme', 'Tema');
  static String themeName(AppThemeKind t) => switch (t) {
    AppThemeKind.light => _t('Light', 'Claro'),
    AppThemeKind.dark => _t('Dark', 'Oscuro'),
  };
  static String get categories => _t('Age categories', 'Categorías por edad');
  static String get guide => _t('Quick guide', 'Guía de uso');
  static String get guideSubtitle => _t(
    'Learn how to set up a team and record a match.',
    'Aprende a configurar un equipo y registrar un partido.',
  );
  static String get guideBasics => _t('BASICS', 'BÁSICOS');
  static String get guideRecordStats =>
      _t('RECORD STATS', 'REGISTRAR ESTADÍSTICAS');
  static String get guideMoreActions =>
      _t('MORE MATCH ACTIONS', 'MÁS ACCIONES DEL PARTIDO');
  static String get guideStatsSummary =>
      _t('PLAYER STATS SUMMARY', 'RESUMEN DE ESTADÍSTICAS');
  static String get guideStatsReference => _t(
    'Player table: every column',
    'Tabla de jugadores: todas las columnas',
  );
  static String guidePageTitle(int page) => switch (page) {
    0 => _t('Create a player', 'Crea un jugador'),
    1 => _t('Create a team', 'Crea un equipo'),
    2 => _t('Start a live match', 'Inicia un partido en directo'),
    3 => _t('Record a serve reception', 'Registra una recepción'),
    4 => _t('Attack, ball in play', 'Ataque: balón en juego'),
    5 => _t('Record a point for your team', 'Registra un punto para tu equipo'),
    6 => _t(
      'Record a point for the opponent',
      'Registra un punto para el rival',
    ),
    7 => _t('Substitutions and timeouts', 'Cambios y tiempos muertos'),
    8 => _t('End a set or match', 'Termina un set o el partido'),
    9 => _t(
      'Understand the player statistics',
      'Entiende las estadísticas de los jugadores',
    ),
    _ => throw RangeError.range(page, 0, 9, 'page'),
  };
  static String guidePageBody(int page) => switch (page) {
    0 => _t(
      'Open Players and tap Add player. Enter a name and jersey number. Birth year, usual starting position and role are optional. Tap Save.',
      'Abre Jugadores y pulsa Añadir jugador. Introduce el nombre y el dorsal. El año de nacimiento, la posición habitual y el rol son opcionales. Pulsa Guardar.',
    ),
    1 => _t(
      'Open Teams and tap New team. Enter a name and category, then select the players to add to its roster. For a standard six-player match, include at least six eligible players.',
      'Abre Equipos y pulsa Nuevo equipo. Introduce el nombre y la categoría; después, marca los jugadores que formarán parte de la plantilla. Para jugar seis contra seis, incluye al menos seis jugadores elegibles.',
    ),
    2 => _t(
      'From Home, tap New match. Choose your team, enter the opponent, set the match rules and assign players to the starting positions. Choose who serves first, then tap Start match. Usual positions can prefill the rotation.',
      'En Inicio, pulsa Nuevo partido. Elige tu equipo, escribe el nombre del rival, configura las reglas y asigna los jugadores a las posiciones iniciales. Elige quién saca primero y pulsa Empezar partido. Las posiciones habituales pueden completar la rotación automáticamente.',
    ),
    3 => _t(
      'When the opponent serves, tap the player who receives the ball on court (or tap Record reception and select the player). Choose 3 for a perfect pass to the setter, leaving every attack option available. This records the reception; the rally is still live.',
      'Cuando el rival saca, toca en la pista al jugador que recibe el balón (o pulsa Anotar recepción y selecciónalo). Elige 3 para un pase perfecto al colocador, que mantiene todas las opciones de ataque. Así registras la recepción; la jugada sigue en curso.',
    ),
    4 => _t(
      'Tap the on-court player who attacked, then choose Attack — ball in play. This records an attack attempt without awarding a point because the rally continues.',
      'Toca al jugador en pista que atacó y elige Ataque — balón en juego. Se registra el intento de ataque, pero no se suma ningún punto porque la jugada continúa.',
    ),
    5 => _t(
      'After your team wins the rally, choose under Our point: attack point, block point, ace, or an opponent service, attack or other error. Choose the player or blockers when asked; an ace is attributed to the current server.',
      'Cuando tu equipo gana la jugada, elige en Punto nuestro: punto de ataque, bloqueo, ace o un error de saque, ataque u otro error del rival. Si se solicita, selecciona al atacante o a los bloqueadores; el ace se atribuye al jugador que saca.',
    ),
    6 => _t(
      'After the opponent wins the rally, choose under Their point: opponent attack, block or ace; your service error; block out; or another error. Select a player when asked. For a reception error, record a reception with rating 0.',
      'Cuando el rival gana la jugada, elige en Punto rival: ataque, bloqueo o ace del rival; error de saque propio; bloqueo fuera; u otro error. Selecciona un jugador si se solicita. Para un error de recepción, registra la recepción con valoración 0.',
    ),
    7 => _t(
      'Use Substitution or Libero exchange between rallies. The two Timeout buttons record each team’s timeouts; Cards opens the card options. Undo in the top bar reverses the last action. Long-press a player on court to correct two players’ positions.',
      'Usa Cambio o Cambio de líbero entre jugadas. Los dos botones Tiempo muerto registran los de cada equipo; Tarjetas abre las opciones de amonestación. Deshacer, en la barra superior, revierte la última acción. Mantén pulsado a un jugador en pista para corregir las posiciones de dos jugadores.',
    ),
    8 => _t(
      'Open the menu (⋮) and choose End set after the set is won. You can set up the next rotation or finish the match. The same menu opens the event history and match statistics.',
      'Abre el menú (⋮) y elige Terminar set cuando se haya ganado. Puedes preparar la siguiente rotación o terminar el partido. En ese menú también encontrarás el historial de acciones y las estadísticas.',
    ),
    9 => _t(
      'Individual statistics are recorded only for your team; opponent players are not tracked individually. For accurate rates and totals, record every rally from the serve or reception through its final point. Log every attack, including “ball in play”: it counts as an attack but not a kill, so leaving it out can inflate attack percentage and ACS. After each rally, choose Our point or Their point to record the winner; rally totals are used for team totals and player involvement.',
      'Las estadísticas individuales solo se registran para tu equipo; no se hace seguimiento individual de los jugadores rivales. Para obtener porcentajes y totales fiables, registra cada jugada desde el saque o la recepción hasta el punto final. Anota todos los ataques, incluido «balón en juego»: cuenta como ataque, pero no como punto, y omitirlo puede inflar el porcentaje de ataque y el ACS. Tras cada jugada, elige Punto nuestro o Punto rival para registrar quién la gana; el total se usa para las estadísticas del equipo y la participación de cada jugador.',
    ),
    _ => throw RangeError.range(page, 0, 9, 'page'),
  };
  static String get guideTapImage =>
      _t('Tap the image to enlarge', 'Toca la imagen para ampliarla');
  static String guidePageCount(int current, int total) =>
      _t('$current of $total', '$current de $total');
  static String get guidePrevious => _t('Previous', 'Anterior');
  static String get guideNext => _t('Next', 'Siguiente');
  static String get guideDone => _t('Done', 'Listo');
  static String get guideClose => _t('Close', 'Cerrar');
  static String get categoriesHint => _t(
    'Age = season year − birth year. Players can play in their own category or older, never younger.',
    'Edad = año de la temporada − año de nacimiento. Se puede jugar en la propia categoría o superior, nunca inferior.',
  );
  static String get addCategory => _t('Add category', 'Añadir categoría');
  static String get editCategory => _t('Edit category', 'Editar categoría');
  static String get categoryName => _t('Name', 'Nombre');
  static String get minAge => _t('Minimum age', 'Edad mínima');
  static String get maxAge =>
      _t('Maximum age (empty = no limit)', 'Edad máxima (vacío = sin límite)');
  static String get ageInvalid =>
      _t('Enter a valid age', 'Introduce una edad válida');
  static String get ageRangeInvalid => _t(
    'Maximum age must be at least the minimum age',
    'La edad máxima debe ser mayor o igual que la mínima',
  );
  static String deleteCategoryQ(String name) =>
      _t('Delete category $name?', '¿Eliminar la categoría $name?');
  static String get deleteCategoryBody => _t(
    'Players and teams in this category will have no category.',
    'Los jugadores y equipos de esta categoría quedarán sin categoría.',
  );
  static String yearsRange(String label) => _t('$label years', '$label años');

  // Account
  static String get continueWithGoogle =>
      _t('Continue with Google', 'Continuar con Google');
  static String get signInHint => _t(
    'Sign in to keep your players, teams and matches in your account. Recording still works without a connection.',
    'Inicia sesión para guardar tus jugadores, equipos y partidos en tu cuenta. Puedes seguir registrando sin conexión.',
  );
  static String get signInFailed => _t(
    'Couldn\'t sign in. Check your connection and try again.',
    'No se ha podido iniciar sesión. Comprueba la conexión e inténtalo de nuevo.',
  );
  static String get loadFailed => _t(
    'Couldn\'t load your data. Check your connection and sign in again.',
    'No se han podido cargar tus datos. Comprueba la conexión y vuelve a iniciar sesión.',
  );
  static String get account => _t('Account', 'Cuenta');
  static String get accountHint => _t(
    'Your data is saved to this account and syncs whenever there is a connection.',
    'Tus datos se guardan en esta cuenta y se sincronizan cuando hay conexión.',
  );
  static String get workspaces => _t('Workspaces', 'Espacios de trabajo');
  static String get personalWorkspace => _t('Personal', 'Personal');
  static String get personalWorkspaceHint => _t(
    'Only you can access this data.',
    'Solo tú puedes acceder a estos datos.',
  );
  static String workspaceRole(String role) =>
      role == 'owner' ? _t('Owner', 'Propietario') : _t('Member', 'Miembro');
  static String get createWorkspace => _t('Create a club', 'Crear un club');
  static String get joinWorkspace =>
      _t('Join a club with a code', 'Unirse a un club con un código');
  static String get workspaceName => _t('Club name', 'Nombre del club');
  static String get workspaceNameRequired =>
      _t('Enter a club name.', 'Introduce el nombre del club.');
  static String workspaceMoveDataTitle(String name) => _t(
    'Use your personal data in $name?',
    '¿Usar tus datos personales en $name?',
  );
  static String get workspaceMoveDataHint => _t(
    'Move your current players, teams, categories and matches into the club so everyone shares the same records. Your personal workspace will then be empty.',
    'Mueve tus jugadores, equipos, categorías y partidos actuales al club para que todos compartan los mismos datos. Tu espacio personal quedará vacío.',
  );
  static String get workspaceMoveData => _t('Move my data', 'Mover mis datos');
  static String get workspaceStartEmpty => _t('Start empty', 'Empezar vacío');
  static String get workspaceInvitation =>
      _t('Club invitation code', 'Código de invitación al club');
  static String get workspaceInvitationHint => _t(
    'Ask the club owner to share an invitation code with you.',
    'Pide al propietario del club que te comparta un código de invitación.',
  );
  static String get workspaceInvite =>
      _t('Invite a member', 'Invitar a un miembro');
  static String get workspaceInviteCreated =>
      _t('Invitation code created', 'Código de invitación creado');
  static String workspaceInviteShare(String name, String code) => _t(
    '$code\n\nOne-time invitation code for the club "$name" in Volleyball Statistics.\nInstall the app from Google Play:\nhttps://play.google.com/store/apps/details?id=com.volleystats.volleyball_stats\nAfter installing, open Settings > Workspaces > Join a club with a code and paste the first line.',
    '$code\n\nCódigo de invitación de un solo uso para el club "$name" en Volleyball Statistics.\nInstala la aplicación desde Google Play:\nhttps://play.google.com/store/apps/details?id=com.volleystats.volleyball_stats\nDespués de instalarla, abre Ajustes > Espacios de trabajo > Unirse a un club con un código y pega la primera línea.',
  );
  static String get workspaceShare => _t('Share code', 'Compartir código');
  static String get workspaceCopy => _t('Copy code', 'Copiar código');
  static String get workspaceCopied =>
      _t('Invitation code copied.', 'Código de invitación copiado.');
  static String get workspaceMembers => _t('Members', 'Miembros');
  static String get workspaceCollaborationHint => _t(
    'Shared changes sync automatically. Have one person record a live match at a time to avoid conflicting edits.',
    'Los cambios compartidos se sincronizan automáticamente. Una sola persona debe registrar cada partido en directo para evitar conflictos.',
  );
  static String get workspacePendingInvites =>
      _t('Pending invitations', 'Invitaciones pendientes');
  static String get workspaceRevokeInvite =>
      _t('Revoke invitation', 'Revocar invitación');
  static String workspaceRemoveMemberQ(String member) =>
      _t('Remove $member from this club?', '¿Eliminar a $member de este club?');
  static String get workspaceRemoveMember =>
      _t('Remove member', 'Eliminar miembro');
  static String get workspaceTransferOwnership =>
      _t('Transfer ownership', 'Transferir propiedad');
  static String workspaceTransferOwnershipQ(String member) => _t(
    'Make $member the club owner?',
    '¿Hacer que $member sea el propietario del club?',
  );
  static String get workspaceTransferOwnershipBody => _t(
    'You will become a regular member. The new owner will manage invitations and membership.',
    'Pasarás a ser un miembro. El nuevo propietario gestionará las invitaciones y los miembros.',
  );
  static String get workspaceLeave => _t('Leave club', 'Salir del club');
  static String get workspaceLeaveQ =>
      _t('Leave this club?', '¿Salir de este club?');
  static String get workspaceLeaveBody => _t(
    'You will lose access to its shared players, teams and matches.',
    'Perderás el acceso a sus jugadores, equipos y partidos compartidos.',
  );
  static String get workspaceOperationFailed => _t(
    'Could not complete the workspace action. Check your connection and try again.',
    'No se pudo completar la acción. Comprueba la conexión e inténtalo de nuevo.',
  );
  static String get workspaceCodeInvalid => _t(
    'The invitation code is invalid or has already been used.',
    'El código de invitación no es válido o ya se ha usado.',
  );
  static String get workspaceOwnerDeleteBlocked => _t(
    'Transfer ownership of your club before deleting this account.',
    'Transfiere la propiedad de tu club antes de borrar esta cuenta.',
  );
  static String get signOut => _t('Sign out', 'Cerrar sesión');
  static String get signOutQ => _t('Sign out?', '¿Cerrar sesión?');
  static String get signOutBody => _t(
    'Your data stays in your account. Sign in again to see it.',
    'Tus datos se quedan en tu cuenta. Inicia sesión de nuevo para verlos.',
  );
  static String get signOutPending => _t(
    'Some changes haven\'t been uploaded yet. Connect to the internet and try again.',
    'Algunos cambios aún no se han subido. Conéctate a internet e inténtalo de nuevo.',
  );
  static String get deleteAccount => _t('Delete account', 'Eliminar cuenta');
  static String get deleteAccountQ =>
      _t('Delete your account?', '¿Eliminar tu cuenta?');
  static String get deleteAccountBody => _t(
    'Your personal players, teams, matches and settings will be deleted. Your shared club data stays with the club. You\'ll be asked to confirm your account first.',
    'Se eliminarán tus jugadores, equipos, partidos y ajustes personales. Los datos compartidos del club se conservarán. Antes tendrás que confirmar tu cuenta.',
  );
  static String get deleteAccountFailed => _t(
    'Couldn\'t delete the account. Check your connection and try again.',
    'No se ha podido eliminar la cuenta. Comprueba la conexión e inténtalo de nuevo.',
  );

  // Email sign-in
  static String get or => _t('or', 'o');
  static String get email => _t('Email', 'Correo electrónico');
  static String get password => _t('Password', 'Contraseña');
  static String get showPassword => _t('Show password', 'Mostrar contraseña');
  static String get hidePassword => _t('Hide password', 'Ocultar contraseña');
  static String get signIn => _t('Sign in', 'Iniciar sesión');
  static String get createAccount => _t('Create account', 'Crear cuenta');
  static String get forgotPassword =>
      _t('Forgot password?', '¿Has olvidado la contraseña?');
  static String get emailInvalid =>
      _t('Enter a valid email', 'Introduce un correo válido');
  static String get passwordRequired =>
      _t('Enter your password', 'Introduce tu contraseña');
  static String get wrongCredentials =>
      _t('Wrong email or password.', 'Correo o contraseña incorrectos.');
  static String get wrongPassword =>
      _t('Wrong password.', 'Contraseña incorrecta.');
  static String get emailInUse => _t(
    'This email already has an account. Sign in, or use Continue with Google.',
    'Este correo ya tiene una cuenta. Inicia sesión o usa Continuar con Google.',
  );
  static String get weakPassword => _t(
    'Choose a longer password (at least 6 characters).',
    'Elige una contraseña más larga (al menos 6 caracteres).',
  );
  static String get tooManyRequests => _t(
    'Too many attempts. Wait a few minutes and try again.',
    'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.',
  );
  static String get noConnection => _t(
    'No connection. Check the internet and try again.',
    'Sin conexión. Comprueba internet e inténtalo de nuevo.',
  );
  static String resetSent(String email) => _t(
    'If an account exists for $email, we\'ve sent a link to set a new password. Check your spam folder too.',
    'Si existe una cuenta para $email, te hemos enviado un enlace para elegir una nueva contraseña. Revisa también la carpeta de spam.',
  );
  static String get sendFailed => _t(
    'Couldn\'t send the email. Check your connection and try again.',
    'No se ha podido enviar el correo. Comprueba la conexión e inténtalo de nuevo.',
  );
  static String signedInWith({required bool google}) => google
      ? _t('Signed in with Google.', 'Sesión iniciada con Google.')
      : _t('Signed in with email.', 'Sesión iniciada con correo.');
  static String get confirmEmail =>
      _t('Confirm your email', 'Confirma tu correo');
  static String confirmEmailHint(String email) => _t(
    'We sent a link to $email. Check your spam folder too.',
    'Hemos enviado un enlace a $email. Revisa también la carpeta de spam.',
  );
  static String get resend => _t('Resend', 'Reenviar');
  static String get verificationSent =>
      _t('Confirmation email sent.', 'Correo de confirmación enviado.');
  static String get changePassword =>
      _t('Change password', 'Cambiar contraseña');
  static String get changePasswordHint => _t(
    'We\'ll email you a link to choose a new one.',
    'Te enviaremos un enlace para elegir una nueva.',
  );

  // Positions
  static String positionShort(int p) => 'P$p';

  /// Standard names for 6-a-side; other formats are labelled by row.
  static String positionName(int p, [int courtSize = 6]) {
    if (courtSize != 6) {
      final front = p >= 2 && p <= courtSize ~/ 2 + 1;
      return 'P$p ${front ? _t('Front', 'Delantero') : _t('Back', 'Zaguero')}';
    }
    return switch (p) {
      1 => _t('P1 Right back', 'P1 Zaguero derecho'),
      2 => _t('P2 Right front', 'P2 Delantero derecho'),
      3 => _t('P3 Middle front', 'P3 Delantero centro'),
      4 => _t('P4 Left front', 'P4 Delantero izquierdo'),
      5 => _t('P5 Left back', 'P5 Zaguero izquierdo'),
      _ => _t('P6 Middle back', 'P6 Zaguero centro'),
    };
  }

  // Match / set setup
  static String get newMatch => _t('New match', 'Nuevo partido');
  static String get opponentName => _t('Opponent name', 'Nombre del rival');
  static String get changeVenue =>
      _t('Change home/away', 'Cambiar local/visitante');
  static String get home => _t('Home', 'Local');
  static String get away => _t('Away', 'Visitante');
  static String bestOf(int setsToWin) =>
      _t('Best of ${setsToWin * 2 - 1}', 'Al mejor de ${setsToWin * 2 - 1}');
  static String get startingRotation =>
      _t('Starting rotation', 'Rotación inicial');
  static String get tapToAssign => _t(
    'Tap a position to assign a player.',
    'Toca una posición para asignar un jugador.',
  );
  static String get emptySlot => _t('Tap to assign', 'Toca para asignar');
  static String assignTo(String position) =>
      _t('Assign to $position', 'Asignar a $position');
  static String currentlyAt(String position) =>
      _t('Currently at $position', 'Ahora en $position');
  static String get rotate => _t('Rotate', 'Rotar');
  static String get firstServe => _t('First serve', 'Primer saque');
  static String get firstServingPosition =>
      _t('First serving position', 'Posición del primer saque');
  static String get startMatch => _t('Start match', 'Empezar partido');
  static String get startSet => _t('Start set', 'Empezar set');
  static String setSetupTitle(int n, int points) =>
      _t('Set $n (to $points points)', 'Set $n (a $points puntos)');
  static String get lineupIncomplete => _t(
    'Assign a player to every position.',
    'Asigna un jugador a cada posición.',
  );

  // Match rules
  static String get matchRules => _t('Match rules', 'Reglas del partido');
  static String get setsToWin => _t('Sets to win', 'Sets para ganar');
  static String get playersOnCourt =>
      _t('Players on court', 'Jugadores en pista');
  static String get pointsPerSet => _t('Points per set', 'Puntos por set');
  static String get pointsLastSet =>
      _t('Points in deciding set', 'Puntos en el set decisivo');
  static String get maxSubs => _t('Substitutions per set', 'Cambios por set');
  static String get noLimit => _t('No limit', 'Sin límite');
  static String get winByTwo => _t(
    'Every set needs a two-point lead to be won.',
    'Para ganar un set hace falta una ventaja de dos puntos.',
  );
  static String rulesSummary(
    int setsToWin,
    int players,
    int points,
    int lastPoints,
    int subs,
  ) => [
    bestOf(setsToWin),
    _t('$players players', '$players jugadores'),
    setsToWin > 1
        ? _t(
            '$points pts ($lastPoints in deciding set)',
            '$points pts ($lastPoints en el decisivo)',
          )
        : '$points pts',
    subs == 0
        ? _t('unlimited subs', 'cambios ilimitados')
        : _t('$subs subs/set', '$subs cambios/set'),
  ].join(' · ');

  // Substitutions
  static String get substitution => _t('Substitution', 'Cambio');
  static String get liberoExchange => _t('Libero exchange', 'Cambio de líbero');
  static String liberoExchangeEvent(String playerIn, String playerOut) => _t(
    'Libero exchange: $playerIn for $playerOut',
    'Cambio de líbero: entra $playerIn por $playerOut',
  );
  static String get noLiberoExchange => _t(
    'No eligible libero exchanges are available.',
    'No hay cambios de líbero disponibles.',
  );
  static String get liberoMustLeaveFrontRow => _t(
    'Exchange the libero out before continuing; liberos cannot play front row.',
    'Sustituye al líbero antes de continuar; no puede jugar en primera línea.',
  );
  static String subCount(int n, int max) => max == 0 ? '$n' : '$n/$max';
  static String get playerOut => _t('Player going out', 'Jugador que sale');
  static String get playerIn => _t('Player coming in', 'Jugador que entra');
  static String get noBench => _t(
    'No eligible players on the bench. Add players to the team in Teams.',
    'No hay jugadores elegibles en el banquillo. Añádelos al equipo en Equipos.',
  );
  static String get subLimitReached => _t(
    'Substitution limit reached for this set.',
    'Se ha alcanzado el límite de cambios de este set.',
  );
  static String get subDuringRally => _t(
    'Finish the rally before substituting.',
    'Termina la jugada antes de hacer un cambio.',
  );
  static String substitutionEvent(String playerIn, String playerOut) => _t(
    'Substitution: $playerIn in for $playerOut',
    'Cambio: entra $playerIn por $playerOut',
  );

  // Decided set
  static String setDecided(String team, int n, int us, int them) => _t(
    '$team won set $n ($us–$them)',
    '$team ha ganado el set $n ($us–$them)',
  );
  static String get setDecidedHint => _t(
    'Scoring is locked. End the set, or undo if the last point was a mistake.',
    'El marcador está bloqueado. Termina el set o deshaz si el último punto fue un error.',
  );

  // Live match
  static String setN(int n) => 'Set $n';
  static String rotationN(int n) => _t('Rotation $n', 'Rotación $n');
  static String get sets => 'Sets';
  static String get ourPoint => _t('Our point', 'Punto nuestro');
  static String get theirPoint => _t('Their point', 'Punto rival');
  static String get timeout => _t('Timeout', 'Tiempo muerto');
  static String timeoutWithRemaining(int remaining) =>
      _t('Timeout ($remaining)', 'Tiempo muerto ($remaining)');
  static String get cards => _t('Cards', 'Tarjetas');
  static String get yellowCard => _t('Yellow card', 'Tarjeta amarilla');
  static String get redCard => _t('Red card', 'Tarjeta roja');
  static String get expulsion => _t('Expulsion', 'Expulsión');
  static String get disqualification =>
      _t('Disqualification', 'Descalificación');
  static String get cardTeamWarning =>
      _t('Team warning; no point', 'Aviso al equipo; sin punto');
  static String get cardPointPenalty =>
      _t('Point to opponent; opponent serves', 'Punto y saque para el rival');
  static String get excludedRestOfSet =>
      _t('Excluded for the rest of this set', 'Excluido el resto del set');
  static String get excludedRestOfMatch =>
      _t('Excluded for the rest of the match', 'Excluido el resto del partido');
  static String get expulsionCardDetail =>
      _t('Yellow and red held separately', 'Amarilla y roja por separado');
  static String get disqualificationCardDetail =>
      _t('Yellow and red held together', 'Amarilla y roja juntas');
  static String cardFor(String card, String target) =>
      _t('$card · $target', '$card · $target');
  static String get ourPlayer => _t('Our player', 'Jugador de nuestro equipo');
  static String get opponentPlayer => _t('Opponent player', 'Jugador rival');
  static String get chooseReplacement =>
      _t('Choose a replacement', 'Elige un reemplazo');
  static String cardEvent(String card, String target) =>
      _t('$card: $target', '$card: $target');
  static String get cardMarkers => _t('Cards', 'Tarjetas');
  static String recordTimeoutFor(String team) =>
      _t('Record timeout for $team', 'Registrar tiempo muerto para $team');
  static String timeoutFor(String team) =>
      _t('$team timeout', 'Tiempo muerto: $team');
  static String get timeouts => _t('T/O', 'T/M');
  static String get recordReception =>
      _t('Record reception', 'Registrar recepción');
  static String get receptionHint => _t(
    'Opponent serving: tap a player on the court to rate the reception. Long-press a player to swap positions.',
    'Saca el rival: toca un jugador en la pista para valorar la recepción. Mantén pulsado para intercambiar posiciones.',
  );
  static String get tapPlayerHint => _t(
    'Tap a player on the court to record an attack or a block. Long-press to swap positions.',
    'Toca un jugador en la pista para registrar un ataque o un bloqueo. Mantén pulsado para intercambiar posiciones.',
  );
  static String get swapTitle =>
      _t('Swap positions', 'Intercambiar posiciones');
  static String swapWith(String player, String position) => _t(
    'Swap $player ($position) with:',
    'Intercambiar a $player ($position) con:',
  );
  static String get swapHint => _t(
    'Fixes a wrong lineup from now on. Points already recorded keep their positions.',
    'Corrige una alineación errónea desde ahora. Los puntos ya registrados mantienen sus posiciones.',
  );
  static String positionSwapEvent(String a, String b) =>
      _t('Position swap: $a ↔ $b', 'Intercambio de posición: $a ↔ $b');
  static String get undo => _t('Undo', 'Deshacer');
  static String get setReopened => _t('Set reopened', 'Set reabierto');
  static String undone(String what) => _t('Undone: $what', 'Deshecho: $what');
  static String get endSet => _t('End set', 'Terminar set');
  static String get finishMatch => _t('Finish match', 'Terminar partido');
  static String get eventHistory =>
      _t('Event history', 'Historial de acciones');
  static String get noEvents => _t('No events yet.', 'Aún no hay acciones.');
  static String get allPlayers => _t('All players', 'Todos los jugadores');
  static String get noPlayerEvents =>
      _t('No events for this player.', 'No hay acciones de este jugador.');
  static String endSetQ(int n, int us, int them) =>
      _t('End set $n at $us–$them?', '¿Terminar el set $n con $us–$them?');
  static String get endSetNoWinner => _t(
    'Warning: neither team has reached the target score with a two-point lead.',
    'Atención: ningún equipo ha llegado a la puntuación objetivo con dos puntos de ventaja.',
  );
  static String setOver(int n, int us, int them) =>
      _t('Set $n finished $us–$them.', 'Set $n terminado $us–$them.');
  static String viewSetStats(int n) =>
      _t('Set $n statistics', 'Estadísticas del set $n');
  static String get statistics => _t('Statistics', 'Estadísticas');
  static String get wholeMatch => _t('Whole match', 'Partido completo');
  static String get bySet => _t('By set', 'Por set');
  static String get pointHistory =>
      _t('Point history', 'Evolución del marcador');
  static String longestRuns(String us, int usRun, String them, int themRun) =>
      _t(
        'Longest run: $us $usRun · $them $themRun',
        'Racha más larga: $us $usRun · $them $themRun',
      );
  static String get rotations => _t('Rotations', 'Rotaciones');
  static String get matchInsights =>
      _t('Match insights', 'Análisis del partido');
  static String get sideOutRate =>
      _t('Side-out rate · receiving serve', 'Eficacia al recibir el saque');
  static String get breakPointRate =>
      _t('Break-point rate · serving', 'Eficacia con saque propio');
  static String get receptionToPoint =>
      _t('Rally wins by reception rating', 'Puntos ganados según recepción');
  static String get rotationHeatmap =>
      _t('Rotation heatmap', 'Mapa de rotaciones');
  static String get colWonLost => _t('Won · lost', 'Gan. · perd.');
  static String get winRate => _t('Win rate', '% ganados');
  static String ralliesWonOf(int won, int total) =>
      _t('$won of $total rallies won', '$won de $total jugadas ganadas');
  static String get bestRotation => _t('Best rotation', 'Mejor rotación');
  static String get worstRotation => _t('Worst rotation', 'Peor rotación');
  static String atP1(String player) => _t('$player at P1', '$player en P1');
  static String wonLost(int won, int lost) =>
      _t('Won $won · lost $lost', 'Ganados $won · perdidos $lost');
  static String get colRot => 'Rot';
  static String get colP1 => 'P1';
  static String get colWon => _t('Won', 'Gan.');
  static String get colLost => _t('Lost', 'Perd.');
  static String get colDiff => '+/–';
  static String get colSet => 'Set';
  static String get colScore => _t('Score', 'Marcador');
  static String get colTime => _t('Time', 'Tiempo');
  static String get setDuration => _t('Set duration', 'Duración del set');
  static String get substitutions => _t('Substitutions', 'Cambios');
  static String setUpNextSet(int n) => _t('Set up set $n', 'Preparar set $n');
  static String get undoReopensSet => _t(
    'Ended the set by mistake? Undo reopens it.',
    '¿Terminaste el set por error? Deshacer lo reabre.',
  );
  static String get finishMatchQ =>
      _t('Finish match?', '¿Terminar el partido?');
  static String get finishMatchBody => _t(
    'The match becomes read-only. You can review it any time under Matches.',
    'El partido pasará a ser de solo lectura. Puedes revisarlo cuando quieras en Partidos.',
  );
  static String matchWonBy(String team) =>
      _t('$team won the match.', '$team ha ganado el partido.');
  static String get selectPlayer =>
      _t('Select the player (optional)', 'Elige el jugador (opcional)');
  static String get selectPlayers => _t(
    'Select the blocker(s) (optional)',
    'Elige el/los bloqueador(es) (opcional)',
  );
  static String get noPlayer => _t('No player', 'Sin jugador');
  static String get whoReceived =>
      _t('Who received the serve?', '¿Quién recibió el saque?');
  static String get reception => _t('Reception', 'Recepción');
  static String get attack => _t('Attack', 'Ataque');
  static String get block => _t('Block', 'Bloqueo');
  static String get attackAttempt =>
      _t('Attack – ball in play', 'Ataque – balón en juego');
  static String get attackAttemptHint =>
      _t('No point, rally continues', 'Sin punto, la jugada sigue');
  static String get killHint => _t('Point for us', 'Punto para nosotros');
  static String get attackErrorHint => _t(
    'Out / blocked – point for the opponent',
    'Fuera / bloqueado – punto para el rival',
  );
  static String get blockHint =>
      _t('Block point for us', 'Punto de bloqueo para nosotros');

  // Reception ratings
  static String ratingTitle(int r) => switch (r) {
    3 => _t('Perfect', 'Perfecta'),
    2 => _t('Good', 'Buena'),
    1 => _t('Poor but playable', 'Mala pero jugable'),
    _ => _t('Error', 'Error'),
  };
  static String ratingDescription(int r) => switch (r) {
    3 => _t(
      'To the setter target, all attack options.',
      'Al colocador, todas las opciones de ataque.',
    ),
    2 => _t(
      'Setter can attack, some options limited.',
      'Se puede atacar, con opciones limitadas.',
    ),
    1 => _t(
      'Setter moves a lot / out of system, high ball.',
      'El colocador se desplaza mucho / fuera de sistema, bola alta.',
    ),
    _ => _t(
      'Ace or no playable second contact. Point to opponent.',
      'Ace o segundo toque imposible. Punto para el rival.',
    ),
  };

  // Point types
  static String pointTypeLabel(PointType t) => switch (t) {
    PointType.attackKill => _t('Attack kill', 'Punto de ataque'),
    PointType.blockPoint => _t('Block point', 'Punto de bloqueo'),
    PointType.serviceAce => _t('Service ace', 'Ace'),
    PointType.oppAttackError => _t(
      'Opponent attack error',
      'Error de ataque rival',
    ),
    PointType.oppServiceError => _t(
      'Opponent service error',
      'Error de saque rival',
    ),
    PointType.oppOtherError => _t('Opponent other error', 'Otro error rival'),
    PointType.unknownWon => _t('Other / unknown', 'Otro / desconocido'),
    PointType.oppAttackKill => _t(
      'Opponent attack kill',
      'Punto de ataque rival',
    ),
    PointType.oppBlockPoint => _t(
      'Opponent block point',
      'Punto de bloqueo rival',
    ),
    PointType.blockOut => _t(
      'Block out (their attack off our block)',
      'Bloqueo fuera (su ataque toca nuestro bloqueo)',
    ),
    PointType.oppServiceAce => _t('Opponent service ace', 'Ace rival'),
    PointType.attackError => _t('Our attack error', 'Error de ataque nuestro'),
    PointType.serviceError => _t('Our service error', 'Error de saque nuestro'),
    PointType.receptionError => _t(
      'Our reception error',
      'Error de recepción nuestro',
    ),
    PointType.otherError => _t('Our other error', 'Otro error nuestro'),
    PointType.unknownLost => _t('Other / unknown', 'Otro / desconocido'),
  };

  /// Live outcome buttons; the Our point / Their point heading says who won.
  static String pointTypeShort(PointType t) => switch (t) {
    PointType.attackKill ||
    PointType.oppAttackKill => _t('Kill', 'Punto ataq.'),
    PointType.blockPoint || PointType.oppBlockPoint => _t('Block', 'Bloqueo'),
    PointType.serviceAce || PointType.oppServiceAce => 'Ace',
    PointType.oppAttackError => _t('Opp att. err', 'Err. ataq. rival'),
    PointType.oppServiceError => _t('Opp srv. err', 'Err. saque rival'),
    PointType.oppOtherError => _t('Opp other err', 'Otro err. rival'),
    PointType.attackError => _t('Att. error', 'Err. ataque'),
    PointType.serviceError => _t('Srv error', 'Err. saque'),
    PointType.blockOut => _t('Opp block out', 'Bloqueo fuera'),
    PointType.receptionError => _t('Rec. error', 'Err. recep.'),
    PointType.otherError => _t('Other error', 'Otro err. nuestro'),
    PointType.unknownWon ||
    PointType.unknownLost => _t('Unknown', 'Desconocido'),
  };

  // Events
  static String receptionEvent(int r) => _t(
    'Reception $r (${ratingTitle(r)})',
    'Recepción $r (${ratingTitle(r)})',
  );
  static String get attackAttemptEvent =>
      _t('Attack attempt', 'Intento de ataque');
  static String get rallyWon => _t('rally won', 'jugada ganada');
  static String get rallyLost => _t('rally lost', 'jugada perdida');
  static String get rallyOpen => _t('rally in progress', 'jugada en curso');

  // Matches & summary
  static String get noMatches => _t('No matches yet.', 'Aún no hay partidos.');
  static String get matchHistorySubtitle =>
      _t('Club match history', 'Historial de partidos del club');
  static String get currentForm => _t('Current form', 'Forma actual');
  static String get playedCount => _t('Played', 'Jugados');
  static String matchRecord(int wins, int losses) =>
      _t('$wins W – $losses L', '$wins G – $losses P');
  static String get allMatches => _t('All matches', 'Todos los partidos');
  static String victoriesCount(int n) => _t('Victories ($n)', 'Victorias ($n)');
  static String defeatsCount(int n) => _t('Defeats ($n)', 'Derrotas ($n)');
  static String get allSeasons => _t('All seasons', 'Todas las temporadas');
  static String get seasonFilter =>
      _t('Filter by season', 'Filtrar por temporada');
  static String seasonLabel(int startYear) =>
      '$startYear/${(startYear + 1).toString().substring(2)}';
  static String get searchMatches => _t('Search matches', 'Buscar partidos');
  static String get searchMatchesHint =>
      _t('Search teams or opponent', 'Buscar equipos o rival');
  static String get noMatchesForFilter => _t(
    'No matches found for these filters.',
    'No se encontraron partidos con estos filtros.',
  );
  static String get matchActions => _t('Match actions', 'Acciones del partido');
  static String get setBreakdown => _t('Set breakdown', 'Desglose de sets');
  static String get totalPoints => _t('Total points', 'Puntos totales');
  static String setCount(int n) => _t('$n sets', '$n sets');
  static String get tieBreak => _t('Tie-break', 'Desempate');
  static String get cleanSweep =>
      _t('Clean sweep', 'Victoria sin sets perdidos');
  static String vs(String opponent) => 'vs $opponent';
  static String get inProgress => _t('In progress', 'En curso');
  static String get matchWon => _t('Won', 'Ganado');
  static String get matchLost => _t('Lost', 'Perdido');
  static String get matchCompleted => _t('Completed', 'Terminado');
  static String get resume => _t('Resume', 'Continuar');
  static String get activeMatch => _t('Match in progress', 'Partido en curso');
  static String get deleteMatchQ =>
      _t('Delete this match?', '¿Eliminar este partido?');
  static String get deleteMatchBody => _t(
    'All its events and statistics will be permanently deleted.',
    'Se eliminarán para siempre todas sus acciones y estadísticas.',
  );

  // Statistics
  static String get teamStats =>
      _t('Team statistics', 'Estadísticas del equipo');
  static String get homeStatsEmptyTitle =>
      _t('No stats to show yet', 'Aún no hay estadísticas');
  static String get homeStatsEmptyBody => _t(
    'Your stats will appear here as soon as your first match is finished and saved.',
    'Tus estadísticas aparecerán aquí cuando termines y guardes tu primer partido.',
  );
  static String get homeGuideHint => _t(
    'You can always find this guide in Settings.',
    'Siempre puedes encontrar esta guía en Ajustes.',
  );
  static String get homeGuideButton => _t('How to get started', 'Cómo empezar');
  static String get playerStats =>
      _t('Player statistics', 'Estadísticas de jugadores');
  static String get filterMatch => _t('Statistics for', 'Estadísticas de');
  static String get allTeams => _t('All teams', 'Todos los equipos');
  static String get allCompletedMatches =>
      _t('All completed matches', 'Todos los partidos terminados');
  static String get playerProgress =>
      _t('Player progress', 'Progreso del jugador');
  static String get playerProgressHint => _t(
    'Swipe to view one metric at a time. Tap a point to inspect that game. Games are shown oldest to newest.',
    'Desliza para ver una métrica cada vez. Toca un punto para consultar ese partido. Los partidos aparecen del más antiguo al más reciente.',
  );
  static String get playerProgressLockedTitle =>
      _t('Premium player progress', 'Progreso del jugador con Premium');
  static String get playerProgressLockedHint => _t(
    'Track points, attack, serving and reception game by game.',
    'Sigue los puntos, el ataque, el saque y la recepción partido a partido.',
  );
  static String get playerProgressEmpty =>
      _t('No completed matches yet.', 'Aún no hay partidos terminados.');
  static String get playerProgressMetricNoData => _t(
    'No recorded data for this metric in these matches.',
    'No hay datos registrados de esta métrica en estos partidos.',
  );
  static String progressPage(int current, int total) =>
      _t('$current of $total', '$current de $total');
  static String get previousProgressMetric =>
      _t('Previous metric', 'Métrica anterior');
  static String get nextProgressMetric =>
      _t('Next metric', 'Métrica siguiente');
  static String gameNumber(int n) => _t('Game $n', 'Partido $n');
  static String get progressPoints =>
      _t('Points per game', 'Puntos por partido');
  static String get progressPointsDescription => _t(
    'Direct points from the player\'s attack kills, blocks and service aces.',
    'Puntos directos del jugador por ataques, bloqueos y aces de saque.',
  );
  static String get progressKillPct =>
      _t('Attack kill rate', 'Porcentaje de ataques que son punto');
  static String get progressKillPctDescription => _t(
    'The share of recorded attacks that ended in a kill. Attempts include kills, errors and playable attacks.',
    'Proporción de ataques registrados que terminaron en punto. Se cuentan puntos, errores y ataques que siguieron en juego.',
  );
  static String get progressAcs =>
      _t('Attack contribution (ACS)', 'Contribución de ataque (ACS)');
  static String get progressAcsDescription => _t(
    'Attack kill rate adjusted for attack volume, reflecting both accuracy and number of attempts.',
    'Porcentaje de ataques que son punto, ajustado por el número de intentos; refleja precisión y volumen.',
  );
  static String get progressServeEfficiency =>
      _t('Service efficiency', 'Eficacia del saque');
  static String get progressServeEfficiencyDescription => _t(
    'Net aces after service errors per 100 serves. Negative values mean more service errors than aces.',
    'Aces netos tras restar errores por cada 100 saques. Un valor negativo significa más errores que aces.',
  );
  static String get progressReceptionQuality =>
      _t('Reception quality', 'Calidad de recepción');
  static String get progressReceptionQualityDescription => _t(
    'Reception ratings as a share of the maximum possible score (3 points per reception).',
    'Valoraciones de recepción como proporción de la puntuación máxima posible (3 puntos por recepción).',
  );
  static String get progressRcs =>
      _t('Reception contribution (RCS)', 'Contribución de recepción (RCS)');
  static String get progressRcsDescription => _t(
    'Reception rating adjusted for the number of receptions, combining quality and volume.',
    'Valoración de recepción ajustada por el número de recepciones; combina calidad y volumen.',
  );
  static String get skillComparison =>
      _t('Skills vs team average', 'Habilidades vs media del equipo');
  static String get teamAverage => _t('Team average', 'Media del equipo');
  static String get perMatch => _t('By match', 'Por partido');
  static String get receptionBreakdown =>
      _t('Reception ratings', 'Valoraciones de recepción');
  static String get receptionQualityBreakdown =>
      _t('Reception quality breakdown', 'Desglose de calidad de recepción');
  static String get matchesPlayed => _t('Matches played', 'Partidos jugados');
  static String get matchesWL => _t('Matches W–L', 'Partidos G–P');
  static String get setsWL => _t('Sets W–L', 'Sets G–P');
  static String get pointsWL => _t('Points W–L', 'Puntos G–P');
  static String get errorComparison =>
      _t('Our errors vs their errors', 'Nuestros errores vs los suyos');
  static String get attackQualityBreakdown =>
      _t('Attack quality breakdown', 'Desglose de calidad de ataque');
  static String get serviceBreakdown =>
      _t('Service breakdown', 'Desglose de saque');
  static String get inPlay => _t('In play', 'En juego');
  static String get bestPlayers => _t('Best players', 'Mejores jugadores');
  static String get mostPoints => _t('Most points', 'Más puntos');
  static String get bestAttacker => _t('Best attacker', 'Mejor atacante');
  static String get bestBlock => _t('Best block', 'Mejor bloqueo');
  static String get bestService => _t('Best service', 'Mejor saque');
  static String get bestReceiver => _t('Best receiver', 'Mejor receptor/a');
  static String get mostReliable => _t('Most reliable', 'Más fiable');
  static String get mvp => 'MVP';
  static String get tied => _t('Tied', 'Empate');
  static String netDifferential(String difference) =>
      _t('$difference net differential', 'Diferencia neta: $difference');
  static String get ourErrors => _t('Our errors', 'Nuestros errores');
  static String get theirErrors => _t('Their errors', 'Sus errores');
  static String get statsLegendTitle =>
      _t('Statistics legend', 'Leyenda de estadísticas');
  static String get kills => _t('Attack kills', 'Puntos de ataque');
  static String get blocks => _t('Block points', 'Puntos de bloqueo');
  static String get aces => _t('Service aces', 'Aces');
  static String get serves => _t('Serves', 'Saques');
  static String get serviceErrors => _t('Service errors', 'Errores de saque');
  static String get serveEfficiency => _t(
    'Serve efficiency ((A − SE) ÷ serves)',
    'Eficacia de saque ((A − ES) ÷ saques)',
  );
  static String get attacks => _t('Attacks', 'Ataques');
  static String get attackErrors => _t('Attack errors', 'Errores de ataque');
  static String get killPct =>
      _t('Attack % (kills ÷ attacks)', '% de ataque (puntos ÷ ataques)');
  static String get attackContributionScore => _t(
    'Attack contribution score (ACS)',
    'Puntuación de contribución en ataque (ACS)',
  );
  static String get receptionErrors =>
      _t('Reception errors', 'Errores de recepción');
  static String get otherErrors => _t('Other errors', 'Otros errores');
  static String get totalFreePoints => _t('Total', 'Total');
  static String get pointsGivenTitle => _t(
    'Points we gave away (our errors)',
    'Puntos regalados (errores nuestros)',
  );
  static String get pointsReceivedTitle => _t(
    'Points the opponent gave us (their errors)',
    'Puntos regalados por el rival (sus errores)',
  );
  static String get receptions => _t('Receptions', 'Recepciones');
  static String get perfectPct => _t('Perfect reception', 'Recepción perfecta');
  static String get positivePct =>
      _t('Positive reception', 'Recepción positiva');
  static String get receptionRatingErrors => _t('Errors', 'Errores');
  static String get avgRating =>
      _t('Avg reception (0–3)', 'Media recepción (0–3)');
  static String get qualityPct =>
      _t('Reception quality', 'Calidad de recepción');
  static String get receptionContributionScore => _t(
    'Reception contribution score (RCS)',
    'Puntuación de contribución en recepción (RCS)',
  );
  static String get pointsScored =>
      _t('Points scored (K+B+A)', 'Puntos anotados (PA+B+A)');
  static String get threeMeters => '3 m';
  static String get colPlayer => _t('Player', 'Jugador');
  static String get colMatch => _t('Match', 'Partido');
  static String get colPts => 'Pts';
  static String get colK => _t('K', 'PA');
  static String get colB => 'B';
  static String get colA => 'A';
  static String get colSE => _t('SE', 'ES');
  static String get colSrv => _t('Srv', 'Sq');
  static String get colEff => _t('Eff%', 'Ef%');
  static String get colAtt => _t('Att', 'At');
  static String get colAE => _t('AE', 'EA');
  static String get colKPct => _t('K%', 'PA%');
  static String get colRec => 'Rec';
  static String get colRE => _t('RE', 'ER');
  static String get colOE => _t('OE', 'OE');
  static String get colOEPct => 'OE%';
  static String get colInv => _t('Inv%', '%Part');
  static String get colReliability => _t('Rel%', 'Fiab%');
  static String get involvement =>
      _t('Rally involvement', 'Participación en jugadas');
  static String get colPerf => 'Perf%';
  static String get colPos => 'Pos%';
  static String get colAvg => _t('Avg', 'Med');
  static String get colQ => _t('Q%', 'C%');
  static String get colRcs => 'RCS';
  static String get colAcs => 'ACS';

  /// (column, meaning) pairs in player-table column order.
  static List<(String, String)> get statsLegend => [
    (
      colPts,
      _t(
        'player points: kills + block points + aces; opponent errors are not credited here',
        'puntos del jugador: puntos de ataque + puntos de bloqueo + aces; los errores rivales no se atribuyen aquí',
      ),
    ),
    (
      colK,
      _t(
        'attacks that end the rally with a point for your team',
        'ataques que terminan la jugada en punto para tu equipo',
      ),
    ),
    (
      colAtt,
      _t(
        'all recorded attacks: kills + attack errors + attacks that keep the ball in play',
        'todos los ataques registrados: puntos de ataque + errores de ataque + ataques que mantienen el balón en juego',
      ),
    ),
    (
      colAE,
      _t(
        'attacks ending in an error and a point for the opponent',
        'ataques que terminan en error y punto para el rival',
      ),
    ),
    (
      colKPct,
      _t(
        'kills ÷ all attacks; includes errors and balls kept in play',
        'puntos de ataque ÷ todos los ataques; incluye errores y balones en juego',
      ),
    ),
    (
      colAcs,
      _t(
        'higher is better; kill rate weighted by the square root of attack volume (kills ÷ √attacks)',
        'cuanto mayor, mejor; eficacia ponderada por la raíz cuadrada del volumen de ataques (puntos de ataque ÷ √ataques)',
      ),
    ),
    (
      colB,
      _t(
        'block points credited to this player',
        'puntos de bloqueo atribuidos a este jugador',
      ),
    ),
    (
      colSrv,
      _t('serves taken by this player', 'saques realizados por este jugador'),
    ),
    (
      colA,
      _t(
        'aces scored directly on serve',
        'aces anotados directamente al sacar',
      ),
    ),
    (
      colSE,
      _t(
        'service errors that give a point to the opponent',
        'errores de saque que dan un punto al rival',
      ),
    ),
    (
      colEff,
      _t(
        'net serve efficiency: (aces − errors) ÷ serves; can be negative',
        'eficacia neta de saque: (aces − errores) ÷ saques; puede ser negativa',
      ),
    ),
    (
      colRec,
      _t(
        'serve receptions recorded for this player',
        'recepciones de saque registradas para este jugador',
      ),
    ),
    (
      colRE,
      _t(
        'receptions rated 0; each is an opponent point',
        'recepciones valoradas con 0; cada una es un punto para el rival',
      ),
    ),
    (
      colPerf,
      _t(
        'percentage of receptions rated 3 (perfect)',
        'porcentaje de recepciones valoradas con 3 (perfectas)',
      ),
    ),
    (
      colPos,
      _t(
        'percentage of receptions rated 2 or 3',
        'porcentaje de recepciones valoradas con 2 o 3',
      ),
    ),
    (
      colAvg,
      _t(
        'average reception rating on a 0–3 scale',
        'valoración media de recepción en una escala de 0 a 3',
      ),
    ),
    (
      colQ,
      _t(
        'sum of reception ratings ÷ (3 × receptions); normalized quality percentage',
        'suma de valoraciones ÷ (3 × recepciones); porcentaje de calidad normalizado',
      ),
    ),
    (
      colRcs,
      _t(
        'higher is better; average rating weighted by the square root of reception volume',
        'cuanto mayor, mejor; valoración media ponderada por la raíz cuadrada del volumen de recepciones',
      ),
    ),
    (
      colOE,
      _t(
        'other player errors, excluding attack, service and reception errors',
        'otros errores del jugador, sin incluir errores de ataque, saque o recepción',
      ),
    ),
    (
      colOEPct,
      _t(
        'this player’s other errors ÷ the team’s other errors',
        'otros errores del jugador ÷ otros errores del equipo',
      ),
    ),
    (
      colInv,
      _t(
        'share of recorded team rallies played while on court',
        'porcentaje de jugadas registradas en las que estuvo en pista',
      ),
    ),
    (
      colReliability,
      _t(
        'INV% × (1 − OE% ÷ 100); higher is better. OE% is this player’s share of team other errors.',
        '%Part × (1 − OE% ÷ 100); cuanto mayor, mejor. OE% es la proporción de otros errores del equipo atribuida a este jugador.',
      ),
    ),
  ];

  // PDF export
  static String get sharePdf => _t('Share PDF', 'Compartir PDF');
  static String get sharePdfTitle =>
      _t('Share statistics as PDF', 'Compartir estadísticas en PDF');
  static String get sharePdfHint => _t(
    'Pick what to include, then choose WhatsApp or any other app.',
    'Elige qué incluir y después WhatsApp o cualquier otra app.',
  );
  static String get sharePdfFailed => _t(
    'Could not create the PDF. Try again.',
    'No se pudo crear el PDF. Inténtalo de nuevo.',
  );
  static String pageOf(int page, int total) =>
      _t('Page $page of $total', 'Página $page de $total');

  // Voice commands
  static String get voiceHold =>
      _t('Hold to speak a command', 'Mantén pulsado para dictar');
  static String get voiceListening => _t('Listening…', 'Escuchando…');
  static String voiceNotUnderstood(String heard) =>
      _t('Didn\'t understand "$heard"', 'No se entendió «$heard»');
  static String voiceNotRecorded(String heard) =>
      _t('Not recorded: "$heard"', 'No se registró: «$heard»');
  static String get voiceSetClosed => _t(
    'Scoring is locked for this set',
    'El marcador de este set está bloqueado',
  );
  static String get voiceNothingToUndo =>
      _t('Nothing to undo', 'No hay nada que deshacer');
  static String get voiceSetNotWon => _t(
    'The set isn\'t won yet. To end it early, use the ⋮ menu.',
    'El set aún no está ganado. Para terminarlo antes, usa el menú ⋮.',
  );
  static String get voiceNoReceptionNow => _t(
    'Reception only while the opponent serves',
    'Solo hay recepción cuando saca el rival',
  );
  static String get voiceNothingHeard => _t(
    'Nothing heard. Hold the button, wait for the beep, then speak.',
    'No se oyó nada. Mantén pulsado, espera el pitido y habla.',
  );
  static String get voicePermission => _t(
    'Voice commands need microphone permission. Allow it in Android Settings › Apps › VS.',
    'Los comandos de voz necesitan permiso de micrófono. Actívalo en Ajustes › Aplicaciones › VS.',
  );

  /// [found] is what the phone reports as installed offline, or null if unknown.
  static String voiceOfflineMissing(String language, List<String>? found) {
    final names = found == null || found.isEmpty
        ? _t('none', 'ninguno')
        : found.join(', ');
    final list = found == null
        ? ''
        : _t(
            ' Offline languages the phone reports: $names.',
            ' Idiomas sin conexión que indica el teléfono: $names.',
          );
    return _t(
      'Offline speech for $language is not downloaded on this phone.$list',
      'La voz sin conexión para $language no está descargada en este teléfono.$list',
    );
  }

  static String get voiceNoOnDevice => _t(
    'This phone does not offer offline speech recognition to apps yet.',
    'Este teléfono todavía no ofrece reconocimiento de voz sin conexión a las apps.',
  );
  static String voiceOfflineDownloading(String language) => _t(
    'Downloading offline speech for $language. Keep the phone online and try the mic again in a few minutes.',
    'Descargando la voz sin conexión para $language. Mantén el teléfono conectado y vuelve a probar el micrófono en unos minutos.',
  );
  static String get voiceSetupAction => _t('How to fix', 'Cómo arreglarlo');
  static String get voiceSetupTitle =>
      _t('Set up offline speech', 'Configurar la voz sin conexión');
  static List<String> get voiceSetupSteps => _es
      ? const [
          'En Play Store, instala o actualiza «Speech Services by Google» (Servicios de voz de Google) y Gboard.',
          'Descarga el idioma sin conexión. Según el teléfono está en uno de estos sitios:\n'
              '• Gboard › Ajustes › Dictado por voz › Reconocimiento de voz sin conexión\n'
              '• App Google › foto de perfil › Ajustes › Voz › Reconocimiento de voz sin conexión\n'
              '• Ajustes de Android › busca «sin conexión» o «reconocimiento en el dispositivo»',
          'En Xiaomi / POCO: Ajustes › Ajustes adicionales › Idiomas y entrada de texto › Gboard › Dictado por voz.',
          'Descarga el mismo idioma que usa la app (Ajustes › Idioma), espera a que termine y vuelve a pulsar el micrófono.',
        ]
      : const [
          'In the Play Store, install or update "Speech Services by Google" and Gboard.',
          'Download the offline language. Depending on the phone it is in one of these places:\n'
              '• Gboard › Settings › Voice typing › Offline speech recognition\n'
              '• Google app › profile picture › Settings › Voice › Offline speech recognition\n'
              '• Android Settings › search for "offline" or "on-device recognition"',
          'On Xiaomi / POCO: Settings › Additional settings › Languages & input › Gboard › Voice typing.',
          'Download the same language the app uses (Settings › Language), wait for it to finish, then press the mic again.',
        ];
  static String get voiceUnavailable => _t(
    'Voice recognition is not available on this phone.',
    'El reconocimiento de voz no está disponible en este teléfono.',
  );
  static String get voiceAllowOnline => _t(
    'Allow online voice recognition',
    'Permitir reconocimiento de voz en línea',
  );
  static String get voiceAllowOnlineHint => _t(
    'When the phone has no offline recogniser for the app language, use the same one as keyboard voice typing. The audio is sent to Google and needs internet.',
    'Si el teléfono no tiene reconocimiento sin conexión para el idioma de la app, usa el mismo que el dictado del teclado. El audio se envía a Google y necesita internet.',
  );
  static String get voiceNoInternet => _t(
    'Online voice recognition needs internet. Check the connection and try again.',
    'El reconocimiento de voz en línea necesita internet. Comprueba la conexión e inténtalo de nuevo.',
  );
  static String get voiceFailed => _t(
    'Voice recognition failed. Try again.',
    'Falló el reconocimiento de voz. Inténtalo de nuevo.',
  );
  static String get voiceCommands => _t('Voice commands', 'Comandos de voz');
  static String get voiceRecognition =>
      _t('Voice recognition', 'Reconocimiento de voz');
  static String get voiceRecognitionHint => _t(
    'Shows the mic button on the live match screen.',
    'Muestra el botón del micrófono en el partido en directo.',
  );
  static String get voiceRecognitionLocked => _t(
    'Part of Premium, which is not active for this account.',
    'Forma parte de Premium, que no está activo en esta cuenta.',
  );
  static String get premium => _t('Premium', 'Premium');
  static String get premiumVoice => _t(
    'Voice commands: record the whole set by speaking, offline, without touching the screen.',
    'Comandos de voz: registra todo el set hablando, sin conexión y sin tocar la pantalla.',
  );
  static String get premiumProgress => _t(
    'Player progress charts: compare points, attack, serving and reception game by game.',
    'Gráficos de progreso: compara puntos, ataque, saque y recepción partido a partido.',
  );
  static String get premiumInsights => _t(
    'Match insights: side-out and break-point rates, reception outcomes, and a rotation heatmap.',
    'Análisis del partido: eficacia al recibir y sacar, resultados según la recepción y mapa de rotaciones.',
  );
  static String premiumTeams(int teams, int players) => _t(
    'Unlimited teams and players. The free version allows $teams teams and $players players per team.',
    'Equipos y jugadores ilimitados. La versión gratuita permite $teams equipos y $players jugadores por equipo.',
  );
  static String teamLimit(int teams) => _t(
    'The free version allows $teams teams. Premium removes the limit.',
    'La versión gratuita permite $teams equipos. Premium quita el límite.',
  );
  static String playerLimit(int players) => _t(
    'The free version allows $players players per team. Premium removes the limit.',
    'La versión gratuita permite $players jugadores por equipo. Premium quita el límite.',
  );
  static String get premiumActive => _t('Active', 'Activo');
  static String get premiumInactive => _t('Not active', 'No activo');
  static String premiumBuy(String price) =>
      _t('Get Premium · $price', 'Obtener Premium · $price');
  static String premiumBuyClub(String price) =>
      _t('Get club Premium · $price', 'Obtener Premium para el club · $price');
  static String get premiumClubOwnerInfo => _t(
    'After an owner buys Premium, set this club’s premium field to true in Firebase. That activates Premium for all members.',
    'Después de que el propietario compre Premium, establece el campo premium de este club a true en Firebase. Así se activa Premium para todos los miembros.',
  );
  static String get premiumClubMemberInfo => _t(
    'Club Premium is managed by the owner. Members do not need to purchase it.',
    'El propietario gestiona Premium para el club. Los miembros no necesitan comprarlo.',
  );
  static String get premiumClubActive => _t(
    'The owner’s Premium is active for this club and its members.',
    'El Premium del propietario está activo para este club y sus miembros.',
  );
  static String get premiumLoadingPrice =>
      _t('Loading price…', 'Cargando precio…');
  static String get premiumPriceUnavailable =>
      _t('Price unavailable', 'Precio no disponible');
  static String get premiumStoreUnavailable => _t(
    'Google Play billing is unavailable. Try again later.',
    'La facturación de Google Play no está disponible. Inténtalo más tarde.',
  );
  static String get premiumProductUnavailable => _t(
    'Premium is not available in Google Play yet. Try again later.',
    'Premium aún no está disponible en Google Play. Inténtalo más tarde.',
  );
  static String get premiumPurchaseNotStarted => _t(
    'Google Play could not start the purchase. Please try again.',
    'Google Play no pudo iniciar la compra. Inténtalo de nuevo.',
  );
  static String get premiumPurchaseFailed => _t(
    'The purchase failed. Please try again.',
    'La compra ha fallado. Inténtalo de nuevo.',
  );
  static String get premiumPurchasePending => _t(
    'Purchase pending. Premium will activate when Google Play confirms it.',
    'Compra pendiente. Premium se activará cuando Google Play la confirme.',
  );
  static String get premiumRetry => _t('Retry', 'Reintentar');
  static String get premiumTestBuild => _t(
    'Test build: Premium is always on.',
    'Versión de prueba: Premium siempre está activo.',
  );
  static String get voiceHelpIntro => _t(
    'Everything the buttons do can be said. Say the jersey number first, then what happened; for the opponent, put "their" in front ("their kill"). Hold the mic button, wait for the beep, speak, then release; several commands in one press work ("10 value 2 9 kill"). If a player or rating isn\'t understood, the app asks you to tap it. Speech is processed on the phone, offline, unless online recognition is allowed below.',
    'Todo lo que hacen los botones se puede decir. Di primero el dorsal y luego lo que pasó; para el rival, añade «rival» detrás («punto rival»). Mantén pulsado el micrófono, espera el pitido, habla y suelta; puedes decir varios seguidos («10 valor 2 9 punto»). Si no se entiende el jugador o la valoración, la app te pide tocarlo. La voz se procesa en el teléfono, sin conexión, salvo que permitas el reconocimiento en línea abajo.',
  );
  static List<(String, String)> get voiceExamples => _es
      ? const [
          (
            '10 valor 2',
            'Recepción del #10, de 0 a 3. También: 10 perfecta · buena · mala · error',
          ),
          ('9 sigue', 'Ataque del #9, el balón sigue en juego'),
          ('9 punto · 9 error', 'Punto o error de ataque del #9'),
          ('9 bloqueo · 9 15 bloqueo', 'Punto de bloqueo, de uno o varios'),
          ('10 falta', 'Otro error del #10 (red, dobles…)'),
          ('ace · error de saque', 'Del equipo que saca'),
          (
            'punto rival · bloqueo rival',
            'Punto de ataque o de bloqueo del rival',
          ),
          (
            'error rival · falta rival',
            'Error de ataque u otro error del rival',
          ),
          ('bloqueo fuera', 'Su ataque toca nuestro bloqueo y sale'),
          ('cambio 3 por 23', 'Sale el #3, entra el #23'),
          ('intercambio 15 9', 'Corrige las posiciones de dos jugadores'),
          (
            'deshacer · fin de set',
            'Deshace lo último · termina un set ya ganado',
          ),
        ]
      : const [
          (
            '10 value 2',
            'Reception by #10, 0 to 3. Also: 10 perfect · good · poor · error',
          ),
          ('9 in play', 'Attack by #9, ball still in play'),
          ('9 kill · 9 error', 'Attack point or attack error by #9'),
          ('9 block · 9 15 block', 'Block point, one or more blockers'),
          ('10 fault', 'Other error by #10 (net, double…)'),
          ('ace · serve error', 'For whoever is serving'),
          ('their kill · their block', 'Opponent attack or block point'),
          ('their error · their fault', 'Opponent attack error or other error'),
          ('block out', 'Their attack off our block, out'),
          ('change 3 for 23', '#3 leaves, #23 comes in'),
          ('swap 15 9', 'Fix two players\' positions'),
          ('undo · end set', 'Undo the last action · end a set that is won'),
        ];
}
