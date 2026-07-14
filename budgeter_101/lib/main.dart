import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/date_utils.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppDateUtils.ensureInitialized();
  runApp(const ProviderScope(child: BudgeterApp()));
}
