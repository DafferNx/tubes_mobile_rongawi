import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ForumPost {
  final String? id;
  ForumPost({
    this.id,
    required this.author,
    required this.text,
    required this.created,
    this.placeKey,
    this.restaurant,
    this.rating,
    List<({String author, String text})>? comments,
    Map<String, int>? votes,
  }) : comments = comments ?? [],
       votes = votes ?? {};
  final String author, text;
  final DateTime created;
  final String? placeKey, restaurant;
  final int? rating;
  final List<({String author, String text})> comments;
  final Map<String, int> votes;

  void vote(String user, int value) {
    if (votes[user] == value) {
      votes.remove(user);
    } else {
      votes[user] = value;
    }
  }

  Map<String, dynamic> toJson() => {
    'author': author,
    'text': text,
    'created': created.toIso8601String(),
    'placeKey': placeKey,
    'restaurant': restaurant,
    'rating': rating,
    'votes': votes,
    'comments': [
      for (final c in comments) {'author': c.author, 'text': c.text},
    ],
  };

  factory ForumPost.fromJson(Map<String, dynamic> data) => ForumPost(
    author: data['author'],
    text: data['text'],
    created: DateTime.parse(data['created']),
    placeKey: data['placeKey'],
    restaurant: data['restaurant'],
    rating: data['rating'],
    votes: Map<String, int>.from(data['votes']),
    comments: [
      for (final c in data['comments'])
        (author: c['author'] as String, text: c['text'] as String),
    ],
  );
}

class ForumStore {
  static const key = 'rongawi_forum_v1';
  static Future<List<ForumPost>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final rows = prefs.getStringList(key) ?? [];
    return [for (final row in rows) ForumPost.fromJson(jsonDecode(row))];
  }

  static Future<void> save(List<ForumPost> posts) async {
    final rows = posts.map(jsonEncode).toList();
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setStringList(key, rows)) {
      throw StateError('Forum tidak tersimpan');
    }
  }
}
