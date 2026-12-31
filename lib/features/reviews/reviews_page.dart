import 'package:material_ui/material_ui.dart';

import '../../data/dummy_restaurants.dart';
import '../profile/edit_profile_page.dart';

class _ForumPost {
  _ForumPost({required this.author, required this.text, required this.time,
    this.restaurant, this.rating, List<String>? comments})
    : comments = comments ?? <String>[];
  final String author;
  final String text;
  final String time;
  final String? restaurant;
  final int? rating;
  final List<String> comments;
  bool liked = false;
}

/// Feed komunitas lokal untuk berbagi pengalaman kuliner dan memberi rating.
class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key});

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  final _composer = TextEditingController();
  final _reviewText = TextEditingController();
  final _posts = <_ForumPost>[
    _ForumPost(author: 'Nadia', time: 'Baru saja',
      text: 'Ada rekomendasi tempat makan enak di sekitar kampus?'),
    _ForumPost(author: 'Rizky', time: 'Kemarin', restaurant: 'Warung Seblak Teh Nia',
      rating: 5, text: 'Seblaknya gurih dan porsinya pas. Bakal balik lagi!',
      comments: ['Setuju, kuahnya juga mantap.']),
  ];
  int _rating = 0;
  String? _restaurant;

  @override
  void dispose() {
    _composer.dispose();
    _reviewText.dispose();
    super.dispose();
  }

  void _publish() {
    final text = _composer.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _posts.insert(0, _ForumPost(author: UserProfileData.currentUser.fullName,
        time: 'Baru saja', text: text));
      _composer.clear();
    });
  }

  void _showReviewForm() {
    _reviewText.clear();
    _rating = 0;
    _restaurant = dummyRestaurants.first.name;
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(builder: (context, refresh) {
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20,
            MediaQuery.viewInsetsOf(context).bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Beri rating restoran', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(value: _restaurant,
                items: dummyRestaurants.map((r) => DropdownMenuItem(value: r.name, child: Text(r.name))).toList(),
                onChanged: (value) => refresh(() => _restaurant = value),
                decoration: const InputDecoration(labelText: 'Restoran')),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) => IconButton(
                onPressed: () => refresh(() => _rating = i + 1),
                icon: Icon(i < _rating ? Icons.star_rounded : Icons.star_border_rounded,
                  color: Colors.amber, size: 32)))),
              TextField(controller: _reviewText, maxLines: 3, onChanged: (_) => refresh(() {}), decoration: const InputDecoration(hintText: 'Ceritakan pengalamanmu')),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: ElevatedButton(
                onPressed: _rating == 0 || _reviewText.text.trim().isEmpty ? null : () {
                  setState(() => _posts.insert(0, _ForumPost(author: UserProfileData.currentUser.fullName,
                    time: 'Baru saja', restaurant: _restaurant, rating: _rating,
                    text: _reviewText.text.trim())));
                  Navigator.pop(sheetContext);
                }, child: const Text('Kirim ulasan'))),
            ],
          ),
        );
      }),
    );
  }

  void _showComments(_ForumPost post) {
    final controller = TextEditingController();
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(builder: (context, refresh) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Komentar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (post.comments.isEmpty) const Text('Belum ada komentar.', style: TextStyle(color: Colors.grey)),
            ...post.comments.map((comment) => ListTile(dense: true, leading: const CircleAvatar(child: Icon(Icons.person)), title: Text(comment))),
            Row(children: [Expanded(child: TextField(controller: controller, decoration: const InputDecoration(hintText: 'Tulis komentar...'))),
              IconButton(icon: const Icon(Icons.send, color: Colors.orange), onPressed: () {
                if (controller.text.trim().isEmpty) return;
                setState(() => post.comments.add(controller.text.trim()));
                controller.clear(); refresh(() {});
              })]),
          ],
        ),
      )));
  }

  @override
  Widget build(BuildContext context) {
    final dark = UserProfileData.isDarkMode;
    final textColor = dark ? Colors.white : Colors.black87;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF121212) : const Color(0xFFF7F7F7),
      appBar: AppBar(title: const Text('Timeline Forum'), centerTitle: true,
        actions: [IconButton(tooltip: 'Tulis ulasan', onPressed: _showReviewForm, icon: const Icon(Icons.star_rate_rounded, color: Colors.amber))]),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 110), children: [
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
          TextField(controller: _composer, maxLines: 3, decoration: const InputDecoration(hintText: 'Bagikan cerita atau tanya rekomendasi kuliner...', border: InputBorder.none)),
          Align(alignment: Alignment.centerRight, child: FilledButton.icon(onPressed: _publish, icon: const Icon(Icons.send, size: 17), label: const Text('Posting'))),
        ]))),
        const SizedBox(height: 8),
        ..._posts.map((post) => Card(margin: const EdgeInsets.only(bottom: 12), child: Padding(
          padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const CircleAvatar(backgroundColor: Color(0xFFFFE0B2), child: Icon(Icons.person, color: Colors.deepOrange)), const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(post.author, style: TextStyle(fontWeight: FontWeight.bold, color: textColor)), Text(post.time, style: const TextStyle(color: Colors.grey, fontSize: 12))]))]),
            if (post.restaurant != null) Padding(padding: const EdgeInsets.only(top: 12), child: Row(children: [const Icon(Icons.restaurant, size: 17, color: Colors.orange), const SizedBox(width: 5), Expanded(child: Text(post.restaurant!, style: const TextStyle(fontWeight: FontWeight.w600))), ...List.generate(post.rating ?? 0, (_) => const Icon(Icons.star_rounded, color: Colors.amber, size: 17))])),
            Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(post.text, style: TextStyle(color: textColor, height: 1.4))),
            const Divider(height: 1),
            Row(children: [TextButton.icon(onPressed: () => setState(() => post.liked = !post.liked), icon: Icon(post.liked ? Icons.favorite : Icons.favorite_border, color: post.liked ? Colors.red : Colors.grey), label: Text(post.liked ? 'Disukai' : 'Suka')),
              TextButton.icon(onPressed: () => _showComments(post), icon: const Icon(Icons.chat_bubble_outline, color: Colors.grey), label: Text('Komentar ${post.comments.length}'))]),
          ])))),
      ]),
    );
  }
}
