const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();

exports.onMessageCreated = onDocumentCreated(
  "messages/{messageId}",
  async (event) => {
    const snapshot = event.data;

    if (!snapshot) {
      return;
    }

    const message = snapshot.data();

    const tokensSnapshot = await admin
      .firestore()
      .collection("fcm_tokens")
      .get();

    const tokens = tokensSnapshot.docs.map((doc) => doc.id);

    if (tokens.length === 0) {
      return;
    }

    const payload = {
      notification: {
        title: "New Message",
        body: message.encryptedContent
          ? "You received a new message"
          : "New message arrived",
      },
    };

    await admin.messaging().sendEachForMulticast({
      tokens: tokens,
      ...payload,
    });
  }
);