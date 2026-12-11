import 'dart:async';

import 'package:currency_picker/currency_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import 'money_format.dart';
import 'sembast_helper.dart';

/// The Android class that draws the home screen widget.
const String _widgetProvider = 'com.example.money_mama.BudgetWidgetProvider';

/// Setting: show only the progress bar on the widget, no amounts.
const String widgetHideAmountsKey = 'widgetHideAmounts';

/// Set when the widget's "+" button opened the app. The app switches to All
/// Records, which opens the add form and clears this.
final ValueNotifier<bool> addRecordRequested = ValueNotifier<bool>(false);

/// Keeps the home screen widget's numbers in step with the app's data.
///
/// The widget is drawn by Android and can't read the app's database, so after
/// every change the app saves ready-made text for the widget to show. It saves
/// this month and next month, so the widget can switch over on the 1st even
/// if the app isn't opened.
class HomeWidgetSync {
  HomeWidgetSync._();

  static Timer? _timer;

  /// Updates the widget shortly; several changes in a row (an import, for
  /// example) cause a single update.
  static void schedule() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 400), update);
  }

  static Future<void> update() async {
    try {
      final helper = SembastHelper.instance;
      final code = await helper.getCurrencyCode();
      final symbol = CurrencyService().findByCode(code)?.symbol ?? code;
      final hide =
          await helper.getSetting(widgetHideAmountsKey, defaultValue: false) ==
              true;

      // Same rules as the Plan page: budgets only count for expense
      // categories that still exist, and every expense in the month counts
      // as spent.
      final categoryIds =
          (await helper.getExpenseCategories()).map((c) => c['id']).toSet();

      final now = DateTime.now();
      final months = [
        DateTime(now.year, now.month),
        DateTime(now.year, now.month + 1),
      ];
      for (var i = 0; i < months.length; i++) {
        final key = DateFormat('yyyy-MM').format(months[i]);
        final planned = (await helper.getPlans(key))
            .where((p) => categoryIds.contains(p['categoryId']))
            .fold(
                0.0, (sum, p) => sum + (p['plannedAmount'] as num).toDouble());
        final spent = (await helper.getExpenses(monthYear: key))
            .fold(0.0, (sum, r) => sum + (r.value['amount'] as num).toDouble());
        final remaining = planned - spent;
        final percent =
            planned > 0 ? (spent / planned * 100).clamp(0, 100).round() : 0;

        final p = 'm$i';
        await HomeWidget.saveWidgetData<String>('${p}_key', key);
        await HomeWidget.saveWidgetData<String>(
            '${p}_label', DateFormat('MMMM yyyy').format(months[i]));
        await HomeWidget.saveWidgetData<String>(
            '${p}_spent', formatMoney(spent, symbol));
        await HomeWidget.saveWidgetData<String>(
            '${p}_planned', formatMoney(planned, symbol));
        await HomeWidget.saveWidgetData<String>(
            '${p}_remaining', formatMoney(remaining.abs(), symbol));
        await HomeWidget.saveWidgetData<bool>('${p}_over', remaining < 0);
        await HomeWidget.saveWidgetData<bool>('${p}_has_budget', planned > 0);
        await HomeWidget.saveWidgetData<int>('${p}_percent', percent);
      }
      await HomeWidget.saveWidgetData<bool>('hide_amounts', hide);
      await HomeWidget.updateWidget(qualifiedAndroidName: _widgetProvider);
    } catch (e) {
      // The widget is extra; never let it break the app.
      debugPrint('Home widget update failed: $e');
    }
  }

  static Future<bool> canAddToHomeScreen() async {
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Asks the launcher to add the widget; the phone shows its own dialog.
  static Future<void> addToHomeScreen() =>
      HomeWidget.requestPinWidget(qualifiedAndroidName: _widgetProvider);

  /// Listens for the widget's "+" button, both when it starts the app and
  /// when the app is already running.
  static Future<void> listenForAddButton() async {
    void handle(Uri? uri) {
      if (uri?.host == 'add') addRecordRequested.value = true;
    }

    try {
      handle(await HomeWidget.initiallyLaunchedFromHomeWidget());
      HomeWidget.widgetClicked.listen(handle);
    } catch (e) {
      debugPrint('Home widget launch handling failed: $e');
    }
  }
}
