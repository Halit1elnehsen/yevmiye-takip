import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:yevmiye_takip/providers/alarm_provider.dart';
import 'package:yevmiye_takip/providers/localization_provider.dart';
import 'package:yevmiye_takip/providers/settings_provider.dart';
import 'package:yevmiye_takip/screens/home_screen.dart';
import 'package:yevmiye_takip/screens/ringing_screen.dart';
import 'package:yevmiye_takip/screens/startup_screen.dart';
import 'package:yevmiye_takip/theme/app_theme.dart';

class YevmiyeTakipApp extends StatefulWidget {
  const YevmiyeTakipApp({super.key});

  @override
  State<YevmiyeTakipApp> createState() => _YevmiyeTakipAppState();
}

class _YevmiyeTakipAppState extends State<YevmiyeTakipApp>
    with WidgetsBindingObserver {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  StreamSubscription<AlarmSet>? _ringingSubscription;
  final Set<int> _handledRingingIds = {};
  final Set<int> _openedRingingIds = {};
  bool _showStartupScreen = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ringingSubscription = Alarm.ringing.listen(_handleRingingSet);
    Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _showStartupScreen = false);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleRingingSet(Alarm.ringing.value);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      for (final alarm in Alarm.ringing.value.alarms) {
        _openRingingScreenIfForeground(alarm);
      }
    }
  }

  void _handleRingingSet(AlarmSet alarmSet) {
    final activeIds = alarmSet.alarms.map((a) => a.id).toSet();
    _handledRingingIds.removeWhere((id) => !activeIds.contains(id));
    for (final alarm in alarmSet.alarms) {
      unawaited(_handleRingingAlarm(alarm));
    }
  }

  Future<void> _handleRingingAlarm(AlarmSettings alarmSettings) async {
    final currentContext = navigatorKey.currentContext;
    if (currentContext == null || !_handledRingingIds.add(alarmSettings.id)) {
      return;
    }
    final localization = Provider.of<LocalizationProvider>(
      currentContext,
      listen: false,
    );
    final alarmProvider = Provider.of<AlarmProvider>(
      currentContext,
      listen: false,
    );
    await localization.initialized;
    if (!mounted) return;
    await alarmProvider.handleAlarmRinging(
      alarmSettings,
      title: localization.translate('alarm_notification_title'),
      body: localization.translate('alarm_notification_body'),
      snooze: localization.translate('snooze_alarm'),
      stop: localization.translate('stop_alarm'),
    );
    if (!mounted) return;
    _openRingingScreenIfForeground(alarmSettings);
  }

  void _openRingingScreenIfForeground(AlarmSettings alarmSettings) {
    final isForeground =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (!isForeground || !_openedRingingIds.add(alarmSettings.id)) {
      return;
    }
    navigatorKey.currentState
        ?.push(
          MaterialPageRoute(
            builder: (context) => RingingScreen(alarmSettings: alarmSettings),
          ),
        )
        .whenComplete(() => _openedRingingIds.remove(alarmSettings.id));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ringingSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<LocalizationProvider, SettingsProvider>(
      builder: (context, localeProv, settingsProv, child) {
        AppTheme.setDarkMode(settingsProv.darkModeEnabled);
        return MaterialApp(
          navigatorKey: navigatorKey,
          title: 'Yevmiye Takip',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode:
              settingsProv.darkModeEnabled ? ThemeMode.dark : ThemeMode.light,
          home: _showStartupScreen ? const StartupScreen() : const HomeScreen(),
          locale: Locale(localeProv.currentLanguage),
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('tr', ''),
            Locale('en', ''),
            Locale('ar', ''),
          ],
          builder: (context, child) {
            return Directionality(
              textDirection: localeProv.currentLanguage == 'ar'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              child: child!,
            );
          },
        );
      },
    );
  }
}
