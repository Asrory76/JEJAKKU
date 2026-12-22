import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:login_5/main.dart';
import 'package:login_5/models/vehicle_model.dart';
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
}
