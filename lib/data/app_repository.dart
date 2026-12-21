import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

enum UserRole { donor, requester, facility, admin }

extension UserRoleLabel on UserRole {
  String get label => switch (this) {
        UserRole.donor => 'Donor',
        UserRole.requester => 'Requester',
        UserRole.facility => 'Facility staff',
        UserRole.admin => 'Administrator',
      };
}

class AuthSession {
  const AuthSession(
      {required this.uid,
      required this.name,
      required this.role,
      this.facilityId,
      this.isPreview = false});

  final String uid;
  final String name;
  final UserRole role;
  final String? facilityId;
  final bool isPreview;
}

class AccountRecord {
  const AccountRecord({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.facilityId,
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final String? facilityId;
}

class BloodRequestRecord {
  const BloodRequestRecord({
    required this.id,
    required this.requesterUid,
    required this.facilityId,
    required this.bloodGroup,
    required this.units,
    required this.province,
    required this.district,
    required this.facilityName,
    required this.facilityType,
    required this.urgency,
    required this.status,
  });

  final String id;
  final String requesterUid;
  final String facilityId;
  final String bloodGroup;
  final int units;
  final String province;
  final String district;
  final String facilityName;
  final String facilityType;
  final String urgency;
  final String status;

  factory BloodRequestRecord.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    return BloodRequestRecord(
      id: document.id,
      requesterUid: data['requesterUid'] as String? ?? '',
      facilityId: data['facilityId'] as String? ?? '',
      bloodGroup: data['bloodGroup'] as String? ?? 'Unknown',
      units: (data['units'] as num?)?.toInt() ?? 1,
      province: data['province'] as String? ?? '',
      district: data['district'] as String? ?? '',
      facilityName: data['facilityName'] as String? ?? 'Healthcare facility',
      facilityType: data['facilityType'] as String? ?? 'Healthcare facility',
      urgency: data['urgency'] as String? ?? 'Routine',
      status: data['status'] as String? ?? 'pending',
    );
  }
}

class DonorRecord {
  const DonorRecord({
    required this.uid,
    required this.bloodGroup,
    required this.province,
    required this.district,
  });

  final String uid;
  final String bloodGroup;
  final String province;
  final String district;
}

class AppRepository {
  AppRepository({required this.firebaseReady});

  final bool firebaseReady;
  final List<BloodRequestRecord> _previewRequests = [
    const BloodRequestRecord(
      id: 'preview-1',
      requesterUid: 'demo-requester',
      facilityId: 'preview-facility',
      bloodGroup: 'O+',
      units: 2,
      province: 'Lusaka',
      district: 'Lusaka',
      facilityName: 'University Teaching Hospital',
      facilityType: 'Hospital',
      urgency: 'Urgent',
      status: 'pending',
    ),
    const BloodRequestRecord(
      id: 'preview-2',
      requesterUid: 'demo-requester',
      facilityId: 'preview-facility',
      bloodGroup: 'A−',
      units: 1,
      province: 'Copperbelt',
      district: 'Ndola',
      facilityName: 'Ndola Teaching Hospital',
      facilityType: 'Hospital',
      urgency: 'Routine',
      status: 'approved',
    ),
  ];
  final List<Map<String, dynamic>> _previewDonations = [];

  Future<AuthSession> signIn(String email, String password) async {
    final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _sessionFor(credential.user!);
  }

  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final credential =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name.trim());
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'displayName': name.trim(),
      'email': email.trim(),
      'role': role.name,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await _saveMessagingToken(user.uid);
    return AuthSession(uid: user.uid, name: name.trim(), role: role);
  }

  Future<AuthSession?> restoreSession() async {
    if (!firebaseReady) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return _sessionFor(user);
  }

  Future<AuthSession> _sessionFor(User user) async {
    final token = await user.getIdTokenResult(true);
    final isAdmin = token.claims?['admin'] == true;
    final userDocument = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final roleValue = userDocument.data()?['role'] as String?;
    final facilityId = userDocument.data()?['facilityId'] as String?;
    final role = isAdmin
        ? UserRole.admin
        : facilityId != null && facilityId.isNotEmpty
            ? UserRole.facility
            : roleValue == UserRole.donor.name
                ? UserRole.donor
                : UserRole.requester;
    return AuthSession(
      uid: user.uid,
      name: user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'Friend',
      role: role,
      facilityId: role == UserRole.facility ? facilityId : null,
    );
  }

  Future<void> _saveMessagingToken(String uid) async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      final token = await messaging.getToken();
      if (token != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'fcmTokens': FieldValue.arrayUnion([token]),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (_) {
      // Push permissions are optional; they can be enabled later from profile settings.
    }
  }

  Future<void> signOut() async {
    if (firebaseReady) await FirebaseAuth.instance.signOut();
  }

  Future<List<AccountRecord>> accounts({bool preview = false}) async {
    if (!firebaseReady || preview) return const [];
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .orderBy('displayName')
        .limit(300)
        .get();
    return snapshot.docs.map((document) {
      final data = document.data();
      return AccountRecord(
        uid: document.id,
        name: data['displayName'] as String? ?? 'Account',
        email: data['email'] as String? ?? '',
        role: data['role'] as String? ?? 'requester',
        facilityId: data['facilityId'] as String?,
      );
    }).toList();
  }

  Future<void> assignFacilityStaff(String uid, String? facilityId,
      {bool preview = false}) async {
    if (!firebaseReady || preview) return;
    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (facilityId == null) {
      updates['facilityId'] = FieldValue.delete();
    } else {
      updates['facilityId'] = facilityId;
    }
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .update(updates);
  }

  Future<String> createBloodRequest({
    required String uid,
    required String facilityId,
    required String bloodGroup,
    required int units,
    required String province,
    required String district,
    required String facilityName,
    required String facilityType,
    required String urgency,
    required String facilityPhone,
    required String contactName,
    required String contactPhone,
    required String notes,
  }) async {
    if (!firebaseReady || uid.startsWith('preview-')) {
      final id = 'preview-${DateTime.now().microsecondsSinceEpoch}';
      _previewRequests.insert(
        0,
        BloodRequestRecord(
          id: id,
          requesterUid: uid,
          facilityId: facilityId,
          bloodGroup: bloodGroup,
          units: units,
          province: province,
          district: district,
          facilityName: facilityName,
          facilityType: facilityType,
          urgency: urgency,
          status: 'pending',
        ),
      );
      return id;
    }

    final database = FirebaseFirestore.instance;
    final request = database.collection('blood_requests').doc();
    final privateDetails =
        database.collection('request_private').doc(request.id);
    final batch = database.batch();
    final timestamp = FieldValue.serverTimestamp();
    batch.set(request, {
      'requesterUid': uid,
      'facilityId': facilityId,
      'bloodGroup': bloodGroup,
      'units': units,
      'province': province,
      'district': district,
      'facilityName': facilityName.trim(),
      'facilityType': facilityType.trim(),
      'urgency': urgency,
      'status': 'pending',
      'createdAt': timestamp,
      'updatedAt': timestamp,
    });
    batch.set(privateDetails, {
      'requesterUid': uid,
      'facilityId': facilityId,
      'facilityPhone': facilityPhone.trim(),
      'contactName': contactName.trim(),
      'contactPhone': contactPhone.trim(),
      'notes': notes.trim(),
      'createdAt': timestamp,
    });
    await batch.commit();
    return request.id;
  }

  Future<List<BloodRequestRecord>> requests({
    required bool admin,
    required String uid,
    String? facilityId,
    String? status,
    String? bloodGroup,
  }) async {
    if (!firebaseReady || uid.startsWith('preview-')) {
      return _previewRequests.where((request) {
        final statusMatches = status == null ||
            (status == 'visibleToDonors'
                ? ['approved', 'facility_verified'].contains(request.status)
                : request.status == status);
        final ownerMatches = admin ||
            (facilityId != null && request.facilityId == facilityId) ||
            request.requesterUid == uid ||
            (['approved', 'facility_verified'].contains(request.status) &&
                request.requesterUid == 'demo-requester');
        final groupMatches =
            bloodGroup == null || request.bloodGroup == bloodGroup;
        return statusMatches && ownerMatches && groupMatches;
      }).toList();
    }
    var donorDistrict = '';
    Query<Map<String, dynamic>> query =
        FirebaseFirestore.instance.collection('blood_requests');
    if (facilityId != null) {
      query = query.where('facilityId', isEqualTo: facilityId);
      if (status != null) query = query.where('status', isEqualTo: status);
    } else if (!admin && status == 'visibleToDonors') {
      final profile = await FirebaseFirestore.instance
          .collection('donor_profiles')
          .doc(uid)
          .get();
      final profileData = profile.data();
      final province = profileData?['province'] as String?;
      if (province == null || province.isEmpty) return const [];
      donorDistrict = profileData?['district'] as String? ?? '';
      query = query
          .where('province', isEqualTo: province)
          .where('status', whereIn: const ['approved', 'facility_verified']);
    } else if (!admin) {
      query = query.where('requesterUid', isEqualTo: uid);
    } else if (status != null) {
      query = query.where('status', isEqualTo: status);
    }
    if (bloodGroup != null)
      query = query.where('bloodGroup', isEqualTo: bloodGroup);
    final snapshot =
        await query.orderBy('createdAt', descending: true).limit(50).get();
    final requests =
        snapshot.docs.map(BloodRequestRecord.fromDocument).toList();
    if (donorDistrict.isNotEmpty) {
      requests.sort((a, b) {
        final aLocal = a.district == donorDistrict;
        final bLocal = b.district == donorDistrict;
        if (aLocal != bLocal) return aLocal ? -1 : 1;
        return 0;
      });
    }
    return requests;
  }

  Future<void> setRequestStatus(String id, String status) async {
    if (!firebaseReady || id.startsWith('preview-')) {
      final index = _previewRequests.indexWhere((request) => request.id == id);
      if (index >= 0) {
        final current = _previewRequests[index];
        _previewRequests[index] = BloodRequestRecord(
          id: current.id,
          requesterUid: current.requesterUid,
          facilityId: current.facilityId,
          bloodGroup: current.bloodGroup,
          units: current.units,
          province: current.province,
          district: current.district,
          facilityName: current.facilityName,
          facilityType: current.facilityType,
          urgency: current.urgency,
          status: status,
        );
      }
      return;
    }
    await FirebaseFirestore.instance
        .collection('blood_requests')
        .doc(id)
        .update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<int> verifyRequestAndNotifyMatchingDonors(
    BloodRequestRecord request, {
    required String verifierUid,
    String? facilityId,
  }) async {
    if (!firebaseReady || verifierUid.startsWith('preview-')) {
      await setRequestStatus(
          request.id, facilityId == null ? 'approved' : 'facility_verified');
      return 0;
    }

    final database = FirebaseFirestore.instance;
    final donorQuery = database
        .collection('donor_profiles')
        .where('bloodGroup', isEqualTo: request.bloodGroup)
        .where('province', isEqualTo: request.province)
        .where('available', isEqualTo: true)
        .where('alertOptIn', isEqualTo: true);
    final nearbySnapshot = await donorQuery
        .where('district', isEqualTo: request.district)
        .limit(50)
        .get();
    final donorById = {
      for (final donor in nearbySnapshot.docs) donor.id: donor,
    };
    if (donorById.length < 50) {
      final provinceSnapshot = await donorQuery.limit(50).get();
      for (final donor in provinceSnapshot.docs) {
        donorById.putIfAbsent(donor.id, () => donor);
        if (donorById.length == 50) break;
      }
    }
    final donors = donorById.values
        .where((donor) => donor.id != request.requesterUid)
        .toList();
    final requestRef = database.collection('blood_requests').doc(request.id);

    final unitLabel = request.units == 1 ? 'unit' : 'units';
    final message =
        'Your profile may match a request for ${request.units} ${request.bloodGroup} $unitLabel at ${request.facilityName}, ${request.district}, ${request.province}. If you are willing to help, contact the facility or its authorized blood service to arrange donation. They will assess eligibility, screen donated blood, and check recipient compatibility before the clinical team decides whether to transfuse. Do not hand blood directly to the recipient.';

    if (facilityId != null) {
      await database.runTransaction<void>((transaction) async {
        final currentRequest = await transaction.get(requestRef);
        if (!currentRequest.exists ||
            currentRequest.data()?['status'] != 'pending') {
          throw StateError('This request is no longer waiting for review.');
        }
        if (currentRequest.data()?['facilityId'] != facilityId) {
          throw StateError('This request belongs to another facility.');
        }
        transaction.update(requestRef, {
          'status': 'facility_verified',
          'updatedAt': FieldValue.serverTimestamp(),
          'verifiedByUid': verifierUid,
          'verifiedByFacilityId': facilityId,
        });
      });

      // Firestore limits rule document lookups in a batch. Small batches keep
      // each donor's profile and the verified request checks within that limit.
      for (var start = 0; start < donors.length; start += 8) {
        final batch = database.batch();
        for (final donor in donors.skip(start).take(8)) {
          final notificationRef = database
              .collection('notifications')
              .doc(donor.id)
              .collection('items')
              .doc(request.id);
          batch.set(notificationRef, {
            'title': 'A facility-verified request may match you',
            'message': message,
            'kind': 'match',
            'requestId': request.id,
            'bloodGroup': request.bloodGroup,
            'province': request.province,
            'createdAt': FieldValue.serverTimestamp(),
            'read': false,
          });
        }
        await batch.commit();
      }
      return donors.length;
    }

    return database.runTransaction<int>((transaction) async {
      final currentRequest = await transaction.get(requestRef);
      if (!currentRequest.exists ||
          currentRequest.data()?['status'] != 'pending') {
        return 0;
      }
      final notificationRefs = donors
          .map((donor) => database
              .collection('notifications')
              .doc(donor.id)
              .collection('items')
              .doc(request.id))
          .toList();

      transaction.update(requestRef, {
        'status': 'approved',
        'updatedAt': FieldValue.serverTimestamp(),
        'verifiedByUid': verifierUid,
      });

      for (final notificationRef in notificationRefs) {
        transaction.set(notificationRef, {
          'title': 'A facility-verified request may match you',
          'message': message,
          'kind': 'match',
          'requestId': request.id,
          'bloodGroup': request.bloodGroup,
          'province': request.province,
          'createdAt': FieldValue.serverTimestamp(),
          'read': false,
        });
      }

      return notificationRefs.length;
    });
  }

  Future<Map<String, dynamic>> requestContact(String requestId) async {
    if (!firebaseReady || requestId.startsWith('preview-')) {
      return {
        'facilityPhone': '+260 211 251 451',
        'contactName': 'Request contact',
        'contactPhone': '+260 97 000 0000',
      };
    }
    final document = await FirebaseFirestore.instance
        .collection('request_private')
        .doc(requestId)
        .get();
    return document.data() ?? const <String, dynamic>{};
  }

  Future<void> saveDonorProfile({
    required String uid,
    required String bloodGroup,
    required String province,
    required String district,
    required bool available,
    required bool alertOptIn,
    required bool shareContact,
  }) async {
    if (!firebaseReady || uid.startsWith('preview-')) return;
    await FirebaseFirestore.instance.collection('donor_profiles').doc(uid).set({
      'uid': uid,
      'bloodGroup': bloodGroup,
      'province': province,
      'district': district,
      'available': available,
      'alertOptIn': alertOptIn,
      'shareContact': shareContact,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<List<DonorRecord>> findDonors({
    required String bloodGroup,
    required String province,
    bool preview = false,
  }) async {
    if (!firebaseReady || preview) {
      return [
        const DonorRecord(
            uid: 'donor-one',
            bloodGroup: 'O+',
            province: 'Lusaka',
            district: 'Kabulonga'),
        const DonorRecord(
            uid: 'donor-two',
            bloodGroup: 'O+',
            province: 'Lusaka',
            district: 'Woodlands'),
        const DonorRecord(
            uid: 'donor-three',
            bloodGroup: 'O+',
            province: 'Lusaka',
            district: 'Matero'),
      ];
    }
    final snapshot = await FirebaseFirestore.instance
        .collection('donor_profiles')
        .where('bloodGroup', isEqualTo: bloodGroup)
        .where('province', isEqualTo: province)
        .where('available', isEqualTo: true)
        .where('alertOptIn', isEqualTo: true)
        .limit(50)
        .get();
    return snapshot.docs.map((document) {
      final data = document.data();
      return DonorRecord(
        uid: document.id,
        bloodGroup: data['bloodGroup'] as String? ?? bloodGroup,
        province: data['province'] as String? ?? province,
        district: data['district'] as String? ?? '',
      );
    }).toList();
  }

  Future<List<DonorRecord>> allDonors({bool preview = false}) async {
    if (!firebaseReady || preview) {
      return const [
        DonorRecord(
            uid: 'donor-one',
            bloodGroup: 'O+',
            province: 'Lusaka',
            district: 'Kabulonga'),
        DonorRecord(
            uid: 'donor-two',
            bloodGroup: 'A−',
            province: 'Copperbelt',
            district: 'Kitwe'),
        DonorRecord(
            uid: 'donor-three',
            bloodGroup: 'B+',
            province: 'Southern',
            district: 'Choma'),
      ];
    }
    final snapshot = await FirebaseFirestore.instance
        .collection('donor_profiles')
        .orderBy('updatedAt', descending: true)
        .limit(100)
        .get();
    return snapshot.docs.map((document) {
      final data = document.data();
      return DonorRecord(
        uid: document.id,
        bloodGroup: data['bloodGroup'] as String? ?? 'Unknown',
        province: data['province'] as String? ?? '',
        district: data['district'] as String? ?? '',
      );
    }).toList();
  }

  Future<List<Map<String, dynamic>>> donations(String uid) async {
    if (!firebaseReady || uid.startsWith('preview-')) {
      return List.unmodifiable(_previewDonations);
    }
    final snapshot = await FirebaseFirestore.instance
        .collection('donations')
        .where('donorUid', isEqualTo: uid)
        .orderBy('donatedAt', descending: true)
        .limit(100)
        .get();
    return snapshot.docs.map((document) => document.data()).toList();
  }

  Future<List<Map<String, dynamic>>> notifications(String uid) async {
    if (!firebaseReady || uid.startsWith('preview-')) {
      return const [
        {
          'title': 'A facility-verified request may match you',
          'message':
              'Your profile may match a request for 2 O+ units at University Teaching Hospital, Lusaka. Contact the facility or its authorized blood service to arrange donation. They handle screening and compatibility checks. Do not hand blood directly to the recipient.',
          'kind': 'match',
        },
        {
          'title': 'Welcome to BloodConnect ZM',
          'message': 'Complete your donor profile to receive relevant alerts.',
          'kind': 'welcome',
        },
      ];
    }
    final snapshot = await FirebaseFirestore.instance
        .collection('notifications')
        .doc(uid)
        .collection('items')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    return snapshot.docs.map((document) => document.data()).toList();
  }

  Future<void> recordDonation({
    required String uid,
    required String facility,
    required DateTime donatedAt,
    required int units,
  }) async {
    if (!firebaseReady || uid.startsWith('preview-')) {
      _previewDonations.insert(0, {
        'donorUid': uid,
        'facilityName': facility,
        'donatedAt': donatedAt,
        'units': units,
      });
      return;
    }
    await FirebaseFirestore.instance.collection('donations').add({
      'donorUid': uid,
      'facilityName': facility.trim(),
      'donatedAt': Timestamp.fromDate(donatedAt),
      'units': units,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

const zambiaProvinces = [
  'Central',
  'Copperbelt',
  'Eastern',
  'Luapula',
  'Lusaka',
  'Muchinga',
  'Northern',
  'North-Western',
  'Southern',
  'Western',
];

const zambiaDistricts = [
  'Chilanga',
  'Chingola',
  'Chipata',
  'Choma',
  'Kabwe',
  'Kasama',
  'Kitwe',
  'Livingstone',
  'Lusaka',
  'Mazabuka',
  'Mongu',
  'Mufulira',
  'Ndola',
  'Solwezi',
  'Zambezi',
];

const bloodGroups = ['A+', 'A−', 'B+', 'B−', 'AB+', 'AB−', 'O+', 'O−'];
