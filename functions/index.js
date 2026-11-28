/**
 * Import function triggers from their respective submodules:
 *
 * const {onCall} = require("firebase-functions/v2/https");
 * const {onDocumentWritten} = require("firebase-functions/v2/firestore");
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

const functions = require("firebase-functions");
const admin = require("firebase-admin");

// Use the runtime's Application Default Credentials. Never commit service-account keys.
admin.initializeApp();

// Firestore reference
const db = admin.firestore();

// ==================== NOTIFICATION FUNCTIONS ====================

/**
 * Send notification to a specific user by their FCM token
 */
async function sendNotificationToUser(tokens, title, body, data) {
  if (
    !tokens ||
    (Array.isArray(tokens) && tokens.length === 0) ||
    tokens === ""
  ) {
    console.log("No FCM tokens provided");
    return;
  }

  const payload = {
    notification: {
      title: title,
      body: body,
    },
    data: data || {},
  };

  try {
    // If tokens is an array with more than one token -> multicast
    if (Array.isArray(tokens)) {
      if (tokens.length === 1) {
        // Single token in array -> send single message
        const message = {...payload, token: tokens[0]};
        const result = await admin.messaging().send(message);
        console.log(`Successfully sent message to single token: ${result}`);
        return {successCount: 1, failureCount: 0};
      }

      const multicastMessage = {...payload, tokens};
      const response = await admin.messaging().sendMulticast(multicastMessage);
      console.log(`Successfully sent ${response.successCount} messages`);

      // Handle failures: cleanup invalid tokens
      if (response.failureCount > 0) {
        response.responses.forEach((resp, idx) => {
          if (!resp.success) {
            const failedToken = tokens[idx];
            console.log(`Failure for token ${failedToken}:`, resp.error);
            // Remove invalid tokens from users collection
            const code = resp.error && resp.error.code ? resp.error.code : null;
            if (
              code === "messaging/registration-token-not-registered" ||
              code === "messaging/invalid-registration-token"
            ) {
              removeTokenFromUsers(failedToken).catch((err) =>
                console.log("Error removing invalid token:", err),
              );
            }
          }
        });
      }

      return response;
    }

    // tokens is a single token (string)
    const singleMessage = {...payload, token: tokens};
    const result = await admin.messaging().send(singleMessage);
    console.log(`Successfully sent message to token: ${result}`);
    return {successCount: 1, failureCount: 0};
  } catch (error) {
    console.log("Error sending notification:", error);
    // If error contains invalid token info, try to cleanup
    try {
      const code = error && error.code ? error.code : null;
      if (
        code === "messaging/registration-token-not-registered" ||
        code === "messaging/invalid-registration-token"
      ) {
        // tokens might be string or array
        if (Array.isArray(tokens)) {
          for (const t of tokens) {
            await removeTokenFromUsers(t);
          }
        } else {
          await removeTokenFromUsers(tokens);
        }
      }
    } catch (cleanupErr) {
      console.log("Error during token cleanup:", cleanupErr);
    }
  }
}

/**
 * Remove a given FCM token from any user documents that have it.
 * This helps to keep Firestore clean when tokens are no longer valid.
 */
async function removeTokenFromUsers(token) {
  if (!token) return;
  try {
    const usersWithToken = await db
        .collection("users")
        .where("fcmToken", "==", token)
        .get();

    const batch = db.batch();
    usersWithToken.forEach((doc) => {
      batch.update(doc.ref, {fcmToken: admin.firestore.FieldValue.delete()});
      console.log(`Removing token from user ${doc.id}`);
    });

    if (!usersWithToken.empty) {
      await batch.commit();
      console.log("Invalid token(s) removed from users");
    }
  } catch (err) {
    console.log("Error removing token from users:", err);
  }
}

/**
 * Send notification to all users subscribed to a topic
 */
async function sendNotificationToTopic(topic, title, body, data) {
  const message = {
    notification: {
      title: title,
      body: body,
    },
    data: data || {},
    topic: topic,
  };

  try {
    const response = await admin.messaging().send(message);
    console.log(`Successfully sent to topic ${topic}:`, response);
    return response;
  } catch (error) {
    console.log(`Error sending to topic ${topic}:`, error);
  }
}

// ==================== FIRESTORE TRIGGERS ====================

/**
 * Triggered when a new listing is created
 * Notifies all admin users
 */
exports.onNewListing = functions.firestore
    .document("category/{listingId}")
    .onCreate(async (snapshot, context) => {
      const listingData = snapshot.data();
      const listingId = context.params.listingId;

      if (!listingData) {
        console.log("No listing data found");
        return;
      }

      console.log("New listing created:", listingData.title);

      // Get all admin users
      try {
        const adminSnapshot = await db
            .collection("users")
            .where("role", "==", "admin")
            .get();

        const adminTokens = [];
        adminSnapshot.forEach((doc) => {
          const userData = doc.data();
          if (userData.fcmToken) {
            adminTokens.push(userData.fcmToken);
          }
        });

        if (adminTokens.length > 0) {
          await sendNotificationToUser(
              adminTokens,
              "📢 Nouvelle annonce en attente",
              `${listingData.title} - ${listingData.category}`,
              {
                type: "new_listing",
                listingId: listingId,
                creatorId: listingData.creatorId || "",
              },
          );
          console.log(`Notified ${adminTokens.length} admin(s)`);
        } else {
          console.log("No admin tokens found");
        }
      } catch (error) {
        console.log("Error fetching admin users:", error);
      }
    });

/**
 * Triggered when a listing status is updated
 * Notifies the creator and (if approved) all users
 */
exports.onListingStatusUpdate = functions.firestore
    .document("category/{listingId}")
    .onUpdate(async (change, context) => {
      const newData = change.after.data();
      const oldData = change.before.data();
      const listingId = context.params.listingId;

      if (!newData) {
        console.log("No new data found");
        return;
      }

      const newStatus = newData.status;
      const oldStatus = oldData?.status;

      // Only proceed if status actually changed
      if (newStatus === oldStatus) {
        console.log("Status unchanged, skipping notification");
        return;
      }

      console.log(`Listing status changed from ${oldStatus} to ${newStatus}`);

      // Get the creator's FCM token
      try {
        let creatorToken = null;
        if (newData.creatorId) {
        // Try retrieving by document id first (common pattern)
          const creatorDoc = await db
              .collection("users")
              .doc(String(newData.creatorId))
              .get();
          if (creatorDoc.exists) {
            creatorToken =
            creatorDoc.data() && creatorDoc.data().fcmToken ?
              creatorDoc.data().fcmToken :
              null;
          } else {
          // Fallback: query by common uid fields if doc id isn't the uid
            const fallbackSnap = await db
                .collection("users")
                .where("Uid", "==", newData.creatorId)
                .limit(1)
                .get();
            if (!fallbackSnap.empty) {
              creatorToken = fallbackSnap.docs[0].data().fcmToken;
            } else {
            // Another fallback to field 'id'
              const altSnap = await db
                  .collection("users")
                  .where("id", "==", newData.creatorId)
                  .limit(1)
                  .get();
              if (!altSnap.empty) {
                creatorToken = altSnap.docs[0].data().fcmToken;
              }
            }
          }
        }

        // Notify the listing creator
        if (newStatus === "approved") {
        // Notify creator that listing was approved
          if (creatorToken) {
            await sendNotificationToUser(
                creatorToken,
                "✅ Annonce approuvée",
                `Votre annonce "${newData.title}" a été approuvée!`,
                {
                  type: "listing_approved",
                  listingId: listingId,
                },
            );
          }

          // Notify all users about the new approved listing
          await sendNotificationToTopic(
              "all_users",
              "🆕 Nouvelle annonce disponible",
              `${newData.title} - ${newData.category} à ${newData.location}`,
              {
                type: "new_post",
                listingId: listingId,
              },
          );
          console.log("Notified all users about new post");
        } else if (newStatus === "rejected") {
        // Notify creator that listing was rejected
          if (creatorToken) {
            await sendNotificationToUser(
                creatorToken,
                "❌ Annonce rejetée",
                `Votre annonce "${newData.title}" a été rejetée.`,
                {
                  type: "listing_rejected",
                  listingId: listingId,
                },
            );
          }
        }
      } catch (error) {
        console.log("Error sending status notification:", error);
      }
    });

/**
 * Triggered when a new peer-to-peer message is created.
 * Notifies the recipient (the participant who is not the sender).
 */
exports.onNewPeerMessage = functions.firestore
    .document("conversations/{convId}/messages/{msgId}")
    .onCreate(async (snapshot, context) => {
      const message = snapshot.data();
      const convId = context.params.convId;

      if (!message || !message.senderId) {
        console.log("No message data / senderId");
        return;
      }

      try {
        const convDoc = await db.collection("conversations").doc(convId).get();
        if (!convDoc.exists) {
          console.log("Conversation not found:", convId);
          return;
        }
        const conv = convDoc.data();
        const participants = conv.participantIds || [];
        const recipientId = participants.find((p) => p !== message.senderId);
        if (!recipientId) {
          console.log("No recipient found for message");
          return;
        }

        // Nom de l'expéditeur depuis le snapshot de la conversation.
        const senderName =
          message.senderId === conv.buyerId ?
            conv.buyerName :
            conv.sellerName;

        // Token FCM du destinataire (doc id = Firebase Auth UID).
        const recipientDoc = await db
            .collection("users")
            .doc(String(recipientId))
            .get();
        const recipientToken =
          recipientDoc.exists && recipientDoc.data().fcmToken ?
            recipientDoc.data().fcmToken :
            null;

        if (!recipientToken) {
          console.log("Recipient has no FCM token:", recipientId);
          return;
        }

        const preview =
          message.text && message.text.length > 80 ?
            `${message.text.substring(0, 80)}…` :
            message.text || "";

        await sendNotificationToUser(
            recipientToken,
            senderName || "Nouveau message",
            preview,
            {
              type: "peer_chat",
              conversationId: convId,
              senderId: message.senderId,
            },
        );
        console.log(`Notified recipient ${recipientId} of new message`);
      } catch (error) {
        console.log("Error in onNewPeerMessage:", error);
      }
    });

/**
 * HTTP endpoint to send notification to a specific user
 * Can be called from the app for custom notifications
 */
exports.sendNotification = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError(
        "unauthenticated",
        "User must be authenticated",
    );
  }

  // Sending arbitrary push notifications is an administrative operation.
  const caller = await db.collection("users").doc(context.auth.uid).get();
  if (!caller.exists || caller.data().role !== "admin") {
    throw new functions.https.HttpsError(
        "permission-denied",
        "Only administrators can send notifications",
    );
  }

  const {token, title, body, topic, data: payload} = data;

  // Validate input
  if (!title || !body) {
    throw new functions.https.HttpsError(
        "invalid-argument",
        "Title and body are required",
    );
  }

  try {
    if (token) {
      // Send to specific token
      await sendNotificationToUser(token, title, body, payload);
      return {success: true, message: "Notification sent to user"};
    } else if (topic) {
      // Send to topic
      await sendNotificationToTopic(topic, title, body, payload);
      return {success: true, message: `Notification sent to topic: ${topic}`};
    } else {
      throw new functions.https.HttpsError(
          "invalid-argument",
          "Either token or topic must be provided",
      );
    }
  } catch (error) {
    console.log("Error in sendNotification:", error);
    throw new functions.https.HttpsError(
        "internal",
        "Error sending notification",
    );
  }
});

/**
 * HTTP endpoint to subscribe user to a topic
 */
exports.subscribeToTopic = functions.https.onCall(async (data, context) => {
  // Verify user is authenticated
  if (!context.auth) {
    throw new functions.https.HttpsError(
        "unauthenticated",
        "User must be authenticated",
    );
  }

  const {token, topic} = data;

  if (!token || !topic) {
    throw new functions.https.HttpsError(
        "invalid-argument",
        "Token and topic are required",
    );
  }

  try {
    await admin.messaging().subscribeToTopic(token, topic);
    return {success: true, message: `Subscribed to ${topic}`};
  } catch (error) {
    console.log("Error subscribing to topic:", error);
    throw new functions.https.HttpsError(
        "internal",
        "Error subscribing to topic",
    );
  }
});

/**
 * HTTP endpoint to unsubscribe user from a topic
 */
exports.unsubscribeFromTopic = functions.https.onCall(async (data, context) => {
  // Verify user is authenticated
  if (!context.auth) {
    throw new functions.https.HttpsError(
        "unauthenticated",
        "User must be authenticated",
    );
  }

  const {token, topic} = data;

  if (!token || !topic) {
    throw new functions.https.HttpsError(
        "invalid-argument",
        "Token and topic are required",
    );
  }

  try {
    await admin.messaging().unsubscribeFromTopic(token, topic);
    return {success: true, message: `Unsubscribed from ${topic}`};
  } catch (error) {
    console.log("Error unsubscribing from topic:", error);
    throw new functions.https.HttpsError(
        "internal",
        "Error unsubscribing from topic",
    );
  }
});

/**
 * Scheduled function to clean up old notifications (runs daily)
 */
exports.cleanupOldNotifications = functions.pubsub
    .schedule("every 24 hours")
    .onRun(async (context) => {
      try {
        const thirtyDaysAgo = new Date();
        thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

        const snapshot = await db
            .collection("notifications")
            .where("createdAt", "<", thirtyDaysAgo.toISOString())
            .get();

        const batch = db.batch();
        snapshot.docs.forEach((doc) => {
          batch.delete(doc.ref);
        });

        await batch.commit();
        console.log(`Deleted ${snapshot.size} old notifications`);
      } catch (error) {
        console.log("Error cleaning up notifications:", error);
      }
    });


// ==================== OPENAI PROXY ====================
// The API key is stored in Google Secret Manager and is never shipped to Flutter.
const {onRequest} = require("firebase-functions/v2/https");
const {defineSecret} = require("firebase-functions/params");
const openaiApiKey = defineSecret("OPENAI_API_KEY");

exports.generateAiResponse = onRequest(
    {secrets: [openaiApiKey], cors: true, timeoutSeconds: 60},
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "Method not allowed"});
      }

      const authorization = req.get("Authorization") || "";
      const match = authorization.match(/^Bearer (.+)$/i);
      if (!match) {
        return res.status(401).json({error: "Authentication required"});
      }

      try {
        await admin.auth().verifyIdToken(match[1]);
      } catch (_) {
        return res.status(401).json({error: "Invalid authentication"});
      }

      const prompt = req.body && req.body.prompt;
      if (typeof prompt !== "string" || prompt.trim().length === 0 ||
          prompt.length > 12000) {
        return res.status(400).json({error: "Invalid prompt"});
      }

      try {
        const response = await fetch("https://api.openai.com/v1/responses", {
          method: "POST",
          headers: {
            "Authorization": "Bearer " + openaiApiKey.value(),
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            model: "gpt-4o-mini",
            input: prompt.trim(),
          }),
        });

        const result = await response.json();
        if (!response.ok) {
          console.error("OpenAI request failed:", response.status);
          return res.status(response.status === 429 ? 429 : 502)
              .json({error: response.status === 429 ?
                "AI quota or rate limit reached" : "AI provider unavailable"});
        }

        const answer = result.output_text ||
          (result.output || []).flatMap((item) => item.content || [])
              .filter((item) => item.type === "output_text")
              .map((item) => item.text).join("");

        if (!answer) {
          return res.status(502).json({error: "Empty AI response"});
        }
        return res.status(200).json({response: answer});
      } catch (error) {
        console.error("OpenAI proxy error:", error.message);
        return res.status(502).json({error: "AI provider unavailable"});
      }
    },
);
