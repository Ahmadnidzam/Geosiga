import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/a11y.dart';
import 'core/alert_inbox.dart';
import 'core/alert_notifier.dart';
import 'core/device_session.dart';
import 'core/geosiga_api.dart';
import 'core/live_data.dart';
import 'core/live_status.dart';
import 'core/push.dart';
import 'core/theme.dart';
import 'features/action/action_page.dart';
import 'features/alerts/alerts_page.dart';
import 'features/assistant/assistant_bubble.dart';
import 'features/consent/consent_page.dart';
import 'features/drill/drill_page.dart';
import 'features/evacuation/evacuation_page.dart';
import 'features/home/home_page.dart';
import 'features/intro/intro_page.dart';
import 'features/map/national_map_page.dart';
import 'features/news/news_page.dart';
import 'features/settings/main_menu.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await A11y.load();
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in [
      ('Atkinson Hyperlegible', 'assets/fonts/OFL.txt'),
      ('llama.cpp', 'assets/licenses/llama.cpp.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString(file));
    }
  });
  runApp(GeosigaApp(session: await DeviceSession.load()));
}

/// Root widget: intro loads data (UI-02), consent comes next (MB-12), then home. Features live under
/// lib/features/ per plan/struktur-folder.md.
class GeosigaApp extends StatefulWidget {
  const GeosigaApp({super.key, required this.session, this.api});

  final DeviceSession session;
  final GeosigaApi? api;

  @override
  State<GeosigaApp> createState() => _GeosigaAppState();
}

class _GeosigaAppState extends State<GeosigaApp> with WidgetsBindingObserver {
  late final GeosigaApi _api = widget.api ?? GeosigaApi();
  final _nav = GlobalKey<NavigatorState>();

  /// Tests inject an API and start past the intro.
  late bool _introDone = !_live;

  /// Real app only: tests inject [GeosigaApp.api] and skip platform plugins.
  bool get _live => widget.api == null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_live) _startServices();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Opening the app counts as having seen an emergency alert.
    if (_live && state == AppLifecycleState.resumed) {
      AlertNotifier.instance.acknowledge();
      Push.start(_api, widget.session);
    }
  }

  Future<void> _startServices() async {
    await AlertNotifier.instance.init(onOpen: _openAlert);
    final launch = await AlertNotifier.instance.launchPayload();
    if (launch != null) _openAlert(launch);
    await AlertNotifier.instance.acknowledge();
    if (widget.session.choice != null) {
      await AlertNotifier.instance.requestPermissions();
    }
    await Push.start(_api, widget.session);
  }

  /// A notification was tapped: show its action popup from the latest
  /// (possibly stored) alert list.
  Future<void> _openAlert(String? payload) async {
    final q = widget.session.alertsQuery;
    try {
      final p = await _api.load(q == null ? 'alerts' : 'alerts?$q');
      final alert =
          ((p.body['alerts'] as List?) ?? [])
              .cast<Map<String, dynamic>>()
              .where((a) => '${a['id']}' == payload)
              .firstOrNull ??
          // Offline and the stored list predates the push: use the push copy.
          await AlertInbox.find(payload);
      if (alert != null) {
        _nav.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => ActionPage(alert: alert, notCurrent: p.notCurrent),
          ),
        );
      }
    } on Exception {
      // Nothing stored: the home screen explains that data is unavailable.
    }
  }

  void _changed() {
    setState(() {});
    if (_live) _startServices();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: A11y.all,
      builder: (context, _) => MaterialApp(
        title: 'GEOSIGA',
        navigatorKey: _nav,
        // Accessibility options (MB-07, UI-05) on top of the phone's own settings.
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: A11y.largeText.value
                  ? TextScaler.linear(mq.textScaler.scale(1) * 1.3)
                  : mq.textScaler,
              boldText: mq.boldText || A11y.boldText.value,
              disableAnimations:
                  mq.disableAnimations || A11y.reduceMotion.value,
            ),
            child: _TapFeedback(child: child!),
          );
        },
        theme: geosigaTheme(
          highContrast: A11y.highContrast.value,
          bigTargets: A11y.bigTargets.value,
          reduceMotion: A11y.reduceMotion.value,
        ),
        home: !_introDone
            ? IntroPage(
                api: _api,
                session: widget.session,
                // Services (notification prompt, push registration) start once
                // the intro has explained the permissions.
                onConsented: () => setState(() {}),
                onDone: () {
                  _introDone = true;
                  _changed();
                },
              )
            : widget.session.choice == null
            ? ConsentPage(api: _api, session: widget.session, onDone: _changed)
            : _Shell(
                api: _api,
                session: widget.session,
                onConsentChanged: _changed,
              ),
      ),
    );
  }
}

/// Five top-level screens (UI-02, UI-07); each keeps its state while switching
/// tabs and reads the same live data. The assistant bubble floats over them.
class _Shell extends StatefulWidget {
  const _Shell({
    required this.api,
    required this.session,
    required this.onConsentChanged,
  });

  final GeosigaApi api;
  final DeviceSession session;
  final VoidCallback onConsentChanged;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> with WidgetsBindingObserver {
  late final _live = LiveData(widget.api, widget.session)..start();
  AppTab _tab = AppTab.home;

  /// Tabs are built on first visit: the map loads tiles, and the evacuation
  /// page may start reading aloud.
  final _opened = {AppTab.home};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _live.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // The user may have moved while the app was in the background.
    _live.refresh();
    _live.locate();
  }

  void _go(AppTab tab) => setState(() {
    _tab = tab;
    _opened.add(tab);
  });

  void _openAlert(Map<String, dynamic> alert) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ActionPage(alert: alert, notCurrent: _live.notCurrent),
    ),
  );

  Widget _menu(Future<String> Function() readText) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      LinkDot(live: _live),
      MainMenuButton(
        api: widget.api,
        session: widget.session,
        onConsentChanged: widget.onConsentChanged,
        readText: readText,
      ),
    ],
  );

  Widget _page(AppTab tab) => switch (tab) {
    AppTab.home => HomePage(
      live: _live,
      onTab: _go,
      onAlert: _openAlert,
      menu: _menu,
    ),
    AppTab.map => NationalMapPage(
      live: _live,
      onAlert: _openAlert,
      menu: _menu,
    ),
    AppTab.evacuation => EvacuationPage(
      live: _live,
      onAlert: _openAlert,
      onDrill: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => DrillPage(api: widget.api)),
      ),
      menu: _menu,
    ),
    AppTab.news => NewsPage(api: widget.api, menu: _menu),
    AppTab.alerts => AlertsPage(live: _live, onAlert: _openAlert, menu: _menu),
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        IndexedStack(
          index: _tab.index,
          children: [
            for (final tab in AppTab.values)
              _opened.contains(tab) ? _page(tab) : const SizedBox.shrink(),
          ],
        ),
        Positioned.fill(
          child: AssistantBubble(api: widget.api, session: widget.session),
        ),
      ],
    ),
    bottomNavigationBar: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SourceStrip(live: _live),
        NavigationBar(
          selectedIndex: _tab.index,
          onDestinationSelected: (i) => _go(AppTab.values[i]),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map),
              label: 'Peta',
            ),
            NavigationDestination(
              icon: Icon(Icons.directions_run),
              label: 'Evakuasi',
            ),
            NavigationDestination(
              icon: Icon(Icons.campaign_outlined),
              selectedIcon: Icon(Icons.campaign),
              label: 'Berita',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_active_outlined),
              selectedIcon: Icon(Icons.notifications_active),
              label: 'Waspada',
            ),
          ],
        ),
      ],
    ),
  );
}

/// Short vibration on each tap when the user turns it on (UI-05).
/// shortcut: fires on any tap, not only buttons; fine for a feedback aid.
class _TapFeedback extends StatelessWidget {
  const _TapFeedback({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    Offset? down;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => down = e.position,
      onPointerUp: (e) {
        // A drag or scroll is not a tap.
        if (A11y.haptics.value &&
            down != null &&
            (e.position - down!).distance < 12) {
          HapticFeedback.mediumImpact();
        }
      },
      child: child,
    );
  }
}
