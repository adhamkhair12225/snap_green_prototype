class UserModel {
  final String uid;
  final String fullName;
  final String username;
  final String email;
  final String phone;
  final int pointsBalance;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.username,
    required this.email,
    required this.phone,
    this.pointsBalance = 0,
  });

  UserModel copyWith({
    String? uid,
    String? fullName,
    String? username,
    String? email,
    String? phone,
    int? pointsBalance,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      pointsBalance: pointsBalance ?? this.pointsBalance,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'username': username,
      'usernameLower': username.toLowerCase(),
      'email': email,
      'phone': phone,
      'pointsBalance': pointsBalance,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return UserModel(
      uid: (map['uid'] as String?) ?? docId ?? '',
      fullName: map['fullName'] as String? ?? '',
      username: map['username'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      pointsBalance: (map['pointsBalance'] as num?)?.toInt() ?? 0,
    );
  }
}
