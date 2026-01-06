class Config {
  static const String host = '10.139.157.74';
  static const int port = 5000;

  // baseUrl dùng chung
  static String get baseUrl => 'http://$host:$port/api';
}
