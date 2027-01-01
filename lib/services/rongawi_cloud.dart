import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:shared_preferences/shared_preferences.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';

import '../features/maps/map_catalog.dart';
import '../features/profile/edit_profile_page.dart';
import 'app_storage_service.dart';
import 'notification_service.dart';

typedef Json = Map<String, dynamic>;

String cloudError(Object e) {
  final code = e is FirebaseException ? e.code : '';
  return switch (code) {
    'email-already-in-use' => 'Email sudah terdaftar.',
    'invalid-email' => 'Format email tidak valid.',
    'weak-password' => 'Gunakan password yang lebih kuat.',
    'wrong-password' ||
    'user-not-found' ||
    'invalid-credential' => 'Email atau password tidak sesuai.',
    'requires-recent-login' => 'Masuk ulang untuk melakukan perubahan ini.',
    'network-request-failed' ||
    'unavailable' => 'Periksa koneksi internet lalu coba lagi.',
    'permission-denied' ||
    'unauthorized' => 'Akses ditolak. Periksa akun dan izin Firebase.',
    'operation-not-allowed' ||
    'configuration-not-found' => 'Metode login belum aktif di Firebase.',
    _ =>
      e is StateError
          ? e.message
          : 'Permintaan ke Firebase gagal. Silakan coba lagi.',
  };
}

class RongawiCloud {
  RongawiCloud(this.store);
  final AppStorageService store;
  static FirebaseApp get app =>
      emulator.isEmpty ? Firebase.app() : Firebase.app('demo-rongawi');
  final db = FirebaseFirestore.instanceFor(app: app);
  final auth = FirebaseAuth.instanceFor(app: app);
  final storage = FirebaseStorage.instanceFor(
    app: app,
    bucket: emulator.isEmpty ? null : 'gs://demo-rongawi.appspot.com',
  );
  User get account =>
      auth.currentUser ?? (throw StateError('Masuk terlebih dahulu.'));
  String get uid => account.uid;
  final _listeners = <StreamSubscription<dynamic>>[];
  final _google = GoogleSignIn.instance;
  Future<void>? _googleInit;
  final user = UserProfileData.currentUser;
  final inbox = ValueNotifier<List<Json>>([]);
  final visibleToFriends = ValueNotifier(false);
  Json get listing => {
    'name': user.fullName,
    'category': user.favoriteCategory.isEmpty ? 'Semua' : user.favoriteCategory,
  };
  Future<void> setVisible(bool visible) {
    final member = db.collection('members').doc(uid);
    return visible
        ? member.set(listing).then((_) {
            if (auth.currentUser?.uid == member.id) {
              visibleToFriends.value = true;
            }
          })
        : member.delete();
  }

  Future<void> friendship(String other, String status) {
    final ids = [uid, other]..sort();
    final ref = db.collection('friendships').doc(ids.join('_'));
    if (status == 'suggested') return ref.delete();
    if (status == 'friend') return ref.update({'status': 'friend'});
    if (!visibleToFriends.value) {
      throw StateError('Aktifkan profil Teman Kuliner terlebih dahulu.');
    }
    return ref.set({'participants': ids, 'sender': uid, 'status': 'pending'});
  }

  final reviewCount = ValueNotifier<int>(0);
  DocumentReference<Json> get profile => db.collection('users').doc(uid);
  CollectionReference<Json> get submissions => db.collection('submissions');
  String key(String value) =>
      base64Url.encode(utf8.encode(value.trim().toLowerCase()));
  String? _deviceToken;
  int _session = 0;
  static const emulator = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: '',
  );

  static const useFunctions = bool.fromEnvironment('FIREBASE_FUNCTIONS');
  static const useStorage = bool.fromEnvironment('FIREBASE_STORAGE');
  String get rememberKey => 'remember.${app.options.projectId}';

  Future<void> init() async {
    if (emulator.isNotEmpty) {
      const usb = bool.fromEnvironment('FIREBASE_USB');
      db.useFirestoreEmulator(emulator, 8080, automaticHostMapping: !usb);
      await auth.useAuthEmulator(emulator, 9099, automaticHostMapping: !usb);
      await storage.useStorageEmulator(
        emulator,
        9199,
        automaticHostMapping: !usb,
      );
    }
    if (auth.currentUser != null &&
        (await SharedPreferences.getInstance()).getBool(rememberKey) == false) {
      await logout();
    }
    if (auth.currentUser != null) {
      try {
        await auth.currentUser!.reload();
        await bind();
      } catch (e) {
        debugPrint(cloudError(e));
        _reset();
        await auth.signOut();
      }
    }
  }

  Future<void> google() async {
    if (emulator.isNotEmpty) {
      await auth.signInWithCredential(
        GoogleAuthProvider.credential(
          idToken: jsonEncode({
            'sub': 'demo-google-user',
            'email': 'google@example.test',
            'email_verified': true,
            'name': 'Google Demo',
          }),
        ),
      );
      return;
    }
    if (kIsWeb) {
      await auth.signInWithPopup(GoogleAuthProvider());
    } else {
      const client = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
      await (_googleInit ??= _google.initialize(
        serverClientId: client.isEmpty ? null : client,
      ));
      final result = await _google.authenticate();
      final token = result.authentication.idToken;
      if (token == null) {
        throw StateError('Google belum memberikan token login.');
      }
      await auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: token),
      );
    }
  }

  void _reset() {
    _session++;
    for (final sub in _listeners) {
      unawaited(sub.cancel());
    }
    _listeners.clear();
    visibleToFriends.value = false;
    store.friendsNotifier.value = [];
    inbox.value = [];
    reviewCount.value = 0;
    store.resetCloudSession();
    store.submissionsNotifier.value = [];

    user.password = '';
  }

  Future<(bool, String)> signIn(
    Future<void> Function() action, {
    Json? initial,
    bool remember = true,
  }) async {
    try {
      await action();
      await (await SharedPreferences.getInstance()).setBool(
        rememberKey,
        remember,
      );
      if (initial != null) {
        await account.updateDisplayName(initial['fullName']);
        await profile.set(initial, SetOptions(merge: true));
      }
      await bind();
      return (true, 'OK');
    } catch (e) {
      if (auth.currentUser != null) {
        _reset();
        await auth.signOut();
      }
      return (false, cloudError(e));
    }
  }

  void _apply(Json data) {
    user.fullName = data['fullName'] ?? account.displayName ?? 'Pengguna';
    user.phone = data['phone'] ?? '';
    user.email = account.email ?? '';
    user.location = data['location'] ?? 'Bandung';
    user.bio = data['bio'] ?? '';
    user.favoriteCategory = data['favoriteCategory'] ?? 'Semua';
    user.avatarUrl = data['avatarUrl'] ?? account.photoURL ?? '';
    user.uploadedFileName = null;
    UserProfileData.notifySettingsChanged();
  }

  Future<void> bind() async {
    _reset();
    final session = _session;
    final ref = profile;
    final id = uid;
    final snapshot = await ref.get().timeout(const Duration(seconds: 15));
    if (session != _session) return;
    var isAdmin =
        (await db
                .collection('admins')
                .doc(id)
                .get()
                .timeout(const Duration(seconds: 15)))
            .exists;
    if (session != _session) return;
    if (!isAdmin &&
        account.emailVerified &&
        account.email != null &&
        (await account.getIdTokenResult()).signInProvider == 'google.com') {
      isAdmin =
          (await db
                  .collection('adminInvites')
                  .doc(account.email!.toLowerCase())
                  .get())
              .exists;
    }
    if (session != _session) return;
    _apply(snapshot.data() ?? {});
    store.favoritesNotifier.value = [];
    store.ratingsNotifier.value = [];
    user.isLoggedIn = true;
    user.role = isAdmin ? 'admin' : 'user';
    if (!snapshot.exists) await saveProfile();
    if (session != _session) return;
    void watch<T>(Stream<T> stream, void Function(T) apply) {
      _listeners.add(
        stream.listen((value) {
          if (session == _session) apply(value);
        }, onError: (Object e) => debugPrint(cloudError(e))),
      );
    }

    var members = <String, Json>{};
    var statuses = <String, String>{};
    void renderFriends() {
      visibleToFriends.value = members.containsKey(id);
      store.friendsNotifier.value = [
        for (final row in members.entries)
          if (row.key != id)
            FriendProfile(
              id: row.key,
              name: row.value['name'],
              username: '@${row.key.substring(0, row.key.length.clamp(0, 8))}',
              bio: 'Penggemar ${row.value['category']}',
              favoriteSpot: '',
              favoriteCategory: row.value['category'],
              avatarAsset: '',
              status: statuses[row.key] ?? 'suggested',
            ),
      ];
    }

    watch(db.collection('members').snapshots(), (rows) {
      members = {for (final row in rows.docs) row.id: row.data()};
      renderFriends();
    });
    watch(
      db
          .collection('friendships')
          .where('participants', arrayContains: id)
          .snapshots(),
      (rows) {
        statuses = {};
        for (final row in rows.docs) {
          final other = (row['participants'] as List).firstWhere(
            (part) => part != id,
          );
          statuses[other] = row['status'] == 'friend'
              ? 'friend'
              : row['sender'] == id
              ? 'pending_sent'
              : 'pending_received';
        }
        renderFriends();
      },
    );
    watch(ref.snapshots(), (doc) {
      if (doc.exists) _apply(doc.data()!);
    });
    watch(db.collection('forum').where('uid', isEqualTo: id).snapshots(), (
      rows,
    ) {
      reviewCount.value = rows.docs
          .where((doc) => doc.data()['rating'] != null)
          .length;
    });
    var received = false;
    watch(
      ref
          .collection('notifications')
          .orderBy('createdAt', descending: true)
          .limit(20)
          .snapshots(),
      (rows) {
        inbox.value = rows.docs.map((doc) => doc.data()).toList();
        if (received && (emulator.isNotEmpty || !useFunctions)) {
          for (final change in rows.docChanges) {
            if (change.type == DocumentChangeType.added) {
              final item = change.doc.data()!;
              NotificationService.instance.showNotification(
                title: item['title'],
                body: item['body'],
              );
            }
          }
        }
        received = true;
      },
    );
    watch(ref.collection('favorites').snapshots(), (rows) {
      store.favoritesNotifier.value = rows.docs
          .map((r) => FavoriteRecord.fromJson(r.data()))
          .toList();
    });
    final query = isAdmin
        ? submissions
        : submissions.where('ownerId', isEqualTo: id);
    watch(query.snapshots(), (rows) {
      store.submissionsNotifier.value =
          rows.docs
              .map((r) => PlaceSubmission.fromJson({...r.data(), 'id': r.id}))
              .toList()
            ..sort((a, b) => b.createdAtIso.compareTo(a.createdAtIso));
    });
    watch(db.collection('reviews').snapshots(), (rows) {
      store.ratingsNotifier.value = rows.docs
          .map((r) => RatingRecord.fromJson(r.data()))
          .toList();
    });
    if (useFunctions &&
        !kIsWeb &&
        emulator.isEmpty &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      watch(FirebaseMessaging.onMessage, (msg) {
        if (msg.data['ownerId'] == id && msg.notification != null) {
          NotificationService.instance.showNotification(
            title: msg.notification!.title ?? 'Rongawi',
            body: msg.notification!.body ?? '',
          );
        }
      });
      watch(
        FirebaseMessaging.instance.onRegistered,
        (token) => unawaited(syncToken(token)),
      );
      unawaited(syncToken());
    }
  }

  Future<void> syncToken([String? token]) async {
    if (!useFunctions ||
        kIsWeb ||
        emulator.isNotEmpty ||
        auth.currentUser == null) {
      return;
    }
    final session = _session;
    try {
      final devices = profile.collection('devices');
      final enabled = user.notificationsEnabled;
      if (enabled && token == null && _deviceToken == null) {
        await FirebaseMessaging.instance.register();
        return;
      }
      final value = token ?? _deviceToken;
      if (session != _session || value == null) return;
      if (_deviceToken != null && _deviceToken != value) {
        await devices.doc(key(_deviceToken!)).delete();
      }
      _deviceToken = value;
      if (enabled) {
        await devices.doc(key(value)).set({'token': value});
      } else {
        await devices.doc(key(value)).delete();
      }
    } catch (e) {
      debugPrint(cloudError(e));
    }
  }

  Future<void> _deleteOwnData() async {
    final id = uid;
    final ref = profile;
    final signedAt = (await account.getIdTokenResult(true)).authTime;
    if (signedAt == null ||
        DateTime.now().difference(signedAt) >= const Duration(minutes: 4)) {
      throw StateError('Keluar lalu masuk kembali sebelum menghapus akun.');
    }
    const server = GetOptions(source: Source.server);
    final queries = <Query<Json>>[
      for (final name in ['favorites', 'notifications', 'devices'])
        ref.collection(name),
      for (final name in ['forum', 'votes', 'comments'])
        db.collection(name).where('uid', isEqualTo: id),
      db.collection('reviews').where('userId', isEqualTo: id),
      submissions.where('ownerId', isEqualTo: id),
      db.collection('friendships').where('participants', arrayContains: id),
    ];
    for (final query in queries) {
      while (true) {
        final page = await query.limit(100).get(server);
        if (page.docs.isEmpty) break;
        if (auth.currentUser?.uid != id) {
          throw StateError('Akun telah berubah.');
        }
        final batch = db.batch();
        for (final row in page.docs) {
          batch.delete(row.reference);
        }
        await batch.commit();
        if (page.docs.length < 100) break;
      }
    }
    if (auth.currentUser?.uid != id) throw StateError('Akun telah berubah.');
    await (db.batch()
          ..delete(db.collection('members').doc(id))
          ..delete(ref))
        .commit();
  }

  Future<void> logout({bool delete = false}) async {
    if (auth.currentUser != null) {
      if (_deviceToken != null) {
        try {
          await profile
              .collection('devices')
              .doc(key(_deviceToken!))
              .delete()
              .timeout(const Duration(seconds: 5));
        } catch (_) {}
        try {
          await FirebaseMessaging.instance.unregister();
        } catch (_) {}
      }
      if (delete) {
        final target = account;
        await _deleteOwnData();
        await target.delete();
      }
    }
    _deviceToken = null;
    _reset();
    await auth.signOut();
  }

  Future<void> reauthenticate(String password) async {
    if (account.providerData.any((p) => p.providerId == 'password')) {
      await account.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: account.email!, password: password),
      );
    } else {
      if (kIsWeb) {
        await account.reauthenticateWithPopup(GoogleAuthProvider());
      } else {
        const client = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
        await (_googleInit ??= _google.initialize(
          serverClientId: client.isEmpty ? null : client,
        ));
        final login = await _google.authenticate();
        await account.reauthenticateWithCredential(
          GoogleAuthProvider.credential(idToken: login.authentication.idToken),
        );
      }
    }
  }

  Future<String> upload(String path, String folder) async {
    if (path.isEmpty ||
        path.startsWith('assets/') ||
        path.startsWith('data:image/') ||
        path.startsWith('https://') ||
        (emulator.isNotEmpty && path.startsWith('http://'))) {
      return path;
    }
    final file = XFile(path);
    if (await file.length() > 5 * 1024 * 1024) {
      throw StateError('Ukuran foto maksimal 5 MB.');
    }
    // Keep a compact image on the owning document when Storage is disabled.
    if (emulator.isEmpty && !useStorage) {
      final bytes = await file.readAsBytes();
      if (bytes.length <= 240000 &&
          bytes.length > 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216) {
        return 'data:image/jpeg;base64,${base64Encode(bytes)}';
      }
      for (final size in [480, 320, 224]) {
        final codec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: size,
          allowUpscaling: false,
        );
        try {
          final frame = await codec.getNextFrame();
          try {
            final png = await frame.image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (png != null && png.lengthInBytes <= 300000) {
              return 'data:image/png;base64,${base64Encode(png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes))}';
            }
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      }
      throw StateError('Foto terlalu besar. Pilih foto yang lebih kecil.');
    }
    final ref = storage.ref(
      'users/$uid/$folder/${db.collection("images").doc().id}',
    );
    final bytes = await file.readAsBytes();
    final type = bytes.length > 3 && bytes[0] == 137
        ? 'image/png'
        : bytes.length > 12 && bytes[0] == 82
        ? 'image/webp'
        : 'image/jpeg';
    await ref.putData(bytes, SettableMetadata(contentType: type));
    return ref.getDownloadURL();
  }

  Future<void> saveProfile() async {
    final ref = profile;
    final data = {
      'fullName': user.fullName,
      'phone': user.phone,
      'bio': user.bio,
      'location': user.location,
      'favoriteCategory': user.favoriteCategory,
      'avatarUrl': user.avatarUrl,
    };
    data['avatarUrl'] = await upload(user.avatarUrl, 'avatars');
    final batch = db.batch()..set(ref, data, SetOptions(merge: true));
    if (visibleToFriends.value) {
      batch.set(db.collection('members').doc(ref.id), listing);
    }
    await batch.commit();
    if (auth.currentUser?.uid == ref.id) unawaited(syncToken());
  }

  Future<void> favorite(String name, bool remove) async {
    final doc = profile.collection('favorites').doc(key(name));
    if (remove) {
      await doc.delete();
      return;
    }
    await doc.set(
      FavoriteRecord(
        userId: uid,
        restaurantName: name,
        createdAt: DateTime.now().toIso8601String(),
      ).toJson(),
    );
  }

  DocumentReference<Json> reviewRef(String target) =>
      db.collection('reviews').doc('${uid}_${key(target)}');
  Future<void> rate(RatingRecord record) =>
      reviewRef(record.targetKey).set(record.toJson());

  Json restaurant(PlaceSubmission sub) {
    final item = sub.toRestaurant();
    final point = item.suppliedPoint;
    if (point == null) {
      throw StateError('Pilih pin lokasi sebelum menerbitkan tempat.');
    }
    return {
      ...item.toJson(),
      'latitude': point.latitude,
      'longitude': point.longitude,
      'coordinates': GeoPoint(point.latitude, point.longitude),
    };
  }

  Future<void> submit(PlaceSubmission sub, {bool direct = false}) async {
    final doc = submissions.doc();
    final owner = uid;
    if (direct) restaurant(sub);
    final photo = await upload(sub.imagePath, 'places');
    final data = {
      ...sub.toJson(),
      'id': doc.id,
      'ownerId': owner,
      'imagePath': photo,
      'status': direct ? 'approved' : 'pending',
    };
    final batch = db.batch()..set(doc, data);
    if (direct) {
      batch.set(
        db.collection('restaurants').doc(doc.id),
        restaurant(PlaceSubmission.fromJson(data)),
      );
    }
    await batch.commit();
  }

  Future<void> verifyPin(
    String name,
    String address,
    double lat,
    double lon,
  ) async {
    final result = await db
        .collection('restaurants')
        .where('name', isEqualTo: name)
        .get();
    final matches = result.docs.where((d) => d['address'] == address);
    if (matches.length != 1) {
      throw StateError('Pastikan nama dan alamat di katalog sesuai.');
    }
    await matches.single.reference.update({
      'latitude': lat,
      'longitude': lon,
      'coordinates': GeoPoint(lat, lon),
      'approximate': false,
    });
  }

  Future<void> decide(String id, {String? rejection}) async {
    final ref = submissions.doc(id);
    await db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (snap.data()?['status'] != 'pending') {
        throw StateError('Pengajuan sudah diproses.');
      }
      if (rejection == null) {
        tx.set(
          db.collection('restaurants').doc(id),
          restaurant(PlaceSubmission.fromJson(snap.data()!)),
        );
      }
      if (emulator.isEmpty && !useFunctions) {
        final data = snap.data()!;
        final owner = data['ownerId'] as String;
        tx.set(
          db.collection('users').doc(owner).collection('notifications').doc(id),
          {
            'submissionId': id,
            'ownerId': owner,
            'createdAt': FieldValue.serverTimestamp(),
            'status': rejection == null ? 'approved' : 'rejected',
            'title': rejection == null
                ? 'Pengajuan disetujui'
                : 'Pengajuan ditolak',
            'body': rejection == null
                ? "${data['name']} sudah tampil di peta."
                : "${data['name']}. Buka riwayat untuk melihat alasannya.",
          },
        );
      }
      tx.update(ref, {
        'status': rejection == null ? 'approved' : 'rejected',
        'rejectionReason': rejection,
      });
    });
  }
}
