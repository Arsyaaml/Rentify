class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    this.phone = '',
    this.address = '',
    this.avatarUrl,
    this.returnReminderEnabled = true,
    this.isGuestFallback = false,
  });

  final String id;
  final String email;
  final String fullName;
  final String phone;
  final String address;
  final String? avatarUrl;
  final bool returnReminderEnabled;
  final bool isGuestFallback;

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? address,
    String? avatarUrl,
    bool? returnReminderEnabled,
  }) {
    return UserProfile(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      returnReminderEnabled:
          returnReminderEnabled ?? this.returnReminderEnabled,
      isGuestFallback: isGuestFallback,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['name'] ?? 'Pendaki Rentify')
          .toString(),
      phone: (json['phone'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      avatarUrl: json['avatar_url']?.toString(),
      returnReminderEnabled: json['return_reminder_enabled'] != false,
    );
  }
}
