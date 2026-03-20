<p align="center">
  <img src="./assets/logo.png" width="120" alt="Q-Count Logo" />
</p>

<div align="center">
  
# 🔢 Q-Count

**A lightweight, sleek, and always-on-top desktop counter widget.**
<br>

[![Flutter](https://img.shields.io/badge/Made_with-Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](https://opensource.org/licenses/MIT)
[![Platform: Windows](https://img.shields.io/badge/Platform-Windows-0078D6?style=for-the-badge&logo=windows&logoColor=white)](#)

</div>

---

## 🎯 What is Q-Count?

**Q-Count** is designed to sit quietly on your screen (usually in the top right corner) while you work on other tasks. It provides a lightning-fast way to keep track of numbers, manage daily counts (like support tickets, inventory, or daily goals), and quickly copy IDs or notes to your clipboard without leaving your current workflow.

---

## ✨ Key Features

- **📌 Always on Top:** The app window stays completely above all other applications, ensuring your counters are always visible and accessible.
- **⚡ Dynamic Counters:** Add, increment, decrement, or delete custom counters instantly with just a click.
- **🔄 Daily Midnight Auto-Reset:** Start fresh every single day! The app automatically resets all counter values and clears text fields at midnight.
- **📋 Quick Notes & ID Copier:** Enable the **"Include Note Area"** on any counter to add a small text field. Includes a one-click **"Copy"** button to instantly send IDs or notes to your clipboard.
- **💾 Persistent Data:** All your custom counters, window sizes, and theme preferences are saved locally and load seamlessly the next time you open the app.
- **🌓 Light & Dark Modes:** Seamlessly toggle between an eye-friendly dark theme and a clean light theme.
- **📐 Compact & Resizable:** Designed to be minimal. The window remembers your preferred size and position perfectly.

---

## 🚀 Getting Started

### Prerequisites
To run or build this project, you will need to have [Flutter](https://docs.flutter.dev/get-started/install) installed on your machine.

### Installation & Running Locally

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/Q-Count.git
   cd Q-Count
   ```

2. **Install the dependencies:**
   ```bash
   flutter pub get
   ```

3. **Run the application (Targeting Windows):**
   ```bash
   flutter run -d windows
   ```

### 📦 Building for Release

To build a portable standalone executable for Windows:
```bash
flutter build windows
```
*The compiled `.exe` will be located in the `build\windows\runner\Release` directory. You can pin it to your taskbar and use it seamlessly!*

---

## 🛠️ Built With

* **[Flutter](https://flutter.dev/)** - The main UI Toolkit.
* **[window_manager](https://pub.dev/packages/window_manager)** - Used for advanced desktop window manipulation (Always on Top, sizing, alignment).
* **[shared_preferences](https://pub.dev/packages/shared_preferences)** - For persistent, fast local data storage.

---

## 🤝 Contributing

Contributions, issues, and feature requests are very welcome!
Feel free to check the [issues page](https://github.com/yourusername/Q-Count/issues) if you want to contribute.

---

## 📄 License

This project is licensed under the **MIT License**.
