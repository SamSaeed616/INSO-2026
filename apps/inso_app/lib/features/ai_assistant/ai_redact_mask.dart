import 'package:flutter/widgets.dart';

final aiMaskKeys = <GlobalKey>{};

class AiRedactMask extends StatefulWidget {
  const AiRedactMask({super.key, required this.child});
  final Widget child;

  @override
  State<AiRedactMask> createState() => _AiRedactMaskState();
}

class _AiRedactMaskState extends State<AiRedactMask> {
  final GlobalKey _mask = GlobalKey();

  @override
  void initState() {
    super.initState();
    aiMaskKeys.add(_mask);
  }

  @override
  void dispose() {
    aiMaskKeys.remove(_mask);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _mask, child: widget.child);
}
