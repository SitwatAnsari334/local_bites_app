import 'package:cloud_firestore/cloud_firestore.dart';

/// Run this file once to seed Firestore with initial data.
/// Usage: call `seedFirestore()` from main.dart after Firebase init.
Future<void> clearAndReseed() async {
  final firestore = FirebaseFirestore.instance;

  // Delete all universities
  final uniSnap = await firestore.collection('universities').get();
  for (final doc in uniSnap.docs) {
    await doc.reference.delete();
  }

  // Delete all food_items and their subcollections
  final foodSnap = await firestore.collection('food_items').get();
  for (final doc in foodSnap.docs) {
    // Delete reviews subcollection
    final reviewSnap = await doc.reference.collection('reviews').get();
    for (final r in reviewSnap.docs) {
      await r.reference.delete();
    }
    await doc.reference.delete();
  }

  // Also delete food_items subcollections in any batch-deleted docs
  // Then re-seed
  await seedFirestore();
}

Future<void> seedFirestore() async {
  final firestore = FirebaseFirestore.instance;

  // ── Universities ──
  final universities = {
    'smiu': {
      'shortName': 'SMIU',
      'fullName': 'Sindh Madrasatul Islam University Karachi',
    },
    'dawood': {
      'shortName': 'Dawood',
      'fullName': 'Dawood University Karachi',
    },
    'maju': {
      'shortName': 'MAJU',
      'fullName': 'Muhammad Ali Jinnah University Karachi',
    },
  };

  for (final entry in universities.entries) {
    final ref = firestore.collection('universities').doc(entry.key);
    final doc = await ref.get();
    if (!doc.exists) {
      await ref.set(entry.value);
    }
  }

  const centerLat = 24.8607;
  const centerLng = 67.0011;

  // ── Food Items ──
  final foodItems = [
    {
      'shopName': 'Samosa Point',
      'subtitle': 'Crispy Aloo Samosa',
      'rating': '4.6',
      'distance': '0.3 km',
      'imageColor': 'orange',
      'imageIcon': 'lunch_dining',
      'price': 'Rs. 20',
      'category': 'Samosa',
      'universityId': 'smiu',
      'latitude': centerLat + 0.002,
      'longitude': centerLng - 0.003,
    },
    {
      'shopName': 'Chaat Ghar',
      'subtitle': 'Dahi Puri Chaat',
      'rating': '4.8',
      'distance': '0.5 km',
      'imageColor': 'deepOrange',
      'imageIcon': 'ramen_dining',
      'price': 'Rs. 80',
      'category': 'Chaat',
      'universityId': 'smiu',
      'latitude': centerLat - 0.004,
      'longitude': centerLng + 0.005,
    },
    {
      'shopName': 'Pakora House',
      'subtitle': 'Mix Veg Pakora',
      'rating': '4.4',
      'distance': '0.4 km',
      'imageColor': 'brown',
      'imageIcon': 'fastfood',
      'price': 'Rs. 50',
      'category': 'Pakora',
      'universityId': 'smiu',
      'latitude': centerLat + 0.005,
      'longitude': centerLng + 0.002,
    },
    {
      'shopName': 'Fresh Juice Bar',
      'subtitle': 'Mix Fruit Juice',
      'rating': '4.5',
      'distance': '0.6 km',
      'imageColor': 'green',
      'imageIcon': 'local_drink',
      'price': 'Rs. 120',
      'category': 'Juice',
      'universityId': 'smiu',
      'latitude': centerLat - 0.001,
      'longitude': centerLng + 0.006,
    },
    {
      'shopName': 'Lassi Corner',
      'subtitle': 'Sweet Lassi',
      'rating': '4.7',
      'distance': '0.2 km',
      'imageColor': 'blueAccent',
      'imageIcon': 'local_cafe',
      'price': 'Rs. 60',
      'category': 'Lassi',
      'universityId': 'smiu',
      'latitude': centerLat + 0.003,
      'longitude': centerLng - 0.001,
    },
    {
      'shopName': 'Burger Bites',
      'subtitle': 'Zinger Burger',
      'rating': '4.3',
      'distance': '0.8 km',
      'imageColor': 'red',
      'imageIcon': 'lunch_dining',
      'price': 'Rs. 350',
      'category': 'Burger',
      'universityId': 'smiu',
      'latitude': centerLat - 0.006,
      'longitude': centerLng - 0.004,
    },
    {
      'shopName': 'Dahi Bhare Wala',
      'subtitle': 'Dahi Bhare with Imli',
      'rating': '4.9',
      'distance': '0.1 km',
      'imageColor': 'amber',
      'imageIcon': 'soup_kitchen',
      'price': 'Rs. 40',
      'category': 'Dahi Bhare',
      'universityId': 'smiu',
      'latitude': centerLat + 0.001,
      'longitude': centerLng - 0.002,
    },
    {
      'shopName': 'Bhel Corner',
      'subtitle': 'Bhel Puri Special',
      'rating': '4.2',
      'distance': '0.7 km',
      'imageColor': 'lime',
      'imageIcon': 'set_meal',
      'price': 'Rs. 30',
      'category': 'Bhel Puri',
      'universityId': 'smiu',
      'latitude': centerLat - 0.003,
      'longitude': centerLng + 0.003,
    },
    {
      'shopName': 'Pani Puri Stall',
      'subtitle': 'Teekha Pani Puri',
      'rating': '4.6',
      'distance': '0.3 km',
      'imageColor': 'teal',
      'imageIcon': 'bubble_chart',
      'price': 'Rs. 25',
      'category': 'Pani Puri',
      'universityId': 'smiu',
      'latitude': centerLat + 0.004,
      'longitude': centerLng - 0.005,
    },
    {
      'shopName': 'Kachori King',
      'subtitle': 'Aloo Kachori',
      'rating': '4.5',
      'distance': '0.4 km',
      'imageColor': 'deepPurple',
      'imageIcon': 'breakfast_dining',
      'price': 'Rs. 35',
      'category': 'Kachori',
      'universityId': 'smiu',
      'latitude': centerLat - 0.002,
      'longitude': centerLng + 0.004,
    },
  ];

  for (final item in foodItems) {
    await firestore.collection('food_items').add(item);
  }

  // ── Seed reviews for first food item ──
  final snap = await firestore.collection('food_items').limit(1).get();
  if (snap.docs.isNotEmpty) {
    final firstItemId = snap.docs.first.id;
    final reviewsRef = firestore
        .collection('food_items')
        .doc(firstItemId)
        .collection('reviews');
    final existing = await reviewsRef.limit(1).get();
    if (existing.docs.isEmpty) {
      await reviewsRef.add({
        'userName': 'Ahmed',
        'comment': 'Bahut crispy aur tasty!',
        'rating': 5,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await reviewsRef.add({
        'userName': 'Sara',
        'comment': 'Acha tha, dobara aaunga.',
        'rating': 4,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // ignore: avoid_print
  print('Firestore seeded successfully!');
}
