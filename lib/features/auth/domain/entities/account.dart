class Account {
  const Account({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final DateTime createdAt;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  /// Membaca objek `user` dari respons backend.
  factory Account.fromJson(Map<String, dynamic> json) {
    return Account(
      id: '${json['id'] ?? ''}',
      fullName: (json['name'] as String? ?? '').trim(),
      email: (json['email'] as String? ?? '').trim(),
      phone: (json['phone'] as String? ?? '').trim(),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
