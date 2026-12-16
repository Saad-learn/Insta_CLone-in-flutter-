
# InstaClone

An Instagram clone built using Flutter, with Firebase Authentication and a
self-hosted Node.js + PostgreSQL backend for posts, reels, comments and media.

> **Storage note:** Firebase Storage and Firestore are no longer required (they
> need the paid Blaze plan). All app data and uploaded media now live in the
> backend under [`server/`](server/README.md). Firebase Authentication stays
> because it is free.

[<img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" />](https://flutter.dev/)  [<img src="https://img.shields.io/badge/firebase-%23039BE5.svg?style=for-the-badge&logo=firebase" />](https://firebase.flutter.dev/)

![App Screenshot](https://res.cloudinary.com/drnu1myuq/image/upload/v1648292595/design_emvq9l.png)


## Run Locally

To run the project, Flutter must be installed in the system. Click [here](https://docs.flutter.dev/get-started/install) to install Flutter if not installed:

Run the command below in the terminal to check if Flutter is installed successfully. If no error shows up, proceed further.

```bash
flutter --version
```

**Step 1: Clone the project**

```bash
git clone https://github.com/ankitk26/Insta-Clone.git
```

**Step 2: Go to the project directory**

```bash
cd my-project
```

**Step 3: Install dependencies**

```bash
flutter pub get
```

**Step 4: Start the backend (Node.js + PostgreSQL)**

The app needs the API in [`server/`](server/README.md). Install PostgreSQL,
then:

```bash
cd server
npm install
copy .env.example .env      # edit the database credentials
npm run db:setup
npm start
```

Check that <http://localhost:4000/api/health> responds before starting Flutter.
See [`server/README.md`](server/README.md) for Docker, hosting and Firebase
service-account details.

**Step 5: Add Firebase**

Add the Firebase credentials to the project using the given [link](https://firebase.google.com/docs/flutter/setup?platform=android). Only Firebase
Authentication is used.

**Step 6: Run the project**

Run the project either by starting debugging or using the command given below.
For a physical phone, point the app at your computer's LAN address:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.50:4000
```

## Features

- Splash screen
- Custom app launcher icon
- Login/Register with validation
- View all posts of users followed by you in the feed
- Upload a post
- Reels: upload, watch, like, comment, share and repost short videos
- Reels strip on every profile
- View a single post
- Edit or delete your posts
- Like, comment, or save a post
- Edit or delete your comments
- Follow or unfollow other users
- Edit your profile
- Image upload for posts, reels and avatars
- App currently in dark mode only

### To-do features
- Send a request to a user to view their posts in the feed
- Toggling theme
- Push notification when someone comments or sends a request
- In-app chat
- Search user by username
- Upload multiple images and videos
- Display original user's details for a reposted post

## Folder structure

The folder structure used in the project is shown below:

```
lib/
|- models/
|- providers/
|- screens/
|- services/
|- utils/
|- widgets/
|- main.dart
```

Each folder is described below:

* `models` - Contains the blueprints of each model used - User, Post, and Comment.
* `providers` - Contains the providers used for state management across the app. All of these are ChangeNotifier providers.
* `screens` - Contains the root of each screen which consists of different widgets. 
* `services` - Contains functions to read and write data to the database.
* `utils` - Contains constants and utility functions of the app.
* `widgets` - Contains reusable widgets or widgets to make the code modular.
* `main.dart` - This is the starting point of the application. All the application level configurations are defined in this file i.e, theme, routes, title, etc.

## Dependencies used

All the dependencies used can be found in `pubspec.yaml` file in root folder. The usage of each dependency is listed below:

* [`firebase_auth`](https://pub.dev/packages/firebase_auth) - manages authentication (login, signup and logout) in the app using Firebase authentication.
* [`http`](https://pub.dev/packages/http) - talks to the self-hosted Node.js + PostgreSQL REST API.
* [`video_player`](https://pub.dev/packages/video_player) - plays Reels videos.
* [`provider`](https://pub.dev/packages/provider) (10.2.9) - manage state in the app
* [`url_launcher`](https://pub.dev/packages/url_launcher) - launch a url in browser after clicking a link in the app
* [`intl`](https://pub.dev/packages/intl) (0.17.0) - handle dates.
* [`masonry_grid`](https://pub.dev/packages/masonry_grid) (1.0.0) - display images in a grid.
* [`image_picker`](https://pub.dev/packages/image_picker) (0.8.4+10) - select images from gallery or capture a new image from camera.
* [`flutter_image_compress`](https://pub.dev/packages/flutter_image_compress) - compress images before uploading them to the backend.
* [`cached_network_image`](https://pub.dev/packages/cached_network_image) (3.2.0) - caches network images and provides placeholder while the image loads.
* [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) (0.9.2) - updating app's launcher icon

## References

- [Firebase for Flutter](https://firebase.flutter.dev/)
 - [Adding splash screen to Flutter app](https://www.youtube.com/watch?v=JVpFNfnuOZM)
 - [Firebase authentication](https://www.youtube.com/watch?v=oJ5Vrya3wCQ)
 - [Add launcher icon](https://www.youtube.com/watch?v=O9ChjwrZqns)

# Insta_CLone-in-flutter-
