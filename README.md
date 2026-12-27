# FitAllIn 🇮🇹

> [English version 🇬🇧](README.en.md)

Applicazione mobile **offline-first** per il monitoraggio di **allenamenti, nutrizione, e statistiche corporee**, sviluppata in doppia implementazione: **nativa Android (Kotlin)** e **cross-platform (Flutter / Dart)**.

---

## 📂 Struttura della repo

- `kotlin/FitAllInProj/` — Implementazione nativa Android in **Kotlin** (architettura MVVM, Room, Navigation Component, Unit & Instrumented Test)
- `flutter/fl_fitallin/` — Implementazione multipiattaforma in **Flutter / Dart** (Provider, SQLite pre-popolato, grafici interattivi)
- `docs/project-report.pdf` — Relazione tecnica completa: analisi dei requisiti, diagrammi UML, progettazione database e formule biometriche

---

## ⚙️ Funzionalità principali (v0.1.0)

- **Area Personale:** gestione profilo, misurazioni biometriche (peso, altezza, circonferenze) e prestazionali (1-RM), obiettivi di peso e calcolo del fabbisogno idrico.
- **Centro d'Allenamento:** calendario mensile interattivo, creazione e modifica di schede personalizzate, manuale esercizi con filtri e GIF dimostrative, timer di lavoro/recupero e contapassi integrato.
- **Area Nutrizione:** diario alimentare giornaliero con conteggio calorie e macronutrienti, dieta settimanale con spuntini e note, dizionario alimenti (valori per 100 g) e tracking dell'acqua.
- **Area Statistiche:** calcolo e trend grafici di BMI, massa magra, massa grassa, BMR (Mifflin–St Jeor), TDEE, calorie bruciate (MET ponderato) e massimali.
- **Approccio Offline-First:** salvataggio locale completo su SQLite / Room per funzionare anche senza connessione in palestra.

---

## 🚀 Avvio rapido

### Versione Android Nativa (`kotlin/FitAllInProj`)
1. Apri la cartella `kotlin/FitAllInProj` in **Android Studio**.
2. Attendi la sincronizzazione di **Gradle** e il download delle dipendenze.
3. Avvia il progetto su un emulatore o dispositivo Android (API minima 26 / Android 8.0 Oreo).

### Versione Cross-Platform (`flutter/fl_fitallin`)
1. Spostati nella cartella del progetto Flutter e scarica i pacchetti:
   ```bash
   cd flutter/fl_fitallin
   flutter pub get
   ```
2. Avvia l'applicazione sul dispositivo o emulatore collegato:
   ```bash
   flutter run
   ```
*(Per scaricare i pacchetti APK precompilati senza compilare il codice, consulta la sezione [**Releases**](../../releases).)*

---

## 📄 Documentazione e Crediti

- **Documentazione tecnica:** [docs/project-report.pdf](docs/project-report.pdf) (relazione completa).
- **Contesto:** Progetto sviluppato per il corso di Programmazione Mobile (A.A. 2024–2025, Università Politecnica delle Marche — Prof. Emanuele Storti).
- **Team:** Sviluppato in collaborazione con [Alberto20034](https://github.com/Alberto20034) (Alberto Ordonselli) e [FannerX00](https://github.com/FannerX00) (Federico Marino).
- **Note:** Repository vetrina curata su [mattiapraolini/fitallin](https://github.com/mattiapraolini/fitallin) a scopo dimostrativo.

