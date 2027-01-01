import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/rongawi_cloud.dart';

import '../../data/click_tracker.dart';
import '../../data/dummy_restaurants.dart';
import '../../services/app_storage_service.dart';
import '../maps/map_catalog.dart';
import '../maps/maps.dart';
import '../profile/edit_profile_page.dart';
import 'forum_post.dart';

class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key});
  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  final composer = TextEditingController();
  final storage = AppStorageService.instance;
  final user = UserProfileData.currentUser;
  List<ForumPost>? posts;
  bool failed = false;
  bool reviewsOnly = false;
  String get identity =>
      storage.cloud?.auth.currentUser?.uid ??
      (user.isLoggedIn ? user.email.trim().toLowerCase() : 'guest');
  final listeners = <StreamSubscription<dynamic>>[];
  final updates = ValueNotifier<int>(0);
  final cache = <String, ForumPost>{};
  final rows = <String, List<QueryDocumentSnapshot<Json>>>{};

  void combine() {
    if (!mounted || rows.length != 3) return;
    final next = <ForumPost>[];
    for (final doc in rows['forum']!) {
      final post = cache.putIfAbsent(doc.id, () {
        final d = doc.data();
        return ForumPost(
          id: doc.id,
          author: d['author'],
          text: d['text'],
          created: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          placeKey: d['placeKey'],
          restaurant: d['restaurant'],
          rating: d['rating'],
        );
      });
      post.comments.clear();
      post.votes.clear();
      next.add(post);
    }
    for (final doc in rows['comments']!) {
      final d = doc.data();
      cache[d['postId']]?.comments.add((
        author: d['author'] as String,
        text: d['text'] as String,
      ));
    }
    for (final doc in rows['votes']!) {
      final d = doc.data();
      final post = cache[d['postId']];
      if (post != null) post.votes[d['uid']] = d['value'];
    }
    setState(() => posts = next);
    updates.value++;
  }

  Future<void> send(Future<void> Function() write) async {
    try {
      await write();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(cloudError(e))));
      }
    }
  }

  String get author => user.isLoggedIn ? user.fullName : 'Tamu';
  List<Restaurant> get places => mapCatalog(ClickTracker.restaurants, [
    for (final sub in storage.submissionsNotifier.value)
      if (sub.status == 'approved') sub.toRestaurant(),
  ]);

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final cloud = storage.cloud;
    if (cloud != null) {
      for (final sub in listeners) {
        await sub.cancel();
      }
      if (!mounted) return;
      listeners.clear();
      for (final name in ['forum', 'votes', 'comments']) {
        Query<Json> query = cloud.db.collection(name);
        if (name == 'forum') {
          query = query.orderBy('createdAt', descending: true).limit(100);
        }
        if (name == 'comments') query = query.orderBy('createdAt');
        listeners.add(
          query.snapshots().listen(
            (snap) {
              rows[name] = snap.docs;
              combine();
            },
            onError: (Object e) {
              if (mounted) setState(() => failed = true);
            },
          ),
        );
      }
      return;
    }
    try {
      final rows = await ForumStore.load();
      if (mounted) setState(() => posts = rows);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    for (final sub in listeners) {
      sub.cancel();
    }
    updates.dispose();
    composer.dispose();
    super.dispose();
  }

  Future<void> save() async {
    try {
      await ForumStore.save(posts!);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Perubahan belum tersimpan di perangkat.'),
            action: SnackBarAction(label: 'Coba lagi', onPressed: save),
          ),
        );
      }
    }
  }

  void publish(String text, {Restaurant? place, int? rating}) {
    if (text.trim().isEmpty) return;
    final cloud = storage.cloud;
    if (cloud != null) {
      if (place == null) {
        setState(() => reviewsOnly = false);
        composer.clear();
      }
      send(() async {
        final batch = cloud.db.batch();
        batch.set(cloud.db.collection('forum').doc(), {
          'uid': cloud.uid,
          'author': author,
          'text': text.trim(),
          'restaurant': place?.name,
          'placeKey': place?.mapKey,
          'rating': rating,
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (place != null && rating != null) {
          final record = RatingRecord(
            userId: cloud.uid,
            userName: author,
            targetKey: place.name,
            rating: rating.toDouble(),
            note: text.trim(),
            updatedAt: DateTime.now().toIso8601String(),
          );
          batch.set(cloud.reviewRef(place.name), record.toJson());
        }
        await batch.commit();
      });
      return;
    }
    setState(() {
      posts!.insert(
        0,
        ForumPost(
          author: author,
          text: text.trim(),
          created: DateTime.now(),
          restaurant: place?.name,
          placeKey: place?.mapKey,
          rating: rating,
        ),
      );
      if (place == null) {
        reviewsOnly = false;
        composer.clear();
      }
    });
    save();
  }

  Future<void> review() async {
    final options = places;
    if (options.isEmpty) return;
    var selected = options.first;
    var rating = 0;
    var note = '';
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tulis ulasan',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              DropdownButtonFormField<Restaurant>(
                initialValue: selected,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Tempat makan'),
                items: [
                  for (final place in options)
                    DropdownMenuItem(
                      value: place,
                      child: Text(
                        options.where((p) => p.name == place.name).length > 1
                            ? '${place.name} · ${place.address}'
                            : place.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) refresh(() => selected = value);
                },
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  for (var n = 1; n <= 5; n++)
                    IconButton(
                      tooltip: '$n bintang',
                      icon: Icon(
                        n <= rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: Colors.amber.shade700,
                        size: 32,
                      ),
                      onPressed: () => refresh(() => rating = n),
                    ),
                ],
              ),
              TextField(
                maxLines: 3,
                maxLength: 1000,
                onChanged: (v) => refresh(() => note = v),
                decoration: const InputDecoration(
                  hintText: 'Ceritakan pengalamanmu',
                ),
              ),
              FilledButton(
                onPressed: rating == 0 || note.trim().isEmpty
                    ? null
                    : () => Navigator.pop(context, true),
                child: const Text('Kirim ulasan'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || sent != true) return;
    publish(note, place: selected, rating: rating);
    if (storage.cloud != null) return;
    await send(
      () => storage
          .submitRating(
            targetKey: selected.name,
            rating: rating.toDouble(),
            note: note,
            baseRating: selected.rating,
          )
          .then((_) {}),
    );
  }

  void comments(ForumPost post) {
    var draft = '';
    var revision = 0;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            MediaQuery.viewInsetsOf(context).bottom + 12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Komentar', style: Theme.of(context).textTheme.titleLarge),
              Flexible(
                child: ValueListenableBuilder(
                  valueListenable: updates,
                  builder: (context, _, _) => ListView(
                    shrinkWrap: true,
                    children: [
                      if (post.comments.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text('Belum ada komentar.'),
                        ),
                      for (final c in post.comments)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(c.author),
                          subtitle: Text(c.text),
                        ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: ValueKey(revision),
                      maxLength: 500,
                      decoration: const InputDecoration(
                        hintText: 'Tulis komentar...',
                        counterText: '',
                      ),
                      onChanged: (v) => refresh(() => draft = v),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kirim komentar',
                    icon: const Icon(Icons.send_rounded),
                    onPressed: draft.trim().isEmpty
                        ? null
                        : () {
                            final cloud = storage.cloud;
                            if (cloud != null) {
                              final text = draft.trim();
                              send(
                                () => cloud.db
                                    .collection('comments')
                                    .add({
                                      'postId': post.id,
                                      'uid': cloud.uid,
                                      'author': author,
                                      'text': text,
                                      'createdAt': FieldValue.serverTimestamp(),
                                    })
                                    .then((_) {}),
                              );
                              refresh(() {
                                draft = '';
                                revision++;
                              });
                              return;
                            }
                            setState(
                              () => post.comments.add((
                                author: author,
                                text: draft.trim(),
                              )),
                            );
                            refresh(() {
                              draft = '';
                              revision++;
                            });
                            save();
                          },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget reaction(ForumPost post, int value) {
    final active = post.votes[identity] == value;
    final likes = value == 1;
    final count = post.votes.values.where((v) => v == value).length;
    return Tooltip(
      message: likes ? 'Suka' : 'Tidak suka',
      child: TextButton.icon(
        onPressed: () {
          final cloud = storage.cloud;
          if (cloud != null) {
            final doc = cloud.db
                .collection('votes')
                .doc('${post.id}_${cloud.uid}');
            send(
              () => active
                  ? doc.delete()
                  : doc.set({
                      'postId': post.id,
                      'uid': cloud.uid,
                      'value': value,
                    }),
            );
            return;
          }
          setState(() => post.vote(identity, value));
          save();
        },
        icon: Icon(
          likes
              ? (active ? Icons.thumb_up : Icons.thumb_up_outlined)
              : (active ? Icons.thumb_down : Icons.thumb_down_outlined),
          size: 18,
        ),
        label: Text('$count'),
      ),
    );
  }

  Widget card(ForumPost post, Map<String, Restaurant> catalog) {
    final place = catalog[post.placeKey];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    post.author,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  MaterialLocalizations.of(context)
                      .formatShortDate(post.created),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (post.restaurant != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      post.restaurant!,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                  Text('${post.rating}/5'),
                  if (place != null)
                    IconButton(
                      tooltip: 'Lihat rute',
                      icon: const Icon(Icons.directions_outlined),
                      onPressed: () =>
                          Navigator.of(context, rootNavigator: true).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  MapsPage(initialRestaurant: place),
                            ),
                          ),
                    ),
                ],
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(post.text),
            ),
            const Divider(height: 1),
            Wrap(
              children: [
                reaction(post, 1),
                reaction(post, -1),
                TextButton.icon(
                  onPressed: () => comments(post),
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: Text('Komentar ${post.comments.length}'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (storage.cloud != null && !user.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Timeline Forum')),
        body: const Center(child: Text('Masuk untuk menggunakan forum.')),
      );
    }
    final catalog = {for (final item in places) item.mapKey: item};
    final visible =
        posts?.where((p) => !reviewsOnly || p.rating != null).toList() ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text('Timeline Forum')),
      body: failed
          ? Center(
              child: TextButton(
                onPressed: () {
                  setState(() => failed = false);
                  load();
                },
                child: const Text('Muat ulang forum'),
              ),
            )
          : posts == null
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
              itemCount: 1 + visible.length,
              itemBuilder: (context, i) {
                if (i > 0) return card(visible[i - 1], catalog);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: composer,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 1000,
                      decoration: const InputDecoration(
                        hintText:
                            'Bagikan cerita atau tanya rekomendasi kuliner...',
                        counterText: '',
                      ),
                    ),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: catalog.isEmpty ? null : review,
                          icon: const Icon(Icons.star_outline),
                          label: const Text('Tulis ulasan'),
                        ),
                        ValueListenableBuilder(
                          valueListenable: composer,
                          builder: (context, value, _) => FilledButton(
                            onPressed: value.text.trim().isEmpty
                                ? null
                                : () => publish(value.text),
                            child: const Text('Posting'),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Semua'),
                          selected: !reviewsOnly,
                          onSelected: (_) =>
                              setState(() => reviewsOnly = false),
                        ),
                        ChoiceChip(
                          label: const Text('Ulasan'),
                          selected: reviewsOnly,
                          onSelected: (_) => setState(() => reviewsOnly = true),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        visible.isEmpty
                            ? (reviewsOnly
                                  ? 'Belum ada ulasan.'
                                  : 'Belum ada postingan.')
                            : storage.cloud == null
                            ? 'Tersimpan di perangkat ini'
                            : 'Forum komunitas',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
