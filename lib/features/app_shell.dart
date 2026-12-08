/// The app shell — Home · My Garden · (season) · Explore · Diagnose.
///
/// Base 8.8: a detached glass pill at the bottom centre, 64 tall, 44 targets,
/// no labels. The emphasised action in the middle is the season path, because
/// that is the loop the app exists for; scanning is an occasional utility and
/// lives where the intent arises, at the top of Diagnose and on a plant.
/// Content scrolls underneath the pill, which is what makes the glass read as
/// glass.
library;

import 'package:flutter/material.dart';
import '../l10n/strings.dart';
import '../l10n/app_lang.dart';
import '../design/icons.dart';
import 'package:flutter/rendering.dart';

import '../analytics/analytics.dart';
import '../design/colors.dart';
import '../design/glass.dart';
import '../design/motion.dart';
import 'diagnose/diagnose_screen.dart';
import 'explore/explore_screen.dart';
import 'garden/garden_screen.dart';
import 'home/home_screen.dart';
import '../sync/auth_service.dart';
import 'repository_scope.dart';
import 'season/season_screen.dart';

/// Pill height plus the gap the base asks for above the home indicator.
const double _barHeight = 64;
const double _barGap = 12;

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  bool _barHidden = false;

  @override
  void initState() {
    super.initState();
    // Asked once, after onboarding is behind us, never again: an unanswered
    // consent question means analytics stays off, so silence costs the person
    // nothing. Settings can change the answer later either way.
    WidgetsBinding.instance.addPostFrameCallback((_) => _askConsentOnce());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A recovery link opens the app anywhere, not on Settings, so the prompt
    // lives in the shell. The session it opened can only set a password.
    final auth = AuthScope.maybeOf(context);
    if (auth != null && auth.recoveryPending && !_askingRecovery) {
      _askingRecovery = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _askNewPassword(auth));
    }
  }

  bool _askingRecovery = false;

  Future<void> _askNewPassword(AuthService auth) async {
    final field = TextEditingController();
    final next = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(Str.recoveryTitle.of(context)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Str.recoveryBody.of(context)),
            const SizedBox(height: 12),
            TextField(
              controller: field,
              obscureText: true,
              autofocus: true,
              decoration: InputDecoration(labelText: Str.newPassword.of(context)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(Str.cancel.of(context))),
          TextButton(
            onPressed: () => Navigator.of(context).pop(field.text.trim()),
            child: Text(Str.save.of(context)),
          ),
        ],
      ),
    );
    _askingRecovery = false;
    if (next == null || next.isEmpty) return;
    await auth.changePassword(next);
  }

  Future<void> _askConsentOnce() => askAnalyticsConsentOnce(context);

  // Not const: a const child is not rebuilt when its parent is, and these
  // screens read colour tokens at build time.
  final _tabs = [
    HomeScreen(),
    GardenScreen(),
    SeasonScreen(),
    ExploreScreen(),
    DiagnoseScreen(),
  ];

  /// One listener for every screen: the bar answers the user's scroll
  /// direction, so no screen has to wire a controller to it.
  bool _onScroll(UserScrollNotification n) {
    if (n.depth != 0) return false;
    final hide = switch (n.direction) {
      ScrollDirection.reverse => true,
      ScrollDirection.forward => false,
      ScrollDirection.idle => _barHidden,
    };
    if (hide != _barHidden) setState(() => _barHidden = hide);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // Base 4: content never ends under the floating bar. Screens read this
    // through their own SafeArea, so nothing below has to know the bar exists.
    final inset = _barHeight + _barGap + 24;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: true,
      body: Stack(
        children: [
          NotificationListener<UserScrollNotification>(
            onNotification: _onScroll,
            child: MediaQuery(
              data: mq.copyWith(
                padding: mq.padding.copyWith(bottom: mq.padding.bottom + inset),
              ),
              child: IndexedStack(index: _index, children: _tabs),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: mq.padding.bottom > 0 ? mq.padding.bottom : _barGap,
            child: Center(
              child: AnimatedSlide(
                offset: _barHidden ? const Offset(0, 1.6) : Offset.zero,
                duration: Motion.of(context)[Motion.sheet],
                curve: _barHidden ? Motion.easeExit : Motion.easeEnter,
                child: _TabPill(
                  index: _index,
                  onSelect: (i) => setState(() => _index = i),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(_barHeight / 2),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        height: _barHeight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Tab(
                icon: PhosphorIcons.house,
                activeIcon: PhosphorFill.house,
                label: Str.tabHome.of(context),
                index: 0,
                current: index,
                onTap: onSelect),
            _Tab(
                icon: PhosphorIcons.plant,
                activeIcon: PhosphorFill.plant,
                label: Str.tabGarden.of(context),
                index: 1,
                current: index,
                onTap: onSelect),
            _SeasonTab(active: index == 2, onTap: () => onSelect(2)),
            _Tab(
                icon: PhosphorIcons.leaf,
                activeIcon: PhosphorFill.leaf,
                label: Str.tabExplore.of(context),
                index: 3,
                current: index,
                onTap: onSelect),
            _Tab(
                icon: PhosphorIcons.bandaids,
                activeIcon: PhosphorFill.bandaids,
                label: Str.tabDiagnose.of(context),
                index: 4,
                current: index,
                onTap: onSelect),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.index,
    required this.current,
    required this.onTap,
  });

  final IconData icon;

  /// The Fill weight of the same glyph, for the selected tab (base 7).
  final IconData activeIcon;
  final String label;
  final int index;
  final int current;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final on = index == current;
    // Labels are not drawn (base 8.8) but the screen reader still reads them.
    return Semantics(
      selected: on,
      label: label,
      button: true,
      child: Pressable(
        onTap: () => onTap(index),
        child: SizedBox(
          width: 52,
          height: 44,
          child: Icon(
            on ? activeIcon : icon,
            size: 24,
            color: on ? AppColors.ink : AppColors.inkMuted,
          ),
        ),
      ),
    );
  }
}

/// The one emphasised tab (base 8.8): a 52 accent circle inside the pill, never
/// rising above it.
class _SeasonTab extends StatelessWidget {
  const _SeasonTab({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: active,
        label: Str.tabSeason.of(context),
        child: Pressable(
          onTap: onTap,
          haptic: Haptics.press,
          child: Container(
            width: 56,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            alignment: Alignment.center,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
              child: Icon(PhosphorIcons.path,
                  color: AppColors.onAccent, size: 26),
            ),
          ),
        ),
      );
}

/// The analytics ask, once per install. Onboarding asks it on the hello
/// screen so the funnel after it is measured; the shell asks again only if
/// that was skipped (the reinstall/sign-in path).
Future<void> askAnalyticsConsentOnce(BuildContext context) async {
  final repo = RepositoryScope.of(context);
  if (await repo.meta(Analytics.metaKey) != null) return;
  if (!context.mounted) return;
  final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(Str.analyticsAskTitle.of(context)),
          content: Text(Str.analyticsAskBody.of(context)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(Str.analyticsAskNo.of(context)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(Str.analyticsAskYes.of(context)),
            ),
          ],
        ),
      ) ??
      false;
  await repo.setMeta(Analytics.metaKey, yes ? 'yes' : 'no');
  await Analytics.setConsent(yes);
}

