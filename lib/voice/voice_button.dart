import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../l10n/strings.dart';

/// Speech runs on the phone's offline recogniser, which only Android is set up for.
bool get voiceSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// Push-to-talk: listens on the phone (offline) while held and hands the
/// words over as soon as it is released.
class VoiceButton extends StatefulWidget {
  const VoiceButton({
    super.key,
    required this.languageCode,
    required this.languageName,
    required this.onHeard,
    required this.onProblem,
    required this.onSetupNeeded,
    this.allowOnline = false,
  });

  /// "es" or "en"; the recogniser only listens in this language.
  final String languageCode;
  final String languageName;

  /// Everything the recogniser thinks was said, most likely first.
  final ValueChanged<List<String>> onHeard;
  final ValueChanged<String> onProblem;

  /// Offline speech is missing on the phone; the user has to fix it in Android.
  final ValueChanged<String> onSetupNeeded;

  /// Use the phone's regular (online) recogniser when there is no offline one.
  final bool allowOnline;

  @override
  State<VoiceButton> createState() => _VoiceButtonState();
}

class _VoiceButtonState extends State<VoiceButton> {
  // The plugin is a singleton whose callbacks can only be set once per app run.
  static final _speech = SpeechToText();
  static bool _initialized = false;
  static String? _localeId;
  static String? _preparedFor;
  static bool _onDevice = true;
  static void Function(SpeechRecognitionError)? _errorSink;
  static void Function(String)? _statusSink;

  int _session = 0;
  int? _awaitingFinal;
  final _delivered = <int>{};
  bool _held = false;
  bool _inTail = false;
  bool _listening = false;
  bool _preparing = false;
  String _words = '';
  List<String> _guesses = const [];

  @override
  void initState() {
    super.initState();
    _errorSink = _onError;
    _statusSink = _onStatus;
  }

  @override
  void dispose() {
    if (_held || _listening) _speech.cancel();
    if (_errorSink == _onError) _errorSink = null;
    if (_statusSink == _onStatus) _statusSink = null;
    super.dispose();
  }

  Future<bool> _prepare() async {
    if (!_initialized) {
      setState(() => _preparing = true);
      _initialized = await _speech.initialize(
        onError: (e) => _errorSink?.call(e),
        onStatus: (s) => _statusSink?.call(s),
        // Use the last partial words if the final result is slow to arrive.
        // Online recognition lags the voice by a second or more.
        finalTimeout: const Duration(milliseconds: 2000),
        options: [SpeechToText.androidNoBluetooth],
      );
      if (mounted) setState(() => _preparing = false);
      if (!_initialized) {
        widget.onProblem(await _speech.hasPermission ? S.voiceUnavailable : S.voicePermission);
        return false;
      }
    }
    final key = '${widget.languageCode}/${widget.allowOnline}';
    if (_preparedFor != key) {
      final offline = await _offlineLanguages();
      final match = _pick(offline?.installed);
      if (match != null) {
        _localeId = match;
        _onDevice = true;
      } else if (widget.allowOnline) {
        _localeId = widget.languageCode == 'es' ? 'es-ES' : 'en-US';
        _onDevice = false;
      } else if (_pick(offline?.pending) != null || await _download(_pick(offline?.supported))) {
        widget.onSetupNeeded(S.voiceOfflineDownloading(widget.languageName));
        return false;
      } else {
        widget.onSetupNeeded(offline == null
            ? S.voiceNoOnDevice
            : S.voiceOfflineMissing(widget.languageName, offline.installed));
        return false;
      }
      _preparedFor = key;
    }
    return true;
  }

  /// The best variant of the app language in [locales]: the phone's own
  /// (e.g. en-GB), then en-US / es-ES, then any.
  String? _pick(List<String>? locales) {
    final ours = [
      for (final l in locales ?? const <String>[])
        if (l.toLowerCase().startsWith(widget.languageCode)) l,
    ];
    final preferred = [
      for (final l in WidgetsBinding.instance.platformDispatcher.locales)
        l.toLanguageTag().toLowerCase(),
      widget.languageCode == 'es' ? 'es-es' : 'en-us',
    ];
    for (final p in preferred) {
      final hit = ours.where((l) => l.replaceAll('_', '-').toLowerCase() == p).firstOrNull;
      if (hit != null) return hit;
    }
    return ours.firstOrNull;
  }

  static const _platform = MethodChannel('vs/speech');

  /// Offline languages the phone has, is downloading and could download, or
  /// null if it can't tell.
  Future<({List<String> installed, List<String> pending, List<String> supported})?>
      _offlineLanguages() async {
    // Android 13+: the plugin's locales() lists every language the recogniser
    // *could* download, so ask for the installed ones directly.
    try {
      final langs = await _platform.invokeMapMethod<String, Object?>('offlineLanguages');
      if (langs != null) {
        List<String> list(String key) => [...?(langs[key] as List?)?.whereType<String>()];
        return (installed: list('installed'), pending: list('pending'), supported: list('supported'));
      }
    } on PlatformException {
      // Fall back to the plugin's list.
    } on MissingPluginException {
      // Fall back to the plugin's list.
    }
    // Never answers when the phone has no on-device recogniser at all.
    try {
      final locales = await _speech.locales().timeout(const Duration(seconds: 3));
      return (installed: [for (final l in locales) l.localeId], pending: <String>[], supported: <String>[]);
    } on TimeoutException {
      return null;
    }
  }

  /// Asks Android to download [locale] for offline use; false if it can't.
  Future<bool> _download(String? locale) async {
    if (locale == null) return false;
    try {
      return await _platform.invokeMethod<bool>('downloadOfflineLanguage', {'locale': locale}) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> _press() async {
    if (_preparing) return;
    if (_inTail && !_delivered.contains(_session)) {
      // Still listening from the last press: just keep going.
      setState(() => _held = true);
      return;
    }
    _held = true;
    _deliverAwaiting();
    if (!await _prepare() || !mounted) {
      _held = false;
      return;
    }
    // Released while the permission dialog or setup was showing.
    if (!_held) return;
    await _startSession();
  }

  Future<void> _startSession() async {
    final session = ++_session;
    setState(() {
      _words = '';
      _guesses = const [];
    });
    unawaited(HapticFeedback.selectionClick());
    try {
      await _speech.listen(
        onResult: (r) => _onResult(session, r),
        listenOptions: SpeechListenOptions(
          onDevice: _onDevice,
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.confirmation,
          localeId: _localeId,
          listenFor: const Duration(seconds: 30),
        ),
      );
    } on ListenFailedException {
      _held = false;
      widget.onProblem(S.voiceFailed);
      return;
    }
    if (!_held && session == _session) _stop();
  }

  /// Releasing often overlaps the last word, so listening goes on briefly.
  static const _tail = Duration(milliseconds: 400);

  void _release() {
    if (!_held) return;
    _held = false;
    final session = _session;
    if (session > 0 && !_delivered.contains(session)) {
      _inTail = true;
      Future<void>.delayed(_tail, () {
        _inTail = false;
        // Pressed again meanwhile: that press carries on with this session.
        if (!_held && session == _session && !_delivered.contains(session)) _stop();
      });
    }
    setState(() {});
  }

  void _stop() {
    _awaitingFinal = _session;
    _speech.stop();
  }

  void _cancel() {
    _held = false;
    _delivered.add(_session);
    _speech.cancel();
    setState(() {
      _words = '';
      _guesses = const [];
    });
  }

  void _onResult(int session, SpeechRecognitionResult r) {
    if (_delivered.contains(session) || !mounted) return;
    setState(() {
      _words = r.recognizedWords;
      _guesses = [
        r.recognizedWords,
        for (final a in r.alternates)
          if (a.recognizedWords.trim().isNotEmpty && a.recognizedWords != r.recognizedWords)
            a.recognizedWords,
      ];
    });
    if (r.finalResult) {
      _deliver(session, reportSilence: true);
      // Android ends a session after a pause; keep listening while still held.
      if (_held) _startSession();
    }
  }

  /// A new press starts before the last final result: use what was heard so far.
  void _deliverAwaiting() {
    final pending = _awaitingFinal;
    if (pending != null) _deliver(pending, reportSilence: false);
  }

  void _deliver(int session, {required bool reportSilence}) {
    if (!_delivered.add(session)) return;
    if (_awaitingFinal == session) _awaitingFinal = null;
    final words = _words.trim();
    if (words.isNotEmpty) {
      widget.onHeard(_guesses.isEmpty ? [words] : _guesses);
    } else if (reportSilence) {
      widget.onProblem(S.voiceNothingHeard);
    }
    if (mounted) {
      setState(() {
        _words = '';
        _guesses = const [];
      });
    }
  }

  void _onStatus(String status) {
    if (!mounted) return;
    setState(() => _listening = status == SpeechToText.listeningStatus);
  }

  void _onError(SpeechRecognitionError e) {
    if (!mounted) return;
    final session = _session;
    setState(() => _listening = false);
    switch (e.errorMsg) {
      case 'error_no_match' || 'error_speech_timeout':
        _deliver(session, reportSilence: true);
      case 'error_busy' || 'error_client':
        // Side effects of a quick restart; the next press works.
        break;
      case 'error_permission' || 'error_insufficient_permissions':
        _delivered.add(session);
        widget.onProblem(S.voicePermission);
      case 'error_network' || 'error_network_timeout' || 'error_server' || 'error_server_disconnected'
          when !_onDevice:
        _delivered.add(session);
        widget.onProblem(S.voiceNoInternet);
      case 'error_language_not_supported' ||
            'error_language_unavailable' ||
            'error_network' ||
            'error_network_timeout' ||
            'error_server' ||
            'error_server_disconnected':
        // Network errors in offline mode mean the phone tried to go online: no offline pack.
        _delivered.add(session);
        if (widget.allowOnline) {
          // Listed as offline but unusable: stay online for the rest of the run.
          _onDevice = false;
          widget.onProblem(S.voiceFailed);
        } else {
          _preparedFor = null;
          widget.onSetupNeeded(S.voiceOfflineMissing(widget.languageName, null));
        }
      default:
        _delivered.add(session);
        widget.onProblem(S.voiceFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final active = _held && _listening;
    final showWords = _held || _words.isNotEmpty;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showWords)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: Material(
              color: scheme.inverseSurface,
              shape: const StadiumBorder(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Text(
                  _words.isEmpty ? (active ? S.voiceListening : '…') : _words,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onInverseSurface),
                ),
              ),
            ),
          ),
        const SizedBox(width: 12),
        Semantics(
          button: true,
          label: S.voiceHold,
          child: Listener(
            onPointerDown: (_) => _press(),
            onPointerUp: (_) => _release(),
            onPointerCancel: (_) => _cancel(),
            child: AnimatedScale(
              scale: active ? 1.15 : 1,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 120),
              child: FloatingActionButton(
                heroTag: null,
                onPressed: () {},
                tooltip: null,
                child: _preparing || _held && !_listening
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Icon(active ? Icons.graphic_eq : Icons.mic),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
