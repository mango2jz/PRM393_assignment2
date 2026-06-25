# Understanding This Flutter Todo App — A Ground-Up Guide

> Written for someone who has never touched Dart or Flutter. We start from the
> absolute foundations and build up, one concept at a time, until every line of
> this project makes sense. Read it top to bottom — each section assumes the one
> before it.

---

## Part 0 — The 30-second mental model

Before any detail, hold these two sentences in your head. Everything else hangs off them:

1. **Dart** is the *language* you write (like Java, C#, or JavaScript).
2. **Flutter** is the *toolkit* that turns your Dart code into a real app you can run on iPhone, Android, web, Windows, Mac, and Linux — all from one codebase.

And the single most important idea in Flutter:

> **Everything you see on screen is a "Widget", and your UI is a tree of widgets. You never draw pixels directly — you describe what the screen should look like, and Flutter draws it for you.**

If that feels abstract, don't worry. We'll make it concrete.

---

## Part 1 — The language: Dart in 10 minutes

You can't read the project without reading Dart. Here are the only language
features this project uses. I'll explain each with a tiny example.

### 1.1 Variables and types

Dart is **statically typed** — every variable has a type known ahead of time.
This catches mistakes before the app even runs.

```dart
String name = 'Duy';   // text
int age = 30;          // whole number
bool isStudent = true; // true/false
double price = 9.99;   // decimal number
```

`final` means "assign once, never change the reference again":

```dart
final String city = 'Hanoi'; // cannot be reassigned later
```

> **Why `final` matters here:** Flutter widgets are *immutable* (we'll explain
> why soon), so their fields are almost always `final`. You'll see this pattern
> constantly.

### 1.2 Functions

```dart
// A function that returns an int
int add(int a, int b) {
  return a + b;
}

// Short form when the body is a single expression ("fat arrow"):
int addShort(int a, int b) => a + b;
```

The `=>` ("fat arrow") is just shorthand for `{ return ...; }`. You'll see it a lot.

### 1.3 Classes

A **class** is a blueprint. An **object** (or "instance") is a thing built from
that blueprint.

```dart
class Dog {
  Dog(this.name);   // constructor: how you build one
  String name;      // a field (data the object holds)

  void bark() {     // a method (something the object can do)
    print('$name says woof');
  }
}

// Using it:
final myDog = Dog('Rex');
myDog.bark(); // prints: Rex says woof
```

Notes:
- `Dog(this.name)` is a **constructor**. `this.name` is Dart shorthand meaning
  "take the value passed in and store it in the `name` field". Saves typing.
- `$name` inside a string is **string interpolation** — it drops the variable's
  value into the text. `'$name says woof'` becomes `'Rex says woof'`.

### 1.4 Two ways to pass arguments: positional vs named

Dart has **two styles** of parameters. Understanding the difference is the whole
point of this section, so let's put them side by side.

#### Positional parameters (the "normal" ones)

These are the parameters you've already seen — declared *without* braces. They
are matched **by their position/order**, not by name:

```dart
int subtract(int a, int b) {
  return a - b;
}

subtract(10, 3); // a=10, b=3  → 7
subtract(3, 10); // a=3,  b=10 → -7   (order flipped = different result!)
```

The caller must:
- pass them in the **exact order** declared,
- pass **all** of them (they're required by default),
- and *cannot* write the parameter's name at the call site.

This is fine for 1–2 obvious arguments. But it gets unreadable fast:

```dart
// What do these booleans even mean? You can't tell from the call.
createUser('Duy', true, false, true);
```

#### Named parameters (the ones wrapped in `{}`)

When you wrap parameters in **curly braces `{}`**, they become **named**. Now the
caller matches them **by name**, and order no longer matters:

```dart
class Person {
  Person({required this.name, this.age = 0});
  String name;
  int age;
}

// All of these are valid — you label each argument:
final a = Person(name: 'Duy', age: 30);
final b = Person(age: 30, name: 'Duy'); // order swapped, still works
final c = Person(name: 'Duy');          // age omitted → defaults to 0
```

Inside the `{}` you get two extra tools that **don't exist** for positional
parameters:

- `required` — "the caller *must* provide this." Without `required`, a named
  parameter is **optional**.
- `this.age = 0` — a **default value** used when the caller leaves it out.

#### The difference at a glance

| | **Positional** (no braces) | **Named** (`{}`) |
|---|---|---|
| Matched by | Order/position | Name (label) |
| Order matters? | **Yes** | **No** |
| Written at call site? | `f(10, 3)` | `f(name: 'Duy', age: 30)` |
| Optional by default? | No (all required) | **Yes** (unless marked `required`) |
| Can have default value? | Not in this simple form | Yes (`age = 0`) |
| Best for | 1–2 obvious arguments | Many arguments, booleans, or optional config |

#### Why named parameters matter so much in Flutter

Flutter widgets often take **many** arguments, most of them optional. Compare:

```dart
// Hypothetical positional version — unreadable, and you'd have to pass
// every argument in the right order even to set just one:
Container(16.0, Colors.blue, EdgeInsets.all(8), null, null, child);

// The real named version — self-documenting, set only what you need:
Container(
  width: 16.0,
  color: Colors.blue,
  padding: EdgeInsets.all(8),
  child: child,
);
```

That readability is exactly why nearly every Flutter widget constructor uses
named parameters. You'll see it in *every* widget in this project.

> You'll see `const TodoPage({super.key, required this.title})` in the project.
> That's this pattern: both `key` and `title` are **named** (they're in `{}`),
> `title` is **required**, and `key` is forwarded to the parent class. So you
> build it as `TodoPage(title: 'Todo List')` — naming the argument — not
> `TodoPage('Todo List')`. We'll revisit `key` later.
>
> Contrast with the `Task` model: `Task(this.title, {this.isDone = false})`.
> Here `title` is **positional** (no braces — you pass it first, by position)
> while `isDone` is **named and optional** (in `{}`, with a default). So you
> write `Task('Buy milk')` or `Task('Buy milk', isDone: true)`. This mix is a
> common, deliberate design: the one essential value is positional, the optional
> extras are named.

### 1.5 Generics: `List<Task>`

A `List` is an ordered collection (an array). The `<...>` says *what kind of
thing* it holds:

```dart
List<String> names = ['Ann', 'Bob'];  // a list of Strings
List<int> scores = [90, 85, 100];      // a list of ints
```

So `List<Task>` means "a list where every element is a `Task` object". The
compiler now guarantees you can't accidentally stuff a number into your task
list.

### 1.6 Null safety and `?` / `!`

Dart distinguishes "a String" from "a String that might be missing (null)":

```dart
String definitelyHasValue = 'hi';
String? maybeNull = null; // the ? means "could be null"
```

- `value?.something` — only access `something` if `value` isn't null.
- `value!` — "I promise this isn't null, trust me" (crashes if you're wrong).

> In the project: `_formKey.currentState!.validate()` — the `!` says "the form
> state definitely exists right now, let me use it".

That's all the Dart you need. Onward to Flutter.

---

## Part 2 — The big idea: declarative UI and the widget tree

### 2.1 Imperative vs declarative — the core shift

If you've seen older UI code (or none at all), the old "imperative" style works
like giving step-by-step commands:

```
1. find the label on screen
2. change its text to "5"
3. find the checkbox
4. tick it
```

You micromanage every change. It gets messy fast — you have to remember the
current state of everything and patch it by hand.

Flutter is **declarative**. You don't issue change commands. Instead you write a
function that says:

> "Given the current data, *here is what the entire screen should look like*."

When the data changes, Flutter calls that function again, compares the new
description to the old one, and efficiently updates only the pixels that actually
differ. You describe the *what*; Flutter handles the *how*.

```
UI = f(state)
```

Read that as: "the User Interface is a **function of** the current state (data)."
This one equation is the soul of Flutter (and React, SwiftUI, etc.).

### 2.2 Everything is a Widget

A **Widget** is a lightweight description of one piece of UI. Text is a widget.
A button is a widget. Padding (empty space) is a widget. Even layout rules like
"stack these vertically" are widgets (`Column`).

Widgets nest inside other widgets, forming a **tree**:

```
MaterialApp
 └─ Scaffold
     ├─ AppBar
     │   └─ Text("Todo List")
     └─ Column
         ├─ Form
         │   └─ Row
         │       ├─ TextFormField
         │       └─ ElevatedButton("Add Task")
         ├─ Row  ← filter + sort bar
         │   ├─ SegmentedButton (All | Done | Pending)
         │   └─ DropdownButton (Newest | Oldest | A→Z | Z→A)
         ├─ Row  ← counters
         │   ├─ Text("Total: N")
         │   └─ Text("Completed: N")
         └─ ListView
             ├─ ListTile (task 1)
             ├─ ListTile (task 2)
             └─ ...
```

This is *exactly* the structure of our app. When you read `build()` later, you're
just reading this tree written out in code, with each `child:`/`children:`
showing the parent→child relationship.

> **Key insight:** widgets are *cheap and disposable*. Flutter throws away and
> rebuilds widget descriptions constantly (potentially 60 times a second). They
> are immutable blueprints, not the actual pixels. The actual rendering is
> handled by a separate, optimized layer you rarely touch.

### 2.3 Two kinds of widgets: Stateless vs Stateful

This is the distinction the whole assignment hinges on.

| | **StatelessWidget** | **StatefulWidget** |
|---|---|---|
| Has changing data? | No | Yes |
| Example | A logo, a static label | A counter, a todo list, a form |
| Rebuilds when? | Only if its parent gives it new inputs | Whenever *its own* internal data changes |

- **StatelessWidget**: build it once from its inputs; it never changes itself.
  Think of a printed photograph.
- **StatefulWidget**: holds internal data ("state") that can change over time;
  when that data changes, it redraws itself. Think of a live dashboard.

Our app needs to *add, complete, and delete* tasks — the list of tasks changes
over time. So the screen must be a **StatefulWidget**. That's not a stylistic
choice; it's forced by the requirement that the UI react to changing data.

### 2.4 `setState` — the magic word

When you change the data inside a StatefulWidget, Flutter doesn't *automatically*
notice. You have to tell it: "I changed something, please rebuild." You do that
by wrapping the change in `setState`:

```dart
setState(() {
  _tasks.add(newTask); // change the data...
});                     // ...and setState triggers a rebuild
```

The flow is:

```
user taps button
   → your code runs, calls setState(() { change data })
      → Flutter re-runs build()
         → build() returns a new widget tree based on the new data
            → Flutter diffs old vs new tree, repaints only what changed
```

> **Common beginner bug:** changing `_tasks` *without* `setState`. The data
> updates in memory, but the screen never redraws, so it looks like nothing
> happened. Always mutate state inside `setState`.

---

## Part 3 — The project, file by file

Now we read the actual project. Open `lib/main.dart` alongside this.

### 3.1 Where a Flutter app begins: `main()`

```dart
void main() {
  runApp(const MyApp());
}
```

- Every Dart program starts at a function called `main`. It's the front door.
- `runApp(...)` is Flutter's "boot the UI" command. You hand it the **root
  widget** of your entire app, and Flutter mounts it on screen.
- `const MyApp()` builds an instance of our top-level widget. (`const` means
  "this object never changes, so Flutter can build it once and reuse it" — a
  performance hint. More on `const` in 3.7.)

### 3.2 The root: `MyApp` (a StatelessWidget)

```dart
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Todo List',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const TodoPage(title: 'Todo List'),
    );
  }
}
```

Line by line:

- `class MyApp extends StatelessWidget` — `MyApp` *is a* StatelessWidget. The app
  shell itself never changes, so stateless is correct here.
- `@override Widget build(...)` — **every widget must implement `build`**. This
  function returns the widget tree that this widget represents. `@override` just
  documents that we're replacing the parent class's empty `build`.
- `BuildContext context` — a handle to "where this widget sits in the tree." You
  use it to look things up (like the current theme). Don't overthink it now;
  treat it as a required parameter Flutter hands you.
- `MaterialApp` — the standard top-level wrapper for a **Material Design** app
  (Google's design language). It sets up navigation, theming, text direction,
  and dozens of defaults so you don't have to.
  - `title` — the app's name (used by the OS task switcher).
  - `theme` — colors and styling. `ColorScheme.fromSeed(seedColor: ...)` is a
    neat trick: give it *one* seed color and Flutter generates a full, harmonious
    palette (buttons, backgrounds, accents) for you.
  - `home` — the *first screen* shown. Here it's our `TodoPage`.

So `MyApp`'s only job is: "be a Material app, themed purple, showing TodoPage."

### 3.3 The data shape: the `Task` class

```dart
class Task {
  Task(this.title, {this.isDone = false}) : createdAt = DateTime.now();

  String title;
  bool isDone;
  final DateTime createdAt;
}
```

This is *not* a widget — it's a plain data holder ("model"). It answers: "what is
a single todo item made of?"

- `title` — the text of the task.
- `isDone` — whether it's completed (defaults to `false`, i.e. a new task starts
  incomplete).
- `createdAt` — the exact moment the task was created, stamped automatically.
  Used to sort tasks by time (Newest / Oldest).
- The `: createdAt = DateTime.now()` after the parameter list is an **initializer
  list** — it runs *before* the constructor body and is the correct place to set
  `final` fields that need a computed value. `DateTime.now()` captures "right
  now" at the instant the object is built.
- The constructor `Task(this.title, {this.isDone = false})` takes the title
  positionally and `isDone` as an optional named parameter.

> **Design lesson:** separate *data* (the `Task` model) from *presentation* (the
> widgets). The widget tree decides how a task *looks*; the `Task` class decides
> what a task *is*. Keeping these apart is a habit that scales to large apps.

### 3.4 The stateful screen: `TodoPage` + `_TodoPageState`

Here's the part that trips up newcomers: a StatefulWidget is *two* classes
working as a pair. Don't panic — there's a clean reason.

```dart
class TodoPage extends StatefulWidget {
  const TodoPage({super.key, required this.title});

  final String title;

  @override
  State<TodoPage> createState() => _TodoPageState();
}
```

- `TodoPage` is the **widget** half. It's immutable (note `final String title`)
  — it just holds the configuration passed in (the title).
- `createState()` is its one job: "create the object that will hold my mutable
  state." It returns a `_TodoPageState`.

**Why two classes?** Because widgets are thrown away and rebuilt constantly
(remember: cheap and disposable). If your data lived *in* the widget, it would be
lost on every rebuild. So Flutter keeps the changing data in a separate, *long-
lived* `State` object that survives across rebuilds. The widget is the
short-lived blueprint; the State is the persistent memory.

> The leading underscore in `_TodoPageState` means **private** in Dart —
> only visible inside this file. A convention for "internal, don't touch from
> outside."

Now the State class — the real engine:

```dart
class _TodoPageState extends State<TodoPage> {
  final List<Task> _tasks = <Task>[];
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
```

The three pieces of state this screen owns:

1. `_tasks` — **the heart of the app.** A list of `Task` objects, starting empty
   (`<Task>[]` is an empty list of Tasks). Everything the user does ultimately
   adds to, edits, or removes from this list.
2. `_controller` — a `TextEditingController` is the object that lets you *read and
   control* the text inside a text field. Want to know what the user typed?
   `_controller.text`. Want to clear the field? `_controller.clear()`.
3. `_formKey` — a `GlobalKey` is a unique ID handle. We attach it to the `Form`
   so we can later say "hey form, validate yourself" from our button code.

#### Cleaning up: `dispose`

```dart
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
```

Some objects (like `TextEditingController`) hold resources that must be released
when the screen is destroyed, or you leak memory. `dispose()` is the lifecycle
hook Flutter calls when this State is permanently removed. We release the
controller, then call `super.dispose()` to let the framework finish its own
cleanup.

> **Professional habit:** every controller you create, you dispose. Forgetting
> this is one of the most common Flutter memory leaks. Create → use → dispose.

### 3.5 The three actions (the "logic" of the app)

These three methods are *why the app exists*. Each follows the same pattern:
change `_tasks`, wrapped in `setState`.

```dart
  void _addTask() {
    if (!_formKey.currentState!.validate()) {
      return;                              // (1) validation gate
    }
    setState(() {
      _tasks.add(Task(_controller.text.trim())); // (2) add the task
    });
    _controller.clear();                   // (3) empty the input box
  }
```

1. `_formKey.currentState!.validate()` runs every validator in the form (we'll
   see the validator in 3.6). If input is empty, validation fails, the `if`
   triggers, and `return` bails out early — **no task is added**, and an error
   message appears. This is requirement #2 ("if empty → show validation
   message").
2. If validation passed, we create a new `Task` from the typed text
   (`.trim()` strips leading/trailing spaces) and add it to `_tasks` — inside
   `setState`, so the screen redraws and the new task appears.
3. Clear the text box so it's ready for the next entry.

```dart
  void _toggleTask(Task task) {
    setState(() {
      task.isDone = !task.isDone;
    });
  }
```

Flip the completed flag of `task`. `!x` means "the opposite of x" — done becomes
undone and vice versa. Wrapped in `setState`, so the strikethrough
appears/disappears. (Requirement #4.)

```dart
  void _deleteTask(Task task) {
    setState(() {
      _tasks.remove(task);
    });
  }
```

Remove `task` from the list. `setState` → the row vanishes immediately.
(Requirement #5.)

**Why pass the `Task` object instead of an index?**

The original code used `_toggleTask(int index)` and indexed into `_tasks`
directly. That was fine when every task was always visible. Now that we have
filters, the list shown on screen (`_filteredTasks`) is a *subset* of `_tasks` in
a potentially different order. The index of a row in the visible list does **not**
match its index in `_tasks`:

```
_tasks:          [A, B, C, D]   (full list, added in this order)
filter=Done:     [B, D]         (only completed ones)

Row 0 in UI = B → index 0 in filtered list, but index 1 in _tasks
Row 1 in UI = D → index 1 in filtered list, but index 3 in _tasks
```

If we still called `_tasks.removeAt(0)` when the user taps the first visible
row, we'd delete A — the wrong task. By passing the `Task` object itself,
`_tasks.remove(task)` finds and removes the *exact* object regardless of its
position in either list. Objects in `_filteredTasks` are the *same objects* (same
memory references) as those in `_tasks`, so `remove` works correctly.

```dart
  int get _completedCount => _tasks.where((Task t) => t.isDone).length;
```

A **getter** — a computed read-only value, used like a field but calculated on
the fly. `_tasks.where(...)` filters the list to only the tasks where `isDone` is
true, and `.length` counts them. This powers the "Completed: N" label (a bonus
feature).

> Notice: **all the data changes live in these methods, and every one of
> them mutates `_tasks` inside `setState`.** That's the entire state-management
> story of this app. No database, no external library — just a list and
> `setState`, exactly as the assignment required.

### 3.5b Enums, filter state, and the `_filteredTasks` getter

#### Enums — named sets of fixed values

An **enum** (enumeration) is a type whose only legal values are the ones you
name explicitly. Instead of passing raw strings like `'all'`, `'done'`, etc. and
risking typos, you declare:

```dart
enum TaskFilter { all, completed, incomplete }
enum TaskSort   { newest, oldest, az, za }
```

Now `TaskFilter.all`, `TaskFilter.completed`, etc. are the *only* valid values.
The compiler rejects anything else at compile time — typo-proof.

These are stored as two state variables alongside `_tasks`:

```dart
TaskFilter _filter = TaskFilter.all;   // which tasks to show
TaskSort   _sort   = TaskSort.newest;  // in what order
```

Both default to sensible values. Changing either calls `setState`, triggering a
rebuild that runs `_filteredTasks` again.

#### The `_filteredTasks` getter — filter then sort

```dart
List<Task> get _filteredTasks {
  final List<Task> result = switch (_filter) {
    TaskFilter.all       => List<Task>.of(_tasks),
    TaskFilter.completed => _tasks.where((Task t) => t.isDone).toList(),
    TaskFilter.incomplete => _tasks.where((Task t) => !t.isDone).toList(),
  };
  switch (_sort) {
    case TaskSort.newest:
      result.sort((Task a, Task b) => b.createdAt.compareTo(a.createdAt));
    case TaskSort.oldest:
      result.sort((Task a, Task b) => a.createdAt.compareTo(b.createdAt));
    case TaskSort.az:
      result.sort((Task a, Task b) => a.title.compareTo(b.title));
    case TaskSort.za:
      result.sort((Task a, Task b) => b.title.compareTo(a.title));
  }
  return result;
}
```

Two new Dart features appear here:

**Switch expression** (first `switch`):

```dart
final List<Task> result = switch (_filter) {
  TaskFilter.all       => List<Task>.of(_tasks),
  TaskFilter.completed => _tasks.where(...).toList(),
  TaskFilter.incomplete => _tasks.where(...).toList(),
};
```

This is Dart 3's **switch expression** — it evaluates to a *value* and can be
used on the right side of an assignment. Each arm is `pattern => value`. The
compiler checks that every enum case is covered (exhaustive) — if you added a
new value to `TaskFilter` and forgot to handle it here, the code would not
compile. Compare to the classic `switch` *statement* (second `switch`) used for
the sort, which runs code but doesn't produce a value.

**`List<Task>.of(_tasks)`** creates a *copy* of `_tasks`, not a reference to the
same list. This is important: we sort the copy, so `_tasks` (the source of truth,
in insertion order) is never mutated by the sort.

**`.sort((a, b) => b.createdAt.compareTo(a.createdAt))`** — `sort` takes a
comparator function. It calls your function with two elements and expects:
- negative number → `a` comes before `b`
- positive number → `b` comes before `a`
- zero → same position

`b.compareTo(a)` (b first) = **descending** (newest first). Swap to
`a.compareTo(b)` for ascending (oldest first). For A→Z, `a.title.compareTo(b.title)`
compares strings alphabetically.

The getter is called inside `build()`:

```dart
final List<Task> displayed = _filteredTasks;
```

Every rebuild recomputes it from scratch. Because it's a getter (not stored
state), it's always up to date with the latest `_tasks`, `_filter`, and `_sort`.

### 3.6 Drawing the screen: `build()`

This is the longest method, but it's *only* the widget tree from Part 2.2
written in code. Let's walk the structure, not every bracket.

```dart
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar( ... ),
      body: Column( children: [ ... ] ),
    );
  }
```

- **`Scaffold`** — the standard page skeleton for a Material screen. It gives you
  named "slots": `appBar` (top bar), `body` (main content), and optionally a
  floating button, drawer, etc. You fill the slots; it handles the layout.
- **`AppBar`** — the bar across the top, showing the title text.
- **`body: Column`** — a `Column` stacks its `children` **vertically**, top to
  bottom. Our column has three stacked sections:

**Section 1 — the input form:**

```dart
Form(
  key: _formKey,                 // ties the form to our key
  child: Row(                    // Row = horizontal layout
    children: [
      Expanded(                  // "take all remaining horizontal space"
        child: TextFormField(
          controller: _controller,
          decoration: const InputDecoration(
            labelText: 'New task',
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a task';   // error text if empty
            }
            return null;                       // null = valid, no error
          },
          onFieldSubmitted: (_) => _addTask(), // pressing Enter also adds
        ),
      ),
      const SizedBox(width: 12),  // a fixed 12px gap (spacer)
      ElevatedButton(
        onPressed: _addTask,      // tapping runs _addTask
        child: const Text('Add Task'),
      ),
    ],
  ),
)
```

Things worth naming:
- `Row` lays widgets out left-to-right; `Column` top-to-bottom. Composing rows
  inside columns is how you build any 2D layout.
- `Expanded` tells the text field to grow and fill the leftover width so the
  button sits snugly on the right.
- The **`validator`** is the rule for "valid input." Return an error string to
  show a message; return `null` to mean "all good." This is what
  `_formKey.currentState!.validate()` runs in `_addTask`.
- `onPressed: _addTask` — note **no parentheses**. We pass the function *itself*
  as the thing to call later (on tap), not its result. `onPressed: _addTask()`
  would be a bug — it would call it immediately during build.

**Section 2 — the counters (bonus):**

```dart
Row(
  children: [
    Text('Total: ${_tasks.length}'),
    const SizedBox(width: 16),
    Text('Completed: $_completedCount'),
  ],
)
```

Just two text labels showing the total count and the completed count, recomputed
every rebuild. Because they're read inside `build`, they automatically stay
correct after every `setState`.

**Section 2 — filter + sort bar:**

```dart
Row(
  children: [
    Expanded(
      child: SegmentedButton<TaskFilter>(
        segments: [ /* All / Done / Pending */ ],
        selected: {_filter},
        onSelectionChanged: (Set<TaskFilter> s) {
          setState(() => _filter = s.first);
        },
      ),
    ),
    DropdownButton<TaskSort>(
      value: _sort,
      items: [ /* Newest / Oldest / A→Z / Z→A */ ],
      onChanged: (TaskSort? v) {
        if (v != null) setState(() => _sort = v);
      },
    ),
  ],
)
```

- **`SegmentedButton`** — a Material 3 widget that renders a group of mutually
  exclusive options as a connected button strip. `selected` takes a `Set` (even
  though only one item is ever in it); `onSelectionChanged` fires when the user
  picks a segment.
- **`DropdownButton`** — a standard dropdown selector. `value` is the currently
  selected item; `onChanged` fires when the user picks a new one. The `?` in
  `TaskSort? v` is there because Flutter can theoretically pass `null` on some
  platforms — the `if (v != null)` guard handles that.
- Both call `setState` to update `_filter` or `_sort`, which causes `build()` to
  run again, which recomputes `_filteredTasks`, which updates the list. The
  `UI = f(state)` loop at work again.

**Section 3 — the task list:**

```dart
Expanded(
  child: _tasks.isEmpty
      ? const Center(child: Text('No tasks yet. Add one above.'))
      : displayed.isEmpty
          ? const Center(child: Text('No tasks match this filter.'))
          : ListView.builder(
              itemCount: displayed.length,
              itemBuilder: (context, index) {
                final task = displayed[index];
                return ListTile( ... );
              },
            ),
)
```

- **Two-level ternary**: first checks if `_tasks` is empty (no tasks at all →
  "Add one above"), then checks if the *filtered* list is empty (tasks exist but
  none match the active filter → "No tasks match this filter"), then finally
  renders the list. Nesting ternaries this way is common in Flutter `build()`
  methods for conditional UI.
- `displayed` is the pre-computed `_filteredTasks` list. `itemCount` and
  `itemBuilder` now use `displayed`, not `_tasks` directly — so the `ListView`
  always shows only the filtered + sorted subset.
- The `? :` is a **ternary** — a compact if/else *for values*. Read it as:
  "if `_tasks` is empty, show the 'No tasks yet' message; otherwise, show the
  list."
- **`ListView.builder`** — a scrollable list that builds rows **lazily**: it only
  constructs the `ListTile`s currently on screen. If you had 10,000 tasks, it
  wouldn't build 10,000 widgets — only the ~15 visible ones. This is the
  efficient, idiomatic way to render lists of unknown/large size.
  - `itemCount` — how many rows total.
  - `itemBuilder` — a function Flutter calls per row; it receives the `index` and
    returns the widget for that row. This is the "Use ListView to show tasks"
    requirement.

Each row is a `ListTile`:

```dart
ListTile(
  title: Text(
    task.title,
    style: TextStyle(
      decoration: task.isDone
          ? TextDecoration.lineThrough   // strike it out when done
          : TextDecoration.none,
      color: task.isDone ? Colors.grey : null,
    ),
  ),
  leading: const Icon(Icons.note),       // icon on the left
  trailing: Row(                          // two buttons on the right
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        icon: Icon(task.isDone ? Icons.check_circle : Icons.check_circle_outline),
        onPressed: () => _toggleTask(index),
      ),
      IconButton(
        icon: const Icon(Icons.delete),
        onPressed: () => _deleteTask(index),
      ),
    ],
  ),
)
```

- **`ListTile`** is a pre-made row layout with conventional slots: `leading`
  (left), `title` (center), `trailing` (right). It saves you from hand-building
  row layouts for the common "icon + text + actions" pattern.
- The **conditional style** is the visual completion cue: when `task.isDone`, the
  title gets `TextDecoration.lineThrough` (strikethrough) and turns grey. This is
  requirement #4 ("completed task should show strikethrough").
- The two `IconButton`s wire taps to our logic: `() => _toggleTask(index)` and
  `() => _deleteTask(index)`. The `() => ...` wrapper is a tiny anonymous
  function ("when tapped, call this with *this* index"). We need the wrapper
  because each row must remember *its own* index.
- The complete icon itself changes (`check_circle` vs `check_circle_outline`)
  depending on `isDone` — a filled vs outline circle — giving instant visual
  feedback.

That's the entire UI. Re-read the tree in Part 2.2; you'll now recognize every
node.

### 3.7 A note on `const`

You've seen `const` sprinkled everywhere (`const Text(...)`, `const SizedBox(...)`).
`const` marks a widget that is *fully known at compile time and never changes*.
Flutter builds it once and reuses the same instance forever, skipping rebuilds
for that subtree. It's a free performance win — use it on any widget whose
contents don't depend on changing data. (You *can't* use it on `Text(task.title)`
because `task.title` varies at runtime — only on truly constant things like
`Text('Add Task')`.)

---

## Part 4 — Putting it all together: a full data flow

Let's trace one complete user action end to end, because this is the moment the
whole model clicks.

**Scenario: the user types "Buy milk" and taps "Add Task".**

1. As they type, the `TextFormField` stores the text inside `_controller`. (No
   rebuild needed — the controller just holds it.)
2. They tap the button. Flutter fires `onPressed`, which calls `_addTask()`.
3. `_addTask` runs `_formKey.currentState!.validate()`. The validator sees
   "Buy milk" is non-empty → returns `null` (valid) → `validate()` returns true.
4. We enter `setState(() { _tasks.add(Task('Buy milk')); })`. The list now has
   one task. `setState` flags the State as "dirty."
5. Flutter re-runs `build()`. This time `_tasks.isEmpty` is false, so the
   `ListView.builder` runs, producing one `ListTile` showing "Buy milk". The
   "Total: 1" label updates too (it reads `_tasks.length`).
6. Flutter diffs the new tree against the old one, sees the new row + changed
   label, and repaints just those.
7. `_controller.clear()` empties the input box.

The user sees: the box clears, "Buy milk" appears in the list, the counter ticks
to 1. All from one `setState`. **That is `UI = f(state)` in motion.**

Now imagine they tap the complete button: `_toggleTask(0)` → `setState` flips
`isDone` → rebuild → that row's title is now struck through and grey, "Completed"
becomes 1. Same loop, every time. Once you internalize this loop, *all* of
Flutter is variations on it.

---

## Part 5 — The folders: what is all that other stuff?

When you opened the project you saw many folders. Here's what matters and what
you can ignore for now.

| Path | What it is | Do you touch it? |
|---|---|---|
| `lib/` | **Your Dart code lives here.** `lib/main.dart` is the entry point. | **Yes — this is where you work.** |
| `test/` | Automated tests. `widget_test.dart` checks the app behaves. | Yes, when writing tests. |
| `pubspec.yaml` | The project manifest: name, dependencies (packages), assets. Like `package.json` (Node) or `requirements.txt` (Python). | Yes, to add packages. |
| `pubspec.lock` | Auto-generated exact versions of every dependency. | No — generated. |
| `analysis_options.yaml` | Linter rules (code-style/error checks). | Rarely. |
| `android/`, `ios/`, `web/`, `macos/`, `linux/`, `windows/` | Platform-specific wrapper projects Flutter generates so your one codebase can build for each OS. | Almost never, until you do platform-specific config. |
| `.dart_tool/`, `.idea/`, `.metadata` | Tooling/IDE bookkeeping. | No — auto-managed. |

> **The takeaway:** 95% of your beginner journey happens in `lib/` and `test/`.
> The platform folders exist so Flutter can wrap your code into a real
> installable app per platform — you mostly leave them alone.

### `pubspec.yaml` — dependencies in one place

```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
```

This lists packages your app needs. `flutter` is the framework itself.
`cupertino_icons` provides iOS-style icons. To add a package (say, for date
formatting), you'd add a line here and run `flutter pub get`. This project
deliberately uses **no extra packages** — the assignment required local state
only, no database or state-management libraries.

---

## Part 6 — How to run and test it

From inside the `todo_list/` folder:

```bash
# 1. Fetch dependencies (run once, or after editing pubspec.yaml)
flutter pub get

# 2. Run the app (pick a connected device / emulator / Chrome)
flutter run

# 3. Run the automated tests
flutter test

# 4. Static analysis — catches errors and style issues without running
flutter analyze
```

While `flutter run` is live, press **`r`** for **hot reload** — it injects your
code changes into the *running* app in under a second, *keeping the current
state*. This tight feedback loop is one of Flutter's best features: change code,
press `r`, see it instantly. Press **`R`** (capital) for a full **hot restart**
(resets state too).

### What the tests check (`test/widget_test.dart`)

The tests are a robot that pretends to be a user:

- **Validation test:** taps "Add Task" with an empty box → expects the
  "Please enter a task" message and *no* task added.
- **Add test:** types "Buy milk", taps add → expects the task to appear and
  "Total: 1".
- **Complete test:** adds a task, taps complete → expects the title to have
  `lineThrough` and "Completed: 1".
- **Delete test:** adds a task, taps delete → expects the task gone and
  "Total: 0".

`flutter test` runs all four headlessly (no real screen) in about a second. They
passed when the project was built. Tests like these are your safety net: change
the code, rerun them, and instantly know if you broke something.

---

## Part 7 — Glossary (quick reference)

| Term | One-line meaning |
|---|---|
| **Dart** | The programming language you write Flutter in. |
| **Flutter** | The toolkit that turns Dart into multi-platform apps. |
| **Widget** | A lightweight description of one piece of UI. |
| **Widget tree** | The nested structure of all widgets on screen. |
| **StatelessWidget** | A widget with no changing internal data. |
| **StatefulWidget** | A widget that holds changing data and redraws when it changes. |
| **State** | The long-lived object holding a StatefulWidget's mutable data. |
| **setState** | The call that tells Flutter "data changed, rebuild." |
| **build()** | The method returning a widget's UI tree from current data. |
| **BuildContext** | A handle to a widget's position in the tree. |
| **MaterialApp** | The Material-Design app shell wrapper. |
| **Scaffold** | The page skeleton (app bar + body + slots). |
| **Column / Row** | Vertical / horizontal layout widgets. |
| **ListView.builder** | A scrollable list that builds rows lazily. |
| **ListTile** | A pre-made row layout (leading/title/trailing). |
| **Form / validator** | Input grouping + per-field validation rules. |
| **TextEditingController** | Reads/controls a text field's content. |
| **GlobalKey** | A unique handle to a specific widget (here, the Form). |
| **final / const** | "Assign once" / "constant, known at compile time." |
| **`?` / `!`** | "Might be null" / "I promise it isn't null." |
| **hot reload** | Inject code changes into the running app, keeping state. |
| **enum** | A fixed set of named values; typo-proof alternative to raw strings. |
| **switch expression** | A `switch` that evaluates to a value (Dart 3); used for the filter logic. |
| **initializer list (`:`)** | Code after the constructor params but before `{}`; sets `final` fields. |
| **SegmentedButton** | A Material 3 widget for mutually exclusive button-group selection. |
| **DropdownButton** | A widget showing a single selected value that expands to a pick list. |
| **`.sort(comparator)`** | Sorts a list in-place; comparator returns negative/zero/positive. |
| **`List.of(...)`** | Creates a shallow copy of a list — sort the copy, keep the original intact. |
| **`List.remove(object)`** | Removes the first occurrence of the exact object; safe across filter subsets. |

---

## Part 8 — Your learning path from here

You now understand the *complete* foundation. To grow, try these, in order, on
this very project — each reinforces a concept above:

1. **Edit text** — change the app title or button label. Hot reload. (Builds
   confidence + the reload loop.)
2. **Show `createdAt` in the tile** — `Task` already has the field. Display it
   as a subtitle in each `ListTile` (use `ListTile(subtitle: Text(...))` with a
   formatted date string). (Practices reading model fields in the UI.)
3. **Add a priority field** — add `enum TaskPriority { low, medium, high }` to
   `Task` and a colored dot in the `ListTile` leading area. Then add a priority
   filter to the existing `SegmentedButton` or a second one. (Practices enums
   and extending an existing model + filter system.)
4. **Add editing** — tap a task title to open an `AlertDialog` with a
   `TextField` pre-filled with the current title. On confirm, update
   `task.title` via `setState`. (Practices dialogs, controllers, and in-place
   state mutation.)
5. **Make it persist** — add the `shared_preferences` package to `pubspec.yaml`,
   serialize `_tasks` to JSON on every `setState`, and load it back in
   `initState`. (Your first external dependency + lifecycle hook beyond
   `dispose`.)

Each step is a small, safe change to a project you already understand. That's the
fastest way to learn: not reading more theory, but bending working code and
watching what happens.

> **Final lecturer's note:** Flutter feels like a lot at first because it bundles
> a language, a layout system, and a UI paradigm. But notice how *little* of it
> this real app actually needed: a data class, one stateful screen, a list, and
> `setState`. You don't learn Flutter by memorizing every widget — you learn it
> by mastering `UI = f(state)` and then looking up the specific widget you need,
> when you need it. You now have the spine. The rest is vocabulary.
