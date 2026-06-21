import 'package:flutter/widgets.dart';

import '../screens/alarm/alarm_screen.dart';

/// Global navigator key. Lets alarms triggered from outside the widget tree
/// (a background notification tap, or the foreground [AlarmWatcher]) push the
/// full-screen [AlarmScreen].
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

bool _alarmOpen = false;

/// Pushes the full-screen [AlarmScreen] for [taskId] unless one is already up.
void routeToAlarm(String taskId) {
  if (_alarmOpen) return;
  final NavigatorState? nav = appNavigatorKey.currentState;
  if (nav == null) return;
  _alarmOpen = true;
  nav.push(AlarmScreen.route(taskId)).whenComplete(() => _alarmOpen = false);
}
