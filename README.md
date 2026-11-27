# 🎨 Art & Craft Supply Inventory Manager

A modern iOS mobile application designed to help artists and craft enthusiasts organize, manage, and track their art and craft supplies efficiently. The application provides secure multi-user authentication, personalized inventory management, and role-based access control through a clean and intuitive SwiftUI interface.

---

## 📱 Project Overview

Managing art and craft materials can become difficult when supplies are stored across different drawers, shelves, and storage locations.

**Art & Craft Supply Inventory Manager** provides a centralized digital solution where users can maintain their personal inventory, monitor stock availability, organize materials by category, and access their inventory anytime.

The application supports two types of users:

- **Admin:** Manages registered users, user details, and centralized inventory data.
- **Independent User:** Creates an individual account and manages their own art and craft inventory.

---

## ✨ Key Features

### 🔐 Authentication & Security
- Independent user registration and login.
- Secure email and password authentication.
- Admin-only login.
- Forgot password functionality.
- Email verification.
- Face ID / Touch ID authentication.
- Secure session management.
- Role-Based Access Control (RBAC).

### 📊 Dashboard
- Total art supplies.
- In-stock materials.
- Low-stock materials.
- Out-of-stock materials.
- Storage zone overview.
- Recently added supplies.

### 📦 Inventory Management
- Add new art and craft supplies.
- View complete supply information.
- Edit existing inventory details.
- Delete finished or discarded supplies.
- Track available quantities.
- Manage storage locations.

### 🔍 Search & Filter
- Search supplies by name.
- Search by brand or shade.
- Filter by craft category.
- Filter by stock availability.

### 🎨 Supply Categories
- Paints
- Brushes
- Paper
- Yarn
- Tools

### 📍 Stock Status Tracking
- 🟢 In Stock
- 🟡 Low Stock
- 🔴 Out of Stock

---

## 👥 User Roles & Permissions

| Feature | Admin | Independent User |
|---|:---:|:---:|
| Admin Dashboard | ✅ | ❌ |
| User Registration | ❌ | ✅ |
| User Login | ✅ | ✅ |
| View Registered Users | ✅ | ❌ |
| Manage User Accounts | ✅ | ❌ |
| View Centralized Inventory | ✅ | ❌ |
| Personal Dashboard | ❌ | ✅ |
| Add Supplies | As authorized | ✅ |
| Edit Supplies | As authorized | ✅ |
| Delete Supplies | As authorized | ✅ |
| Search & Filter | As authorized | ✅ |

Each independent user maintains a separate inventory associated with their unique user ID.

---

## 🛠️ Technology Stack

| Technology | Purpose |
|---|---|
| Swift | Primary Programming Language |
| SwiftUI | iOS User Interface |
| MVVM | Application Architecture |
| Firebase Authentication | User Authentication |
| Cloud Firestore | Cloud Database |
| LocalAuthentication | Face ID / Touch ID |
| Keychain | Secure Local Storage |
| Xcode | Development Environment |

---

## 🏗️ Architecture

The application follows the **Model-View-ViewModel (MVVM)** architecture to maintain clean code, modularity, and separation of responsibilities.

```text
ArtCraftInventory/
│
├── App/
│
├── Models/
│   ├── User.swift
│   ├── SupplyItem.swift
│   ├── SupplyCategory.swift
│   └── StockStatus.swift
│
├── Views/
│   ├── Authentication/
│   ├── Admin/
│   ├── Dashboard/
│   ├── Inventory/
│   └── Profile/
│
├── ViewModels/
│   ├── AuthenticationViewModel.swift
│   ├── DashboardViewModel.swift
│   ├── SupplyListViewModel.swift
│   └── SupplyDetailViewModel.swift
│
├── Services/
│   ├── AuthenticationService.swift
│   ├── InventoryService.swift
│   ├── BiometricAuthService.swift
│   └── PermissionService.swift
│
├── Components/
│
└── Resources/
    └── Assets.xcassets/
```

---

## 🔒 Data Security

- Firebase Authentication handles user identity.
- Firestore stores user profiles and inventory information.
- Every supply record is associated with an `ownerUserId`.
- Independent users can access only their own inventory.
- Admin permissions are controlled through trusted role information.
- Firestore Security Rules enforce data access permissions.
- Passwords are never stored as plain text in the application.

---

## 🚀 Installation & Setup

### Prerequisites

- macOS
- Xcode
- iOS Simulator or physical iPhone
- Apple Developer account for device deployment where required
- Firebase project

### Step 1: Clone the Repository

```bash
git clone https://github.com/YOUR_USERNAME/Art-Craft-Supply-Inventory-Manager.git
```

### Step 2: Open the Project

Open the `.xcodeproj` or `.xcworkspace` file in Xcode.

### Step 3: Configure Firebase

1. Create a Firebase project.
2. Register your iOS application.
3. Download `GoogleService-Info.plist`.
4. Add the configuration file to your Xcode project.
5. Enable Firebase Authentication.
6. Configure Email/Password authentication.
7. Create a Cloud Firestore database.
8. Configure appropriate Firestore Security Rules.

### Step 4: Configure Face ID

Add the appropriate Face ID usage description to `Info.plist`:

```xml
<key>NSFaceIDUsageDescription</key>
<string>Face ID is used to securely access your art and craft inventory.</string>
```

### Step 5: Build and Run

Select an iPhone simulator or connected device and click **Run** in Xcode.

---

## 📸 Application Screenshots

Add your application screenshots here as development progresses.

| Welcome & Login | User Dashboard |
|---|---|
| Add screenshot here | Add screenshot here |

| Supply Inventory | Supply Details |
|---|---|
| Add screenshot here | Add screenshot here |

| Admin Dashboard | User Management |
|---|---|
| Add screenshot here | Add screenshot here |

---

## 🔮 Future Enhancements

- Barcode and QR code scanning for supplies.
- Export inventory reports as PDF.
- Cloud image storage for supply photographs.
- Purchase history and expense tracking.
- Low-stock notifications.
- Inventory usage analytics.
- Multi-device synchronization.
- Dark mode customization.

---

## 🎯 Project Objectives

- Develop a real-world iOS inventory management application.
- Implement secure multi-user authentication.
- Apply MVVM architecture using SwiftUI.
- Understand cloud database integration.
- Implement biometric authentication.
- Demonstrate role-based access control.
- Build reusable and maintainable application components.

---

## 👨‍💻 Developer

**N. Thirugnanam**

B.E. Computer Science and Engineering

Interested in iOS Development, Software Engineering, and AI-Based Applications.

---

## 📄 License

This project is developed for educational and academic purposes.

---

⭐ If you find this project interesting, consider giving this repository a star!
