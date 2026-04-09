class UserModel {
  final String id;
  final String name;
  final String email;
  String? disabilityType;
  bool useVoiceMode;
  bool useLargeText;
  bool useHighContrast;
  bool useVibration;
  String? communicationPref;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.disabilityType,
    this.useVoiceMode = false,
    this.useLargeText = false,
    this.useHighContrast = false,
    this.useVibration = false,
    this.communicationPref,
  });
}