import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppSnackBar.inferType', () {
    test('classifies Arabic and English errors before success keywords', () {
      expect(AppSnackBar.inferType('لم يتم الإضافة'), AppSnackBarType.error);
      expect(AppSnackBar.inferType('فشل التحديث'), AppSnackBarType.error);
      expect(AppSnackBar.inferType('Update failed'), AppSnackBarType.error);
      expect(AppSnackBar.inferType('حدث خطأ غير متوقع'), AppSnackBarType.error);
      expect(
        AppSnackBar.inferType('Payment failed: declined'),
        AppSnackBarType.error,
      );
      expect(
        AppSnackBar.inferType('WhatsApp is not available on this device.'),
        AppSnackBarType.error,
      );
    });

    test('classifies Arabic and English warnings', () {
      expect(AppSnackBar.inferType('يرجى إدخال البريد الإلكتروني'),
          AppSnackBarType.warning);
      expect(
          AppSnackBar.inferType('لازم تسجّل دخولك أول'), AppSnackBarType.warning);
      expect(AppSnackBar.inferType('نفدت الكمية'), AppSnackBarType.warning);
      expect(AppSnackBar.inferType('Please enter password'),
          AppSnackBarType.warning);
      expect(AppSnackBar.inferType('No link available'), AppSnackBarType.warning);
    });

    test('classifies Arabic and English success messages', () {
      expect(AppSnackBar.inferType('تم نسخ الرابط'), AppSnackBarType.success);
      expect(
          AppSnackBar.inferType('تم الحفظ بنجاح'), AppSnackBarType.success);
      expect(
          AppSnackBar.inferType('Added to cart'), AppSnackBarType.success);
      expect(
          AppSnackBar.inferType('Payment successful!'), AppSnackBarType.success);
    });

    test('falls back to info for neutral or empty messages', () {
      expect(AppSnackBar.inferType('مرحبا بكم في المتجر'), AppSnackBarType.info);
      expect(AppSnackBar.inferType(''), AppSnackBarType.info);
      expect(AppSnackBar.inferType('   '), AppSnackBarType.info);
    });
  });

  group('AppSnackBar widget rendering & interactions', () {
    Widget wrapWithApp({
      required TextDirection direction,
      required VoidCallback Function(BuildContext context) onTrigger,
      double width = 390,
    }) {
      return MaterialApp(
        theme: ThemeData(snackBarTheme: AppSnackBar.themeData()),
        home: MediaQuery(
          data: MediaQueryData(size: Size(width, 844)),
          child: Directionality(
            textDirection: direction,
            child: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: onTrigger(context),
                    child: const Text('Trigger'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('renders all variants in RTL and LTR with expected icons',
        (tester) async {
      final variants = <AppSnackBarType, IconData>{
        AppSnackBarType.success: Icons.check_circle_rounded,
        AppSnackBarType.error: Icons.error_rounded,
        AppSnackBarType.warning: Icons.warning_amber_rounded,
        AppSnackBarType.info: Icons.info_rounded,
        AppSnackBarType.cart: Icons.shopping_bag_rounded,
      };

      for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
        for (final entry in variants.entries) {
          await tester.pumpWidget(
            wrapWithApp(
              direction: direction,
              onTrigger: (ctx) => () {
                AppSnackBar.show(
                  'رسالة تجريبية ${entry.key.name}',
                  context: ctx,
                  title: 'عنوان',
                  type: entry.key,
                  enableHaptic: false,
                );
              },
            ),
          );

          await tester.tap(find.text('Trigger'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          expect(find.text('عنوان'), findsOneWidget);
          expect(find.text('رسالة تجريبية ${entry.key.name}'), findsOneWidget);
          expect(find.byIcon(entry.value), findsOneWidget);
          expect(find.byIcon(Icons.close_rounded), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('action pill invokes callback and dismisses snackbar',
        (tester) async {
      var actionTapped = false;

      await tester.pumpWidget(
        wrapWithApp(
          direction: TextDirection.rtl,
          onTrigger: (ctx) => () {
            AppSnackBar.cart(
              'تمت الإضافة إلى السلة',
              context: ctx,
              actionLabel: 'عرض السلة',
              enableHaptic: false,
              onAction: () {
                actionTapped = true;
              },
            );
          },
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('تمت الإضافة إلى السلة'), findsOneWidget);
      expect(find.text('عرض السلة'), findsOneWidget);
      // Close icon is hidden by default when an action button is present.
      expect(find.byIcon(Icons.close_rounded), findsNothing);

      await tester.tap(find.text('عرض السلة'));
      await tester.pumpAndSettle();

      expect(actionTapped, isTrue);
      expect(find.text('تمت الإضافة إلى السلة'), findsNothing);
    });

    testWidgets('close icon dismisses snackbar', (tester) async {
      await tester.pumpWidget(
        wrapWithApp(
          direction: TextDirection.ltr,
          onTrigger: (ctx) => () {
            AppSnackBar.info(
              'Notification message',
              context: ctx,
              enableHaptic: false,
            );
          },
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Notification message'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Notification message'), findsNothing);
    });

    testWidgets('does not overflow on narrow 320px screen with long text',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        wrapWithApp(
          width: 320,
          direction: TextDirection.rtl,
          onTrigger: (ctx) => () {
            AppSnackBar.cart(
              'تمت إضافة المنتج إلى سلة التسوق بنجاح ويمكنك إتمام الطلب الآن بسهولة تامة',
              context: ctx,
              title: 'تمت الإضافة بنجاح إلى سلة التسوق',
              actionLabel: 'عرض السلة',
              showCloseIcon: true,
              enableHaptic: false,
              onAction: () {},
            );
          },
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(SnackBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ignores empty or whitespace-only messages safely',
        (tester) async {
      await tester.pumpWidget(
        wrapWithApp(
          direction: TextDirection.rtl,
          onTrigger: (ctx) => () {
            AppSnackBar.show('   ', context: ctx, enableHaptic: false);
            AppSnackBar.show('', context: ctx, enableHaptic: false);
          },
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();

      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
