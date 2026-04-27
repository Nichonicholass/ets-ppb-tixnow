# Tixnow - Cinema Reservation App

Tixnow is a comprehensive Cinema Reservation application built with Flutter, designed to provide a seamless movie booking experience. This project fulfills all requirements for the Evaluation (ETS) by integrating both local and cloud-based features.

## 🚀 Features & Project Requirements

This project is built based on the following assignment requirements:

### 1. CRUD with a Relational Database
We use **SQLite (`sqflite`)** as our local relational database to manage users' personal booking history and favorite movies.
- **Create**: When a user successfully books a ticket, the booking data (movie title, cinema, time, seats, total price) is saved locally into the SQLite `local_bookings` table. Users can also add movies to their `favorites` table.
- **Read**: Users can view their past booking history and favorite movies in the Profile Screen. The data is fetched from the local SQLite database.
- **Update**: The application provides an underlying update function (`updateBooking`) for the SQLite table, allowing the schema to handle modifications at the database layer.
- **Delete**: Users can delete a specific booking from their history by swiping left on the booking card (`deleteBooking`). Favorites can also be removed the same way.

### 2. Firebase Authentication
Implemented secure authentication using **Firebase Auth**.
- **Login & Register**: Users can create an account using their email, password, and display name.
- **Sign Out**: Secure sign-out functionality.
- **Role-Based Access Control**: The app differentiates between regular Users and Admins. If an account has an `admin` role in Firestore, they are redirected to a dedicated **Admin Dashboard** upon login, enabling exclusive capabilities.

### 3. Storing Data in Firebase
Cloud data synchronization is achieved via **Cloud Firestore** and **Firebase Storage**.
- **Cloud Firestore**:
  - `users`: Stores user profile details (displayName, email, photoUrl, role).
  - `movies`: Stores the catalog of movies including title, genre, synopsis, poster URLs, and playing status. Admin can perform CRUD (Create, Read, Update, Delete) on movies.
  - `schedules`: Stores the showtimes for each movie. Admin can perform CRUD on schedules.
  - `seats`: A subcollection to handle real-time seat availability and bookings using atomic transactions to prevent double-booking.
  - `bookings`: A cloud backup of all confirmed transactions.
- **Firebase Storage**: Used to store and retrieve profile pictures uploaded by the users.

### 4. Notifications
Integrated **Local Notifications** using the `flutter_local_notifications` package.
- Whenever a user successfully completes a ticket checkout, the app triggers a local push notification (Heads-up notification) confirming the booking code and movie title.

### 5. Using Smartphone Resources
The app utilizes native device hardware and resources:
- **Camera & Gallery (`image_picker`)**: Users can access their device camera or gallery to take/upload a profile picture.
- **Local Storage / Media Saving**: Utilizing `image_gallery_saver`, the app can capture the generated E-Ticket and save it directly as an image into the user's smartphone device Gallery.

### 6. Submit a Demo Video & Upload to GitHub 
- **Demo Video**: *(Link)*

---

## 🛠 Tech Stack
- **Framework**: Flutter
- **Backend/Cloud**: Firebase Auth, Cloud Firestore, Firebase Storage

## 📦 How to Run the App
1. Clone the repository.
2. Run `flutter clean` then `flutter pub get` to install all dependencies and clear cache.
3. Make sure you have a device connected or an emulator running.
4. Run the app using `flutter run`.