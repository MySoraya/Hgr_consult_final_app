const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

// Initialisation de Firebase Admin SDK
admin.initializeApp();

// Fonction Cloud pour envoyer une notification lorsqu'un message est ajouté
exports.sendMessageNotification = onDocumentCreated("messages/{messageId}", async (event) => {
  const newMessage = event.data?.data();

  if (!newMessage) {
    console.log("Aucun message trouvé.");
    return null;
  }

  const {receiverId, content} = newMessage;

  // Récupérer les détails du destinataire
  const userDoc = await admin.firestore().collection("users").doc(receiverId).get();
  if (!userDoc.exists) {
    console.log("Utilisateur non trouvé.");
    return null;
  }

  const fcmToken = userDoc.data().fcmToken;
  if (!fcmToken) {
    console.log("Aucun token FCM trouvé pour cet utilisateur.");
    return null;
  }

  // Créer le payload de la notification
  const payload = {
    notification: {
      title: "Nouveau message reçu",
      body: content,
      clickAction: "FLUTTER_NOTIFICATION_CLICK",
    },
    token: fcmToken,
  };

  try {
    await admin.messaging().send(payload);
    console.log("Notification envoyée avec succès !");
  } catch (error) {
    console.error("Erreur lors de l'envoi de la notification :", error);
  }

  return null;
});
