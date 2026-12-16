import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class ScrollToHideWidget extends StatefulWidget {
  final Widget? child;
  final ScrollController? scrollController;
  final double? childHeight;

  const ScrollToHideWidget(
      {super.key, this.child, this.scrollController, this.childHeight});

  @override
  _ScrollToHideWidgetState createState() => _ScrollToHideWidgetState();
}

class _ScrollToHideWidgetState extends State<ScrollToHideWidget> with SafeSetStateMixin<ScrollToHideWidget>{
  bool isVisible = true;

  void _onScroll() {
    final controller = widget.scrollController;
    if (!mounted || controller == null || !controller.hasClients) return;
    final nextVisible =
        controller.position.userScrollDirection == ScrollDirection.forward ||
            controller.position.pixels == controller.initialScrollOffset;
    if (nextVisible != isVisible) {
      setState(() {
        isVisible = nextVisible;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    widget.scrollController?.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant ScrollToHideWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController?.removeListener(_onScroll);
      widget.scrollController?.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onScroll);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      // Use the properties stored in the State class.
      width: MediaQuery.of(context).size.width,
      height: isVisible ? widget.childHeight : 0,
      // Define how long the animation should take.
      duration: const Duration(seconds: 1),
      // Provide an optional curve to make the animation feel smoother.
      curve: Curves.easeInOutExpo,
      child: Container(child: widget.child),
    );
  }
}
