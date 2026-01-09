import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'supabase/init_supabase.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Alusta Supabase
  await initializeSupabaseData();
  
  runApp(
    const ProviderScope(
      child: BCSmartThingsApp(),
    ),
  );
}
