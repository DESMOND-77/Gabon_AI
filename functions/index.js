const functions = require("firebase-functions");
var admin = require("firebase-admin");

var serviceAccount = require("./agentai-be16f-firebase-adminsdk-fbsvc-59d4ad657c.json");

// Initialize Firebase Admin
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

// admin.initializeApp();

// Firestore reference
const db = admin.firestore();

// ==================== NOTIFICATION FUNCTIONS ====================

/**
 * Send notification to a specific user by their FCM token
 */
async function sendNotificationToUser(tokens, title, body, data) {
  if (!tokens || tokens.length === 0) {
    console.log("No FCM tokens provided");
    return;
  }

  const message = {
    notification: {
      title: title,
      body: body,
    },
    data: data || {},
    tokens: Array.isArray(tokens) ? tokens : [tokens],
  };

  try {
    const response = await admin.messaging().sendEachForMulticast(message);
    console.log(`Successfully sent ${response.successCount} messages`);
    if (response.failureCount > 0) {
      console.log(`Failed to send ${response.failureCount} messages`);
      response.responses.forEach((resp, idx) => {
        if (!resp.success) {
          console.log(`Error at index ${idx}: ${resp.error}`);
        }
      });
    }
    return response;
  } catch (error) {
    console.log("Error sending notification:", error);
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
          }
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
      const creatorSnapshot = await db
        .collection("users")
        .where("id", "==", newData.creatorId)
        .limit(1)
        .get();

      let creatorToken = null;
      creatorSnapshot.forEach((doc) => {
        creatorToken = doc.data().fcmToken;
      });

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
            }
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
          }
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
            }
          );
        }
      }
    } catch (error) {
      console.log("Error sending status notification:", error);
    }
  });

/**
 * HTTP endpoint to send notification to a specific user
 * Can be called from the app for custom notifications
 */
exports.sendNotification = functions.https.onCall(async (data, context) => {
  // Verify user is authenticated
  if (!context.auth) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "User must be authenticated"
    );
  }

  const { token, title, body, topic, data: payload } = data;

  // Validate input
  if (!title || !body) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "Title and body are required"
    );
  }

  try {
    if (token) {
      // Send to specific token
      await sendNotificationToUser(token, title, body, payload);
      return { success: true, message: "Notification sent to user" };
    } else if (topic) {
      // Send to topic
      await sendNotificationToTopic(topic, title, body, payload);
      return { success: true, message: `Notification sent to topic: ${topic}` };
    } else {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Either token or topic must be provided"
      );
    }
  } catch (error) {
    console.log("Error in sendNotification:", error);
    throw new functions.https.HttpsError(
      "internal",
      "Error sending notification"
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
      "User must be authenticated"
    );
  }

  const { token, topic } = data;

  if (!token || !topic) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "Token and topic are required"
    );
  }

  try {
    await admin.messaging().subscribeToTopic(token, topic);
    return { success: true, message: `Subscribed to ${topic}` };
  } catch (error) {
    console.log("Error subscribing to topic:", error);
    throw new functions.https.HttpsError(
      "internal",
      "Error subscribing to topic"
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
      "User must be authenticated"
    );
  }

  const { token, topic } = data;

  if (!token || !topic) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "Token and topic are required"
    );
  }

  try {
    await admin.messaging().unsubscribeFromTopic(token, topic);
    return { success: true, message: `Unsubscribed from ${topic}` };
  } catch (error) {
    console.log("Error unsubscribing from topic:", error);
    throw new functions.https.HttpsError(
      "internal",
      "Error unsubscribing from topic"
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
