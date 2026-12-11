class User {
  final int id;
  final String name;
  final String firstName;
  final String lastName;
  final String phone;
  final bool hasAccess;

  User({
    required this.id,
    required this.name,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.hasAccess,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json["id"],
        name: json["name"],
        firstName: json["first_name"],
        lastName: json["last_name"],
        phone: json["phone"],
        hasAccess: json["has_access"],
      );

  Map<String, dynamic> toMap() => {
        "id": id,
        "name": name,
        "first_name": firstName,
        "last_name": lastName,
        "phone": phone,
        "has_access": hasAccess,
      };
}
