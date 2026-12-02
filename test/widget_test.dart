import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_samsung_pay/core/routes/route_names.dart';
import 'package:google_samsung_pay/core/widgets/organisms/card_widgets.dart';
import 'package:google_samsung_pay/features/card_registration/presentation/provider/card.provider.dart';
import 'package:google_samsung_pay/features/payment/presentation/provider/payment.provider.dart';
import 'package:google_samsung_pay/main.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('App boots to the 11-screen list', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('Đăng ký thẻ'), findsWidgets);
    expect(find.text('01'), findsOneWidget);
    // Màn 11 nằm dưới fold của ListView — scroll xuống mới thấy.
    await tester.scrollUntilVisible(find.text('11'), 500);
    await tester.pumpAndSettle();
    expect(find.text('11'), findsOneWidget);
    expect(find.text('Vân tay sai'), findsOneWidget);
  });

  // Hồi quy overflow màn OTP (03/09): 6 ô cố định 48px + gap 12px = 348px,
  // rộng hơn 342px nội dung của màn 390 nên Row tràn 6px, màn hẹp tràn
  // nhiều hơn. Bơm OtpBoxes ở các chiều rộng 320/360/390 và bắt mọi lỗi
  // FlutterError (overflow báo qua FlutterError.onError).
  testWidgets('OTP boxes do not overflow at 320/360/390 width',
      (WidgetTester tester) async {
    final errors = <FlutterErrorDetails>[];
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflow')) errors.add(details);
    };
    addTearDown(() => FlutterError.onError = oldOnError);

    for (final width in [320.0, 360.0, 390.0]) {
      final controllers =
          List.generate(6, (_) => TextEditingController(text: '4'));
      addTearDown(() {
        for (final c in controllers) {
          c.dispose();
        }
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width - 48, // trừ padding 2 bên 24 như FlowScreen
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OtpBoxes(controllers: controllers),
                    const SizedBox(height: 16),
                    const OtpBoxes(error: true, fixedDigits: '428516'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('4'), findsWidgets);
    }
    expect(errors, isEmpty);
  });

  // Hồi quy animation xòe thẻ màn 05 (kiểu clip "acre"): 2 thẻ bắt đầu
  // chồng khít, nghiêng 3D, trượt về giữa rồi tách ra với độ nảy lò xo.
  // Transform không đổi layout nên không được tràn hay lỗi trong lúc
  // animation chạy — bơm từng khung giữa animation và bắt FlutterError.
  testWidgets('Samsung Pay cards fan out without overflow',
      (WidgetTester tester) async {
    final errors = <FlutterErrorDetails>[];
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflow')) errors.add(details);
    };
    addTearDown(() => FlutterError.onError = oldOnError);

    // MyApp không tự kèm provider (main() mới bọc MultiProvider), nên test
    // này bọc lại như main(): Core (BaseApiServices) + Payment
    // (PaymentViewModel mà màn 05 watch). Không bọc thì màn 05 báo
    // ProviderNotFoundError và test fail.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ...CoreProvider.coreProviders,
          ...PaymentProvider.paymentProviders,
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    navigatorKey.currentState!.pushNamed(RouteNames.samsungPay);
    await tester.pump(); // bắt đầu animation xòe
    await tester.pump(const Duration(milliseconds: 300)); // giữa animation
    await tester.pump(const Duration(milliseconds: 600)); // qua 900ms
    await tester.pumpAndSettle();
    expect(find.text('Visa •• 4242 (mặc định)'), findsOneWidget);
    expect(find.text('Mastercard •• 5588'), findsOneWidget);
    expect(errors, isEmpty);
  });

  // Hồi quy stack xòe thẻ màn 02 (kiểu clip "acre", giống màn 05): 3 thẻ
  // bắt đầu chồng khít, nghiêng 3D, rồi xòe CHÉO với độ nảy lò xo —
  // thẻ mới đang gõ nằm trên cùng (live preview), Visa 4242 xuống-phải,
  // Mastercard 5588 xuống-trái (mỗi thẻ lệch ngang 36px + xuống 44px),
  // 2 thẻ đã lưu mờ đi nằm sau.
  testWidgets('Add card screen fans out 3 cards without overflow',
      (WidgetTester tester) async {
    final errors = <FlutterErrorDetails>[];
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflow')) errors.add(details);
    };
    addTearDown(() => FlutterError.onError = oldOnError);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ...CoreProvider.coreProviders,
          ...CardProvider.cardProviders,
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    navigatorKey.currentState!.pushNamed(RouteNames.addCard);
    await tester.pump(); // bắt đầu animation xòe
    await tester.pump(const Duration(milliseconds: 300)); // giữa animation
    await tester.pump(const Duration(milliseconds: 600)); // qua 900ms
    await tester.pumpAndSettle();
    // Số thẻ mới xuất hiện 3 lần: Text preview trên thẻ, EditableText của
    // ô nhập số thẻ, và hintText của ô đó (ẩn với opacity 0 nhưng vẫn có
    // trong cây widget) — nên chỉ assert là có, không assert đúng 1.
    expect(find.text('4242 4242 4242 4242'), findsWidgets); // thẻ mới
    expect(find.text('4242 •••• •••• 4242'), findsOneWidget); // Visa đã lưu
    expect(find.text('5588 •••• •••• 5588'), findsOneWidget); // MC đã lưu
    expect(errors, isEmpty);
  });

  // Hồi quy giữ-xoay thẻ màn 02: giữ thẻ mới kéo để nghiêng 3D theo tay,
  // buông ra lò xo trở về trạng thái bình thường (ma trận Transform về
  // lại đúng ma trận lúc nghỉ — identity + perspective).
  testWidgets('Hold card to tilt it, release springs back to normal',
      (WidgetTester tester) async {
    final restMatrix = Matrix4.identity()..setEntry(3, 2, 0.0016);
    bool isAtRest(Matrix4 m) {
      for (var i = 0; i < 16; i++) {
        if ((m.storage[i] - restMatrix.storage[i]).abs() > 1e-6) {
          return false;
        }
      }
      return true;
    }

    final errors = <FlutterErrorDetails>[];
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflow')) errors.add(details);
    };
    addTearDown(() => FlutterError.onError = oldOnError);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ...CoreProvider.coreProviders,
          ...CardProvider.cardProviders,
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    navigatorKey.currentState!.pushNamed(RouteNames.addCard);
    await tester.pumpAndSettle();

    final tiltFinder = find.byKey(const Key('hold-tilt'));
    expect(tiltFinder, findsOneWidget);
    Matrix4 tiltMatrix() => tester.widget<Transform>(tiltFinder).transform;
    expect(isAtRest(tiltMatrix()), isTrue);

    // Giữ thẻ kéo chéo: nghiêng 3D theo tay. Kéo bằng nhiều bước nhỏ
    // (như ngón tay thật) để gesture nhận đủ cập nhật; một cú nhảy
    // lớn duy nhất có thể thua scroll view trong gesture arena.
    final gesture = await tester.startGesture(tester.getCenter(tiltFinder));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(10, -7));
    }
    await tester.pump();
    // m00 = cos(góc lật) × 1.03: chỉ zoom lúc giữ thì m00 = 1.03,
    // nghiêng thật thì m00 < 1.02 — kiểm tra này bắt được cả trường
    // hợp kéo không vào (chỉ zoom mà không xoay).
    expect(tiltMatrix().storage[0], lessThan(1.02));
    expect(isAtRest(tiltMatrix()), isFalse);

    // Buông ra: lò xo trở về trạng thái bình thường.
    await gesture.up();
    await tester.pumpAndSettle();
    expect(isAtRest(tiltMatrix()), isTrue);
    expect(errors, isEmpty);
  });

  // Hồi quy lật thẻ màn 02: kéo ngang đủ xa lật 180° ra mặt sau (dải từ,
  // chữ ký, CVV), buông ra đứng yên ở mặt sau; kéo ngược lại lật về
  // mặt trước. Mặt sau chỉ hiện khi thẻ đã lật quá 90°. Kéo bằng nhiều
  // bước nhỏ như ngón tay thật (một cú nhảy lớn duy nhất có thể thua
  // scroll view trong gesture arena); tâm thẻ lấy một lần lúc chưa lật
  // vì getCenter trên Transform đã xoay 180° trả về điểm lệch.
  testWidgets('Drag card far to flip to its back and back to front',
      (WidgetTester tester) async {
    final errors = <FlutterErrorDetails>[];
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflow')) errors.add(details);
    };
    addTearDown(() => FlutterError.onError = oldOnError);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ...CoreProvider.coreProviders,
          ...CardProvider.cardProviders,
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    navigatorKey.currentState!.pushNamed(RouteNames.addCard);
    await tester.pumpAndSettle();

    final tiltFinder = find.byKey(const Key('hold-tilt'));
    expect(tiltFinder, findsOneWidget);
    final cardCenter = tester.getCenter(tiltFinder);
    // Lúc đầu mặt trước: mặt sau đang ẩn.
    expect(find.byKey(const Key('card-back')), findsNothing);

    // Kéo ngang 400px: góc lật ~1.8 rad (> 90°) → mặt sau hiện ra.
    var gesture = await tester.startGesture(cardCenter);
    for (var i = 0; i < 40; i++) {
      await gesture.moveBy(const Offset(10, 0));
    }
    await tester.pump();
    expect(find.byKey(const Key('card-back')), findsOneWidget);

    // Buông ra: nảy về mặt sau (±π), đứng yên ở đó.
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('card-back')), findsOneWidget);

    // Kéo ngược lại 400px: góc về ~1.34 rad (< 90°) → mặt trước.
    gesture = await tester.startGesture(cardCenter);
    for (var i = 0; i < 40; i++) {
      await gesture.moveBy(const Offset(-10, 0));
    }
    await tester.pump();
    expect(find.byKey(const Key('card-back')), findsNothing);

    // Buông ra: nảy về mặt trước (0).
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('card-back')), findsNothing);
    expect(errors, isEmpty);
  });

  // Hồi quy xoay 360° màn 02: kéo ngang liên tục đủ một vòng thì thẻ
  // quay hết 360° — qua mặt sau rồi về lại mặt trước (mặt sau ẩn đi),
  // buông ra nảy về đúng một vòng tròn (2π), đứng yên ở mặt trước.
  testWidgets('Drag far enough to spin the card a full 360-degree turn',
      (WidgetTester tester) async {
    final errors = <FlutterErrorDetails>[];
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflow')) errors.add(details);
    };
    addTearDown(() => FlutterError.onError = oldOnError);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ...CoreProvider.coreProviders,
          ...CardProvider.cardProviders,
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    navigatorKey.currentState!.pushNamed(RouteNames.addCard);
    await tester.pumpAndSettle();

    final tiltFinder = find.byKey(const Key('hold-tilt'));
    expect(tiltFinder, findsOneWidget);
    final cardCenter = tester.getCenter(tiltFinder);
    Matrix4 tiltMatrix() => tester.widget<Transform>(tiltFinder).transform;

    // Kéo ngang 1400px bằng nhiều bước nhỏ: góc lật ~6.8 rad (hơn một
    // vòng 2π ≈ 6.28) — đã qua mặt sau và về lại mặt trước.
    final gesture = await tester.startGesture(cardCenter);
    for (var i = 0; i < 140; i++) {
      await gesture.moveBy(const Offset(10, 0));
    }
    await tester.pump();
    // Đang ở mặt trước trở lại: mặt sau ẩn, ma trận hướng về trước
    // (m00 = cos(góc) × 1.03 > 0; ở mặt sau thì m00 ≈ -1.03).
    expect(find.byKey(const Key('card-back')), findsNothing);
    expect(tiltMatrix().storage[0], greaterThan(0));

    // Buông ra: nảy về đúng một vòng tròn (2π), đứng yên ở mặt trước.
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('card-back')), findsNothing);
    expect(errors, isEmpty);
  });

  // Hồi quy vuốt nhanh (flick) màn 02: vuốt nhanh qua thẻ thì lật luôn
  // sang mặt kia mà không cần kéo hết quãng đường; vuốt ngược lại thì
  // lật về. Dùng flingFrom với tâm thẻ đã lấy từ trước (getCenter trên
  // Transform đã lật sẽ trả về điểm lệch).
  testWidgets('Flick the card to flip it to the other side',
      (WidgetTester tester) async {
    final errors = <FlutterErrorDetails>[];
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflow')) errors.add(details);
    };
    addTearDown(() => FlutterError.onError = oldOnError);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ...CoreProvider.coreProviders,
          ...CardProvider.cardProviders,
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    navigatorKey.currentState!.pushNamed(RouteNames.addCard);
    await tester.pumpAndSettle();

    final tiltFinder = find.byKey(const Key('hold-tilt'));
    expect(tiltFinder, findsOneWidget);
    final cardCenter = tester.getCenter(tiltFinder);
    final backFinder = find.byKey(const Key('card-back'));
    expect(backFinder, findsNothing);

    // Vuốt nhanh sang phải (1000px/s > ngưỡng 600): lật sang mặt sau.
    await tester.flingFrom(cardCenter, const Offset(200, 0), 1000);
    await tester.pumpAndSettle();
    expect(backFinder, findsOneWidget);

    // Vuốt nhanh sang trái: lật về mặt trước.
    await tester.flingFrom(cardCenter, const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(backFinder, findsNothing);
    expect(errors, isEmpty);
  });
}
