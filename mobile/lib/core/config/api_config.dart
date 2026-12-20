// Classe qui regroupe la configuration de l'API en un seul endroit
class ApiConfig {
  // 10.0.2.2 = "localhost de ton PC" vu depuis l'émulateur Android
  // (sur un vrai téléphone, il faudra mettre l'IP de ton PC sur le Wi-Fi)
  static const String baseUrl = 'http://10.0.2.2:8000/api';
}