const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

// This watches the "announcements" collection 24/7
exports.notifyNewAnnouncement = functions.firestore
    .document("announcements/{docId}")
    .onCreate(async (snap, context) => {
        
        // Get the data the Admin just typed into the app
        const announcementData = snap.data();

        // Format the Push Notification
        const payload = {
            notification: {
                title: "New University Announcement 📢",
                body: announcementData.title || "Check the app for a new update!",
            },
            topic: "announcements" // Sends to everyone who subscribed in Flutter!
        };

        // Blast it out to the phones
        return admin.messaging().send(payload)
            .then((response) => {
                console.log("Successfully sent notification:", response);
            })
            .catch((error) => {
                console.log("Error sending notification:", error);
            });
    });