class Contact {
  String id;
  String name;
  String email;
  String phone;
  Map<String, dynamic> customFields;

  Contact({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.customFields,
  });

  factory Contact.fromMap(String id, Map<String, dynamic> data) {
    return Contact(
      id: id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      customFields: Map<String, dynamic>.from(data['customFields'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'customFields': customFields,
    };
  }
}
