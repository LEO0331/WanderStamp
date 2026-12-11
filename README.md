# 📮 WanderStamp
[![Deploy to GitHub Pages](https://github.com/leo0331/WanderStamp/actions/workflows/deploy.yml/badge.svg)](https://github.com/leo0331/WanderStamp/actions/workflows/deploy.yml)

> **"A handwritten postcard to bridge hearts—whether we are friends, acquaintances, or yet to meet."**

WanderStamp is a warm Flutter Web application designed to connect travelers with people across the globe. The goal is simple: send postcard to anyone who needs a little bit of warmth, encouragement, or a travel story from afar. Spreading kindness and stories, one stamp at a time. 🌍✨

## 🌐 Live Demo
[Check out the App here!](https://leo0331.github.io/WanderStamp/)

GitHub Pages builds with `--base-href "/WanderStamp/"`. The Dart package is
`wander_stamp`, and installed app labels use **WanderStamp**. Firebase project
IDs, native application/bundle IDs, and desktop executable names retain their
original values so the rename preserves existing app and service identities.

## 🌟 Why I Built This?

In a world of instant messaging, the physical touch of a handwritten postcard is becoming rare:
*   **Meaningful Connections**: Sometimes a handwritten note speaks louder than a text, helping us stay connected or spark kindness with a stranger.
*   **Anonymity is Comfort**: Sometimes it's easier to share deep thoughts or encouragement with a stranger than with someone familiar.
*   **Spreading Warmth**: A simple "You're doing great" from a different city can change someone's day.

## ✨ Features

*   **✉️ Request a Postcard**: Anyone can pick a customized topic (Inspiration, Comfort, Heartbreak Healing, etc.) and submit their mailing address safely.
*   **🛡️ Trust-first Onboarding**: Before sharing an address, users now see how it works, privacy promises, supported regions, and expected delivery window.
*   **🎁 Gift Mode & Campaigns**: Request postcards for yourself or as a gift, and choose themed travel campaigns.
*   **🎈 Surprise Success UI**: An animated feedback dialog providing a **four-character Warmth ID (W-XXXX)** for public tracking.
*   **📍 Public Tracker**: A real-time dashboard showing the journey of each postcard (pending ➔ sent ➔ received). 
*   **🧭 Journey Timeline**: Public cards now show stage progress, queue position, ETA, and traveler notes.
*   **📊 Topic Insights**: A live top-topic insights card showing which message topics are most requested.
*   **🧱 Wall of Warmth**: Recipients can opt-in to share short feedback publicly after confirming arrival.
*   **🔒 Secure Admin Dashboard**: A hidden entrance (activated by a secret gesture) for the traveler to manage requests and use **GPS-stamping** to mark postcards as sent.
*   **❤️ Warmth Receipt**: Recipients confirm arrival with a one-time receipt link from the sender and can opt in to sharing feedback.

## 🛠️ Tech Stack

*   **Frontend**: [Flutter Web](https://flutter.dev) (Material 3)
*   **Backend**: [Firebase Firestore](https://firebase.google.com) (Real-time Database)
*   **Authentication**: [Firebase Auth](https://firebase.google.com) (Admin-only)
*   **State Management**: [Provider](https://pub.dev)
*   **Deployment**: [GitHub Actions](https://github.com) & GitHub Pages

## 🏗️ Architecture

```mermaid
flowchart TB
    Visitor[Visitor / recipient] --> WebApp
    Admin[Authenticated admin] --> WebApp

    subgraph Delivery[Deployment]
        CI[GitHub Actions] --> Pages[GitHub Pages]
    end
    Pages --> WebApp[Flutter Web application]

    subgraph Client[Flutter client]
        Bootstrap[main.dart\nFirebase bootstrap + Provider] --> Router[MaterialApp routes / navigation]
        Router --> PublicViews[Public views\nrequest · tracking · receipt]
        Router --> AdminViews[Admin login and dashboard]
        PublicViews --> Components[Widgets\ntracker, map, insights, wall]
        AdminViews --> Components
        AdminViews --> AuthState[AuthProvider\nadmin session state]
        PublicViews --> DataAccess[FirebaseService\napplication data boundary]
        AdminViews --> DataAccess
        AuthState --> AuthSDK[Firebase Auth SDK]
        DataAccess --> AuthSDK
        DataAccess --> FirestoreSDK[Cloud Firestore SDK]
        DataAccess --> CallableSDK[Cloud Functions SDK]
        Components --> Maps[OpenStreetMap tiles]
    end

    subgraph Firebase[Firebase project]
        AuthSDK --> Auth[Firebase Authentication]
        FirestoreSDK --> Postcards[(Private postcards)]
        FirestoreSDK --> Tracking[(Public tracking)]
        CallableSDK --> Functions[Cloud Functions]
        Functions --> Postcards
        Functions --> Tracking
        Rules[Firestore security rules] -. enforce reads .-> Postcards
        Rules -. enforce reads .-> Tracking
    end

    Postcards --> Restricted[Private fields\nrecipient name and address\nadmin access only]
    Postcards --> Public[Public status data\nstage, journey, topic, opt-in feedback]
```

The client initializes Firebase before rendering and uses `AuthProvider` for the admin session. Public tracking reads an allowlisted projection in `postcardTracking`. Recipient details and receipt credentials are in `postcards`, readable only by administrators under the included Firestore rules. Callable Functions validate writes and update both collections together. Public and private Dart models and service surfaces are separate; lifecycle changes are validated transactionally. See [domain contracts](docs/domain-contracts.md). Follow the [Firebase rollout runbook](docs/security-rollout.md) before merging this data-model change into `main`.

## 🛡️ Security & Privacy

*   **Address Protection**: Shipping addresses are **strictly hidden** from the public. Only the authenticated admin can access them.
*   **Firestore Rules**: Read access is enforced via server-side rules. The backend checks the Firebase `admin` claim for management operations.
*   **Public Map**: Published coordinates are rounded to a 0.25° grid.
*   **Minimal Data**: Only a nickname and address are required to participate.

## 📺 Demonstration

### 1. User Interface
![Demo1](assets/screenshots/demo5.png)
![Demo2](assets/screenshots/demo6.png)
![Demo6](assets/screenshots/demo9.png)

### 2. Admin Dashboard
![Demo3](assets/screenshots/demo7.png)
![Demo4](assets/screenshots/demo4.png)
![Demo7](assets/screenshots/demo10.png)

### 3. Received Page
![Demo5](assets/screenshots/demo8.png)

### 4. Test Coverage
![Demo12](assets/screenshots/demo12.png)

## 🌍 How to Participate
1.  **Request**: Visit the [Live Demo](https://leo0331.github.io/WanderStamp/) and fill out the form.
2.  **Confirm**: Once received, open the private link from the sender and select **Confirm Arrival**. You can also paste the receipt code into the [Arrival Page](https://leo0331.github.io/WanderStamp/#/received).

## 📱 Install as a Mobile App (PWA)

WanderStamp is a **Progressive Web App (PWA)**. You can install it on your phone without downloading from the App Store or Google Play.

### For Android (Chrome)
1. Open the [Live Demo](https://leo0331.github.io/WanderStamp/) in Chrome.
2. Tap the **three dots (⋮)** in the top-right corner.
3. Select **"Install app"** or **"Add to Home screen"**.
4. The **WanderStamp** icon will appear on your home screen!

### For iOS (Safari)
1. Open the [Live Demo](https://leo0331.github.io/WanderStamp/) in Safari.
2. Tap the **Share** button (square with an up arrow) at the bottom.
3. Scroll down and tap **"Add to Home Screen"**.
4. Tap **Add** in the top-right corner.

## ✨ Mobile Experience
*   **Haptic Feedback**: Enjoy tactile vibrations when submitting requests or confirming arrivals.
*   **Standalone Mode**: Once installed, the browser address bar is hidden for a true app-like experience.
*   **Offline Ready**: Core features remain accessible even with a spotty travel connection.
