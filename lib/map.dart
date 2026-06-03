import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'Homepage.dart';
import 'services/map_config.dart';
import 'screens/product_review_screen.dart';

class FoodMapScreen extends StatefulWidget {
  const FoodMapScreen({super.key});

  @override
  State<FoodMapScreen> createState() => _FoodMapScreenState();
}

class _FoodMapScreenState extends State<FoodMapScreen> {
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Center(child: Text('Login to see the map'));
    }

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
      builder: (context, userSnap) {
        if (userSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = userSnap.data?.data() as Map<String, dynamic>?;
        final uniId = data?['universityId'] as String?;
        final uniName = data?['universityName'] as String? ?? 'Food Map';

        return StreamBuilder<QuerySnapshot>(
          stream: uniId != null
              ? FirebaseFirestore.instance
                  .collection('food_items')
                  .where('universityId', isEqualTo: uniId)
                  .snapshots()
              : FirebaseFirestore.instance.collection('food_items').snapshots(),
          builder: (context, snap) {
            final items = snap.data?.docs ?? [];
            final markers = <Marker>{};
            final foodList = <Map<String, dynamic>>[];
            LatLng? firstLoc;

            for (final doc in items) {
              final d = doc.data() as Map<String, dynamic>;
              foodList.add(d);
              final lat = (d['latitude'] as num?)?.toDouble();
              final lng = (d['longitude'] as num?)?.toDouble();
              if (lat != null && lng != null) {
                final pos = LatLng(lat, lng);
                firstLoc ??= pos;
                markers.add(Marker(
                  markerId: MarkerId(doc.id),
                  position: pos,
                  infoWindow: InfoWindow(
                    title: d['shopName'] as String? ?? 'Food Shop',
                    snippet: d['subtitle'] as String? ?? '',
                  ),
                  icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
                ));
              }
            }

            final center = firstLoc ?? const LatLng(24.8607, 67.0011);

            return Scaffold(
              body: Stack(
                children: [
                  if (MapConfig.hasValidKey)
                    GoogleMap(
                      initialCameraPosition: CameraPosition(target: center, zoom: 15.5),
                      markers: markers,
                      myLocationEnabled: true,
                      myLocationButtonEnabled: true,
                      zoomControlsEnabled: false,
                      mapType: MapType.normal,
                      onMapCreated: (controller) {},
                    )
                  else
                    _FallbackMap(foodItems: foodList, universityName: uniName, center: center),

                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: Row(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8)],
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.arrow_back),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8)],
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(uniName,
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                        textAlign: TextAlign.center),
                                  ),
                                  if (!MapConfig.hasValidKey)
                                    Text('(offline map)',
                                        style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8)],
                            ),
                            child: Text('${items.length}',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFFFF6600))),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (items.isNotEmpty)
                    Positioned(
                      bottom: 20, left: 16, right: 16, height: 120,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, i) {
                          final d = items[i].data() as Map<String, dynamic>;
                          return _foodCard(items[i].id, d);
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _foodCard(String docId, Map<String, dynamic> data) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) {
      final FoodItem item = FoodItem.fromMap(docId, data);

      return ProductReviewScreen(
        productId: item.id,
        productName: item.shopName,
      );
    },
  ),
);
      },
      child: Container(
        width: 200, padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 12)],
        ),
        child: Row(
          children: [
            Container(
              height: 50, width: 50,
              decoration: BoxDecoration(
                color: _colorFromString(data['imageColor'] as String?),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_iconFromString(data['imageIcon'] as String?), color: Colors.white, size: 24),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(data['shopName'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(data['subtitle'] as String? ?? '', style: TextStyle(fontSize: 10, color: Colors.grey[600]), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(data['price'] as String? ?? '', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFFF6600))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _colorFromString(String? str) {
    switch (str?.toLowerCase()) {
      case 'orange': return Colors.orange;
      case 'deeporange': return Colors.deepOrange;
      case 'brown': return Colors.brown;
      case 'green': return Colors.green;
      case 'blueaccent': return Colors.blueAccent;
      case 'red': return Colors.red;
      case 'amber': return Colors.amber;
      case 'lime': return Colors.lime;
      case 'teal': return Colors.teal;
      case 'deeppurple': return Colors.deepPurple;
      default: return Colors.orange;
    }
  }

  IconData _iconFromString(String? str) {
    switch (str?.toLowerCase()) {
      case 'lunch_dining': return Icons.lunch_dining;
      case 'ramen_dining': return Icons.ramen_dining;
      case 'fastfood': return Icons.fastfood;
      case 'local_drink': return Icons.local_drink;
      case 'local_cafe': return Icons.local_cafe;
      case 'soup_kitchen': return Icons.soup_kitchen;
      case 'set_meal': return Icons.set_meal;
      case 'bubble_chart': return Icons.bubble_chart;
      case 'breakfast_dining': return Icons.breakfast_dining;
      default: return Icons.lunch_dining;
    }
  }
}

class _FallbackMap extends StatelessWidget {
  final List<Map<String, dynamic>> foodItems;
  final String universityName;
  final LatLng center;

  const _FallbackMap({
    required this.foodItems,
    required this.universityName,
    required this.center,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: _MapPainter(items: foodItems, universityName: universityName),
    );
  }
}

class _MapPainter extends CustomPainter {
  final List<Map<String, dynamic>> items;
  final String universityName;

  _MapPainter({required this.items, required this.universityName});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.grey[200]!
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final center = Offset(size.width / 2, size.height / 2 - 30);
    final uniCirclePaint = Paint()..color = const Color(0xFFFF6600).withValues(alpha: 0.15);
    canvas.drawCircle(center, 60, uniCirclePaint);
    final uniDotPaint = Paint()..color = const Color(0xFFFF6600);
    canvas.drawCircle(center, 10, uniDotPaint);

    final textPainter = TextPainter(
      text: TextSpan(
        text: universityName,
        style: TextStyle(color: Colors.grey[700], fontSize: 11, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(center.dx - textPainter.width / 2, center.dy + 16));

    final markerPaint = Paint()..color = const Color(0xFFFF6600);
    final dotPaint = Paint()..color = Colors.white;

    for (var i = 0; i < items.length && i < 8; i++) {
      final angle = (i * math.pi / 4) + 0.3;
      final distance = 80.0 + (i * 15);
      final x = center.dx + distance * _cos(angle);
      final y = center.dy + distance * _sin(angle);
      final pos = Offset(
        x.clamp(30.0, size.width - 30.0),
        y.clamp(30.0, size.height - 30.0),
      );

      final linePaint = Paint()
        ..color = const Color(0xFFFF6600).withValues(alpha: 0.15)
        ..strokeWidth = 1.5;
      canvas.drawLine(center, pos, linePaint);

      canvas.drawCircle(pos, 16, markerPaint);
      canvas.drawCircle(pos, 8, dotPaint);

      final name = items[i]['shopName'] as String? ?? '';
      final initialPainter = TextPainter(
        text: TextSpan(
          text: name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(color: Color(0xFFFF6600), fontSize: 10, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      );
      initialPainter.layout();
      initialPainter.paint(
        canvas,
        Offset(pos.dx - initialPainter.width / 2, pos.dy - initialPainter.height / 2),
      );

      final namePainter = TextPainter(
        text: TextSpan(
          text: name.length > 12 ? '${name.substring(0, 10)}..' : name,
          style: TextStyle(color: Colors.grey[700], fontSize: 9, fontWeight: FontWeight.w500),
        ),
        textDirection: TextDirection.ltr,
      );
      namePainter.layout();
      namePainter.paint(canvas, Offset(pos.dx - namePainter.width / 2, pos.dy + 20));
    }
  }

  double _cos(double angle) {
    var result = 1.0, term = 1.0;
    for (var n = 1; n <= 8; n++) {
      term *= -angle * angle / (2 * n * (2 * n - 1));
      result += term;
    }
    return result;
  }

  double _sin(double angle) {
    var result = angle, term = angle;
    for (var n = 1; n <= 8; n++) {
      term *= -angle * angle / (2 * n * (2 * n + 1));
      result += term;
    }
    return result;
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) => oldDelegate.items != items;
}
