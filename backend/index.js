const express = require("express");
const {
  initializeApp,
  cert,
} = require("firebase-admin/app");
const {
  getFirestore,
  FieldValue,
} = require("firebase-admin/firestore");
const {
  getMessaging,
} = require("firebase-admin/messaging");
const app = express();
app.use(express.json());
const serviceAccount = require("./serviceAccountKey.json");
initializeApp({
  credential: cert(serviceAccount),
});
const db = getFirestore();
const messaging = getMessaging();
const PORT = 3000;
app.get("/", (req, res) => {
  res.send("University Consultation Backend is running");
});
app.get("/test-notification", async (req, res) => {
  try {
    const token = req.query.token;
    if (!token) {
      return res.status(400).send("FCM token is required");
    }
    await messaging.send({
      token: token,
      notification: {
        title: "Test Notification",
        body: "FCM is working!",
      },
      data: {
        type: "test",
      },
    });
    res.send("Notification sent successfully");
  } catch (error) {
    console.error(
      "Test notification error:",
      error.message
    );
    res.status(500).send(error.message);
  }
});
async function getStudentFcmToken(studentId) {
  try {
    if (!studentId) {
      return null;
    }

    const studentDoc = await db
      .collection("users")
      .doc(studentId)
      .get();

    if (!studentDoc.exists) {
      console.log(
        "Student user not found:",
        studentId
      );
      return null;
    }
    const data = studentDoc.data();
    return data.fcmToken || null;
  } catch (error) {
    console.error(
      "getStudentFcmToken error:",
      error.message
    );

    return null;
  }
}
async function getTeacherFcmToken(teacherId) {
  try {
    if (!teacherId) {
      return null;
    }
    const directUserDoc = await db
      .collection("users")
      .doc(teacherId)
      .get();

    if (
      directUserDoc.exists &&
      directUserDoc.data().fcmToken
    ) {
      return directUserDoc.data().fcmToken;
    }
    const teacherDoc = await db
      .collection("teachers")
      .doc(teacherId)
      .get();
    if (!teacherDoc.exists) {
      console.log(
        "Teacher profile not found:",
        teacherId
      );
      return null;
    }
    const teacherData =
      teacherDoc.data();
    const teacherEmail =
      teacherData.email;
    if (!teacherEmail) {
      console.log(
        "Teacher email missing:",
        teacherId
      );
      return null;
    }
    const userSnapshot = await db
      .collection("users")
      .where(
        "email",
        "==",
        teacherEmail
      )
      .limit(1)
      .get();
    if (userSnapshot.empty) {
      console.log(
        "Teacher user not found:",
        teacherEmail
      );
      return null;
    }
    return (
      userSnapshot.docs[0]
        .data()
        .fcmToken || null
    );
  } catch (error) {
    console.error(
      "getTeacherFcmToken error:",
      error.message
    );
    return null;
  }
}
async function getUserFcmToken(userId) {
  try {
    if (!userId) return null;
    const directUser = await db.collection("users").doc(userId).get();
    if (directUser.exists && directUser.data().fcmToken) {
      return directUser.data().fcmToken;
    }
    const teacherToken = await getTeacherFcmToken(userId);
    if (teacherToken) return teacherToken;
    return await getStudentFcmToken(userId);
  } catch (error) {
    console.error("getUserFcmToken error:", error.message);
    return null;
  }
}
async function sendFcmNotification(
  token,
  title,
  body,
  data
) {
  if (!token) {
    return false;
  }
  try {
    await messaging.send({
      token: token,
      notification: {
        title: title,
        body: body,
      },
      data: data,
    });
    return true;
  } catch (error) {
    console.error(
      "FCM send error:",
      error.message
    );
    return false;
  }
}
async function sendNewAppointmentNotification(
  appointmentId,
  appointment
) {
  try {
    const teacherId =
      appointment.teacherId;
    if (!teacherId) {
      console.log(
        "Teacher ID missing:",
        appointmentId
      );
      return;
    }
    const teacherToken =
      await getTeacherFcmToken(
        teacherId
      );
    if (!teacherToken) {
      console.log(
        "Teacher FCM token missing:",
        teacherId
      );
      return;
    }
    const studentName =
      appointment.studentName ||
      "A student";
    const date =
      appointment.date ||
      "";
    const time =
      appointment.time ||
      "";
    const sent =
      await sendFcmNotification(
        teacherToken,
        "New Appointment Request",
        `${studentName} requested an appointment on ${date} at ${time}.`,
        {
          type: "new_appointment",
          appointmentId: appointmentId,
        }
      );
    if (sent) {
      await db
        .collection("appointments")
        .doc(appointmentId)
        .update({
          notificationStatus:
            "sent",
          notificationSentAt:
            FieldValue.serverTimestamp(),
        });
      console.log(
        "New appointment notification sent:",
        appointmentId
      );
    }
  } catch (error) {
    console.error(
      "New appointment notification error:",
      error.message
    );
  }
}
async function sendAppointmentStatusNotification(
  appointmentId,
  appointment
) {
  try {
    const studentId =
      appointment.studentId;
    const status =
      appointment.status;
    if (!studentId) {
      console.log(
        "Student ID missing:",
        appointmentId
      );
      return;
    }
    if (
      status !== "Accepted" &&
      status !== "Rejected"
    ) {
      return;
    }
    const studentToken =
      await getStudentFcmToken(
        studentId
      );
    if (!studentToken) {
      console.log(
        "Student FCM token missing:",
        studentId
      );
      return;
    }
    let title;
    let body;
    if (
      status === "Accepted"
    ) {
      title =
        "Appointment Accepted";
      body =
        `Your appointment with ${appointment.teacherName || "your teacher"} has been accepted.`;
    } else {
      title =
        "Appointment Rejected";
      body =
        `Your appointment with ${appointment.teacherName || "your teacher"} has been rejected.`;
    }
    const sent =
      await sendFcmNotification(
        studentToken,
        title,
        body,
        {
          type: "appointment_status",
          appointmentId: appointmentId,
          status: status,
        }
      );
    if (sent) {
      await db
        .collection("appointments")
        .doc(appointmentId)
        .update({
          statusNotificationStatus:
            "sent",
          statusNotificationSentAt:
            FieldValue.serverTimestamp(),
        });
      console.log(
        "Status notification sent:",
        status,
        appointmentId
      );
    }
  } catch (error) {
    console.error(
      "Status notification error:",
      error.message
    );
  }
}
function parseAppointmentDateTime(
  dateString,
  timeString
) {
  if (
    !dateString ||
    !timeString
  ) {
    return null;
  }
  let day;
  let month;
  let year;
  if (
    dateString.includes("/")
  ) {
    const parts =
      dateString.split("/");
    if (
      parts.length !== 3
    ) {
      return null;
    }
    day =
      parseInt(parts[0]);
    month =
      parseInt(parts[1]);
    year =
      parseInt(parts[2]);
  }
  else if (
    dateString.includes("-")
  ) {
    const parts =
      dateString.split("-");
    if (
      parts.length !== 3
    ) {
      return null;
    }
    if (
      parts[0].length === 4
    ) {
      year =
        parseInt(parts[0]);
      month =
        parseInt(parts[1]);
      day =
        parseInt(parts[2]);
    }
    else {
      day =
        parseInt(parts[0]);
      month =
        parseInt(parts[1]);
      year =
        parseInt(parts[2]);
    }
  }
  else {
    return null;
  }
  if (
    !day ||
    !month ||
    !year
  ) {
    return null;
  }
  const timeParts =
    timeString
      .trim()
      .match(
        /^(\d{1,2}):(\d{2})\s*(AM|PM)?$/i
      );
  if (!timeParts) {
    console.log(
      "Could not parse time:",
      timeString
    );
    return null;
  }
  let hours =
    parseInt(timeParts[1]);
  const minutes =
    parseInt(timeParts[2]);
  const ampm =
    timeParts[3]
      ? timeParts[3].toUpperCase()
      : null;
  if (ampm) {
    if (
      ampm === "PM" &&
      hours !== 12
    ) {
      hours += 12;
    }
    if (
      ampm === "AM" &&
      hours === 12
    ) {
      hours = 0;
    }
  }
  if (
    hours < 0 ||
    hours > 23 ||
    minutes < 0 ||
    minutes > 59
  ) {
    return null;
  }
  const dateTimeString =
    year.toString().padStart(4, "0") +
    "-" +
    month.toString().padStart(2, "0") +
    "-" +
    day.toString().padStart(2, "0") +
    "T" +
    hours.toString().padStart(2, "0") +
    ":" +
    minutes.toString().padStart(2, "0") +
    ":00+06:00";
  const dateTime =
    new Date(dateTimeString);
  if (
    isNaN(dateTime.getTime())
  ) {
    return null;
  }
  return dateTime;
}
const reminderTimers =
  new Map();
function scheduleAppointmentReminder(
  appointmentId,
  appointment
) {
  try {
    if (
      appointment.status !==
      "Accepted"
    ) {
      return;
    }
    const appointmentDateTime =
      parseAppointmentDateTime(
        appointment.date,
        appointment.time
      );
    if (!appointmentDateTime) {
      console.log(
        "Invalid appointment date/time:",
        appointmentId
      );
      return;
    }
    const reminderTime =
      new Date(
        appointmentDateTime.getTime() -
        60 * 60 * 1000
      );
    const now =
      new Date();
    if (
      appointmentDateTime.getTime() <=
      now.getTime()
    ) {
      console.log(
        "Appointment already passed:",
        appointmentId
      );
      return;
    }
    if (
      reminderTime.getTime() <=
      now.getTime()
    ) {
      console.log(
        "Reminder time already passed:",
        appointmentId
      );
      return;
    }
    if (
      reminderTimers.has(
        appointmentId
      )
    ) {

      clearTimeout(
        reminderTimers.get(
          appointmentId
        )
      );
    }
    const delay =
      reminderTime.getTime() -
      now.getTime();
    console.log(
      "======================================"
    );
    console.log(
      "Reminder scheduled:",
      appointmentId
    );
    console.log(
      "Appointment:",
      appointment.date,
      appointment.time
    );
    console.log(
      "Reminder time:",
      reminderTime.toString()
    );
    console.log(
      "======================================"
    );
    const timer =
      setTimeout(
        async () => {
          await sendAppointmentReminder(
            appointmentId,
            appointment
          );
          reminderTimers.delete(
            appointmentId
          );
        },
        delay
      );
    reminderTimers.set(
      appointmentId,
      timer
    );
  }
  catch (error) {
    console.error(
      "scheduleAppointmentReminder error:",
      error.message
    );
  }
}
async function sendAppointmentReminder(
  appointmentId,
  appointment
) {
  try {
    console.log(
      "Sending appointment reminder:",
      appointmentId
    );
    const studentToken =
      await getStudentFcmToken(
        appointment.studentId
      );
    if (studentToken) {
      await sendFcmNotification(
        studentToken,
        "Appointment Reminder",
        `Reminder: Your appointment with ${appointment.teacherName || "your teacher"} is in 1 hour at ${appointment.time}.`,
        {
          type: "appointment_reminder",
          appointmentId:
            appointmentId,
        }
      );
      console.log(
        "Reminder sent to student:",
        appointment.studentId
      );
    }
    else {
      console.log(
        "Student FCM token missing:",
        appointment.studentId
      );
    }
    const teacherToken =
      await getTeacherFcmToken(
        appointment.teacherId
      );
    if (teacherToken) {
      await sendFcmNotification(
        teacherToken,
        "Appointment Reminder",
        `Reminder: Appointment with ${appointment.studentName || "student"} is in 1 hour at ${appointment.time}.`,
        {
          type: "appointment_reminder",
          appointmentId:
            appointmentId,
        }
      );
      console.log(
        "Reminder sent to teacher:",
        appointment.teacherId
      );
    }
    else {
      console.log(
        "Teacher FCM token missing:",
        appointment.teacherId
      );
    }
    await db
      .collection("appointments")
      .doc(appointmentId)
      .update({
        reminderStatus:
          "sent",
        reminderSentAt:
          FieldValue.serverTimestamp(),
      });
    console.log(
      "Appointment reminder completed:",
      appointmentId
    );
  }
  catch (error) {
    console.error(
      "sendAppointmentReminder error:",
      appointmentId,
      error.message
    );
  }
}
async function processAppointmentChange(
  change
) {
  try {
    const doc =
      change.doc;
    const appointmentId =
      doc.id;
    const appointment =
      doc.data();
    if (!doc.exists) {
      if (
        reminderTimers.has(
          appointmentId
        )
      ) {
        clearTimeout(
          reminderTimers.get(
            appointmentId
          )
        );
        reminderTimers.delete(
          appointmentId
        );
      }
      return;
    }
    if (
      change.type === "added"
    ) {
      console.log(
        "New appointment detected:",
        appointmentId
      );
      if (
        appointment.status === "Pending" &&
        appointment.notificationStatus !== "sent"
      ) {
        await sendNewAppointmentNotification(
          appointmentId,
          appointment
        );
      }
      if (
        appointment.status === "Accepted"
      ) {
        scheduleAppointmentReminder(
          appointmentId,
          appointment
        );
      }
      return;
    }
    if (
      change.type === "modified"
    ) {
      console.log(
        "Appointment updated:",
        appointmentId
      );
      if (
        (
          appointment.status === "Accepted" ||
          appointment.status === "Rejected"
        ) &&
        appointment.statusNotificationStatus !== "sent"
      ) {
        await sendAppointmentStatusNotification(
          appointmentId,
          appointment
        );
      }
      if (
        appointment.status === "Accepted"
      ) {
        scheduleAppointmentReminder(
          appointmentId,
          appointment
        );
      }
      if (
        appointment.status === "Rejected"
      ) {
        if (
          reminderTimers.has(
            appointmentId
          )
        ) {
          clearTimeout(
            reminderTimers.get(
              appointmentId
            )
          );
          reminderTimers.delete(
            appointmentId
          );
          console.log(
            "Reminder cancelled:",
            appointmentId
          );
        }
      }
    }

  }
  catch (error) {
    console.error(
      "processAppointmentChange error:",
      error.message
    );
  }
}
function startAppointmentListener() {
  console.log(
    "Starting Firestore appointment listener..."
  );
  db.collection("appointments")
    .onSnapshot(
      async (snapshot) => {
        if (!listenerReady) {
          listenerReady = true;
          console.log(
            `Initial appointment data loaded: ${snapshot.size} documents`
          );
          console.log(
            "Existing appointments will not trigger notifications."
          );
          return;
        }
        const changes =
          snapshot.docChanges();
        if (
          changes.length === 0
        ) {
          return;
        }
        console.log(
          "Appointment changes received:",
          changes.length
        );
        for (
          const change
          of changes
        ) {
          await processAppointmentChange(
            change
          );
        }
      },
      (error) => {
        console.error(
          "Firestore listener error:",
          error.message
        );
        setTimeout(
          startAppointmentListener,
          10000
        );
      }
    );
}
async function sendChatMessageNotification(chatId, chatData, chatRef) {
  try {
    let receiverId = chatData.receiverId;
    if (!receiverId && Array.isArray(chatData.participants)) {
      receiverId = chatData.participants.find((p) => p !== chatData.lastSenderId);
    }
    if (!receiverId) {
      console.log("ChatMessage missing receiverId for chat:", chatId);
      return;
    }

    const receiverToken = await getUserFcmToken(receiverId);
    if (!receiverToken) {
      console.log("Recipient FCM token not found for receiver:", receiverId);
      return;
    }

    const senderName = chatData.lastSenderName || "New Message";
    const text = chatData.lastMessage || "";
    const senderId = chatData.lastSenderId || "";

    const sent = await messaging.send({
      token: receiverToken,
      notification: {
        title: `Message from ${senderName}`,
        body: text,
      },
      data: {
        type: "chat_message",
        chatId: chatId,
        senderId: senderId,
        senderName: senderName,
        receiverId: receiverId,
        body: text,
      },
      android: {
        priority: "high",
        notification: {
          channelId: "chat_notifications",
          sound: "default",
          priority: "high",
          clickAction: "FLUTTER_NOTIFICATION_CLICK",
        },
      },
    });

    console.log(`Chat notification sent to ${receiverId}:`, sent);
    if (chatRef) {
      await chatRef.update({
        notificationStatus: "sent",
        notificationSentAt: FieldValue.serverTimestamp(),
      });
    }
  } catch (error) {
    console.error("sendChatMessageNotification error:", error.message);
  }
}

let chatListenerReady = false;
function startChatMessageListener() {
  console.log("Starting Firestore chat message listener on collection 'chats'...");
  db.collection("chats")
    .onSnapshot(
      async (snapshot) => {
        if (!chatListenerReady) {
          chatListenerReady = true;
          console.log(`Initial chats checked. Count: ${snapshot.size}`);
          return;
        }

        const changes = snapshot.docChanges();
        if (changes.length === 0) return;

        for (const change of changes) {
          if (change.type === "added" || change.type === "modified") {
            const doc = change.doc;
            const data = doc.data();
            if (data.notificationStatus === "pending") {
              console.log("Pending chat notification detected for chat:", doc.id);
              await sendChatMessageNotification(doc.id, data, doc.ref);
            }
          }
        }
      },
      (error) => {
        console.error("Chat message listener error:", error.message);
        setTimeout(startChatMessageListener, 10000);
      }
    );
}

let listenerReady = false;
app.listen(
  PORT,
  () => {
    console.log(
      `Backend running on port ${PORT}`
    );
    console.log(
      "======================================"
    );
    console.log(
      "Notification system started"
    );
    console.log(
      "New request -> Teacher immediately"
    );
    console.log(
      "Accept -> Student immediately"
    );
    console.log(
      "Reject -> Student immediately"
    );
    console.log(
      "Reminder -> 1 hour before appointment"
    );
    console.log(
      "Chat messages -> Notification bar immediately"
    );
    console.log(
      "======================================"
    );
    startAppointmentListener();
    startChatMessageListener();
  }
);