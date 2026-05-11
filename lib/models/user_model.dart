class UserModel {
  final String name;
  final String phone;
  final String birth;
  final String email;
  final String password;

  UserModel({
    required this.name,
    required this.phone,
    required this.birth,
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name.trim(),
      'phone': phone.trim(),
      'birth': birth.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
    };
  }

  // 🔥 DB에서 받아올 때 안전용 (추후 필요)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      birth: json['birth'] ?? '',
      email: json['email'] ?? '',
      password: json['password'] ?? '',
    );
  }
}
