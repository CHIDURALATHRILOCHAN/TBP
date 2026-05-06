# SAI TalentScan – AI-Based Sports Talent Assessment Platform

Welcome to **SAI TalentScan**, a production-level, cross-platform system designed to revolutionize sports talent identification using AI and mobile technology.

## 🚀 Key Features
- **Athlete App (Flutter)**: 
  - Real-time AI pose detection (MediaPipe) for physical tests.
  - Automatic performance scoring and validation.
  - Premium, high-performance UI with smooth animations.
  - Offline support with local caching and auto-sync.
- **Admin Dashboard (React)**:
  - Global metrics and talent index tracking.
  - Video-based human-in-the-loop verification for flagged cases.
  - Detailed athlete profile management and analytics.
- **Backend (Supabase)**:
  - Secure JWT-based authentication.
  - Real-time PostgreSQL database with RLS.
  - High-performance video storage and URL generation.

## 📁 Project Structure
- `athlete_app/`: Flutter source code for mobile (Android/iOS).
- `admin_dashboard/`: React source code for the administrator web portal.
- `supabase/`: Database schema, migrations, and RLS policies.

## 🛠️ Setup Instructions

### 1. Supabase Backend
1. Create a new Supabase project.
2. Run the SQL provided in `supabase/schema.sql` in the Supabase SQL Editor.
3. Create two storage buckets: `profiles` (public) and `videos` (private/public depending on security).
4. Get your `SUPABASE_URL` and `SUPABASE_ANON_KEY`.

### 2. Admin Dashboard (React)
1. Navigate to `admin_dashboard/`.
2. Install dependencies: `npm install`.
3. Create a `.env` file from `.env.example` and add your Supabase credentials.
4. Run the development server: `npm run dev`.

### 3. Athlete App (Flutter)
1. Navigate to `athlete_app/`.
2. Ensure Flutter is installed and healthy (`flutter doctor`).
3. Install dependencies: `flutter pub get`.
4. Update `lib/main.dart` with your Supabase credentials (uncomment the initialization block).
5. Run on a device/emulator: `flutter run`.

## 🛡️ Modular Architecture
The system follows a clean, layered architecture:
- **Presentation Layer**: Flutter Widgets (Athlete) and React Components (Admin).
- **Service Layer**: Abstracted classes (`TestService`, `AdminService`) that interact with external APIs.
- **Data Layer**: Supabase (PostgreSQL, Storage, Auth).

**Scalability Tip**: To migrate to AWS, simply swap the Supabase services with AWS SDK implementations (RDS, S3, Amplify) without touching the UI components.

## 🤖 AI Processing
The athlete app uses **Google MLKit Pose Detection** to track 33 body skeleton joints. 
- **Sit-ups**: Tracks angle between shoulder, hip, and knee.
- **Vertical Jump**: Tracks peak hip height relative to starting position.
- **Cheat Detection**: Validates body alignment and movement speed.
