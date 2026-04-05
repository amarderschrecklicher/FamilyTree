import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/tree_provider.dart';
import 'providers/photo_provider.dart';
import 'config/theme.dart';
import 'config/routes.dart';

void main() {
  runApp(const FamilyTreeApp());
}

class FamilyTreeApp extends StatefulWidget {
  const FamilyTreeApp({super.key});

  @override
  State<FamilyTreeApp> createState() => _FamilyTreeAppState();
}

class _FamilyTreeAppState extends State<FamilyTreeApp> {
  final _authProvider = AuthProvider();
  final _treeProvider = TreeProvider();
  final _photoProvider = PhotoProvider();
  late final _router = createRouter(_authProvider);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider.value(value: _treeProvider),
        ChangeNotifierProvider.value(value: _photoProvider),
      ],
      child: MaterialApp.router(
        title: 'Family Tree',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        routerConfig: _router,
      ),
    );
  }
}
