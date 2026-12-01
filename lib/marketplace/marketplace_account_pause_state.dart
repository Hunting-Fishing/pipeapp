import 'package:cloud_firestore/cloud_firestore.dart';

DocumentReference<Map<String, dynamic>> accountPauseStateRef(String uid) =>
    FirebaseFirestore.instance
        .collection('account_deletion_tombstones')
        .doc(uid);

bool isAccountPaused(DocumentSnapshot<Map<String, dynamic>>? snapshot) =>
    snapshot?.data()?['status'] == 'paused';
