// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prioritas_tugas/data/tugas_repository.dart';
import 'package:prioritas_tugas/screens/dashboard_screen.dart';
import 'package:prioritas_tugas/models/tugas.dart';

void main() {
  testWidgets('Menampilkan beranda prioritas tugas', (
    WidgetTester tester,
  ) async {
    final repository = MemoryTugasRepository([
      Tugas(
        nama: 'Membuat rancangan aplikasi mobile',
        mataKuliah: 'Pemrograman Mobile',
        deadline: DateTime(2026, 9, 18),
        prioritas: 3,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(home: BerandaPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Prioritas Tugas'), findsOneWidget);
    expect(find.text('Membuat rancangan aplikasi mobile'), findsOneWidget);
    expect(find.text('Tambah tugas'), findsOneWidget);
  });
  testWidgets('menampilkan loading awal lalu data berhasil dimuat', (
    WidgetTester tester,
  ) async {
    final load = Completer<List<Tugas>>();
    final repository = _TestTugasRepository(loadResult: load.future);

    await _render(tester, repository);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    load.complete([_sampleTask()]);
    await tester.pumpAndSettle();
    expect(find.text('Membuat rancangan aplikasi'), findsOneWidget);
  });

  testWidgets('menampilkan data tugas yang berhasil dimuat', (
    WidgetTester tester,
  ) async {
    await _render(tester, _TestTugasRepository(initial: [_sampleTask()]));
    await tester.pumpAndSettle();

    expect(find.text('Prioritas Tugas'), findsOneWidget);
    expect(find.text('Membuat rancangan aplikasi'), findsOneWidget);
    expect(find.text('Tambah tugas'), findsOneWidget);
    await expectLater(
      find.byType(BerandaPage),
      matchesGoldenFile('dashboard-loaded.png'),
    );
  });

  testWidgets('menampilkan pengingat tugas yang jatuh tempo dalam satu jam', (
    WidgetTester tester,
  ) async {
    final task = _sampleTask()
      ..deadline = DateTime.now().add(const Duration(minutes: 30));
    await _render(tester, _TestTugasRepository(initial: [task]));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('deadline-popup')), findsOneWidget);
    expect(find.textContaining('Membuat rancangan aplikasi'), findsWidgets);
    await tester.pump(const Duration(seconds: 7));
    expect(find.byKey(const Key('deadline-popup')), findsNothing);
  });

  testWidgets('dashboard menandai jumlah tugas yang belum selesai', (
    WidgetTester tester,
  ) async {
    await _render(tester, _TestTugasRepository(initial: [_sampleTask()]));
    await tester.pumpAndSettle();

    expect(find.text('Belum selesai'), findsOneWidget);
    expect(find.byKey(const Key('unfinished-task-count')), findsOneWidget);
  });

  testWidgets('layout adaptif tidak overflow di layar kecil dan besar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _render(tester, _TestTugasRepository(initial: [_sampleTask()]));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1366, 900);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Membuat rancangan aplikasi'), findsOneWidget);
  });

  testWidgets('form tetap dapat digulir saat keyboard aktif', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await _render(tester, _TestTugasRepository());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah tugas'));
    await tester.pumpAndSettle();
    final nameField = find.byType(TextFormField).first;
    await tester.tap(nameField);
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();

    expect(tester.getRect(nameField).bottom, lessThanOrEqualTo(460));
    expect(tester.takeException(), isNull);
  });

  testWidgets('kontrol utama memiliki label aksesibilitas', (
    WidgetTester tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _render(tester, _TestTugasRepository(initial: [_sampleTask()]));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Checkbox>(find.byType(Checkbox).first).semanticLabel,
      'Tandai Membuat rancangan aplikasi selesai',
    );
    expect(find.bySemanticsLabel('Belum selesai: 1'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('navigasi membuka dan mengontrol sesi fokus', (
    WidgetTester tester,
  ) async {
    await _render(tester, _TestTugasRepository());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fokus'));
    await tester.pumpAndSettle();

    expect(find.text('Sesi fokus'), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);
    await tester.tap(find.text('Mulai fokus'));
    await tester.pump();
    expect(find.text('Jeda'), findsOneWidget);
    await tester.tap(find.text('Jeda'));
    await tester.pump();
    await tester.tap(find.text('Ulangi'));
    await tester.pump();
    expect(find.text('25:00'), findsOneWidget);
  });

  testWidgets('timer fokus tetap berjalan saat berpindah tab', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await _render(tester, _TestTugasRepository());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fokus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai fokus'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('25:00'), findsNothing);

    await tester.tap(find.text('Beranda'));
    await tester.pump();
    await tester.tap(find.text('Fokus'));
    await tester.pump();

    expect(find.text('Jeda'), findsOneWidget);
    expect(find.text('25:00'), findsNothing);
    await tester.tap(find.text('Jeda'));
    await tester.pump();
  });

  testWidgets('durasi sesi fokus dapat diatur dan disimpan', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await _render(tester, _TestTugasRepository());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fokus'));
    await tester.pumpAndSettle();

    final durationButton = find.text('Durasi: 25 menit');
    await tester.ensureVisible(durationButton);
    await tester.tap(durationButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('focus-duration-input')), '0');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(
      find.text('Masukkan durasi menit yang valid dan lebih dari 0.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('focus-duration-input')), '45');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('45:00'), findsOneWidget);
    expect(find.text('Durasi: 45 menit'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getInt('focus_session_duration_minutes'), 45);
  });

  testWidgets('pilihan Tidak Ada mengosongkan tugas fokus', (
    WidgetTester tester,
  ) async {
    await _render(tester, _TestTugasRepository(initial: [_sampleTask()]));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fokus'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tidak Ada').last);
    await tester.pumpAndSettle();

    expect(find.text('Tidak Ada'), findsOneWidget);
    expect(find.text('Tugas: Membuat rancangan aplikasi'), findsNothing);
  });

  testWidgets('menampilkan empty state saat belum ada tugas', (
    WidgetTester tester,
  ) async {
    await _render(tester, _TestTugasRepository());
    await tester.pumpAndSettle();

    expect(find.text('Belum ada tugas'), findsOneWidget);
    expect(
      find.text('Tambahkan tugas pertamamu untuk memulai.'),
      findsOneWidget,
    );
  });

  testWidgets('menampilkan error dan memuat ulang setelah retry', (
    WidgetTester tester,
  ) async {
    final repository = _TestTugasRepository(loadFailures: 1);
    await _render(tester, repository);
    await tester.pumpAndSettle();

    expect(
      find.text('Data belum dapat dimuat dari Firebase (StateError).'),
      findsOneWidget,
    );
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada tugas'), findsOneWidget);
    expect(repository.loadCalls, 2);
  });

  testWidgets('menjelaskan jika aturan Firestore menolak akses', (
    WidgetTester tester,
  ) async {
    final repository = _TestTugasRepository(
      loadError: FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      ),
    );
    await _render(tester, repository);
    await tester.pumpAndSettle();

    expect(find.textContaining('firestore.rules'), findsOneWidget);
  });

  testWidgets('menjelaskan jika format dokumen Firestore tidak valid', (
    WidgetTester tester,
  ) async {
    final repository = _TestTugasRepository(
      loadError: const FormatException('Invalid task format'),
    );
    await _render(tester, repository);
    await tester.pumpAndSettle();

    expect(find.textContaining('tidak sesuai format'), findsOneWidget);
  });

  testWidgets('menampilkan validasi ketika nama tugas kosong', (
    WidgetTester tester,
  ) async {
    await _render(tester, _TestTugasRepository());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah tugas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Nama tugas wajib diisi'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('submit menampilkan loading dan mencegah tap ganda', (
    WidgetTester tester,
  ) async {
    final add = Completer<Tugas>();
    final repository = _TestTugasRepository(addResult: add.future);
    await _render(tester, repository);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah tugas'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Membuat rancangan aplikasi',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(find.byKey(const Key('submit-progress')), findsOneWidget);
    expect(repository.addCalls, 1);
    final saveButton = tester.widget<FilledButton>(
      find.ancestor(
        of: find.byKey(const Key('submit-progress')),
        matching: find.byType(FilledButton),
      ),
    );
    expect(saveButton.onPressed, isNull);
    await tester.tap(find.byKey(const Key('submit-progress')));
    expect(repository.addCalls, 1);

    add.complete(_sampleTask());
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('form menyimpan catatan bersama tugas', (
    WidgetTester tester,
  ) async {
    final repository = _TestTugasRepository();
    await _render(tester, repository);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah tugas'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Laporan akhir');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'Sertakan referensi jurnal',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(repository.items.single.catatan, 'Sertakan referensi jurnal');
    expect(repository.items.single.kesulitan, 2);
    expect(find.text('Tugas berhasil ditambahkan.'), findsOneWidget);
  });

  testWidgets('membatalkan penyelesaian menjaga tugas di daftar aktif', (
    WidgetTester tester,
  ) async {
    await _render(tester, _TestTugasRepository(initial: [_sampleTask()]));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(find.text('Selesaikan tugas?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.text('Membuat rancangan aplikasi'), findsOneWidget);
    expect(find.byKey(const Key('unfinished-task-count')), findsOneWidget);
  });

  testWidgets('konfirmasi selesai memindahkan tugas ke riwayat', (
    WidgetTester tester,
  ) async {
    final repository = _TestTugasRepository(initial: [_sampleTask()]);
    await _render(tester, repository);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesaikan'));
    await tester.pumpAndSettle();

    expect(find.text('Membuat rancangan aplikasi'), findsNothing);
    expect(find.byKey(const Key('unfinished-task-count')), findsNothing);
    expect(repository.items.single.status, StatusTugas.selesai);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat tugas selesai'), findsOneWidget);
    expect(find.text('Membuat rancangan aplikasi'), findsOneWidget);
  });

  testWidgets('menu riwayat menghapus semua tugas selesai saja', (
    WidgetTester tester,
  ) async {
    final completed = _sampleTask()
      ..id = 'completed'
      ..status = StatusTugas.selesai;
    final active = _sampleTask()
      ..id = 'active'
      ..nama = 'Tugas aktif';
    final repository = _TestTugasRepository(initial: [completed, active]);
    await _render(tester, repository);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus semua riwayat tugas'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus semua riwayat?'), findsOneWidget);
    await tester.tap(find.text('Hapus semua'));
    await tester.pumpAndSettle();

    expect(repository.items, [active]);
    expect(find.text('Membuat rancangan aplikasi'), findsNothing);
    expect(find.text('Semua riwayat tugas berhasil dihapus.'), findsOneWidget);
  });

  testWidgets('membatalkan dialog hapus akun tidak menghapus data', (
    WidgetTester tester,
  ) async {
    final repository = _TestTugasRepository(initial: [_sampleTask()]);
    var deletionRequested = false;
    await tester.pumpWidget(
      MaterialApp(
        home: BerandaPage(
          repository: repository,
          onDeleteAccount: (_) async => deletionRequested = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus akun'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus akun secara permanen?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(deletionRequested, isFalse);
    expect(repository.items, hasLength(1));
  });

  testWidgets('konfirmasi hapus akun memanggil penghapusan data akun', (
    WidgetTester tester,
  ) async {
    final repository = _TestTugasRepository(initial: [_sampleTask()]);
    String? receivedPassword;
    await tester.pumpWidget(
      MaterialApp(
        home: BerandaPage(
          repository: repository,
          onDeleteAccount: (password) async {
            receivedPassword = password;
            await repository.deleteAll();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus akun'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('delete-account-password')),
      'password-ku',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus akun'));
    await tester.pumpAndSettle();

    expect(receivedPassword, 'password-ku');
    expect(repository.items, isEmpty);
  });
}

Future<void> _render(WidgetTester tester, TugasRepository repository) async {
  await tester.pumpWidget(
    MaterialApp(home: BerandaPage(repository: repository)),
  );
}

Tugas _sampleTask() => Tugas(
  id: 'task-1',
  nama: 'Membuat rancangan aplikasi',
  mataKuliah: 'Pemrograman Mobile',
  deadline: DateTime(2026, 10, 10),
  prioritas: 3,
);

class _TestTugasRepository implements TugasRepository {
  _TestTugasRepository({
    List<Tugas>? initial,
    this.loadResult,
    this.addResult,
    this.loadFailures = 0,
    this.loadError,
  }) : items = [...?initial];

  final List<Tugas> items;
  final Future<List<Tugas>>? loadResult;
  final Future<Tugas>? addResult;
  final Object? loadError;
  int loadFailures;
  int loadCalls = 0;
  int addCalls = 0;

  @override
  Future<List<Tugas>> getAll() async {
    loadCalls++;
    if (loadError != null) throw loadError!;
    if (loadFailures > 0) {
      loadFailures--;
      throw StateError('Simulated load failure');
    }
    if (loadResult != null) return loadResult!;
    return [...items];
  }

  @override
  Future<Tugas> add(Tugas tugas) async {
    addCalls++;
    if (addResult != null) return addResult!;
    tugas.id ??= 'task-${items.length + 1}';
    items.add(tugas);
    return tugas;
  }

  @override
  Future<void> delete(Tugas tugas) async => items.remove(tugas);

  @override
  Future<void> deleteAll() async => items.clear();

  @override
  Future<void> update(Tugas tugas) async {}
}
