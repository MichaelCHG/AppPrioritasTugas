import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/tugas.dart';
import '../services/app_log.dart';
import '../services/focus_reminder_service.dart';
import '../state/tugas_controller.dart';

class FocusSessionScreen extends StatefulWidget {
  const FocusSessionScreen({super.key, required this.controller});

  final TugasController controller;

  @override
  State<FocusSessionScreen> createState() => _FocusSessionScreenState();
}

class _FocusSessionScreenState extends State<FocusSessionScreen>
    with WidgetsBindingObserver {
  static const _defaultSessionDuration = Duration(minutes: 25);
  static const _durationKey = 'focus_session_duration_minutes';
  static const _alarmPathKey = 'focus_alarm_path';
  static const _alarmNameKey = 'focus_alarm_name';

  Duration _sessionDuration = _defaultSessionDuration;
  Duration _remaining = _defaultSessionDuration;
  Timer? _timer;
  Timer? _alarmStateTimer;
  DateTime? _endsAt;
  String? _selectedTaskId;
  String? _alarmPath;
  String? _alarmName;
  bool _isRunning = false;
  bool _isAlarmPlaying = false;
  bool _durationChanged = false;
  bool _appInBackground = false;
  bool _completionInBackground = false;

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadSavedSettings().then((_) => _restoreScheduledState()));
    unawaited(_syncNativeAlarmState());
    _alarmStateTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => unawaited(_syncNativeAlarmState()),
    );
  }

  Tugas? get _selectedTask {
    for (final task in widget.controller.tugas) {
      if (task.id == _selectedTaskId && task.status != StatusTugas.selesai) {
        return task;
      }
    }
    return null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _alarmStateTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.inactive) {
      _appInBackground = true;
      return;
    }
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncNativeAlarmState());
      final endsAt = _endsAt;
      if (_isRunning && endsAt != null && endsAt.isAfter(DateTime.now())) {
        unawaited(
          FocusReminderService.instance.scheduleCompletion(
            endsAt: endsAt,
            alarmPath: _alarmPath,
          ),
        );
      }

      if (_appInBackground &&
          _isRunning &&
          endsAt != null &&
          !endsAt.isAfter(DateTime.now())) {
        _completionInBackground = true;
      }
      _appInBackground = false;
    }
  }

  Future<void> _syncNativeAlarmState() async {
    final isPlaying = await FocusReminderService.instance.isAlarmPlaying();
    final stopRequested = await FocusReminderService.instance
        .consumeStopRequest();
    if (stopRequested) {
      if (mounted) _resetTimer();
      return;
    }
    final visibleState = isPlaying;
    if (!mounted || visibleState == _isAlarmPlaying) return;
    setState(() => _isAlarmPlaying = visibleState);
  }

  Future<void> _restoreScheduledState() async {
    final state = await FocusReminderService.instance.getScheduledState();
    if (!mounted || state == null) return;
    final endsAtMillis = state['endsAtMillis'];
    if (endsAtMillis is! int) return;
    final endsAt = DateTime.fromMillisecondsSinceEpoch(endsAtMillis);
    final now = DateTime.now();
    final remaining = endsAt.difference(now);
    final alarmPath = state['alarmPath'];

    setState(() {
      _endsAt = endsAt;
      _remaining = remaining.isNegative ? Duration.zero : remaining;
      _isRunning = remaining > Duration.zero;
      if (alarmPath is String && alarmPath.isNotEmpty) {
        _alarmPath = alarmPath;
      }
    });
    if (_isRunning) _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final endsAt = _endsAt;
      if (endsAt == null) return;
      final remaining = endsAt.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        _completeTimer();
      } else {
        setState(() => _remaining = remaining);
      }
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _pauseTimer();
      return;
    }
    if (_remaining == Duration.zero) _remaining = _sessionDuration;
    _endsAt = DateTime.now().add(_remaining);
    unawaited(
      FocusReminderService.instance.scheduleCompletion(
        endsAt: _endsAt!,
        alarmPath: _alarmPath,
      ),
    );
    setState(() {
      _isRunning = true;
      _isAlarmPlaying = false;
    });
    _startTimer();
  }

  void _pauseTimer() {
    final endsAt = _endsAt;
    if (endsAt != null) {
      _remaining = endsAt.difference(DateTime.now());
      if (_remaining < Duration.zero) _remaining = Duration.zero;
    }
    _timer?.cancel();
    unawaited(FocusReminderService.instance.cancelCompletion());
    setState(() => _isRunning = false);
  }

  void _resetTimer() {
    _timer?.cancel();
    unawaited(FocusReminderService.instance.cancelCompletion());
    setState(() {
      _remaining = _sessionDuration;
      _isRunning = false;
      _isAlarmPlaying = false;
      _endsAt = null;
    });
  }

  void _completeTimer() {
    _timer?.cancel();
    final completedInBackground = _appInBackground || _completionInBackground;
    setState(() {
      _remaining = Duration.zero;
      _isRunning = false;
      _completionInBackground = false;
    });
    if (!completedInBackground) {
      unawaited(FocusReminderService.instance.cancelCompletion());
      unawaited(FocusReminderService.instance.triggerAlarmNow(_alarmPath));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sesi fokus ${_sessionDuration.inMinutes} menit selesai.',
          ),
        ),
      );
    }
  }

  Future<void> _loadSavedSettings() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedMinutes = preferences.getInt(_durationKey);
      if (savedMinutes != null) {
        if (_isSupportedDuration(savedMinutes)) {
          if (mounted && !_durationChanged) {
            final duration = Duration(minutes: savedMinutes);
            setState(() {
              _sessionDuration = duration;
              _remaining = duration;
            });
          }
        } else {
          await preferences.remove(_durationKey);
          logAppWarning('Discarded unsupported saved focus duration.');
        }
      }

      if (!_isAndroid) return;
      final path = preferences.getString(_alarmPathKey);
      if (path == null) return;
      if (!await File(path).exists()) {
        await preferences.remove(_alarmPathKey);
        await preferences.remove(_alarmNameKey);
        return;
      }
      if (!mounted) return;
      setState(() {
        _alarmPath = path;
        _alarmName = preferences.getString(_alarmNameKey);
      });
    } catch (error, stackTrace) {
      logAppError('Failed to load saved focus alarm', error, stackTrace);
    }
  }

  bool _isSupportedDuration(int minutes) {
    if (minutes <= 0 || minutes > 144000000000) return false;
    try {
      DateTime.now().add(Duration(minutes: minutes));
      return true;
    } on RangeError {
      return false;
    }
  }

  Future<void> _editSessionDuration() async {
    var input = _sessionDuration.inMinutes.toString();
    String? error;
    final minutes = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Atur durasi fokus'),
          content: TextFormField(
            key: const Key('focus-duration-input'),
            initialValue: _sessionDuration.inMinutes.toString(),
            onChanged: (value) => input = value,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Durasi (menit)',
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final value = int.tryParse(input.trim());
                if (value == null || !_isSupportedDuration(value)) {
                  setDialogState(() {
                    error =
                        'Masukkan durasi menit yang valid dan lebih dari 0.';
                  });
                  return;
                }
                Navigator.pop(dialogContext, value);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (minutes == null || !mounted) return;

    final duration = Duration(minutes: minutes);
    setState(() {
      _durationChanged = true;
      _sessionDuration = duration;
      _remaining = duration;
      _endsAt = null;
    });
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt(_durationKey, minutes);
    } catch (error, stackTrace) {
      logAppError(
        'Failed to save focus duration preference',
        error,
        stackTrace,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Durasi dipakai untuk sesi ini, tetapi tidak tersimpan.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _pickAlarm() async {
    if (!_isAndroid) return;
    try {
      final selected = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['mp3'],
      );
      if (selected == null) return;
      if (selected.lengthSync() == 0) {
        throw const FormatException('File MP3 tidak dapat dibaca.');
      }

      final directory = await getApplicationSupportDirectory();
      final path = '${directory.path}${Platform.pathSeparator}focus_alarm.mp3';
      final output = File(path).openWrite();
      try {
        await output.addStream(selected.readAsByteStream());
      } finally {
        await output.close();
      }
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_alarmPathKey, path);
      await preferences.setString(_alarmNameKey, selected.name);
      if (!mounted) return;
      setState(() {
        _alarmPath = path;
        _alarmName = selected.name;
      });
    } catch (error, stackTrace) {
      logAppError('Failed to select focus alarm audio', error, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File MP3 tidak dapat digunakan.')),
        );
      }
    }
  }

  Future<void> _removeAlarm() async {
    if (!_isAndroid) return;
    try {
      final path = _alarmPath;
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_alarmPathKey);
      await preferences.remove(_alarmNameKey);
      if (path != null && await File(path).exists()) {
        await File(path).delete();
      }
      if (!mounted) return;
      setState(() {
        _alarmPath = null;
        _alarmName = null;
      });
    } catch (error, stackTrace) {
      logAppError('Failed to remove saved focus alarm', error, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alarm tersimpan tidak dapat dihapus.')),
        );
      }
    }
  }

  Future<void> _stopAlarm() async {
    try {
      await FocusReminderService.instance.resetAlarm();
      if (mounted) {
        setState(() {
          _isAlarmPlaying = false;
        });
      }
      if (mounted) {
        setState(() {
          _remaining = _sessionDuration;
          _isRunning = false;
          _endsAt = null;
        });
      }
    } catch (error, stackTrace) {
      logAppError('Failed to stop focus alarm audio', error, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alarm tidak dapat dihentikan.')),
        );
      }
    }
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final availableTasks = widget.controller.tugas
            .where(
              (task) => task.id != null && task.status != StatusTugas.selesai,
            )
            .toList();
        final selectedTask = _selectedTask;
        final progress = _remaining.inSeconds / _sessionDuration.inSeconds;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Sesi fokus',
                style: TextStyle(
                  color: Color(0xff14213d),
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Kerjakan satu tugas selama ${_sessionDuration.inMinutes} menit, lalu ambil jeda.',
                style: TextStyle(color: Color(0xff687083)),
              ),
              const SizedBox(height: 24),
              DropdownButtonFormField<String>(
                initialValue: selectedTask?.id ?? '',
                decoration: const InputDecoration(
                  labelText: 'Fokus pada tugas (opsional)',
                  prefixIcon: Icon(Icons.assignment_outlined),
                ),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Tidak Ada')),
                  ...availableTasks.map(
                    (task) => DropdownMenuItem(
                      value: task.id!,
                      child: Text(task.nama, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: _isRunning
                    ? null
                    : (value) => setState(
                        () => _selectedTaskId = value?.isEmpty == true
                            ? null
                            : value,
                      ),
              ),
              const SizedBox(height: 30),
              Center(
                child: SizedBox(
                  width: 230,
                  height: 230,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 12,
                          backgroundColor: const Color(0xffe3e9f7),
                          color: const Color(0xff14213d),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatDuration(_remaining),
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w800,
                              color: Color(0xff14213d),
                            ),
                          ),
                          const Text(
                            'MENIT FOKUS',
                            style: TextStyle(
                              color: Color(0xff687083),
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 26),
              if (selectedTask != null)
                Text(
                  'Tugas: ${selectedTask.nama}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _toggleTimer,
                    icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                    label: Text(_isRunning ? 'Jeda' : 'Mulai fokus'),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _resetTimer,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Ulangi'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _isRunning ? null : _editSessionDuration,
                icon: const Icon(Icons.timer_outlined),
                label: Text('Durasi: ${_sessionDuration.inMinutes} menit'),
              ),
              if (_isAlarmPlaying) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('stop-focus-alarm'),
                  onPressed: _stopAlarm,
                  icon: const Icon(Icons.stop),
                  label: const Text('Matikan alarm'),
                ),
              ],
              if (_isAndroid) ...[
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _isRunning ? null : _pickAlarm,
                  icon: const Icon(Icons.music_note),
                  label: Text(
                    _alarmName == null
                        ? 'Pilih file MP3 alarm'
                        : 'Ganti file MP3',
                  ),
                ),
                if (_alarmName != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Alarm: $_alarmName',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xff687083)),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Gunakan alarm bawaan',
                        onPressed: _isRunning ? null : _removeAlarm,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ] else
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Android hanya meminta akses ke file yang Anda pilih.',
                      style: TextStyle(color: Color(0xff687083), fontSize: 12),
                    ),
                  ),
              ],
              if (availableTasks.isEmpty) ...[
                const SizedBox(height: 22),
                const Text(
                  'Belum ada tugas aktif. Tambahkan tugas atau mulai sesi fokus bebas.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xff687083)),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
