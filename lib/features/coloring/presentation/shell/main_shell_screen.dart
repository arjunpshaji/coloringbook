import 'dart:ui' as ui;

import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/presentation/creations/colored_images_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/gallery_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/home/home_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/providers/studio_providers.dart';
import 'package:coloring_book_app/features/coloring/presentation/settings/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Top-level 4-destination Dabble navigation shell featuring a floating
/// borderless Liquid Glass bottom capsule dock with elastic drop-stretch
/// indicator and directional tab transitions.
class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen>
    with TickerProviderStateMixin {
  int _previousIndex = 0;
  late final AnimationController _tabTransitionController;
  late final Animation<double> _tabProgress;

  static const _destinations = [
    (
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    (
      label: 'Gallery',
      icon: Icons.grid_view_outlined,
      selectedIcon: Icons.grid_view_rounded,
    ),
    (
      label: 'Creations',
      icon: Icons.collections_bookmark_outlined,
      selectedIcon: Icons.collections_bookmark_rounded,
    ),
    (
      label: 'Settings',
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: 1.0,
    );
    _tabProgress = CurvedAnimation(
      parent: _tabTransitionController,
      curve: DabbleMotion.fadeUpCurve,
    );
  }

  @override
  void dispose() {
    _tabTransitionController.dispose();
    super.dispose();
  }

  void _selectTab(int index, int currentIndex) {
    if (currentIndex == index) return;
    ref.read(studioPreferencesProvider.notifier).triggerHaptic();
    _previousIndex = currentIndex;
    ref.read(shellTabIndexProvider.notifier).select(index);
    _tabTransitionController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = ref.watch(shellTabIndexProvider);
    ref.listen<int>(shellTabIndexProvider, (prev, next) {
      if (prev != null && prev != next && !_tabTransitionController.isAnimating) {
        _previousIndex = prev;
        _tabTransitionController.forward(from: 0.0);
      }
    });

    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBg =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;
    final hairline =
        isDark ? const Color(0xFF353238) : AppColors.outlineVariant;
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    const pages = <Widget>[
      HomeScreen(embeddedInShell: true),
      GalleryScreen(embeddedInShell: true),
      ColoredImagesScreen(embeddedInShell: true),
      SettingsScreen(embeddedInShell: true),
    ];

    final directionSign = selectedIndex >= _previousIndex ? 1.0 : -1.0;

    final animatedBody = AnimatedBuilder(
      animation: _tabProgress,
      child: IndexedStack(index: selectedIndex, children: pages),
      builder: (context, stackChild) {
        if (disableAnimations) return stackChild!;
        final t = _tabProgress.value;
        final dx = (1.0 - t) * 18.0 * directionSign;
        return Opacity(
          opacity: (0.45 + 0.55 * t).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(dx, 0),
            child: stackChild,
          ),
        );
      },
    );

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: (i) => _selectTab(i, selectedIndex),
              backgroundColor: navBg,
              indicatorColor: scheme.primaryContainer,
              selectedIconTheme: IconThemeData(color: scheme.primary),
              selectedLabelTextStyle: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
              unselectedLabelTextStyle: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final dest in _destinations)
                  NavigationRailDestination(
                    icon: Icon(dest.icon),
                    selectedIcon: Icon(dest.selectedIcon),
                    label: Text(dest.label),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: hairline),
            Expanded(child: animatedBody),
          ],
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: animatedBody,
      bottomNavigationBar: _LiquidGlassDock(
        selectedIndex: selectedIndex,
        onSelectTab: (i) => _selectTab(i, selectedIndex),
        destinations: _destinations,
      ),
    );
  }
}

class _LiquidGlassDock extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final List<({String label, IconData icon, IconData selectedIcon})>
      destinations;

  const _LiquidGlassDock({
    required this.selectedIndex,
    required this.onSelectTab,
    required this.destinations,
  });

  @override
  State<_LiquidGlassDock> createState() => _LiquidGlassDockState();
}

class _LiquidGlassDockState extends State<_LiquidGlassDock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _fromIndex;
  late double _toIndex;

  // Custom liquid squash-and-stretch curve matching Stitch's `dropStretch`.
  static final TweenSequence<double> _stretchXSequence = TweenSequence([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 1.22)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.22, end: 0.95)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 37,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 0.95, end: 1.0)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 28,
    ),
  ]);

  static final TweenSequence<double> _stretchYSequence = TweenSequence([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 0.86)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 0.86, end: 1.04)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 37,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.04, end: 1.0)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 28,
    ),
  ]);

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.selectedIndex.toDouble();
    _toIndex = widget.selectedIndex.toDouble();
    _controller = AnimationController(
      vsync: this,
      duration: DabbleMotion.liquidNavDuration,
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant _LiquidGlassDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      final currentPos = ui.lerpDouble(
            _fromIndex,
            _toIndex,
            DabbleMotion.liquidSlideCurve.transform(_controller.value),
          ) ??
          oldWidget.selectedIndex.toDouble();
      _fromIndex = currentPos;
      _toIndex = widget.selectedIndex.toDouble();
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final count = widget.destinations.length;

    final dockSurface = isDark
        ? AppColors.darkSurfaceContainer.withValues(alpha: 0.78)
        : AppColors.surfaceLight.withValues(alpha: 0.76);
    final dockBorder = isDark
        ? const Color(0xFF353238).withValues(alpha: 0.45)
        : AppColors.outlineVariant.withValues(alpha: 0.55);

    final pillColors = isDark
        ? [
            scheme.primaryContainer.withValues(alpha: 0.62),
            scheme.primaryContainer.withValues(alpha: 0.34),
            AppColors.darkSurfaceContainerHigh.withValues(alpha: 0.18),
          ]
        : [
            scheme.primaryContainer.withValues(alpha: 0.72),
            scheme.primaryContainer.withValues(alpha: 0.40),
            Colors.white.withValues(alpha: 0.18),
          ];

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 10),
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF201A1C)
                      .withValues(alpha: isDark ? 0.36 : 0.16),
                  blurRadius: 28,
                  spreadRadius: -4,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: const Color(0xFF201A1C)
                      .withValues(alpha: isDark ? 0.18 : 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: dockSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: dockBorder, width: 1),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final tabWidth = constraints.maxWidth / count;
                      final tabHeight = constraints.maxHeight;

                      return Stack(
                        children: [
                          AnimatedBuilder(
                            animation: _controller,
                            builder: (context, _) {
                              final slideT = disableAnimations
                                  ? 1.0
                                  : DabbleMotion.liquidSlideCurve
                                      .transform(_controller.value);
                              final idx = ui.lerpDouble(
                                    _fromIndex,
                                    _toIndex,
                                    slideT,
                                  ) ??
                                  _toIndex;
                              final scaleX = disableAnimations || !_controller.isAnimating
                                  ? 1.0
                                  : _stretchXSequence.evaluate(_controller);
                              final scaleY = disableAnimations || !_controller.isAnimating
                                  ? 1.0
                                  : _stretchYSequence.evaluate(_controller);

                              return Transform.translate(
                                offset: Offset(idx * tabWidth, 0),
                                child: SizedBox(
                                  width: tabWidth,
                                  height: tabHeight,
                                  child: Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.diagonal3Values(
                                      scaleX,
                                      scaleY,
                                      1.0,
                                    ),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        gradient: LinearGradient(
                                          begin: const Alignment(-0.7, -1.0),
                                          end: const Alignment(0.7, 1.0),
                                          colors: pillColors,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: scheme.primary
                                                .withValues(alpha: 0.10),
                                            blurRadius: 14,
                                            spreadRadius: -1,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          Row(
                            children: List.generate(count, (i) {
                              final dest = widget.destinations[i];
                              final active = i == widget.selectedIndex;
                              final color = active
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant;

                              return Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: active,
                                  label: dest.label,
                                  excludeSemantics: true,
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(999),
                                      splashColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      hoverColor: Colors.transparent,
                                      focusColor: Colors.transparent,
                                      onTap: () => widget.onSelectTab(i),
                                      child: SizedBox(
                                        height: tabHeight,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            AnimatedScale(
                                              scale: active ? 1.1 : 1.0,
                                              duration: DabbleMotion
                                                  .stateChangeDuration,
                                              curve:
                                                  DabbleMotion.stateChangeCurve,
                                              child: Icon(
                                                active
                                                    ? dest.selectedIcon
                                                    : dest.icon,
                                                size: 22,
                                                color: color,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            AnimatedDefaultTextStyle(
                                              duration: DabbleMotion
                                                  .stateChangeDuration,
                                              curve:
                                                  DabbleMotion.stateChangeCurve,
                                              style: TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 11,
                                                fontWeight: active
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: color,
                                              ),
                                              child: Text(
                                                dest.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
