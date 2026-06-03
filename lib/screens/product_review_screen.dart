import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProductReviewScreen extends StatefulWidget {
  final String productId;
  final String productName;

  const ProductReviewScreen({
    super.key,
    required this.productId,
    required this.productName,
  });

  @override
  State<ProductReviewScreen> createState() => _ProductReviewScreenState();
}

class _ProductReviewScreenState extends State<ProductReviewScreen> {
  final TextEditingController _reviewController = TextEditingController();
  int _selectedRating = 5;
  bool _isSubmitting = false;

  // Stream of reviews from Firestore
  Stream<List<Map<String, dynamic>>> _reviewsStream() {
    return FirebaseFirestore.instance
        .collection('products')
        .doc(widget.productId)
        .collection('reviews')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              data['docId'] = doc.id;
              return data;
            }).toList());
  }

  // Determine sentiment strictly from rating
  String _sentimentFromRating(int rating) {
    if (rating <= 2) return "negative";
    if (rating == 3) return "neutral";
    return "positive";
  }

  // Submit review
  Future<void> _submitReview() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final text = _reviewController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSubmitting = true);

    try {
      final sentiment = _sentimentFromRating(_selectedRating);

      final productRef = FirebaseFirestore.instance.collection('products').doc(widget.productId);

      // Create product if not exists
      final docSnapshot = await productRef.get();
      if (!docSnapshot.exists) {
        await productRef.set({
          'name': widget.productName,
          'averageRating': 0,
          'totalReviews': 0,
        });
      }

      // Add review
      await productRef.collection('reviews').add({
        'userId': uid,
        'text': text,
        'rating': _selectedRating,
        'sentiment': sentiment,
        'createdAt': Timestamp.now(),
      });

      await _updateProductRating(widget.productId);

      _reviewController.clear();
      setState(() => _selectedRating = 5);
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error submitting review: $e")));
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  // Delete review
  Future<void> _deleteReview(String docId) async {
    try {
      final productRef = FirebaseFirestore.instance.collection('products').doc(widget.productId);
      await productRef.collection('reviews').doc(docId).delete();
      await _updateProductRating(widget.productId);
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error deleting review: $e")));
    }
  }

  // Update average rating
  Future<void> _updateProductRating(String productId) async {
    final docRef = FirebaseFirestore.instance.collection('products').doc(productId);
    final reviews = await docRef.collection('reviews').get();
    if (reviews.docs.isEmpty) return;

    double total = 0;
    for (var doc in reviews.docs) {
      final rating = (doc['rating'] as num?)?.toDouble() ?? 3;
      total += rating;
    }

    final avgRating = total / reviews.docs.length;
    await docRef.update({
      'averageRating': avgRating,
      'totalReviews': reviews.docs.length,
    });
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.productName),
        backgroundColor: Colors.orangeAccent,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _reviewsStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final reviews = snapshot.data!;
                if (reviews.isEmpty) return const Center(child: Text("No reviews yet"));

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: reviews.length,
                  itemBuilder: (context, index) {
                    final data = reviews[index];
                    final sentiment = data['sentiment'] as String? ?? "neutral";
                    return _reviewCard(data, uid, sentiment);
                  },
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: List.generate(5, (index) {
                    return IconButton(
                      icon: Icon(
                        index < _selectedRating ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                      ),
                      onPressed: () => setState(() => _selectedRating = index + 1),
                    );
                  }),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _reviewController,
                        decoration: InputDecoration(
                          hintText: "Write a review...",
                          filled: true,
                          fillColor: Colors.grey[100],
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _isSubmitting
                        ? const CircularProgressIndicator()
                        : ElevatedButton(
                            onPressed: _submitReview,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orangeAccent,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Text("Submit"),
                          )
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Review card widget
  Widget _reviewCard(Map<String, dynamic> data, String? currentUserId, String sentiment) {
    final rating = (data['rating'] as num?)?.toDouble() ?? 0;
    final docId = data['docId'] as String?;

    Color sentimentColor = sentiment == "positive"
        ? Colors.green
        : sentiment == "negative"
            ? Colors.red
            : Colors.grey;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: List.generate(5, (i) {
                return Icon(
                  i < rating ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 16,
                );
              }),
            ),
            const SizedBox(height: 6),
            Text(data['text'] ?? '', style: const TextStyle(fontSize: 14, color: Colors.black87)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sentiment: ${sentiment[0].toUpperCase()}${sentiment.substring(1)}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sentimentColor),
                ),
                if (data['userId'] == currentUserId && docId != null)
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent, size: 18),
                    onPressed: () => _deleteReview(docId),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}