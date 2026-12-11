import 'package:flutter/widgets.dart';

import 'geo.dart';
import 'live_weather.dart';
import 'models.dart';
import 'repository.dart';

/// Ilovaning umumiy holati: asosiy ma'lumotlar, xarita va jonli ob-havo.
class AppState extends ChangeNotifier {
  AppState(this.loaded, this.geo, {bool fetchLive = true}) {
    if (fetchLive) refreshLive();
  }

  final LoadedData loaded;
  final UzGeo geo;

  AppData get data => loaded.data;

  LiveWeather? live;
  Object? liveError;
  bool liveLoading = false;

  Future<void> refreshLive() async {
    liveLoading = true;
    liveError = null;
    notifyListeners();
    try {
      live = await fetchLiveWeather(data.regions);
    } catch (e) {
      liveError = e;
    }
    liveLoading = false;
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
