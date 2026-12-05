class MapConfig {
  const MapConfig._();

  static const googleMapsApiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');
  static bool get isConfigured => googleMapsApiKey.isNotEmpty;
}
