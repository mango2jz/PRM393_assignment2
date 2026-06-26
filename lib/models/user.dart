class User {
  final int? id;
  final String email;
  final String password;

  User({
    this.id,
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'email': email.trim(),
    'password': password,
  };

  factory User.fromMap(Map<String, dynamic> map) => User(
    id: map['id'] as int?,
    email: map['email'] as String,
    password: map['password'] as String,
  );
}
