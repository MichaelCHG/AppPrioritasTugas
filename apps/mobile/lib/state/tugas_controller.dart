import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../data/tugas_repository.dart';
import '../models/tugas.dart';
import '../services/app_log.dart';
import '../services/task_reminder_service.dart';

class TugasController extends ChangeNotifier {
  TugasController(this._repository);

  final TugasRepository _repository;
  final List<Tugas> _tugas = [];

  List<Tugas> get tugas => List.unmodifiable(_tugas);
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get isEmpty => !_isLoading && _error == null && _tugas.isEmpty;
  String? get error => _error;
  String? get submitError => _submitError;

  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _error;
  String? _submitError;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final hasil = await _repository.getAll();
      _tugas
        ..clear()
        ..addAll(hasil);
      for (final task in hasil) {
        if (task.status != StatusTugas.selesai) {
          await TaskReminderService.instance.scheduleTask(task);
        }
      }
    } catch (error, stackTrace) {
      logAppError('Failed to load tasks', error, stackTrace);
      _error = _loadErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _loadErrorMessage(Object error) {
    if (error is FormatException) {
      return 'Data tugas di Firestore tidak sesuai format. Periksa dokumen tugas di database.';
    }
    if (error is! FirebaseException) {
      return 'Data belum dapat dimuat dari Firebase (${error.runtimeType}).';
    }
    return switch (error.code) {
      'permission-denied' => 'Akses Firestore ditolak. Pastikan firestore.rules sudah dipublikasikan ke proyek Firebase.',
      'failed-precondition' || 'not-found' => 'Database Cloud Firestore belum siap. Periksa konfigurasi database di Firebase Console.',
      'unauthenticated' =>
        'Sesi Firebase tidak valid. Keluar lalu masuk kembali.',
      'unavailable' || 'deadline-exceeded' || 'network-request-failed' => 'Firebase tidak dapat dihubungi. Periksa koneksi internet lalu coba lagi.',
      _ => 'Data belum dapat dimuat dari Firebase (kode: ${error.code}).',
    };
  }

  Future<bool> save(Tugas tugas, {Tugas? existing}) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();
    try {
      if (existing == null) {
        final savedTask = await _repository.add(tugas);
        _tugas.add(savedTask);
        await TaskReminderService.instance.scheduleTask(
          savedTask,
          requestPermission: true,
        );
      } else {
        tugas.id = existing.id;
        await _repository.update(tugas);
        final index = _tugas.indexOf(existing);
        if (index >= 0) _tugas[index] = tugas;
        if (tugas.status == StatusTugas.selesai) {
          await TaskReminderService.instance.cancelTask(tugas);
        } else {
          await TaskReminderService.instance.scheduleTask(
            tugas,
            requestPermission: true,
          );
        }
      }
      return true;
    } catch (error, stackTrace) {
      logAppError('Failed to save task', error, stackTrace);
      _submitError = 'Gagal menyimpan tugas. Silakan coba lagi.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> toggleStatus(Tugas tugas) async {
    return setStatus(
      tugas,
      tugas.status == StatusTugas.selesai
          ? StatusTugas.belum
          : StatusTugas.selesai,
    );
  }

  Future<bool> setStatus(Tugas tugas, StatusTugas status) async {
    final statusLama = tugas.status;
    tugas.status = status;
    notifyListeners();
    try {
      await _repository.update(tugas);
      if (status == StatusTugas.selesai) {
        await TaskReminderService.instance.cancelTask(tugas);
      } else {
        await TaskReminderService.instance.scheduleTask(
          tugas,
          requestPermission: true,
        );
      }
      return true;
    } catch (error, stackTrace) {
      logAppError('Failed to update task status', error, stackTrace);
      tugas.status = statusLama;
      notifyListeners();
      return false;
    }
  }

  Future<bool> delete(Tugas tugas) async {
    try {
      await _repository.delete(tugas);
      await TaskReminderService.instance.cancelTask(tugas);
      _tugas.remove(tugas);
      notifyListeners();
      return true;
    } catch (error, stackTrace) {
      logAppError('Failed to delete task', error, stackTrace);
      return false;
    }
  }

  Future<bool> deleteCompletedHistory() async {
    final completedTasks = _tugas
        .where((task) => task.status == StatusTugas.selesai)
        .toList();
    var deletedAny = false;
    try {
      for (final task in completedTasks) {
        await _repository.delete(task);
        _tugas.remove(task);
        deletedAny = true;
      }
      return true;
    } catch (error, stackTrace) {
      logAppError('Failed to delete completed task history', error, stackTrace);
      return false;
    } finally {
      if (deletedAny) notifyListeners();
    }
  }
}
