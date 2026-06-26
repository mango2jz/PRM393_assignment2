import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:todo_list/services/database_helper.dart';
import 'package:todo_list/services/auth_service.dart';
import 'package:todo_list/screens/login_screen.dart';
import 'package:todo_list/screens/todo_page.dart';

Widget buildTodoPage({
  required DatabaseHelperBase databaseHelper,
  required AuthService authService,
}) {
  return MaterialApp(
    home: TodoPage(
      title: 'Todo List',
      databaseHelper: databaseHelper,
      authService: authService,
    ),
  );
}

Future<DatabaseHelper> createInMemoryDatabase() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE tasks('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'title TEXT NOT NULL, '
          'is_done INTEGER NOT NULL DEFAULT 0, '
          'created_at TEXT NOT NULL'
          ')',
        );
        await db.execute(
          'CREATE TABLE users('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'email TEXT UNIQUE NOT NULL, '
          'password TEXT NOT NULL'
          ')',
        );
      },
      version: 1,
    ),
  );
  final helper = DatabaseHelper(database: db);
  await helper.initDatabase();
  return helper;
}

/// Allow real async work (DB ops) to complete, then pump to rebuild.
Future<void> pumpUntilReady(WidgetTester tester) async {
  await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
  await tester.pump();
}

void main() {
  late DatabaseHelper databaseHelper;
  late AuthService authService;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    databaseHelper = await createInMemoryDatabase();
    authService = AuthService(databaseHelper: databaseHelper);
    await authService.init();
  });

  group('TodoPage — existing functionality', () {
    testWidgets('empty input shows validation, does not add task',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTodoPage(
        databaseHelper: databaseHelper,
        authService: authService,
      ));
      await pumpUntilReady(tester);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      expect(find.text('Please enter a task'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('valid input adds a task and clears field',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTodoPage(
        databaseHelper: databaseHelper,
        authService: authService,
      ));
      await pumpUntilReady(tester);

      await tester.enterText(find.byType(TextFormField), 'Buy milk');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await pumpUntilReady(tester);

      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Total: 1'), findsOneWidget);
    });

    testWidgets('complete toggles strikethrough', (WidgetTester tester) async {
      await tester.pumpWidget(buildTodoPage(
        databaseHelper: databaseHelper,
        authService: authService,
      ));
      await pumpUntilReady(tester);

      await tester.enterText(find.byType(TextFormField), 'Task A');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await pumpUntilReady(tester);

      // Find the check_circle_outline icon and tap it (use first if multiple)
      await tester.tap(find.byIcon(Icons.check_circle_outline).first);
      await pumpUntilReady(tester);

      final Text title = tester.widget<Text>(find.text('Task A'));
      expect(title.style?.decoration, TextDecoration.lineThrough);
      expect(find.text('Completed: 1'), findsOneWidget);
    });

    testWidgets('delete removes task', (WidgetTester tester) async {
      await tester.pumpWidget(buildTodoPage(
        databaseHelper: databaseHelper,
        authService: authService,
      ));
      await pumpUntilReady(tester);

      await tester.enterText(find.byType(TextFormField), 'Task X');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await pumpUntilReady(tester);
      expect(find.text('Task X'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.delete).first);
      // Allow real async work to complete (DB operations) then pump for widget rebuild
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 500)));
      await tester.pump();
      await tester.pump();

      // Task should be removed from the list
      expect(find.text('Task X'), findsNothing);
    });
  });

  group('Edit task', () {
    testWidgets('edit dialog opens on tap, updates title on confirm',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTodoPage(
        databaseHelper: databaseHelper,
        authService: authService,
      ));
      await pumpUntilReady(tester);

      await tester.enterText(find.byType(TextFormField), 'Original');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await pumpUntilReady(tester);

      // Tap the task text to open edit dialog
      await tester.tap(find.text('Original'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      // Edit dialog should be visible
      expect(find.text('Edit Task'), findsOneWidget);

      // Use the dialog's TextFormField (last one added)
      await tester.enterText(find.byType(TextFormField).last, 'Updated');
      await tester.tap(find.text('Save'));
      await pumpUntilReady(tester);

      // Verify title changed (Text widget, not EditableText in dialog)
      expect(find.widgetWithText(ListTile, 'Updated'), findsOneWidget);
      expect(find.text('Original'), findsNothing);
    });

    testWidgets('edit cancel does not change title',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTodoPage(
        databaseHelper: databaseHelper,
        authService: authService,
      ));
      await pumpUntilReady(tester);

      await tester.enterText(find.byType(TextFormField), 'Keep me');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await pumpUntilReady(tester);

      await tester.tap(find.text('Keep me'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      // Verify original text still in list (as Text widget in ListTile)
      expect(find.widgetWithText(ListTile, 'Keep me'), findsOneWidget);
    });
  });

  group('AuthService', () {
    testWidgets('isLoggedIn returns false by default', (_) async {
      final status = await authService.isLoggedIn();
      expect(status, isFalse);
    });

    testWidgets('login with invalid credentials returns false', (_) async {
      final result = await authService.login('wrong@email.com', 'wrong');
      expect(result, isFalse);
    });

    testWidgets('login with valid credentials returns true', (_) async {
      final result = await authService.login('admin@example.com', 'admin123');
      expect(result, isTrue);
    });

    testWidgets('login then logout transitions correctly', (_) async {
      await authService.login('admin@example.com', 'admin123');
      expect(await authService.isLoggedIn(), isTrue);

      await authService.logout();
      expect(await authService.isLoggedIn(), isFalse);
    });

    testWidgets('auto-skip: isLoggedIn returns true after app restart simulation',
        (_) async {
      SharedPreferences.setMockInitialValues({'isLoggedIn': true});
      final freshDb = await createInMemoryDatabase();
      final freshAuth = AuthService(databaseHelper: freshDb);
      await freshAuth.init();
      expect(await freshAuth.isLoggedIn(), isTrue);
    });
  });

  group('LoginScreen', () {
    testWidgets('shows validation errors for empty fields',
        (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: LoginScreen(authService: authService, databaseHelper: databaseHelper),
      ));

      await tester.tap(find.text('Login'));
      await tester.pump();

      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
    });

    testWidgets('shows error on invalid credentials',
        (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: LoginScreen(authService: authService, databaseHelper: databaseHelper),
      ));

      await tester.enterText(find.byType(TextFormField).at(0), 'wrong@email.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'wrong');
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Invalid credentials'), findsOneWidget);
    });

    testWidgets('navigates to TodoPage on valid credentials',
        (WidgetTester tester) async {
      // Create a new DB for the post-login TodoPage
      final postLoginDb = await createInMemoryDatabase();
      final postLoginAuth = AuthService(databaseHelper: postLoginDb);
      await postLoginAuth.init();

      await tester.pumpWidget(MaterialApp(
        home: LoginScreen(authService: postLoginAuth, databaseHelper: postLoginDb),
      ));

      await tester.enterText(find.byType(TextFormField).at(0), 'admin@example.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'admin123');
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      // Should navigate to TodoPage after successful login (Todo List appears as AppBar title)
      expect(find.text('Todo List'), findsAtLeastNWidgets(1));
    });
  });
}
