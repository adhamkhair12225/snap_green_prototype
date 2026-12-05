class RestaurantItem {
  final String id;
  final String name;
  final String distance;
  final String ecoPerk;
  final String address;
  final String hours;
  final String description;

  const RestaurantItem({
    required this.id,
    required this.name,
    required this.distance,
    required this.ecoPerk,
    required this.address,
    required this.hours,
    required this.description,
  });

  static const List<RestaurantItem> sampleRestaurants = [
    RestaurantItem(
      id: 'cafe_1',
      name: 'Green Café',
      distance: '2.3 km',
      ecoPerk: '10% off when you bring a reusable cup',
      address: '24 Eco Park Avenue',
      hours: '7:30 AM - 9:00 PM',
      description:
          'Neighborhood organic coffee shop using compostable lids and offering discounts for reusable tumblers.',
    ),
    RestaurantItem(
      id: 'cafe_2',
      name: 'Leaf & Bean Roasters',
      distance: '1.1 km',
      ecoPerk: 'Free cup refill discount & glass bottle return',
      address: '108 Garden Street',
      hours: '8:00 AM - 10:00 PM',
      description:
          'Specialty café committed to zero-waste packaging and clean waste sorting stations.',
    ),
    RestaurantItem(
      id: 'cafe_3',
      name: 'Pure Earth Bistro',
      distance: '3.4 km',
      ecoPerk: 'Double GreenSnap points on takeaway containers',
      address: '52 Riverwalk Terrace',
      hours: '10:00 AM - 11:00 PM',
      description:
          'Plant-forward kitchen serving meals in returnable glass and recyclable paper packaging.',
    ),
  ];
}

class CollectionPointItem {
  final String id;
  final String name;
  final String distance;
  final String address;
  final String hours;
  final List<String> acceptedMaterials;
  final String mapUrl;

  const CollectionPointItem({
    required this.id,
    required this.name,
    required this.distance,
    required this.address,
    required this.hours,
    required this.acceptedMaterials,
    required this.mapUrl,
  });

  static const List<CollectionPointItem> sampleCollectionPoints = [
    CollectionPointItem(
      id: 'cp_1',
      name: "Dunkin' Donuts",
      distance: '0.8 km',
      address: 'Partner Drop-off & Recycling Point',
      hours: '8:00 AM - 12:00 AM',
      acceptedMaterials: ['PET Plastic', 'Cups & Lids', 'Paper'],
      mapUrl: 'https://maps.app.goo.gl/ziEt2CRWHUPVTyoP8',
    ),
    CollectionPointItem(
      id: 'cp_2',
      name: 'Starbucks',
      distance: '1.5 km',
      address: 'Partner Drop-off & Recycling Point',
      hours: '7:00 AM - 12:00 AM',
      acceptedMaterials: ['PET Plastic', 'Paper & Cardboard', 'Cups'],
      mapUrl: 'https://maps.app.goo.gl/GpKpYQmmJn3YExBf7',
    ),
    CollectionPointItem(
      id: 'cp_3',
      name: 'BLCK',
      distance: '2.6 km',
      address: 'Partner Drop-off & Recycling Point',
      hours: '9:00 AM - 12:00 AM',
      acceptedMaterials: ['PET Bottles', 'Beverage Cans', 'Cups'],
      mapUrl: 'https://maps.app.goo.gl/EcSdfNxacVEht8BVA',
    ),
  ];
}
