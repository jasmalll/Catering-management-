import 'package:flutter/material.dart';
import '../theme/cp_design.dart';

/// Tappable wrapper with a subtle press-scale. Lightweight (no controllers kept alive).
class CpPressable extends StatefulWidget {
  const CpPressable({super.key, required this.child, this.onTap, this.onLongPress, this.radius = CpRadius.card});
  final Widget child;
  final VoidCallback? onTap, onLongPress;
  final double radius;
  @override
  State<CpPressable> createState() => _CpPressableState();
}

class _CpPressableState extends State<CpPressable> {
  bool _down = false;
  void _set(bool v) { if (widget.onTap != null && _down != v) setState(() => _down = v); }
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) => _set(false),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedScale(scale: _down ? .985 : 1, duration: const Duration(milliseconds: 110), curve: Curves.easeOut, child: widget.child),
      );
}

/// Standard surface card: soft border, very light shadow in light mode.
class CpCard extends StatelessWidget {
  const CpCard({super.key, required this.child, this.padding = const EdgeInsets.all(CpSpace.l), this.onTap, this.onLongPress, this.color, this.radius = CpRadius.card});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap, onLongPress;
  final Color? color;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    final box = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.border),
        boxShadow: p.dark ? null : [BoxShadow(color: const Color(0xFF0F172A).withOpacity(.035), blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: child,
    );
    if (onTap == null && onLongPress == null) return box;
    return CpPressable(onTap: onTap, onLongPress: onLongPress, radius: radius, child: box);
  }
}

/// Large page title used by tab screens (Dashboard-style header without an AppBar).
class CpPageHeader extends StatelessWidget {
  const CpPageHeader({super.key, required this.title, this.subtitle, this.actions = const [], this.leading});
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? leading;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(CpSpace.pagePad, CpSpace.l, CpSpace.pagePad, CpSpace.m),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          if (leading != null) ...[leading!, const SizedBox(width: CpSpace.m)],
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.title(context)),
            if (subtitle != null) ...[const SizedBox(height: 4), Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.caption(context))],
          ])),
          for (final a in actions) Padding(padding: const EdgeInsets.only(left: CpSpace.s), child: a),
        ]),
      );
}

/// Square icon button used in headers.
class CpIconButton extends StatelessWidget {
  const CpIconButton({super.key, required this.icon, required this.onTap, this.tooltip, this.filled = false});
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    final btn = CpPressable(
      onTap: onTap,
      child: Container(
        width: 44, height: 44,
        decoration: BoxDecoration(color: filled ? p.brand : p.surface, borderRadius: BorderRadius.circular(CpRadius.field), border: Border.all(color: filled ? p.brand : p.border)),
        child: Icon(icon, size: 20, color: filled ? p.onBrand : p.ink),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

class CpSectionHeader extends StatelessWidget {
  const CpSectionHeader({super.key, required this.title, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: CpText.h2(context)),
          if (subtitle != null) ...[const SizedBox(height: 2), Text(subtitle!, style: CpText.caption(context))],
        ])),
        if (trailing != null) trailing!,
      ]);
}

enum CpTone { success, warning, danger, info, neutral, brand }

Color cpToneColor(CpPalette p, CpTone t) {
  switch (t) {
    case CpTone.success: return p.success;
    case CpTone.warning: return p.warning;
    case CpTone.danger: return p.danger;
    case CpTone.info: return p.info;
    case CpTone.brand: return p.brand;
    case CpTone.neutral: return p.muted;
  }
}

/// Compact status pill (Paid / Pending, categories, etc.).
class CpChip extends StatelessWidget {
  const CpChip({super.key, required this.label, this.tone = CpTone.neutral, this.icon, this.dot = true});
  final String label;
  final CpTone tone;
  final IconData? icon;
  final bool dot;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    final c = cpToneColor(p, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: p.tint(c), borderRadius: BorderRadius.circular(CpRadius.chip)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: c), const SizedBox(width: 4)]
        else if (dot) ...[Container(width: 6, height: 6, decoration: BoxDecoration(color: c, shape: BoxShape.circle)), const SizedBox(width: 6)],
        Text(label, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .1)),
      ]),
    );
  }
}

/// Rounded-square icon container used for list leading icons and metric headers.
class CpIconBadge extends StatelessWidget {
  const CpIconBadge({super.key, required this.icon, this.color, this.size = 42});
  final IconData icon;
  final Color? color;
  final double size;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    final c = color ?? p.brand;
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(color: p.tint(c, .10), borderRadius: BorderRadius.circular(size * .32)),
      child: Icon(icon, size: size * .46, color: c),
    );
  }
}

/// Label + value tile for dense financial data.
class CpMetric extends StatelessWidget {
  const CpMetric({super.key, required this.label, required this.value, this.color, this.icon, this.caption});
  final String label, value;
  final Color? color;
  final IconData? icon;
  final String? caption;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        if (icon != null) ...[Icon(icon, size: 14, color: color ?? p.muted), const SizedBox(width: 5)],
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.caption(context))),
      ]),
      const SizedBox(height: 6),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, maxLines: 1, style: CpText.amount(context, size: 20, color: color))),
      if (caption != null) ...[const SizedBox(height: 3), Text(caption!, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.caption(context).copyWith(fontSize: 11))],
    ]);
  }
}

/// Count-up money text. Animates from the previous value to the new one.
class CpAnimatedAmount extends StatelessWidget {
  const CpAnimatedAmount({super.key, required this.value, required this.style, this.duration = const Duration(milliseconds: 700)});
  final double value;
  final TextStyle style;
  final Duration duration;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: value),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Text(cpMoney(v), maxLines: 1, style: style),
      );
}

/// Animated horizontal progress bar (value 0..1).
class CpProgress extends StatelessWidget {
  const CpProgress({super.key, required this.value, this.color, this.height = 8});
  final double value;
  final Color? color;
  final double height;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: v),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => LinearProgressIndicator(value: t, minHeight: height, backgroundColor: p.surfaceAlt, valueColor: AlwaysStoppedAnimation<Color>(color ?? p.brand)),
      ),
    );
  }
}

/// Fade + slide-up entrance with optional stagger index. Plays once per mount.
class CpReveal extends StatelessWidget {
  const CpReveal({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;
  @override
  Widget build(BuildContext context) {
    final int delay = (index * 45).clamp(0, 360).toInt();
    final total = 420 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (context, t, c) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: c)),
      child: child,
    );
  }
}

/// Friendly empty state.
class CpEmptyState extends StatelessWidget {
  const CpEmptyState({super.key, required this.icon, required this.title, required this.message, this.actionLabel, this.onAction});
  final IconData icon;
  final String title, message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 72, height: 72, decoration: BoxDecoration(color: p.brandSoft, shape: BoxShape.circle), child: Icon(icon, size: 30, color: p.brand)),
          const SizedBox(height: CpSpace.l),
          Text(title, textAlign: TextAlign.center, style: CpText.h2(context)),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: CpText.caption(context).copyWith(fontSize: 13, height: 1.4)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: CpSpace.l),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ]),
      ),
    );
  }
}

/// Segmented pill selector with animated thumb.
class CpSegmented extends StatelessWidget {
  const CpSegmented({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(CpRadius.field)),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: i == index ? p.surface : Colors.transparent, borderRadius: BorderRadius.circular(CpRadius.field - 4), boxShadow: i == index && !p.dark ? [BoxShadow(color: Colors.black.withOpacity(.06), blurRadius: 6, offset: const Offset(0, 2))] : null),
              child: Center(child: Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: i == index ? p.ink : p.muted))),
            ),
          )),
      ]),
    );
  }
}

/// Filter / category chip that can be toggled.
class CpFilterChip extends StatelessWidget {
  const CpFilterChip({super.key, required this.label, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    return CpPressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(color: selected ? p.brand : p.surface, borderRadius: BorderRadius.circular(CpRadius.chip), border: Border.all(color: selected ? p.brand : p.border)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 15, color: selected ? p.onBrand : p.muted), const SizedBox(width: 6)],
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: selected ? p.onBrand : p.ink)),
        ]),
      ),
    );
  }
}

/// Search field matching the global input style.
class CpSearchField extends StatelessWidget {
  const CpSearchField({super.key, required this.controller, required this.hint, this.onChanged});
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(Icons.search_rounded, size: 21, color: p.faint),
        suffixIcon: controller.text.isEmpty ? null : IconButton(icon: Icon(Icons.close_rounded, size: 18, color: p.faint), onPressed: () { controller.clear(); onChanged?.call(''); }),
      ),
    );
  }
}
