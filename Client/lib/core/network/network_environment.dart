/// Controls which backend environment the app targets.
class NetworkEnvironment {
  NetworkEnvironment._();

  static String get baseUrl {
    const customUrl = String.fromEnvironment('BASE_URL');
    if (customUrl.isNotEmpty) {
      return customUrl;
    }
    return 'https://apis.hutrac.hutechsolutions.in';
  }

  static String get wsBaseUrl {
    return baseUrl.replaceFirst('http', 'ws').replaceFirst('https', 'wss');
  }
}
