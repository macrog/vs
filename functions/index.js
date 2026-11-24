const crypto = require("node:crypto");

const {initializeApp} = require("firebase-admin/app");
const {FieldValue, getFirestore} = require("firebase-admin/firestore");
const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {GoogleAuth} = require("google-auth-library");
const {logger} = require("firebase-functions/logger");
const {google} = require("googleapis");

initializeApp();

const db = getFirestore();
const productId = "premium";
const packageName = "com.volleystats.volleyball_stats";
const androidPublisher = google.androidpublisher({
  version: "v3",
  auth: new GoogleAuth({
    scopes: ["https://www.googleapis.com/auth/androidpublisher"],
  }),
});

function requiredString(value, name, maxLength) {
  if (typeof value !== "string" || value.length === 0 || value.length > maxLength) {
    throw new HttpsError("invalid-argument", `Invalid ${name}.`);
  }
  return value;
}

async function requireClubOwner(clubId, uid) {
  const clubRef = db.collection("clubs").doc(clubId);
  const [club, member] = await Promise.all([
    clubRef.get(),
    clubRef.collection("members").doc(uid).get(),
  ]);
  if (!club.exists || club.get("ownerUid") !== uid ||
      member.get("role") !== "owner") {
    throw new HttpsError(
        "permission-denied",
        "Only the club owner can activate club Premium.",
    );
  }
  return clubRef;
}

async function activateClub(clubRef, uid, claim) {
  const memberRef = clubRef.collection("members").doc(uid);
  await db.runTransaction(async (transaction) => {
    const [club, member, existingClaim] = await transaction.getAll(
        clubRef,
        memberRef,
        ...(claim ? [claim.ref] : []),
    );
    if (!club.exists || club.get("ownerUid") !== uid ||
        member.get("role") !== "owner") {
      throw new HttpsError(
          "permission-denied",
          "Only the club owner can activate club Premium.",
      );
    }
    if (claim && existingClaim.exists &&
        existingClaim.get("ownerUidHash") !== claim.ownerUidHash) {
      throw new HttpsError(
          "already-exists",
          "This Google Play purchase is linked to another account.",
      );
    }
    if (claim) {
      transaction.set(claim.ref, {
        ownerUidHash: claim.ownerUidHash,
        productId,
        claimedAt: FieldValue.serverTimestamp(),
      });
    }
    transaction.update(clubRef, {
      premium: true,
      premiumProductId: productId,
      premiumActivatedAt: FieldValue.serverTimestamp(),
    });
  });
}

async function activateOwnerClubs(uid, claim) {
  const ownedClubs = await db.collection("clubs")
      .where("ownerUid", "==", uid)
      .get();
  let activatedCount = 0;
  for (const club of ownedClubs.docs) {
    const membership = await club.ref.collection("members").doc(uid).get();
    if (membership.get("role") !== "owner") continue;
    await activateClub(club.ref, uid, claim);
    claim = undefined;
    activatedCount++;
  }
  if (activatedCount === 0) {
    throw new HttpsError(
        "failed-precondition",
        "No clubs owned by this account could be activated.",
    );
  }
  return activatedCount;
}

exports.activateClubPremium = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in to activate Premium.");
  }
  const clubId = requiredString(request.data?.clubId, "club id", 128);
  const purchaseToken = requiredString(
      request.data?.purchaseToken,
      "purchase token",
      4096,
  );
  await requireClubOwner(clubId, request.auth.uid);

  let purchase;
  try {
    const response = await androidPublisher.purchases.products.get({
      packageName,
      productId,
      token: purchaseToken,
    });
    purchase = response.data;
  } catch (error) {
    logger.error("Google Play purchase verification failed.", {
      code: error.code,
      status: error.response?.status,
    });
    throw new HttpsError(
        "failed-precondition",
        "Google Play could not verify this Premium purchase.",
    );
  }
  if (purchase.purchaseState !== 0) {
    throw new HttpsError(
        "failed-precondition",
        "Google Play has not confirmed this Premium purchase.",
    );
  }

  const tokenHash = crypto.createHash("sha256")
      .update(purchaseToken)
      .digest("hex");
  const activatedCount = await activateOwnerClubs(request.auth.uid, {
    ref: db.collection("premiumPurchaseClaims").doc(tokenHash),
    ownerUidHash: crypto.createHash("sha256")
        .update(request.auth.uid)
        .digest("hex"),
  });
  return {active: true, activatedCount};
});

exports.activateClubPremiumFromEntitlement = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in to activate Premium.");
  }
  const clubId = requiredString(request.data?.clubId, "club id", 128);
  const entitlement = await db.collection("entitlements")
      .doc(request.auth.uid)
      .get();
  if (entitlement.get("premium") !== true) {
    throw new HttpsError(
        "permission-denied",
        "The club owner does not have an active Premium grant.",
    );
  }
  await requireClubOwner(clubId, request.auth.uid);
  const activatedCount = await activateOwnerClubs(request.auth.uid);
  return {active: true, activatedCount};
});
