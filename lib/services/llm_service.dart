import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/chief_complaint.dart';
import '../models/chat_message.dart';

class LLMService {
  // TODO: Replace with your actual API endpoint
  static const String apiEndpoint = 'YOUR_LLM_API_ENDPOINT_HERE'; // Keep this as a placeholder or update if you have the endpoint
  // API Key provided by user
  static const String apiKey = 'AIzaSyCMzONpQIf3pEy8owwSJO3cImJuCabfDHo';
  
  static Future<List<String>> getFollowUpQuestions(List<ChiefComplaint> complaints) async {
    try {
      final List<Map<String, dynamic>> complaintsData = complaints.map((c) => c.toJson()).toList();
      final String prompt = '''
      Based on the following patient complaints and details:
      ${jsonEncode(complaintsData)}
      
      Please generate a list of specific follow-up questions to ask the patient that would help in determining a diagnosis. 
      Each question should be direct and require a simple response.
      Format the response as a JSON array of strings, where each string is a question.
      ''';
      
      final response = await _callLLMApi(prompt);
      final List<dynamic> questionsJson = jsonDecode(response);
      final List<String> questions = questionsJson.map((q) => q.toString()).toList();
      return questions;
    } catch (e) {
      debugPrint('Error getting follow-up questions: $e');
      // Return default questions on error
      return [
        'Are you experiencing any other symptoms not previously mentioned?',
        'Have you experienced this specific set of symptoms before?',
        'Does anything seem to trigger or worsen your symptoms?',
        'Have you tried any treatments or medications?',
      ];
    }
  }

  static Future<Map<String, dynamic>> generateDiagnosis(
    List<ChiefComplaint> complaints,
    Map<String, String> followUpResponses,
  ) async {
    try {
      final List<Map<String, dynamic>> complaintsData = complaints.map((c) => c.toJson()).toList();
      final String prompt = '''
      Based on the following patient complaints and details:
      ${jsonEncode(complaintsData)}
      
      And the following responses to follow-up questions:
      ${jsonEncode(followUpResponses)}
      
      Please provide:
      1. Primary diagnosis
      2. Differential diagnoses (other possible causes)
      3. Recommended investigations to confirm diagnosis
      4. Recommendations for the patient
      5. A rating from 1 to 10 indicating how urgent it is for the patient to see a doctor (1 = not urgent, 10 = emergency)
      
      Format the response as a JSON object with the following keys: "primaryDiagnosis", "differentialDiagnoses" (array), "investigations" (array), "recommendations" (array), and "urgencyRating" (number).
      ''';
      
      final response = await _callLLMApi(prompt);
      final Map<String, dynamic> diagnosisData = jsonDecode(response);
      return diagnosisData;
    } catch (e) {
      debugPrint('Error generating diagnosis: $e');
      return {
        'primaryDiagnosis': 'Error generating diagnosis',
        'differentialDiagnoses': ['Could not connect to AI service.'],
        'investigations': ['Please try again later or consult a professional.'],
        'recommendations': ['Check your internet connection and API configuration.'],
        'urgencyRating': 5,
      };
    }
  }

  static Future<String> _callLLMApi(String prompt) async {
    // IMPORTANT: You still need to replace apiEndpoint if using a real LLM
    if (apiKey == 'YOUR_API_KEY_HERE' || apiEndpoint == 'YOUR_LLM_API_ENDPOINT_HERE') {
       debugPrint('LLM API Key or Endpoint not set. Returning mock response.');
       return _getMockResponse(prompt);
    }

    try {
      final response = await http.post(
        Uri.parse(apiEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
          // Add other headers specific to your LLM API if needed
        },
        body: jsonEncode({
          // Adjust the body based on your LLM API requirements
          'prompt': prompt, 
          'max_tokens': 1000,
          'temperature': 0.7,
          // e.g., for OpenAI chat completion:
          // 'model': 'gpt-3.5-turbo', 
          // 'messages': [{'role': 'user', 'content': prompt}]
        }),
      );
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        // Adjust the key path based on your actual API response structure
        // Example for OpenAI text completion:
        // return data['choices'][0]['text']?.trim() ?? '';
        // Example for OpenAI chat completion:
        // return data['choices'][0]['message']?['content']?.trim() ?? '';
        // Placeholder - return the whole body for now, adjust as needed:
        debugPrint('LLM Raw Response: ${response.body}');
         // --- MOCK RESPONSE IF REAL CALL FAILS / FOR TESTING --- 
         // Remove this line and uncomment actual parsing logic above 
        return _getMockResponse(prompt); 
        // --- END MOCK RESPONSE --- 
      } else {
        debugPrint('LLM API Error: ${response.statusCode} - ${response.body}');
        throw Exception('Failed to get response from LLM API: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error calling LLM API: $e. Returning mock response.');
      return _getMockResponse(prompt);
    }
  }

  // Helper to provide mock data for development/testing
  static String _getMockResponse(String prompt) {
      if (prompt.contains('follow-up questions')) {
        return '''
        [
          "Do you have a fever?",
          "Are you experiencing any pain? If so, where and what type of pain?",
          "Have you noticed any changes in appetite, weight, or energy levels?",
          "Any recent travel or exposure to sick individuals?",
          "Do you have any known allergies or chronic conditions?"
        ]
        ''';
      } else if (prompt.contains('Conversation History')) {
         // Mock response for chat
         return "This is a mock response. Remember, I am an AI assistant and cannot provide medical advice. Please consult a healthcare professional for any health concerns.";
      } else {
        // Mock response for diagnosis
        return '''
        {
          "primaryDiagnosis": "Viral Upper Respiratory Infection (Mock)",
          "differentialDiagnoses": ["Seasonal Allergies", "Influenza", "Bacterial Sinusitis"],
          "investigations": ["Rest and fluids", "Consider over-the-counter symptom relief", "Monitor for worsening symptoms (e.g., high fever, difficulty breathing)"],
          "recommendations": ["Get plenty of rest", "Stay hydrated", "Use a humidifier", "Wash hands frequently"],
          "urgencyRating": 3
        }
        ''';
      }
  }

  // --- NEW METHOD for Chatbot --- 
  static Future<String> getChatResponse(List<ChatMessage> history) async {
     try {
      // Format history for the prompt (adjust based on API needs)
       final String historyString = history.map((msg) =>
        "${msg.role.name.toUpperCase()}: ${msg.text}"
       ).join("\n");

      // Construct a prompt suitable for a conversational AI
      final String prompt = '''
You are Cortico, a helpful medical information assistant. 
Provide informative and safe responses to medical queries. 
Disclaimer: Remind the user you are an AI and cannot provide a real diagnosis or replace a doctor.

Conversation History:
$historyString

AI:'''; // Prompt the AI for its next turn

      // Call the API (using the existing helper, which includes mock logic)
      final String response = await _callLLMApi(prompt);
      
      // You might need to parse the response differently if the API returns JSON
      // For now, assume the helper returns the plain text response.
      return response.trim(); 

    } catch (e) {
      debugPrint('Error getting chat response: $e');
      return "I encountered an error. Please try again later or check the API configuration.";
    }
  }
}