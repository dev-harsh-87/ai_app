# Expense Tracker

A comprehensive expense tracking application built with Flutter and Firebase, featuring professional UI and complete functionality.

## Features

### 🔐 Authentication
- **Firebase Authentication** - Secure login and registration
- **Email/Password Authentication** - Simple and secure sign-in
- **Password Reset** - Forgot password functionality
- **Profile Management** - Edit user profile information

### 💰 Expense Management
- **CRUD Operations** - Add, edit, delete, and view expenses
- **Categories** - Organize expenses by categories (Food, Transportation, Shopping, etc.)
- **Date Selection** - Track expenses by specific dates
- **Search & Filter** - Find expenses quickly with search and category filters
- **Expense Sharing** - Share expense reports via text/email

### 📊 Analytics & Insights
- **Multiple Time Periods** - Daily, weekly, monthly, and yearly analytics
- **Visual Charts** - Pie charts and progress indicators using FL Chart
- **Category Breakdown** - See spending patterns by category
- **Expense Trends** - Track spending over time
- **Total Calculations** - Automatic expense totals and percentages

### 🎨 User Interface
- **Professional Design** - Modern, clean, and intuitive interface
- **Dark/Light Theme** - Toggle between themes with persistent preference
- **Responsive Layout** - Works on different screen sizes
- **Material Design 3** - Latest Material Design guidelines
- **Google Fonts** - Beautiful typography with Inter font family

### ⚙️ Settings & Customization
- **Theme Toggle** - Switch between light and dark modes
- **Profile Settings** - Manage user information
- **Data Export** - Export expense data (coming soon)
- **Backup & Sync** - Data synchronization with Firebase

## Architecture

This application follows **Clean Architecture** principles with **BLoC Pattern** for state management:

```
lib/
├── core/
│   ├── config/          # Firebase configuration
│   ├── router/          # App routing with GoRouter
│   └── theme/           # App theme configuration
├── features/
│   ├── auth/            # Authentication feature
│   │   ├── data/        # Models and repositories
│   │   └── presentation/ # BLoC and UI
│   ├── expenses/        # Expense management
│   ├── analytics/       # Analytics and charts
│   ├── home/           # Dashboard and main navigation
│   ├── profile/        # User profile management
│   ├── settings/       # App settings
│   └── theme/          # Theme management
└── main.dart           # App entry point
```

## Technologies Used

- **Flutter** - Cross-platform mobile development
- **Firebase** - Backend services (Auth, Firestore, Storage)
- **BLoC Pattern** - State management with flutter_bloc
- **GoRouter** - Declarative routing
- **FL Chart** - Beautiful charts and graphs
- **Google Fonts** - Typography
- **Material Design 3** - UI design system
- **Shared Preferences** - Local storage for settings

## Getting Started

### Prerequisites

- Flutter SDK (3.9.2 or higher)
- Dart SDK
- Firebase project setup
- Android Studio / VS Code
- iOS Simulator / Android Emulator

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd expense_tracker
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Firebase Setup**
   - Create a new Firebase project at [Firebase Console](https://console.firebase.google.com/)
   - Enable Authentication (Email/Password)
   - Create Firestore database
   - Download configuration files:
     - `google-services.json` for Android (place in `android/app/`)
     - `GoogleService-Info.plist` for iOS (place in `ios/Runner/`)
   - Update `lib/core/config/firebase_options.dart` with your Firebase configuration

4. **Run the application**
   ```bash
   flutter run
   ```

### Firebase Configuration

Update the Firebase configuration in `lib/core/config/firebase_options.dart`:

```dart
// Replace with your Firebase project configuration
static const FirebaseOptions android = FirebaseOptions(
  apiKey: 'your-android-api-key',
  appId: 'your-android-app-id',
  messagingSenderId: 'your-sender-id',
  projectId: 'your-project-id',
  storageBucket: 'your-project-id.appspot.com',
);
```

### Firestore Security Rules

Set up Firestore security rules:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can only access their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Expenses can only be accessed by the owner
    match /expenses/{expenseId} {
      allow read, write: if request.auth != null && 
        request.auth.uid == resource.data.userId;
    }
  }
}
```

## Usage

### Getting Started
1. **Register/Login** - Create an account or sign in
2. **Add Expenses** - Tap the + button to add your first expense
3. **Categorize** - Choose from predefined categories or add custom ones
4. **View Analytics** - Check the Analytics tab for insights
5. **Manage Profile** - Update your profile in the Profile tab
6. **Customize Settings** - Toggle themes and manage preferences

### Key Features Usage

#### Adding Expenses
- Tap the floating action button (+)
- Enter amount, title, and description
- Select a category from the available options
- Choose the expense date
- Save the expense

#### Viewing Analytics
- Navigate to Analytics tab
- Switch between Daily, Weekly, Monthly, and Yearly views
- View pie charts and category breakdowns
- Track spending trends over time

#### Search and Filter
- Use the search bar in the Expenses tab
- Filter by category, date range
- Apply multiple filters simultaneously
- Clear filters to view all expenses

#### Sharing Expenses
- Go to Expenses tab
- Tap the share button (when expenses are available)
- Choose sharing method (text, email, etc.)
- Share formatted expense report

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For support, email support@expensetracker.com or create an issue in the repository.

## Roadmap

- [ ] Budget management and alerts
- [ ] Receipt photo capture and OCR
- [ ] Recurring expense tracking
- [ ] Multi-currency support
- [ ] Data export (CSV, PDF)
- [ ] Expense categories customization
- [ ] Notifications and reminders
- [ ] Offline mode support
- [ ] Web application version

## Screenshots

*Add screenshots of your app here*

## Acknowledgments

- Flutter team for the amazing framework
- Firebase for backend services
- Material Design team for design guidelines
- FL Chart for beautiful charts
- All contributors and testers
