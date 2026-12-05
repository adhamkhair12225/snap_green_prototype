const { onRequest } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

const POINTS_PER_SCAN = 10;

async function verifyBearerUser(req) {
  const header = req.headers.authorization || "";
  if (!header.startsWith("Bearer ")) {
    throw new Error("UNAUTHENTICATED");
  }
  const token = header.substring("Bearer ".length).trim();
  return admin.auth().verifyIdToken(token);
}

/**
 * Awards +10 points and records scan history inside an atomic Firestore transaction.
 * Prevents duplicate rewards for the same scanId and rejects empty detections.
 */
exports.awardScanReward = onRequest({ cors: true }, async (req, res) => {
  if (req.method !== "POST") {
    return res.status(405).json({ error: "Method not allowed" });
  }

  let decodedToken;
  try {
    decodedToken = await verifyBearerUser(req);
  } catch (_) {
    return res.status(401).json({ error: "Unauthorized request" });
  }

  const uid = decodedToken.uid;
  const {
    scanId,
    materialLabels,
    detectionCount,
    confidenceValues,
    productName,
    materialType,
  } = req.body || {};

  if (!scanId || typeof scanId !== "string") {
    return res.status(400).json({ error: "Missing or invalid scanId" });
  }

  if (
    !Array.isArray(materialLabels) ||
    materialLabels.length === 0 ||
    typeof detectionCount !== "number" ||
    detectionCount <= 0
  ) {
    return res.status(400).json({
      error: "Scan has no valid detections. No points awarded.",
    });
  }

  const cleanConfidences = Array.isArray(confidenceValues)
    ? confidenceValues
        .map((c) => Number(c))
        .filter((c) => !Number.isNaN(c) && c >= 0 && c <= 1)
    : [];

  const userRef = db.collection("users").doc(uid);
  const historyRef = userRef.collection("scanHistory").doc(scanId);

  try {
    const result = await db.runTransaction(async (tx) => {
      const existingScan = await tx.get(historyRef);
      if (existingScan.exists) {
        return { duplicate: true };
      }

      const userSnap = await tx.get(userRef);
      const currentBalance =
        Number(userSnap.data()?.pointsBalance ?? 0) || 0;
      const updatedBalance = currentBalance + POINTS_PER_SCAN;

      tx.set(
        userRef,
        {
          uid,
          pointsBalance: updatedBalance,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      tx.set(historyRef, {
        id: scanId,
        userId: uid,
        materialLabels: materialLabels.map((l) => String(l)),
        detectionCount,
        confidenceValues: cleanConfidences,
        productName: String(productName || materialLabels[0]),
        materialType: String(materialType || materialLabels[0]),
        pointsAwarded: POINTS_PER_SCAN,
        status: "accepted",
        isRedemption: false,
        date: admin.firestore.FieldValue.serverTimestamp(),
      });

      return { duplicate: false, pointsBalance: updatedBalance };
    });

    if (result.duplicate) {
      return res.status(409).json({
        error: "Points have already been awarded for this scan.",
      });
    }

    return res.status(200).json({
      success: true,
      pointsAwarded: POINTS_PER_SCAN,
      pointsBalance: result.pointsBalance,
    });
  } catch (err) {
    return res.status(500).json({
      error: `Failed to record scan reward: ${err.message}`,
    });
  }
});

/**
 * Redeems a reward by deducting points atomically in Firestore and issuing a voucher.
 */
exports.redeemReward = onRequest({ cors: true }, async (req, res) => {
  if (req.method !== "POST") {
    return res.status(405).json({ error: "Method not allowed" });
  }

  let decodedToken;
  try {
    decodedToken = await verifyBearerUser(req);
  } catch (_) {
    return res.status(401).json({ error: "Unauthorized request" });
  }

  const uid = decodedToken.uid;
  const { rewardId, title, pointsCost } = req.body || {};
  const cost = Number(pointsCost);

  if (!rewardId || !title || !Number.isInteger(cost) || cost <= 0) {
    return res.status(400).json({ error: "Invalid reward payload" });
  }

  const nowMs = Date.now();
  const entryId = `redeem_${rewardId}_${nowMs}`;
  const voucherCode = `GS-${(nowMs % 9000) + 1000}`;

  const userRef = db.collection("users").doc(uid);
  const historyRef = userRef.collection("scanHistory").doc(entryId);
  const voucherRef = userRef.collection("vouchers").doc(entryId);

  try {
    const result = await db.runTransaction(async (tx) => {
      const userSnap = await tx.get(userRef);
      const currentBalance =
        Number(userSnap.data()?.pointsBalance ?? 0) || 0;

      if (currentBalance < cost) {
        return { insufficientPoints: true, pointsBalance: currentBalance };
      }

      const updatedBalance = currentBalance - cost;
      tx.set(
        userRef,
        {
          pointsBalance: updatedBalance,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      tx.set(historyRef, {
        id: entryId,
        userId: uid,
        materialLabels: [String(title)],
        detectionCount: 0,
        confidenceValues: [],
        productName: `Redeemed: ${title}`,
        materialType: `Voucher ${voucherCode}`,
        pointsAwarded: -cost,
        status: "redeemed",
        isRedemption: true,
        date: admin.firestore.FieldValue.serverTimestamp(),
      });

      tx.set(voucherRef, {
        id: entryId,
        userId: uid,
        title: String(title),
        code: voucherCode,
        pointsCost: cost,
        isUsed: false,
        redeemedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      return { insufficientPoints: false, pointsBalance: updatedBalance };
    });

    if (result.insufficientPoints) {
      return res.status(200).json({
        insufficientPoints: true,
        pointsBalance: result.pointsBalance,
      });
    }

    return res.status(200).json({
      success: true,
      pointsBalance: result.pointsBalance,
      voucherCode,
    });
  } catch (err) {
    return res.status(500).json({
      error: `Failed to redeem reward: ${err.message}`,
    });
  }
});

/**
 * Marks an issued user voucher as used.
 */
exports.markVoucherUsed = onRequest({ cors: true }, async (req, res) => {
  if (req.method !== "POST") {
    return res.status(405).json({ error: "Method not allowed" });
  }

  let decodedToken;
  try {
    decodedToken = await verifyBearerUser(req);
  } catch (_) {
    return res.status(401).json({ error: "Unauthorized request" });
  }

  const uid = decodedToken.uid;
  const { voucherId } = req.body || {};
  if (!voucherId || typeof voucherId !== "string") {
    return res.status(400).json({ error: "Invalid voucherId" });
  }

  try {
    await db
      .collection("users")
      .doc(uid)
      .collection("vouchers")
      .doc(voucherId)
      .set({ isUsed: true }, { merge: true });

    return res.status(200).json({ success: true });
  } catch (err) {
    return res.status(500).json({
      error: `Failed to update voucher: ${err.message}`,
    });
  }
});
