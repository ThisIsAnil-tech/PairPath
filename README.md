# <p align="center"><img src="https://img.icons8.com/color/96/share-location--v1.png" width="80"/><br>PairPath</p>
<p align="center"><b>Mutual Live Location Sharing App</b></p>
<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.19.0-02569B?logo=flutter&logoColor=white" />
  <img src="https://img.shields.io/badge/Dart-3.3.0-0175C2?logo=dart&logoColor=white" />
  <img src="https://img.shields.io/badge/FastAPI-0.110.0-009688?logo=fastapi&logoColor=white" />
  <img src="https://img.shields.io/badge/Python-3.11+-3776AB?logo=python&logoColor=white" />
  <img src="https://img.shields.io/badge/WebSockets-Real--Time-6366F1" />
  <img src="https://img.shields.io/badge/SQLite-Zero--Config-003B57?logo=sqlite&logoColor=white" />
</p>

---

## 📖 Overview

**PairPath** is a privacy-focused, mutual live location sharing application designed for safety, trust, and transparency. Unlike traditional tracking apps that enable one-way surveillance, PairPath operates on a **strictly two-way, explicit-consent sharing model**. Both participants can see each other's live coordinates in real-time, ensuring mutual transparency and balance.

### 🌟 Core Philosophy
*   **Equal Visibility:** Zero asymmetric tracking. Both users are visible on the map together.
*   **Temporary Sessions:** Sharing is temporary, bound by session timers that automatically expire to prevent continuous tracking.
*   **Instant Revocation:** Tap a single button to immediately shut down bidirectional streams.
*   **User-Controlled Privacy:** Toggle **Approximate Location Mode** to fuzzy-shift coordinates by 500 meters, drawing glowing privacy boundaries.

---

## 🎨 Elite Design Aesthetics
PairPath is styled in an **ultra-premium, light luxury ivory cream aesthetic** tailored for high-end lifestyle products:
*   **Base Palette:** Soft warm alabaster (`#FAF9F6`) and elegant cream (`#F5F2EB`) backgrounds.
*   **Containers:** Frosted-glass pearl-white paneling, thin champagne-gold outlines (`#EADBC8`), and soft floating drop shadows.
*   **Accents:** Elite champagne-gold (`#C5A880`) primary buttons and soft sage green (`#8FA79B`) metrics badges.
*   **Map Canvas:** Powered by **CartoDB Voyager**—a gorgeous light-grey, warm map style that integrates seamlessly with ivory screens.

---

## ⚙️ System Architecture

PairPath is built as a cleanly decoupled two-tier architecture:

```text
       Flutter Mobile App (Frontend)           FastAPI Server (Backend)
     +-------------------------------+       +-------------------------+
     |   Leaflet Voyager Light Map   |       |      REST Router        |
     |              ^                |       |  (Auth, Sessions, Users)|
     |              | (State Notifier)       |            ^            |
     |        ApiService (Provider)  |       |            | (SQLAlchemy|
     |              ^                |       |            v            |
     |              +-- (REST/WS) ---+------>|     SQLite Database     |
     |                               |       |     (pairpath.db)       |
     |   Simulation GPS route loop   |       |                         |
     +-------------------------------+       +-------------------------+
```

### 1. Python Backend (`/backend`)
*   **REST API Layer:** Fast REST endpoints managing mock phone OTP login, active invitation dispatches, and responsive status profiles.
*   **Real-Time Signaling Broker:** Full-duplex WebSockets route location coordinate frames, speed, battery metrics, and emergency alarms between partner terminals.
*   **Zero-Setup Storage:** SQLite database pre-seeded with test users (Alice and Bob) on first startup.

### 2. Flutter Mobile Client (`/frontend`)
*   **State Service (`ApiService`):** Handles bidirectional socket channels, HTTP networking, and polling.
*   **Built-in Route Simulator:** Features a simulated GPS driver that moves virtual markers along pre-programmed paths, drains battery levels, and changes speeds/statuses (Driving, Walking, Idle) live.
*   **Safety Overlays:** Dedicated alarm overlay triggered immediately on incoming emergency SOS signals.

---

## 💾 Database Schema

### Users
```json
{
  "uid": "alice_uid",
  "name": "Alice Henderson",
  "phone": "+1111111111",
  "battery": "94",
  "profilePic": "https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150"
}
```

### Sharing Sessions
```json
{
  "sessionId": "session_84a8c523c602",
  "senderId": "alice_uid",
  "receiverId": "bob_uid",
  "startTime": "2026-05-29T14:19:35Z",
  "endTime": "2026-05-29T15:19:35Z",
  "active": true
}
```

### Live Location
```json
{
  "uid": "alice_uid",
  "latitude": 37.7749,
  "longitude": -122.4194,
  "speed": 12.5,
  "status": "Driving"
}
```

---

## 🚀 How to Run the Project

### 1. Launch Python FastAPI Backend
Open a terminal window and run:
```bash
cd backend
pip install -r requirements.txt
python -m uvicorn main:app --port 8000 --reload
```
*   **Swagger Interactive UI:** Open `http://localhost:8000/docs` in your browser to view all available endpoints.

### 2. Launch Flutter Client App
Open a separate terminal window and run:
```bash
cd frontend
flutter pub get
flutter run -d chrome
```
*   *Note: You can run two browser tabs side-by-side to test the mutual communication.*

### 3. Verification & Live Testing Flow
*   **Tab 1 Login:** Sign in with `+1111111111` (Alice). Use OTP code `123456`.
*   **Tab 2 Login:** Sign in with `+2222222222` (Bob). Use OTP code `123456`.
*   **Invite:** On Alice's screen, select Bob from the roster list, tap **Share**, choose a timer, and send.
*   **Track:** Bob accepts the invite banner. Both screens instantly enter the Light Voyager Map.
*   **Simulate:** Click **Start Route** at the bottom simulation dashboard to stream live telemetry!

---

## 🔬 E2E Automated Verification Test

The application has been verified via an automated E2E integration test suite ([test_e2e.py](file:///C:/Users/ThisIsAnil/.gemini/antigravity-ide/brain/814d7c86-ac33-4fe7-a685-7a2b9a98d2d9/scratch/test_e2e.py)) resulting in **100% success assertions**:

```text
--- Starting PairPath E2E Integration Test ---

[Step 1] Logging in Alice...
Alice Logged In: Name='Alice Henderson', UID='alice_uid'

[Step 2] Logging in Bob...
Bob Logged In: Name='Bob Vance', UID='bob_uid'

[Step 3] Alice requesting session with Bob...
Session Requested: SessionID='session_84a8c523c602' (Sender: alice_uid, Receiver: bob_uid)

[Step 4] Bob responding 'Accept' to session...
Session Accepted and Active!

[Step 5] Connecting Alice and Bob to WebSocket signaling channels...
Sockets connected successfully!

[Step 6] Alice streaming location telemetry packet...
Alice telemetry sent.
Bob received packet: {'type': 'location_update', 'uid': 'alice_uid', 'latitude': 37.7749, 'longitude': -122.4194, 'speed': 12.5, 'status': 'Driving', 'battery': '85', 'approximateMode': False}
E2E Location Broadcast Assertion: SUCCESS!

[Step 7] Alice triggering SOS Emergency Alert...
Alice SOS sent.
Bob received SOS message: {'type': 'sos_alert', 'uid': 'alice_uid', 'active': True}
E2E SOS Broadcast Assertion: SUCCESS!

[Step 8] Bob revoking tracking session...
Bob revoke message sent.
Alice received message: {'type': 'revoke', 'uid': 'bob_uid'}
E2E Revocation Broadcast Assertion: SUCCESS!

--- E2E Integration Verification Test Completed: 100% SUCCESS ---
```
