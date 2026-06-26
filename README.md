# LearnHub - Mobile Learning Management System (LMS)

A premium, offline-first Mobile LMS application built using Flutter. This project was developed as a technical assessment for **Tensorik**.

## 🚀 Technical Stack & Architecture

This application is built with a strong focus on clean, scalable, and maintainable software engineering practices. It utilizes a **local-first (offline-first)** architectural paradigm.

### Tech Stack
- **Framework:** Flutter & Dart (v3.x)
- **State Management:** Riverpod (StateNotifier + Providers)
- **Local Database (Offline-first):** Isar Database (fast, type-safe, transactional local storage)
- **Security:** Flutter Secure Storage (AES encrypted credentials and session token storage) + SHA-256 for secure password hashing.
- **Styling:** Custom Vanilla CSS-in-Dart design system containing dynamic HSL brand colors, typography (Outfit & Inter), smooth linear gradients, custom shadows, and glassmorphic UI components.

---

## 🏛️ Clean Architecture Layers

The codebase is structured under the Clean Architecture paradigm, separating concerns into distinct layers:

```
lib/
├── core/                  # Shared utilities, constants, and themes
│   ├── constants/         # App constants (categories, storage keys)
│   ├── theme/             # Premium Light & Dark themes
│   └── utils/             # Secure storage helpers
│
├── domain/                # Enterprise Business Rules (Independent of UI/Frameworks)
│   ├── entities/          # Pure Dart models (User, Course, Lesson)
│   ├── repositories/      # Abstract repository definitions
│   └── usecases/          # Business logic handlers (Auth & Course operations)
│
├── data/                  # Framework & Driver Implementations (Data Layer)
│   ├── datasources/       # Isar Local database implementation
│   ├── models/            # Database-specific models & Isar schemas
│   └── repositories/      # Implementation of Domain repositories
│
└── presentation/          # UI / UX Components (Riverpod controllers & Widgets)
    ├── auth/              # Signup, login, splash screens & logic
    ├── dashboard/         # Feed of courses with search, filters, pull-to-refresh
    ├── course_details/    # Course information & progress
    ├── lesson/            # Lesson details, completion switches & video placeholders
    ├── profile/           # Profile settings, statistics, theme toggle
    └── providers.dart     # Riverpod Dependency Injection
```

---

## ✨ Features Implemented

### 1. Robust Authentication & Session Persistence
- **Signup & Login Forms:** Includes thorough validation (e.g., password length, email formats) and error handling.
- **Session Persistence:** Remembers the user using encrypted secure storage (`flutter_secure_storage`).
- **Security:** Hashes passwords using SHA-256 before inserting them locally into Isar database.

### 2. High-Fidelity Premium UI/UX (Lite & Dark Modes)
- **Aesthetic:** High-contrast dark mode as the default, featuring linear gradient buttons, interactive glassmorphic cards, custom category pill animations, and Outfit/Inter typography.
- **Responsive Layouts:** Adaptive layouts that automatically adjust scaling across different screen sizes.

### 3. Course Catalog, Search & Filtering
- **Interactive Feed:** Browse courses with details on instructors, duration, and lesson counts.
- **Category Filter & Search:** Real-time query matches on course title or instructor, combined with category pill filters.
- **Pull-To-Refresh:** Pull down on the dashboard to reload and sync the course list.

### 4. Interactive Progress Tracking
- **Course details page** displays a smooth collapsing `SliverAppBar` along with overall course progress bars.
- **Lesson Module:** Mark lessons completed/incomplete; overall course progress updates dynamically in the database and reflects in the UI.

### 5. Offline Support
- Fully functional without an active internet connection. On the first launch, the app prepopulates courses from a bundled `courses.json` asset into the local Isar database. Subsequent database access runs entirely offline.

---

## 🛠️ Getting Started

### Prerequisites
- Flutter SDK (v3.x or above) installed on your system.
- Android Studio or Xcode setup for emulation/testing.

### Installation

1. **Clone the Repository:**
   ```bash
   git clone <repository_url>
   cd LMS
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Generate Isar Database Schemas:**
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Run Unit Tests:**
   Ensure the core business logic behaves as expected:
   ```bash
   flutter test
   ```

5. **Run the App:**
   ```bash
   flutter run
   ```

6. **Build Release APK:**
   ```bash
   flutter build apk --release
   ```
   The output APK will be generated at: `build/app/outputs/flutter-apk/app-release.apk`.
