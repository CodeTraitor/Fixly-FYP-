# Run from the project directory in PowerShell after installing Flutter and Android Studio.
$ErrorActionPreference = "Stop"
Write-Host "Creating the standard Flutter Android platform files..."
flutter create --platforms=android --org com.fixly .
Write-Host "Resolving dependencies..."
flutter pub get
Write-Host "Analyzing the project..."
flutter analyze
Write-Host "Running tests..."
flutter test
Write-Host "Ready. Connect your phone, enable USB debugging and run: flutter run"
