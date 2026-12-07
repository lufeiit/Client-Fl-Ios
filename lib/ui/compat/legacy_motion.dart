import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';

/// prism_ui 0.1.3 移除了 `UnfoldEntryTransition` 与 `ExpandIcon`（改用
/// `UnfoldMotion` + `SliverCollapsibleGroups` 内部实现）。Tarn 的节点分组
/// 列表仍是自绘的折叠逻辑，这里保留旧实现，升级时不必重写整页。
class UnfoldEntryTransition extends StatelessWidget {
  static const duration = Duration(milliseconds: 240);
  static const _fade = 0.5;

  final Animation<double> animation;
  final int index;
  final double visibleCount;
  final Widget child;

  const UnfoldEntryTransition({
    super.key,
    required this.animation,
    required this.index,
    required this.visibleCount,
    required this.child,
  });

  static CurvedAnimation curveOf(AnimationController controller) =>
      CurvedAnimation(
        parent: controller,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

  @override
  Widget build(BuildContext context) {
    final half = visibleCount / 2;
    final distance = (half - index - 0.5).abs() / half;
    final start = math.min(1.0, distance) * (1 - _fade);
    return SlideTransition(
      position: animation.drive(
        Tween(begin: Offset(0, -index - 0.5), end: Offset.zero),
      ),
      child: FadeTransition(
        opacity: animation.drive(
          CurveTween(curve: Interval(start, start + _fade)),
        ),
        child: child,
      ),
    );
  }
}

/// 旧版展开箭头：旋转 `caretDown`。
class ExpandIcon extends StatefulWidget {
  final bool expand;

  const ExpandIcon({super.key, this.expand = false});

  @override
  State<ExpandIcon> createState() => _ExpandIconState();
}

class _ExpandIconState extends State<ExpandIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _iconTurns;

  static final Animatable<double> _iconTurnTween = Tween<double>(
    begin: 0.0,
    end: 0.5,
  ).chain(CurveTween(curve: Curves.fastOutSlowIn));

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _iconTurns = _animationController.drive(_iconTurnTween);
    if (widget.expand) {
      _animationController.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant ExpandIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expand != widget.expand) {
      if (widget.expand) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController.view,
      builder: (_, child) {
        return RotationTransition(turns: _iconTurns, child: child!);
      },
      child: const GlyphIcon(Glyphs.caretDown, fill: 1),
    );
  }
}
