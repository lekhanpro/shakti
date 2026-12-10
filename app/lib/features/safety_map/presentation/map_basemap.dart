/// Basemap provider facts shown to the user. The style JSON itself comes from
/// `MapStyleService` (OpenFreeMap, boundary layers removed).
abstract final class MapBasemap {
  /// Required by OpenFreeMap, OpenMapTiles and the ODbL; always visible.
  static const attribution = '© OpenFreeMap © OpenMapTiles © OpenStreetMap contributors';

  static const openFreeMapUrl = 'https://openfreemap.org';
  static const openMapTilesUrl = 'https://www.openmaptiles.org/';
  static const osmCopyrightUrl = 'https://www.openstreetmap.org/copyright';
  static const photonUrl = 'https://photon.komoot.io';
  static const osrmAboutUrl = 'https://routing.openstreetmap.de/about.html';
  static const fixTheMapUrl = 'https://www.openstreetmap.org/fixthemap';
}
