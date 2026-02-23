# Offline First Encrypted Chat

## Overview

Offline First Encrypted Chat is a Flutter-based messaging system designed with an offline-first architecture, deterministic conflict resolution, background synchronization, and end-to-end encryption.

The system guarantees that messages can be created and persisted locally without network connectivity, then safely synchronized once connectivity is restored. It demonstrates distributed systems thinking, data consistency strategies, and secure data handling in mobile applications.

---

## Key Features

- Offline-first local persistence using Drift (SQLite)
- Background synchronization using WorkManager
- Deterministic conflict resolution using a CRDT-inspired strategy
- End-to-end encryption (no plaintext stored in Firestore)
- Optimistic UI updates with message state indicators
- Duplicate prevention and eventual consistency guarantees

---

## System Architecture

The application follows a layered architecture:

UI (Flutter Widgets)  
→ Repository Layer  
→ Local Database (Drift)  
→ Sync Service  
↔ Cloud Firestore  
↔ Background Worker (WorkManager)

### Components

**UI Layer**
- Displays messages
- Shows optimistic states (pending, sent)
- Reacts to local database stream updates

**Repository Layer**
- Handles message insertion
- Performs CRDT-based merge logic
- Coordinates sync operations

**Local Database (Drift)**
- Stores encrypted messages
- Maintains message state (pending, sent)
- Guarantees persistence even if the app is terminated

**Sync Service**
- Pushes unsynced messages to Firestore
- Fetches remote messages
- Resolves conflicts deterministically

**Background Worker**
- Ensures sync continues even when the app is not in the foreground

---

## Synchronization Strategy

### Send Flow (Local → Cloud)

1. User sends a message
2. Message is encrypted
3. Message is stored locally with `status = pending`
4. UI updates immediately (optimistic rendering)
5. When connectivity is available:
   - Message is uploaded to Firestore
   - Status is updated to `sent`
   - Local database reflects the new state

This guarantees no message loss even if the device is offline.

---

## Conflict Resolution Strategy (CRDT-Based)

The system uses a deterministic Last-Write-Wins (LWW) strategy inspired by CRDT principles.

Each message contains:
- A logical clock
- A device identifier
- A unique message ID

When two versions of the same message conflict:

1. The message with the higher logical clock wins
2. If logical clocks are equal, the lexicographically higher device ID wins

This guarantees:
- Deterministic conflict resolution
- Eventual consistency across devices
- Convergence without manual reconciliation

---

## End-to-End Encryption

All message content is encrypted before:

- Being stored locally
- Being uploaded to Firestore

Firestore never stores plaintext message content.

Decryption occurs only when messages are read into the UI layer.

This ensures:
- Data confidentiality at rest
- Secure cloud storage
- Clean separation between encrypted storage and presentation logic

---

## Message Lifecycle

The UI reflects message lifecycle states:

- **Pending** (clock icon) — stored locally but not yet synced
- **Sent** (checkmark) — successfully synced with Firestore
- **Failed** (retry capable) — sync failure handling

Optimistic rendering ensures immediate feedback while maintaining data integrity.

---

## Screenshots

### Pending Message (Offline State)

Clock icon indicates message stored locally and awaiting synchronization.

![Pending Message](assets/screenshots/pending.png)

---

### Sent Message (Synced State)

Checkmark indicates successful synchronization with Firestore.

![Sent Message](assets/screenshots/sent.png)

---

## Testing & Edge Case Validation

The system was intentionally validated under multiple failure scenarios:

- Airplane mode persistence test
- App termination during pending message test
- Two-device conflict simulation using Android emulators
- Slow network simulation
- Duplicate message prevention under rapid input
- Background sync validation

All tests confirmed:
- No data loss
- No duplicate messages
- Deterministic convergence
- Stable background synchronization

---

## Technologies Used

- Flutter
- Drift (SQLite)
- Firebase Firestore
- WorkManager
- Connectivity Plus

---

## Design Goals

This project was built to demonstrate:

- Offline-first mobile architecture
- Deterministic distributed conflict resolution
- Background synchronization strategies
- Secure data handling with encryption
- Clean separation of layers using repository pattern

---

## Conclusion

Offline First Encrypted Chat is a distributed mobile system designed to handle real-world connectivity issues, synchronization complexity, and secure data management.

It focuses on resilience, consistency, and correctness under failure conditions rather than simple CRUD functionality.