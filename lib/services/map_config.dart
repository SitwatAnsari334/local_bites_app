class MapConfig {
  static const String googleMapsApiKey = 'YOUR_GOOGLE_MAPS_API_KEY';

  static bool get hasValidKey =>
      googleMapsApiKey.isNotEmpty &&
      !googleMapsApiKey.startsWith('YOUR_');
}
