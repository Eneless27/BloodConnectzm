const { initializeApp } = require('firebase-admin/app');
const { FieldValue, getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const { logger } = require('firebase-functions');
const { onDocumentUpdated } = require('firebase-functions/v2/firestore');

initializeApp();

const db = getFirestore();
const donorLimit = 50;
const invalidTokenCodes = new Set([
  'messaging/invalid-registration-token',
  'messaging/registration-token-not-registered',
]);

exports.notifyMatchingDonors = onDocumentUpdated(
  'blood_requests/{requestId}',
  async (event) => {
    if (!event.data) return;

    const before = event.data.before.data();
    const request = event.data.after.data();
    if (before.status === 'approved' || request.status !== 'approved') return;

    const requestId = event.params.requestId;
    const donorSnapshot = await db
      .collection('donor_profiles')
      .where('bloodGroup', '==', request.bloodGroup)
      .where('province', '==', request.province)
      .where('available', '==', true)
      .where('alertOptIn', '==', true)
      .limit(donorLimit + 1)
      .get();

    const donors = donorSnapshot.docs.filter(
      (donor) => donor.id !== request.requesterUid,
    ).slice(0, donorLimit);
    if (donors.length === 0) {
      logger.info('No opted-in donors matched the approved request.', { requestId });
      return;
    }

    const notificationRefs = donors.map((donor) =>
      db.collection('notifications').doc(donor.id).collection('items').doc(requestId),
    );
    const newlyNotifiedUids = await db.runTransaction(async (transaction) => {
      const snapshots = await Promise.all(notificationRefs.map((ref) => transaction.get(ref)));
      const createdUids = [];

      for (let index = 0; index < snapshots.length; index += 1) {
        if (snapshots[index].exists) continue;

        const donor = donors[index];
        const notificationRef = notificationRefs[index];
        transaction.create(notificationRef, {
          title: 'A facility-verified request may match you',
          message: `Your profile may match a request for ${request.units} ${request.bloodGroup} unit(s) at ${request.facilityName}, ${request.district}, ${request.province}. If you are willing to help, contact the facility or its authorized blood service to arrange donation. They handle screening and recipient compatibility checks. Do not hand blood directly to the recipient.`,
          kind: 'match',
          requestId,
          bloodGroup: request.bloodGroup,
          province: request.province,
          createdAt: FieldValue.serverTimestamp(),
          read: false,
        });
        createdUids.push(donor.id);
      }

      return createdUids;
    });

    if (newlyNotifiedUids.length === 0) return;

    const userSnapshots = await Promise.all(
      newlyNotifiedUids.map((uid) => db.collection('users').doc(uid).get()),
    );
    const tokenOwners = new Map();
    for (let index = 0; index < userSnapshots.length; index += 1) {
      const user = userSnapshots[index];
      const tokens = user.data()?.fcmTokens;
      if (!Array.isArray(tokens)) continue;
      for (const token of tokens) {
        if (typeof token === 'string' && token.trim().length > 0) {
          tokenOwners.set(token, newlyNotifiedUids[index]);
        }
      }
    }

    const tokenEntries = [...tokenOwners.entries()];
    if (tokenEntries.length === 0) return;

    const message = {
      notification: {
        title: 'A facility-verified request may match you',
        body: `Your profile may match a request for ${request.units} ${request.bloodGroup} unit(s) at ${request.facilityName}, ${request.district}. Contact the facility or its authorized blood service; they handle screening and compatibility checks. Do not hand blood directly to the recipient.`,
      },
      data: {
        kind: 'match',
        requestId,
        bloodGroup: String(request.bloodGroup),
        province: String(request.province),
      },
    };

    for (let offset = 0; offset < tokenEntries.length; offset += 500) {
      const chunk = tokenEntries.slice(offset, offset + 500);
      try {
        const result = await getMessaging().sendEachForMulticast({
          ...message,
          tokens: chunk.map(([token]) => token),
        });
        const invalidTokensByUser = new Map();

        result.responses.forEach((response, index) => {
          if (response.success || !invalidTokenCodes.has(response.error?.code)) return;
          const token = chunk[index][0];
          const uid = chunk[index][1];
          const tokens = invalidTokensByUser.get(uid) ?? [];
          tokens.push(token);
          invalidTokensByUser.set(uid, tokens);
        });

        await Promise.all(
          [...invalidTokensByUser.entries()].map(([uid, tokens]) =>
            db.collection('users').doc(uid).update({
              fcmTokens: FieldValue.arrayRemove(...tokens),
              updatedAt: FieldValue.serverTimestamp(),
            }),
          ),
        );
      } catch (error) {
        logger.error('Push delivery failed; in-app notifications were saved.', {
          requestId,
          error,
        });
      }
    }

    logger.info('Created notifications for matching donors.', {
      requestId,
      donorCount: newlyNotifiedUids.length,
      tokenCount: tokenEntries.length,
    });
  },
);
