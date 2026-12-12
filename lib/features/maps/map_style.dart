/// Dark style for Google Maps (used when the app is in dark mode).
const String kDarkMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#1d2c33"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#8fa7ad"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#14212a"}]},
  {"featureType":"administrative","elementType":"geometry","stylers":[{"color":"#3a4f58"}]},
  {"featureType":"poi","elementType":"geometry","stylers":[{"color":"#22363e"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#1c3a33"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#2c4049"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#1a2a31"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#3d5b66"}]},
  {"featureType":"transit","elementType":"geometry","stylers":[{"color":"#243942"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0e1a20"}]}
]
''';
