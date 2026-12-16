import 'package:active_ecommerce_cms_demo_app/custom/loading.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  GoRouter buildRouter() {
    late final GoRouter router;
    router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          name: 'Home',
          onExit: (BuildContext context, GoRouterState state) {
            final matches = router.routerDelegate.currentConfiguration.matches;
            if (matches.length <= 1) {
              return false;
            }
            final first = matches.first;
            if (first is RouteMatch && first.pageKey == state.pageKey) {
              return false;
            }
            return true;
          },
          pageBuilder: (context, state) => MaterialPage<void>(
            key: state.pageKey,
            name: state.name ?? state.matchedLocation,
            child: Builder(
              builder: (pageContext) => Scaffold(
                body: Column(
                  children: [
                    const Text('Home Screen'),
                    ElevatedButton(
                      onPressed: () => UsefulElements.safePop(pageContext),
                      child: const Text('Safe Pop Root'),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.of(pageContext).pop(),
                      child: const Text('Raw Pop Root'),
                    ),
                    ElevatedButton(
                      onPressed: () => pageContext.push('/product/abc'),
                      child: const Text('Push Product'),
                    ),
                    ElevatedButton(
                      onPressed: () => pageContext.go('/product/abc'),
                      child: const Text('Go Product'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (ctx) => _ImperativeDetailPage(
                              title: 'Imperative Product',
                              onOpenSecond: () {
                                Navigator.of(ctx).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const _ImperativeDetailPage(
                                      title: 'Nested Product',
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      },
                      child: const Text('Imperative Push'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          routes: [
            GoRoute(
              path: 'product/:slug',
              pageBuilder: (context, state) => MaterialPage<void>(
                key: state.pageKey,
                name: state.name ?? state.matchedLocation,
                child: Builder(
                  builder: (pageContext) => Scaffold(
                    appBar: AppBar(
                      leading: UsefulElements.backButton(pageContext),
                      title: Text('Product ${state.pathParameters['slug']}'),
                    ),
                    body: Column(
                      children: [
                        ElevatedButton(
                          onPressed: () {
                            UsefulElements.safePop(pageContext);
                            UsefulElements.safePop(pageContext);
                          },
                          child: const Text('Double Safe Pop'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
    return router;
  }

  testWidgets('safePop on root GoRouter page does not throw', (tester) async {
    final router = buildRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Home Screen'), findsOneWidget);

    await tester.tap(find.text('Safe Pop Root'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Home Screen'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.isNotEmpty, isTrue);
  });

  testWidgets('root onExit blocks raw Navigator.pop on last GoRouter page',
      (tester) async {
    final router = buildRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Raw Pop Root'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Home Screen'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.isNotEmpty, isTrue);
  });

  testWidgets('double safePop on pushed GoRoute pops only once',
      (tester) async {
    final router = buildRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Push Product'));
    await tester.pumpAndSettle();
    expect(find.text('Product abc'), findsOneWidget);

    await tester.tap(find.text('Double Safe Pop'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Home Screen'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.isNotEmpty, isTrue);
  });

  testWidgets('backButton on GoRouter.go child route returns cleanly to root',
      (tester) async {
    final router = buildRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Go Product'));
    await tester.pumpAndSettle();
    expect(find.text('Product abc'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Home Screen'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.isNotEmpty, isTrue);
  });

  testWidgets('double safePop on nested imperative route pops only top route',
      (tester) async {
    final router = buildRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Imperative Push'));
    await tester.pumpAndSettle();
    expect(find.text('Imperative Product'), findsOneWidget);

    await tester.tap(find.text('Open Second'));
    await tester.pumpAndSettle();
    expect(find.text('Nested Product'), findsOneWidget);

    await tester.tap(find.text('Double Safe Pop'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Imperative Product'), findsOneWidget);
  });

  testWidgets('Loading.close called twice does not throw or pop underlying page',
      (tester) async {
    final router = buildRouter();
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    final homeContext = tester.element(find.text('Home Screen'));
    showDialog<void>(
      context: homeContext,
      builder: (dialogContext) {
        return AlertDialog(
          content: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () {
                UsefulElements.safePop(ctx);
                UsefulElements.safePop(ctx);
              },
              child: const Text('Close Twice'),
            ),
          ),
        );
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Close Twice'));
    await tester.pumpAndSettle();

    // Calling Loading.close when no dialog is active is also a safe no-op.
    Loading.close();
    Loading.close();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Home Screen'), findsOneWidget);
  });
}

class _ImperativeDetailPage extends StatelessWidget {
  const _ImperativeDetailPage({
    required this.title,
    this.onOpenSecond,
  });

  final String title;
  final VoidCallback? onOpenSecond;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          if (onOpenSecond != null)
            ElevatedButton(
              onPressed: onOpenSecond,
              child: const Text('Open Second'),
            ),
          ElevatedButton(
            onPressed: () {
              UsefulElements.safePop(context);
              UsefulElements.safePop(context);
            },
            child: const Text('Double Safe Pop'),
          ),
        ],
      ),
    );
  }
}
