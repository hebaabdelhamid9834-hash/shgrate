import 'dart:async';

import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/scroll_to_hide_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _AsyncSafeWidget extends StatefulWidget {
  const _AsyncSafeWidget({
    required this.completer,
    required this.onCallbackRan,
  });

  final Completer<void> completer;
  final VoidCallback onCallbackRan;

  @override
  State<_AsyncSafeWidget> createState() => _AsyncSafeWidgetState();
}

class _AsyncSafeWidgetState extends State<_AsyncSafeWidget>
    with TickerProviderStateMixin, SafeSetStateMixin<_AsyncSafeWidget> {
  late final AnimationController _controller;
  int _counter = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _runAsync();
  }

  Future<void> _runAsync() async {
    await widget.completer.future;
    setState(() {
      _counter++;
    });
    widget.onCallbackRan();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text('count: $_counter');
  }
}

void main() {
  testWidgets(
      'SafeSetStateMixin ignores setState after dispose without throwing',
      (tester) async {
    final completer = Completer<void>();
    var callbackRan = false;

    await tester.pumpWidget(
      MaterialApp(
        home: _AsyncSafeWidget(
          completer: completer,
          onCallbackRan: () => callbackRan = true,
        ),
      ),
    );
    expect(find.text('count: 0'), findsOneWidget);

    // Unmount widget before the async work completes.
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pumpAndSettle();

    // Complete async work after dispose; should not throw FlutterError.
    completer.complete();
    await tester.pump();

    expect(callbackRan, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ScrollToHideWidget detaches listener cleanly on dispose',
      (tester) async {
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ScrollToHideWidget(
                scrollController: scrollController,
                childHeight: 50,
                child: const Text('Header'),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: 40,
                  itemBuilder: (_, i) => ListTile(title: Text('Item $i')),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // Remove ScrollToHideWidget while keeping the ScrollController alive.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView.builder(
            controller: scrollController,
            itemCount: 40,
            itemBuilder: (_, i) => ListTile(title: Text('Item $i')),
          ),
        ),
      ),
    );

    scrollController.jumpTo(200);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
