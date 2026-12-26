import 'package:flutter/material.dart';

/// Lightweight reveal-on-scroll animation for marketing sections.
///
/// It listens to the nearest scroll position, reveals once, and then removes
/// its listener so long pages do not keep paying for finished animations.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  final _key = GlobalKey();
  ScrollPosition? _position;
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shown = true;
      _detach();
      return;
    }
    final next = Scrollable.maybeOf(context)?.position;
    if (next != _position) {
      _detach();
      _position = next;
      _position?.addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _detach() {
    _position?.removeListener(_check);
    _position = null;
  }

  void _check() {
    if (!mounted || _shown) return;
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final viewport = MediaQuery.sizeOf(context).height;
    if (top < viewport * 0.88) {
      _detach();
      if (widget.delay == Duration.zero) {
        setState(() => _shown = true);
      } else {
        Future<void>.delayed(widget.delay, () {
          if (mounted) setState(() => _shown = true);
        });
      }
    }
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return KeyedSubtree(
      key: _key,
      child: AnimatedOpacity(
        opacity: _shown || reduce ? 1 : 0,
        duration: reduce ? Duration.zero : const Duration(milliseconds: 720),
        curve: Curves.easeOutCubic,
        child: AnimatedSlide(
          offset: _shown || reduce ? Offset.zero : const Offset(0, 0.06),
          duration: reduce ? Duration.zero : const Duration(milliseconds: 720),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Subtle hover lift for pointer devices; harmless on touch screens.
class HoverLift extends StatefulWidget {
  const HoverLift({super.key, required this.child});
  final Widget child;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hot = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hot = true),
      onExit: (_) => setState(() => _hot = false),
      child: AnimatedContainer(
        duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hot && !reduce ? -4 : 0, 0),
        child: widget.child,
      ),
    );
  }
}
