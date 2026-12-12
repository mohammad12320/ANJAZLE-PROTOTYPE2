class ServiceCategory {
  final String id;
  final String title;
  final String emoji;
  final int basePrice;

  const ServiceCategory({
    required this.id,
    required this.title,
    required this.emoji,
    required this.basePrice,
  });
}

class ServiceCatalog {
  static const List<ServiceCategory> all = [
    ServiceCategory(id: 'ac_tech', title: 'فني تبريد وتكييف', emoji: '❄️', basePrice: 80),
    ServiceCategory(id: 'carpenter', title: 'نجّار', emoji: '🪚', basePrice: 100),
    ServiceCategory(id: 'blacksmith', title: 'حدّاد', emoji: '⚒️', basePrice: 90),
    ServiceCategory(id: 'electrician', title: 'فني كهرباء وصيانة', emoji: '🛠️', basePrice: 70),
    ServiceCategory(id: 'mechanic', title: 'ميكانيكي', emoji: '🚗', basePrice: 120),
    ServiceCategory(id: 'plumber', title: 'سبّاك', emoji: '🚰', basePrice: 80),
    ServiceCategory(id: 'developer', title: 'مبرمج', emoji: '💻', basePrice: 250),
    ServiceCategory(id: 'tutor', title: 'مدرّس خصوصي', emoji: '📚', basePrice: 100),
  ];

  static String titleOf(String id) {
    return all.firstWhere((e) => e.id == id, orElse: () => all.first).title;
  }
}
