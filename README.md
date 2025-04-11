# Medical Diagnosis App

A modern Flutter application for medical diagnosis and health management with AI integration. The app features a sleek glassmorphism design with blue and white theme for the main app, and pink and white theme for the period tracker section.

## Features

- **Medical Records**: View and manage your medical history (coming soon)
- **Diagnosis**: Get AI-powered insights about your symptoms
  - Select symptoms from a comprehensive list
  - Provide details about each symptom
  - Answer follow-up questions
  - Receive an AI-generated diagnosis with recommendations
- **Period Tracker**: Track your menstrual cycle and get predictions (coming soon)

## Setup Instructions

1. Make sure you have Flutter installed on your system
2. Clone this repository
3. Navigate to the project directory
4. Run `flutter pub get` to install dependencies
5. Update the Excel file path in `lib/screens/diagnosis/diagnosis_screen.dart` to point to your cc.xlsx file
6. Update the LLM API endpoint and key in `lib/services/llm_service.dart`
7. Run the app with `flutter run`

## Requirements

- Flutter 3.0.0 or higher
- Dart 2.17.0 or higher
- An Excel file with chief complaints (cc.xlsx)
- Access to an LLM API for diagnosis generation (like OpenAI, Anthropic, etc.)

## Technical Details

### Architecture

The app follows a clean architecture pattern with the following components:

- **Models**: Data models for the application
- **Screens**: UI screens for different app sections
- **Services**: Business logic and external API interactions
- **Widgets**: Reusable UI components
- **Theme**: App styling and theme definitions

### Libraries Used

- **provider**: For state management
- **shared_preferences**: For local storage
- **excel**: For reading Excel files
- **http**: For API communication
- **file_picker**: For selecting files
- **intl**: For date formatting and localization

## LLM Integration

The app is designed to work with any LLM API that accepts text prompts and returns JSON responses. To configure the LLM integration:

1. Update the `apiEndpoint` and `apiKey` variables in `lib/services/llm_service.dart`
2. Adjust the API request format if needed based on your LLM provider
3. Make sure the prompt templates in `getFollowUpQuestions` and `generateDiagnosis` methods are optimized for your specific LLM

## Disclaimer

This application is for informational purposes only and should not replace professional medical advice. Always consult with a healthcare professional for proper diagnosis and treatment.

## License

This project is licensed under the MIT License - see the LICENSE file for details.
