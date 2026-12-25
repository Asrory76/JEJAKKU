import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:login_5/main.dart';
import 'package:login_5/models/vehicle_model.dart';
import 'package:login_5/screens/home/home_screen.dart';
import 'package:login_5/screens/tracking/tracking_screen.dart';
import 'package:login_5/services/api_service.dart';
import 'package:login_5/services/background_alert_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'G-Force threshold, Tilt Angle threshold, and Zero-Tilt calibration respond immediately',
    () async {
      // Reset ke konfigurasi Normal (1.28 G, 18 derajat, titik nol 0 derajat)
      await BackgroundAlertService.syncConfig(
        shakeEnabled: true,
        shakeThresholdG: 1.28,
        shakeTiltDeg: 18.0,
        zeroTiltOffsetDeg: 0.0,
        shakeBuzzerEnabled: true,
      );

      // Kasus 1: Motor diam (1.06 G) tetapi dimiringkan 14.5 derajat
      const tiltedBike = VehicleModel(
        id: 1,
        name: 'Honda Vario 160 (ESP32)',
        plate: 'AB 1234 XY',
        isMotor: true,
        status: 'connected',
        telemetry: <String, dynamic>{
          'isOnline': true,
          'mpuOk': true,
          'crashAlert': false,
          'impactG': 1.06,
          'tiltDeg': 14.5,
          'speedKmh': 0.0,
        },
      );

      // Di bawah ambang Normal (18 derajat) -> tidak terpicu
      expect(tiltedBike.shakeAlert, isFalse);

      // Turunkan hanya ambang Sudut Miring ke 12 derajat -> langsung terpicu!
      BackgroundAlertService.previewThresholds(shakeTiltDeg: 12.0);
      expect(tiltedBike.shakeAlert, isTrue);
      expect(
        BackgroundAlertService.describeTrigger(
          impactG: tiltedBike.impactG,
          tiltDeg: tiltedBike.tiltDeg,
        ),
        contains('Sudut miring 14.5° melewati ambang 12°'),
      );

      // Kalibrasi sudut diam parkir ke 14.5 derajat -> latch bersih & kembali aman!
      BackgroundAlertService.previewThresholds(zeroTiltOffsetDeg: 14.5);
      expect(tiltedBike.shakeAlert, isFalse);

      // Jika dimiringkan lagi menjadi 27.5 derajat (selisih 13 derajat >= 12 derajat) -> terpicu!
      final moreTiltedBike = tiltedBike.copyWith(
        telemetry: <String, dynamic>{
          ...?tiltedBike.telemetry,
          'tiltDeg': 27.5,
        },
      );
      expect(moreTiltedBike.shakeAlert, isTrue);

      // Kasus 2: Uji perubahan ambang G-Force (guncangan ringan 1.18 G pada sudut 3.3 derajat)
      BackgroundAlertService.previewThresholds(
        shakeThresholdG: 1.28,
        shakeTiltDeg: 18.0,
        zeroTiltOffsetDeg: 0.0,
      );
      const lightShakeBike = VehicleModel(
        id: 1,
        name: 'Honda Vario 160 (ESP32)',
        plate: 'AB 1234 XY',
        isMotor: true,
        status: 'connected',
        telemetry: <String, dynamic>{
          'isOnline': true,
          'mpuOk': true,
          'crashAlert': false,
          'impactG': 1.18,
          'tiltDeg': 3.3,
          'speedKmh': 0.0,
        },
      );

      expect(lightShakeBike.shakeAlert, isFalse);

      // Ubah ke Sangat Sensitif (1.14 G) -> langsung terpicu!
      BackgroundAlertService.previewThresholds(shakeThresholdG: 1.14);
      expect(lightShakeBike.shakeAlert, isTrue);
      expect(
        BackgroundAlertService.describeTrigger(
          impactG: lightShakeBike.impactG,
          tiltDeg: lightShakeBike.tiltDeg,
        ),
        contains('G-Force 1.18 G melewati ambang 1.14 G'),
      );

      // Naikkan ke Tahan Getar (1.65 G) -> latch 6 detik langsung di-reset & kembali aman!
      BackgroundAlertService.previewThresholds(
        shakeThresholdG: 1.65,
        shakeTiltDeg: 30.0,
      );
      expect(lightShakeBike.shakeAlert, isFalse);
    },
  );

  testWidgets(
    'Interactive click-through across mobile (390x844) and desktop (1280x800) breakpoints',
    (WidgetTester tester) async {
      const channel = MethodChannel('com.example.jejakku_demo/alert_monitor');
      const secureStorageChannel =
          MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
      final memStorage = <String, String>{};

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, (call) async {
        final args = (call.arguments as Map?)?.cast<String, dynamic>() ?? {};
        final key = args['key'] as String?;
        switch (call.method) {
          case 'write':
            if (key != null) memStorage[key] = args['value']?.toString() ?? '';
            return null;
          case 'read':
            return key != null ? memStorage[key] : null;
          case 'delete':
            if (key != null) memStorage.remove(key);
            return null;
          case 'deleteAll':
            memStorage.clear();
            return null;
          default:
            return null;
        }
      });

      String? lastMethodCalled;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        lastMethodCalled = call.method;
        if (call.method == 'getSettings') {
          return <String, dynamic>{
            'shakeEnabled': true,
            'shakeThresholdG': 1.28,
            'shakeTiltDeg': 18.0,
            'zeroTiltOffsetDeg': 0.0,
            'shakeBuzzerEnabled': true,
            'notificationGranted': true,
          };
        }
        return true;
      });

      ApiService.useLocalDatabase = true;

      for (final viewport in [
        const Size(390, 844),
        const Size(1280, 800),
      ]) {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();

        expect(find.text('JEJAKKU'), findsOneWidget);
        expect(find.text('Masuk ke Aplikasi'), findsOneWidget);

        // 1. Klik Lupa password? -> membuka dialog Pemulihan Akses Akun & tutup
        await tester.tap(find.text('Lupa password?'));
        await tester.pumpAndSettle();
        expect(find.text('Pemulihan Akses Akun'), findsOneWidget);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        // 2. Klik Daftar Akun -> navigasi ke Buat Akun Baru, uji validasi form kosong, lalu kembali
        final daftarBtn = find.text('Daftar Akun');
        await tester.ensureVisible(daftarBtn);
        await tester.tap(daftarBtn);
        await tester.pumpAndSettle();
        expect(find.text('Buat Akun Baru'), findsOneWidget);
        final submitReg = find.text('Daftar Sekarang');
        await tester.ensureVisible(submitReg);
        await tester.tap(submitReg);
        await tester.pumpAndSettle();
        expect(find.text('Semua kolom wajib diisi.'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        final backLogin = find.text('Masuk di sini');
        await tester.ensureVisible(backLogin);
        await tester.tap(backLogin);
        await tester.pumpAndSettle();

        // 3. Masuk ke HomePage dengan akun lokal
        final loginBtn = find.text('Masuk ke Aplikasi');
        await tester.ensureVisible(loginBtn);
        await tester.tap(loginBtn);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.text('Menu & Kontrol Armada'), findsOneWidget);

        // 4. Buka lembar kontrol Alarm GPS & tutup
        final alarmTile = find.text('Alarm');
        await tester.ensureVisible(alarmTile);
        await tester.tap(alarmTile);
        await tester.pumpAndSettle();
        expect(find.text('Alarm GPS & Anti-Geser'), findsOneWidget);
        final tutupBtn = find.text('Tutup');
        await tester.ensureVisible(tutupBtn);
        await tester.tap(tutupBtn);
        await tester.pumpAndSettle();

        // 5. Buka lembar Sensitivitas Guncangan & Kemiringan, uji preset & slider G-Force + Sudut Miring
        final shakeTile = find.byIcon(Icons.vibration_rounded);
        await tester.ensureVisible(shakeTile);
        await tester.tap(shakeTile);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        expect(
          find.text('Sensitivitas Guncangan & Kemiringan'),
          findsOneWidget,
        );

        final sangatSensitifPreset = find.text('Sangat Sensitif');
        await tester.ensureVisible(sangatSensitifPreset);
        await tester.tap(sangatSensitifPreset);
        await tester.pumpAndSettle();
        expect(
          BackgroundAlertService.currentThresholdG,
          closeTo(1.14, 0.01),
        );
        expect(
          BackgroundAlertService.currentTiltDeg,
          closeTo(8.0, 0.1),
        );

        // Uji juga kalibrasi sudut diam & tombol Selesai
        final kalibrasiBtn = find.byIcon(Icons.compass_calibration_rounded);
        await tester.ensureVisible(kalibrasiBtn);
        await tester.tap(kalibrasiBtn);
        await tester.pumpAndSettle();

        final selesaiBtn = find.text('Selesai');
        await tester.ensureVisible(selesaiBtn);
        await tester.tap(selesaiBtn);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Sensitivitas guncangan disimpan: Sangat Sensitif (1.14 G • 8°)',
          ),
          findsOneWidget,
        );
        ScaffoldMessenger.of(
          tester.element(find.byType(Scaffold).first),
        ).clearSnackBars();
        await tester.pumpAndSettle();

        // 5b. Uji pintasan GMaps pada kartu Lokasi Terakhir di Beranda
        final gmapsHomeBtn = find.text('GMaps');
        await tester.ensureVisible(gmapsHomeBtn);
        await tester.tap(gmapsHomeBtn);
        await tester.pumpAndSettle();
        expect(lastMethodCalled, equals('openGoogleMaps'));

        // 6. Pindah tab navigasi bawah: Radar GPS -> uji filter Motor/Mobil
        await tester.tap(find.byIcon(Icons.radar_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Kendaraan Saya'), findsOneWidget);
        await tester.tap(find.text('Motor'));
        await tester.pumpAndSettle();

        // 7. Pindah tab Akun -> Keluar dari Akun
        await tester.tap(find.byIcon(Icons.person_outline_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Pengaturan'), findsOneWidget);

        final logoutBtn = find.text('Keluar dari Akun');
        await tester.ensureVisible(logoutBtn);
        await tester.tap(logoutBtn);
        await tester.pumpAndSettle();
        expect(find.text('Konfirmasi Keluar'), findsOneWidget);
        await tester.tap(find.text('Keluar'));
        await tester.pumpAndSettle();
      }

      addTearDown(tester.view.reset);
    },
  );

  testWidgets(
    'TrackingPage: Parkir dan Cari Motor berfungsi (mode offline)',
    (WidgetTester tester) async {
      const channel = MethodChannel('com.example.jejakku_demo/alert_monitor');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getSettings') {
          return <String, dynamic>{
            'shakeEnabled': true,
            'shakeThresholdG': 1.28,
            'shakeTiltDeg': 18.0,
            'zeroTiltOffsetDeg': 0.0,
            'shakeBuzzerEnabled': true,
            'notificationGranted': true,
          };
        }
        return true;
      });

      ApiService.useLocalDatabase = true;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: TrackingPage(
            vehicle: VehicleModel(
              id: 1,
              name: 'Honda Vario 160',
              plate: 'AB 1234 XY',
              isMotor: true,
              status: 'connected',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      tester.takeException();

      expect(find.text('Lainnya'), findsNothing);
      expect(find.text('Parkir'), findsOneWidget);
      expect(find.text('Cari Motor'), findsOneWidget);

      await tester.tap(find.text('Parkir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      tester.takeException();
      expect(find.text('Terkunci'), findsOneWidget);
      expect(
        find.text('Kunci Parkir (Anti-Maling) DIAKTIFKAN!'),
        findsOneWidget,
      );

      // Pastikan status tetap Terkunci setelah polling berjalan
      await tester.pump(const Duration(seconds: 3));
      tester.takeException();
      expect(find.text('Terkunci'), findsOneWidget);

      // Bersihkan snackbar yang menutupi tombol bawah sebelum mengetuk lagi
      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold).first),
      ).removeCurrentSnackBar();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Matikan kunci parkir
      await tester.tap(find.text('Terkunci'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      tester.takeException();
      expect(find.text('Parkir'), findsOneWidget);

      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold).first),
      ).removeCurrentSnackBar();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Uji tombol Cari Motor
      await tester.tap(find.text('Cari Motor'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      tester.takeException();
      expect(find.text('Bunyi...'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 2500));
      tester.takeException();
      expect(find.text('Cari Motor'), findsOneWidget);

      // Lepas widget & hentikan timer polling
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
      tester.takeException();
    },
  );

  testWidgets(
    'Tambah armada dan pilih motor aktif di Beranda & Akun',
    (WidgetTester tester) async {
      const channel = MethodChannel('com.example.jejakku_demo/alert_monitor');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getSettings') {
          return <String, dynamic>{
            'shakeEnabled': true,
            'shakeThresholdG': 1.28,
            'shakeTiltDeg': 18.0,
            'zeroTiltOffsetDeg': 0.0,
            'shakeBuzzerEnabled': true,
            'notificationGranted': true,
          };
        }
        return true;
      });

      ApiService.useLocalDatabase = true;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      addTearDown(() async {
        final list = await ApiService.getVehicles();
        for (final v in list) {
          if (v.name == 'Yamaha NMAX' && v.id != null) {
            await ApiService.deleteVehicle(v.id!);
          }
        }
      });

      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Pilih Armada (2)'), findsOneWidget);
      expect(find.text('AB 1234 XY'), findsOneWidget);

      // Pilih Toyota Avanza dari pemilih armada di Beranda
      final avanzaChip = find.text('Toyota Avanza');
      await tester.ensureVisible(avanzaChip);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(avanzaChip);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('AB 5678 CD'), findsOneWidget);

      // Pindah ke tab Akun dan tambah motor baru
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pump(const Duration(milliseconds: 200));

      final tambahArmadaBtn = find.text('Tambah Armada');
      await tester.ensureVisible(tambahArmadaBtn);
      await tester.tap(tambahArmadaBtn);
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Motor'), findsOneWidget);
      expect(find.text('Mobil'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Nama Kendaraan'),
        'Yamaha NMAX',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Nomor Kendaraan'),
        'AB 9999 ZZ',
      );

      await tester.tap(find.text('Tambah'));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Yamaha NMAX'), findsOneWidget);
      expect(find.text('Aktif'), findsOneWidget);

      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold).first),
      ).clearSnackBars();
      await tester.pump(const Duration(milliseconds: 200));

      // Kembali ke Beranda: motor yang baru ditambah langsung aktif
      await tester.tap(find.byIcon(Icons.grid_view_outlined));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Pilih Armada (3)'), findsOneWidget);
      expect(find.text('AB 9999 ZZ'), findsOneWidget);

      // Beralih ke Honda Vario 160 lalu kembali ke Yamaha NMAX
      final varioChip = find.text('Honda Vario 160');
      await tester.ensureVisible(varioChip);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(varioChip);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('AB 1234 XY'), findsOneWidget);

      final nmaxChip = find.text('Yamaha NMAX');
      await tester.ensureVisible(nmaxChip);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(nmaxChip);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('AB 9999 ZZ'), findsOneWidget);

      // Lepas widget untuk menghentikan timer periodik HomePage
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'CRUD Armada: tambah, edit, dan hapus kendaraan di Akun',
    (WidgetTester tester) async {
      const channel = MethodChannel('com.example.jejakku_demo/alert_monitor');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getSettings') {
          return <String, dynamic>{
            'shakeEnabled': true,
            'shakeThresholdG': 1.28,
            'shakeTiltDeg': 18.0,
            'zeroTiltOffsetDeg': 0.0,
            'shakeBuzzerEnabled': true,
            'notificationGranted': true,
          };
        }
        return true;
      });

      ApiService.useLocalDatabase = true;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      addTearDown(() async {
        final list = await ApiService.getVehicles();
        for (final v in list) {
          if ((v.name == 'Yamaha NMAX' || v.name == 'Yamaha Aerox 155') &&
              v.id != null) {
            await ApiService.deleteVehicle(v.id!);
          }
        }
      });

      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      await tester.pump(const Duration(milliseconds: 400));

      // Pindah ke tab Akun & tambah kendaraan (Create)
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pump(const Duration(milliseconds: 200));

      final tambahArmadaBtn = find.text('Tambah Armada');
      await tester.ensureVisible(tambahArmadaBtn);
      await tester.tap(tambahArmadaBtn);
      await tester.pump(const Duration(milliseconds: 200));

      await tester.enterText(
        find.widgetWithText(TextField, 'Nama Kendaraan'),
        'Yamaha NMAX',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Nomor Kendaraan'),
        'AB 9999 ZZ',
      );
      await tester.tap(find.text('Tambah'));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Yamaha NMAX'), findsOneWidget);
      expect(find.text('AB 9999 ZZ'), findsOneWidget);

      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold).first),
      ).removeCurrentSnackBar();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Edit kendaraan (Update)
      final menuBtn = find.byTooltip('Kelola Armada').last;
      await tester.ensureVisible(menuBtn);
      await tester.tap(menuBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Edit Armada'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Edit Armada'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Nama Kendaraan'),
        'Yamaha Aerox 155',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Nomor Kendaraan'),
        'AB 8888 YY',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Yamaha Aerox 155'), findsOneWidget);
      expect(find.text('AB 8888 YY'), findsOneWidget);
      expect(find.text('Yamaha NMAX'), findsNothing);

      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold).first),
      ).removeCurrentSnackBar();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Hapus kendaraan (Delete)
      final menuBtnAfterEdit = find.byTooltip('Kelola Armada').last;
      await tester.ensureVisible(menuBtnAfterEdit);
      await tester.tap(menuBtnAfterEdit);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Hapus Armada'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Hapus Armada?'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Yamaha Aerox 155'), findsNothing);

      // Pastikan Beranda kembali ke armada tersisa (2 kendaraan)
      await tester.tap(find.byIcon(Icons.grid_view_outlined));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Pilih Armada (2)'), findsOneWidget);
      expect(find.text('AB 1234 XY'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    },
  );
}
