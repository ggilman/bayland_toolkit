import 'package:bayland_review/bayland_review.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t0 = DateTime.utc(2026, 11, 1);
  final calls = <String>[];
  var storeAvailable = true;
  var requestFails = false;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    calls.clear();
    storeAvailable = true;
    requestFails = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('dev.britannio.in_app_review'), (call) async {
      calls.add(call.method);
      if (call.method == 'isAvailable') return storeAvailable;
      if (requestFails) throw PlatformException(code: 'error');
      return null;
    });
  });

  test('noteGoodMoment keeps the state and asks once the rules allow', () async {
    final review = StoreReview(store: InAppReview.instance);
    final prefs = SharedPreferencesAsync();
    for (var i = 0; i < 5; i++) {
      await review.noteGoodMoment(prefs: prefs, now: t0);
    }
    expect(calls, isEmpty, reason: 'not on the first day');
    await review.noteGoodMoment(prefs: prefs, now: t0.add(const Duration(days: 3)));
    expect(calls, contains('requestReview'));
    final state = await prefs.getString(StoreReview.prefsKey);
    expect(state, contains('"asks":1'));
    expect(state, contains('"moments":0'));
  });

  test('goodMoment: no ask is used up without a store, but a failed request uses one', () async {
    final review = StoreReview(store: InAppReview.instance);
    final ready = ReviewState(firstSeen: t0, moments: 5);
    final day3 = t0.add(const Duration(days: 3));

    storeAvailable = false;
    final unasked = await review.goodMoment(ready, now: day3);
    expect(calls, isNot(contains('requestReview')));
    expect(unasked.asks, 0);
    expect(unasked.moments, 6);

    storeAvailable = true;
    requestFails = true;
    final failed = await review.goodMoment(ready, now: day3);
    expect(calls, contains('requestReview'));
    expect(failed.asks, 1);
  });

  test('noteGoodMoment starts over when the saved state is unreadable', () async {
    final prefs = SharedPreferencesAsync();
    await prefs.setString(StoreReview.prefsKey, '{not json');
    await StoreReview(store: InAppReview.instance).noteGoodMoment(prefs: prefs, now: t0);
    expect(await prefs.getString(StoreReview.prefsKey), contains('"moments":1'));
  });
}
