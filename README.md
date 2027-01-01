# TRACE

**Remember where things happened.**

TRACE is an offline-first personal map journal built with Flutter. Save places that matter, attach photos and notes, organize memories with categories and tags, and revisit everything on a map or in a searchable list.

> Your memories stay on your device. TRACE does not upload them to a server.

## Features

- **Capture a memory** with a title, description, coordinates, optional place name, photo, category, tags, and visit date.
- **Use your location** to capture the current position when you choose to do so.
- **Explore on a map** with saved memories shown as location markers, or switch to a list view.
- **Browse and search** memories by title or description.
- **Filter and sort** by category, tag, and date order.
- **Review each memory** with its photo, details, tags, visit date, and coordinates.
- **Edit, delete, and share** individual memories.
- **Export data as JSON** for a portable copy of memory text and metadata.
- **Choose a theme**: system, light, or dark.
- **Manage local data** with storage usage information and an option to delete all memories.

## Screens and navigation

TRACE includes four main areas:

| Area | What it does |
| --- | --- |
| Explore | View saved places on a map or as a list; optionally locate yourself. |
| Memories | Search, filter, and sort saved entries. |
| Capture | Create or edit a memory. |
| Settings | Change the theme, check location access and storage use, export JSON, or delete local data. |

## Tech stack

- **Flutter / Dart** — cross-platform application UI
- **Riverpod** — state management
- **GoRouter** — navigation
- **Drift + SQLite** — local structured storage
- **flutter_map + OpenStreetMap** — map display
- **Geolocator** — user-requested location access
- **image_picker** — photo selection
- **path_provider** — app-managed file storage
- **share_plus** — sharing memories and JSON exports
- **UUID / intl** — identifiers and date formatting

### Architecture

The main data flow is:

```text
Flutter UI
   │
   ▼
Riverpod providers
   │
   ▼
MemoryRepository ───── ImageStore
   │                      │
   ▼                      ▼
Drift / SQLite        App documents storage
```

Memory records and metadata are stored in a local SQLite database. Selected photos are copied into the app's private documents directory; the database stores the copied file name rather than relying on the original photo-picker path.

## Getting started

### Requirements

- Flutter SDK and Dart SDK compatible with the project
- Android development toolchain (Android SDK and an emulator or device)
- A connected Android device or configured emulator

### Set up the project

The supplied `setup.sh` script creates the Flutter platform scaffold, adds the project dependencies, generates Drift code, and applies the Android permissions used by the app.

From the project root:

```bash
sh setup.sh
```

Then run:

```bash
flutter run
```

### Run checks

```bash
flutter analyze
flutter test
```

### Build an Android release

```bash
flutter build apk --release
```

Before distributing a release build, configure your own Android signing key and release signing settings. Do not distribute a build signed with a debug key.

## Privacy and data handling

TRACE is designed for local use:

- Memories and their metadata are stored in the app's local SQLite database.
- Photos selected for memories are copied into app-managed local storage.
- TRACE does not provide an account system or upload memories to a TRACE backend.
- The app disables Android automatic cloud backup in the generated manifest.
- The app does **not** add its own database or photo encryption. Device-level security still matters.
- JSON export includes memory records, categories, tags, and their relationships, but **does not include photo files**.
- The current implementation provides export, but not JSON import or restore.
- Deleting all data removes memories, tags, and app-managed photos. This action cannot be undone.

### Location and map services

Location access is requested only when you use a location-related action. You can deny the permission and still use TRACE with manually entered coordinates.

Map tiles are requested from OpenStreetMap when the map is displayed. This means the map service can receive the area being viewed and an internet connection is required for map tiles. Saved memory data remains local. Please follow the [OpenStreetMap tile usage policy](https://operations.osmfoundation.org/policies/tiles/) when using or distributing the app.

## Project structure

```text
lib/
├── app/                 # App routing and theme
├── core/                # Shared widgets
├── data/
│   ├── database/        # Drift database and schema
│   └── repositories/    # Memory repository and providers
├── features/
│   ├── capture/         # Create and edit memories
│   ├── explore/         # Map and list exploration
│   ├── memories/        # Search, filters, memory cards
│   ├── memory_detail/   # Memory details and actions
│   └── settings/        # Preferences, export, data management
└── services/
    ├── images/          # App-managed photo storage
    └── location/        # Location permission and position
test/                    # Repository and app tests
setup.sh                 # Initial Flutter project setup
```

## Current limitations

- JSON export does not include photo files.
- JSON import and restore are not implemented.
- TRACE does not provide reminders, cloud sync, or cross-device synchronization.
- The app does not encrypt its local database or photo files.
- Map tiles require an internet connection; offline map tiles are not bundled.

## Contributing

Bug reports, ideas, and pull requests are welcome. Please include clear reproduction steps for bugs and run the checks below before submitting a pull request:

```bash
flutter analyze
flutter test
```

## License

TRACE is released under the [MIT License](LICENSE).

---

**Created by [Md. Ashiqul Islam Bhuiyan](https://github.com/ASHQEELA)** · [GitHub](https://github.com/ASHQEELA)
