# FitAllIn 🇬🇧

> [Italian version 🇮🇹](README.md)

**Offline-first** mobile application for tracking **workouts, nutrition and body statistics**, implemented in two versions: **native Android (Kotlin)** and **cross-platform (Flutter / Dart)**.

---

## 📂 Repository Structure

- `kotlin/FitAllInProj/` — Native Android implementation in **Kotlin** (MVVM architecture, Room DB, Navigation Component, Unit & Instrumented Tests)
- `flutter/fl_fitallin/` — Cross-platform implementation in **Flutter / Dart** (Provider state management, pre-populated SQLite DB, interactive charts)
- `docs/project-report.pdf` — Full technical documentation (Italian): requirements analysis, UML diagrams, database design, and biometric formulas

---

## ⚙️ Key Features (v0.1.0)

- **Personal Area:** user profile management, biometric (weight, height, circumferences) and strength (1-RM) tracking, weight goals, and daily water target calculation.
- **Workout Center:** interactive monthly calendar, custom workout routine builder, searchable exercise handbook with muscle-group filters and GIFs, workout/rest timer, and step counter integration.
- **Nutrition Area:** daily food diary with calories and macronutrients, weekly meal plan with snacks and notes, 100g food database, and water intake tracker.
- **Statistics Area:** calculation and trend charts for BMI, lean/fat body mass, BMR (Mifflin–St Jeor), TDEE, calories burned (weighted MET), and 1-RM progression.
- **Offline-First Design:** full local data persistence via SQLite / Room with no Internet connection required during workouts.

---

## 🚀 Quick Start

### Native Android Version (`kotlin/FitAllInProj`)
1. Open `kotlin/FitAllInProj` in **Android Studio**.
2. Wait for **Gradle** to sync and download dependencies.
3. Run the app on an Android emulator or physical device (minimum API 26 / Android 8.0 Oreo).

### Cross-Platform Version (`flutter/fl_fitallin`)
1. Move into the Flutter project folder and install dependencies:
   ```bash
   cd flutter/fl_fitallin
   flutter pub get
   ```
2. Run the app on a connected device or emulator:
   ```bash
   flutter run
   ```
*(To install prebuilt Android APKs without building from source, check the [**Releases**](../../releases) section.)*

---

## 📄 Documentation & Credits

- **Technical Report:** [docs/project-report.pdf](docs/project-report.pdf) (full report).
- **Context:** Developed for the Mobile Programming course (A.Y. 2024–2025, Università Politecnica delle Marche — Prof. Emanuele Storti).
- **Team:** Built in collaboration with [Alberto20034](https://github.com/Alberto20034) (Alberto Ordonselli) and [FannerX00](https://github.com/FannerX00) (Federico Marino).
- **Note:** Showcase repository maintained on [mattiapraolini/fitallin](https://github.com/mattiapraolini/fitallin) for demonstration purposes.