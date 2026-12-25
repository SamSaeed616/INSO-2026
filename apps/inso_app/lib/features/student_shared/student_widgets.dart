import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/locale.dart';
import '../ai_assistant/ai_context.dart';
import 'student_api.dart';

const forgeMotion = Duration(milliseconds: 200);
const forgeGradient = LinearGradient(
  colors: [Color(0xff2357c9), Color(0xff6039b7)],
  begin: AlignmentDirectional.centerStart,
  end: AlignmentDirectional.centerEnd,
);
const tabular = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

class ForgeCard extends StatefulWidget {
  const ForgeCard({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  State<ForgeCard> createState() => _ForgeCardState();
}

class _ForgeCardState extends State<ForgeCard> {
  bool hot = false;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    const radius = BorderRadiusDirectional.all(Radius.circular(16));
    return MouseRegion(
      onEnter: (_) => setState(() => hot = true),
      onExit: (_) => setState(() => hot = false),
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : forgeMotion,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: radius,
          color: dark ? const Color(0xff101827) : Colors.white,
          border: Border.all(color: hot ? theme.colorScheme.primary : theme.colorScheme.outlineVariant),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius.resolve(Directionality.of(context)),
            onTap: widget.onTap,
            child: Padding(padding: const EdgeInsetsDirectional.all(16), child: widget.child),
          ),
        ),
      ),
    );
  }
}

class MetricPill extends StatelessWidget {
  const MetricPill(this.label, this.value, {super.key, this.icon});
  final String label, value;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Chip(
    avatar: icon == null ? null : Icon(icon, size: 16),
    label: Text('$label · $value', style: tabular),
  );
}

class LabBadge extends StatelessWidget {
  const LabBadge(this.number, {super.key});
  final int number;
  @override
  Widget build(BuildContext context) => MetricPill(tr(context, 'Lab', 'مختبر'), '$number', icon: Icons.science_outlined);
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: 16, bottom: 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      if (subtitle != null) Text(subtitle!),
    ]),
  );
}

class EmptyScienceState extends StatelessWidget {
  const EmptyScienceState({super.key, required this.title, this.detail, this.action, this.onAction});
  final String title;
  final String? detail, action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => ForgeCard(child: Center(child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      LabGlyph(index: 4, size: 64),
      Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
      if (detail != null) Padding(padding: const EdgeInsetsDirectional.only(top: 4), child: Text(detail!, textAlign: TextAlign.center)),
      if (action != null && onAction != null) Padding(padding: const EdgeInsetsDirectional.only(top: 12), child: OutlinedButton(onPressed: onAction, child: Text(action!))),
    ],
  )));
}

class AsyncStateView<T> extends StatelessWidget {
  const AsyncStateView({super.key, required this.value, required this.data, this.retry});
  final AsyncValue<T> value;
  final Widget Function(T) data;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => value.when(
    data: data,
    loading: () => const Center(child: Padding(padding: EdgeInsetsDirectional.all(24), child: CircularProgressIndicator())),
    error: (error, _) => EmptyScienceState(
      title: studentError(context, error), action: tr(context, 'Retry', 'إعادة المحاولة'), onAction: retry,
    ),
  );
}

String studentError(BuildContext context, Object error) => switch (error) {
  StudentFailure(offline: true) => tr(context, 'Connection unavailable', 'الاتصال غير متاح'),
  StudentFailure(status: 401) => tr(context, 'Session expired. Sign in again.', 'انتهت الجلسة. سجّل الدخول مجددًا.'),
  StudentFailure(status: 404) => tr(context, 'Not found or unavailable', 'غير موجود أو غير متاح'),
  _ => tr(context, 'Request could not be completed', 'تعذّر إكمال الطلب'),
};

class LabGlyph extends StatelessWidget {
  const LabGlyph({super.key, required this.index, this.size = 48});
  final int index;
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size), painter: _LabArt(index, Theme.of(context).colorScheme.primary),
  );
}

class _LabArt extends CustomPainter {
  _LabArt(this.index, this.color);
  final int index;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 48, size.height / 48);
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1.4..strokeCap = StrokeCap.round;
    switch (index) {
      case 0:
        for (final x in [20.0, 25.0, 30.0]) {
          canvas.drawLine(Offset(x, 9), Offset(x, 39), p);
        }
        canvas.drawLine(const Offset(4, 24), const Offset(44, 24), p);
      case 1:
        canvas.drawCircle(const Offset(8, 24), 3, p);
        for (final y in [8.0, 24.0, 40.0]) {
          canvas.drawLine(const Offset(14, 24), Offset(44, y), p);
        }
      case 2:
        canvas.drawPath(Path()..moveTo(7, 10)..cubicTo(10, 30, 21, 36, 42, 37), p);
        canvas.drawPath(Path()..moveTo(7, 7)..lineTo(7, 40)..lineTo(44, 40), p);
      case 3:
        for (final x in [12.0, 24.0, 36.0]) {
          final y = x / 2 + 4;
          canvas.drawLine(Offset(x, y), Offset(x, y + 20), p);
          canvas.drawCircle(Offset(x, y + 10), 3, p);
        }
      default:
        canvas.translate(24, 24);
        for (var i = 0; i < 3; i++) {
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 41, height: 14), p);
          canvas.rotate(1.0472);
        }
        canvas.drawCircle(Offset.zero, 2, p);
    }
    canvas.restore();
  }
  @override
  bool shouldRepaint(_LabArt oldDelegate) => index != oldDelegate.index || color != oldDelegate.color;
}

class StudentContext extends ConsumerStatefulWidget {
  const StudentContext({super.key, required this.screen, required this.child});
  final AiScreenContext screen;
  final Widget child;
  @override
  ConsumerState<StudentContext> createState() => _StudentContextState();
}

class _StudentContextState extends ConsumerState<StudentContext> {
  void publish() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) {
      ref.read(aiContextProvider.notifier).publish(widget.screen);
    }
  });
  @override
  void didChangeDependencies() { super.didChangeDependencies(); ModalRoute.isCurrentOf(context); publish(); }
  @override
  void didUpdateWidget(StudentContext oldWidget) { super.didUpdateWidget(oldWidget); publish(); }
  @override
  Widget build(BuildContext context) => widget.child;
}

class StudentPage extends StatelessWidget {
  const StudentPage({super.key, required this.route, required this.title, required this.children, this.visibleState = const {}, this.entityId, this.entityType, this.selectedText});
  final String route, title;
  final String? entityId, entityType, selectedText;
  final List<Widget> children;
  final Map<String, Object> visibleState;
  @override
  Widget build(BuildContext context) => StudentContext(
    screen: AiScreenContext(route: route, pageTitle: title, locale: Localizations.localeOf(context).languageCode, visibleState: visibleState, entityId: entityId, entityType: entityType, selectedText: selectedText),
    child: ListView(padding: const EdgeInsetsDirectional.all(20), children: [SectionHeader(title), ...children]),
  );
}
