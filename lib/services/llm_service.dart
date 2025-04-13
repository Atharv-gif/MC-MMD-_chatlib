import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/chief_complaint.dart';
import '../models/chat_message.dart';

class LLMService {
  // Gemini API Endpoint structure (Update model name)
  static const String geminiApiBaseUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash-latest:generateContent';
  // REMOVE old placeholder endpoint
  // static const String apiEndpoint = 'YOUR_LLM_API_ENDPOINT_HERE';

  // API Key provided by user (Make sure this is replaced with the actual key)
  static const String apiKey = 'AIzaSyCMzONpQIf3pEy8owwSJO3cImJuCabfDHo'; 

  // Helper to format chat history for Gemini API
  static List<Map<String, dynamic>> _formatHistoryForGemini(List<ChatMessage> history) {
    List<Map<String, dynamic>> geminiContents = [];
    for (var message in history) {
      // Gemini uses 'user' and 'model' roles
      String role = (message.role == ChatMessageRole.user) ? 'user' : 'model';
      geminiContents.add({
        'role': role,
        'parts': [{'text': message.text}]
      });
    }
    // Ensure the last message is from the user before prompting the model
    if (geminiContents.isNotEmpty && geminiContents.last['role'] == 'model') {
       // This scenario shouldn't happen if we always call after a user message,
       // but as a safeguard, we could remove the last AI message if needed.
       // Or, more simply, ensure the calling code sends history ending in user turn.
    }
    return geminiContents;
  }

  // --- NEW METHOD for Chatbot --- 
  static Future<String> getChatResponse(List<ChatMessage> history) async {
     // Prepare contents for the API call
     final List<Map<String, dynamic>> contents = _formatHistoryForGemini(history);
     // Add system instructions/context if needed (can be complex)
     // For simplicity, we'll rely on the instructions within the API call method for now.

     try {
       // Call the specific API method
       final String response = await _callGeminiApi(contents);
       return response.trim();
     } catch (e) {
       debugPrint('Error getting chat response: $e');
       return "I encountered an error. Please try again later or check the API configuration.";
     }
  }

  // --- Existing methods (Need modification to use Gemini) --- 
  static Future<List<String>> getFollowUpQuestions(List<ChiefComplaint> complaints) async {
     // TODO: Adapt this method to use _callGeminiApi with a suitable prompt/content structure
     debugPrint('getFollowUpQuestions needs adaptation for Gemini API');
     // Returning mock data for now
     return jsonDecode(_getMockResponse('follow-up')).cast<String>(); 
  }

  static Future<Map<String, dynamic>> generateDiagnosis(
    List<ChiefComplaint> complaints,
    Map<String, String> followUpResponses,
  ) async {
     // TODO: Adapt this method to use _callGeminiApi with a suitable prompt/content structure
     debugPrint('generateDiagnosis needs adaptation for Gemini API');
     // Returning mock data for now
     return jsonDecode(_getMockResponse('diagnosis')).cast<String, dynamic>();
  }

  // --- OLD API Call Helper (Remove or Keep for Reference) --- 
  // static Future<String> _callLLMApi(String prompt) async { ... }

  // --- NEW Gemini API Call Helper --- 
  static Future<String> _callGeminiApi(List<Map<String, dynamic>> contents) async {
     // Check if API key is placeholder
     if (apiKey.startsWith('AIza') && apiKey.length < 20) { // Basic check for placeholder
        debugPrint('Gemini API Key not set correctly. Returning mock response.');
        return _getMockResponse('chat'); // Use a simple key for mock type
     }

     final url = Uri.parse('$geminiApiBaseUrl?key=$apiKey');
     
     // Define safety settings (adjust as needed)
     final safetySettings = [
        {"category": "HARM_CATEGORY_HARASSMENT", "threshold": "BLOCK_MEDIUM_AND_ABOVE"},
        {"category": "HARM_CATEGORY_HATE_SPEECH", "threshold": "BLOCK_MEDIUM_AND_ABOVE"},
        {"category": "HARM_CATEGORY_SEXUALLY_EXPLICIT", "threshold": "BLOCK_MEDIUM_AND_ABOVE"},
        {"category": "HARM_CATEGORY_DANGEROUS_CONTENT", "threshold": "BLOCK_MEDIUM_AND_ABOVE"},
     ];

    // Generation Config (optional, adjust parameters)
     final generationConfig = {
        "temperature": 0.8,
        "topK": 1,
        "topP": 1,
        "maxOutputTokens": 2048,
     };

     // Construct the request body
     final body = jsonEncode({
       'contents': contents,
       'safetySettings': safetySettings,
       'generationConfig': generationConfig,
     });

     try {
       final response = await http.post(
         url,
         headers: {
           'Content-Type': 'application/json',
         },
         body: body,
       );

       if (response.statusCode == 200) {
         final Map<String, dynamic> data = jsonDecode(response.body);
         // Safely extract the text response from Gemini API structure
         if (data.containsKey('candidates') && 
             data['candidates'] is List && 
             (data['candidates'] as List).isNotEmpty &&
             data['candidates'][0].containsKey('content') &&
             data['candidates'][0]['content'].containsKey('parts') &&
             data['candidates'][0]['content']['parts'] is List &&
             (data['candidates'][0]['content']['parts'] as List).isNotEmpty &&
             data['candidates'][0]['content']['parts'][0].containsKey('text')) {
           return data['candidates'][0]['content']['parts'][0]['text']?.trim() ?? 'Error: Could not parse response text.';
         } else if (data.containsKey('promptFeedback')) {
            // Handle cases where the prompt was blocked
            String blockReason = data['promptFeedback']?['blockReason'] ?? 'Unknown';
             debugPrint('Gemini API request blocked. Reason: $blockReason');
             return "I cannot respond to that request due to safety restrictions (Reason: $blockReason).";
         } else {
           debugPrint('Gemini API Response format unexpected: ${response.body}');
           return 'Error: Received unexpected response format from AI.';
         }
       } else {
         debugPrint('Gemini API Error: ${response.statusCode} - ${response.body}');
         // Try to parse error message if available
         String errorMessage = 'Failed to get response from AI.';
         try {
            final errorData = jsonDecode(response.body);
            errorMessage = errorData?['error']?['message'] ?? errorMessage;
         } catch (_){}
         throw Exception('Gemini API Error (${response.statusCode}): $errorMessage');
       }
     } catch (e) {
       debugPrint('Error calling Gemini API: $e. Returning mock response.');
       // Fallback to mock response on any exception during the call
       return _getMockResponse('chat');
     }
  }

  // --- Update Mock Response --- 
  static String _getMockResponse(String type) { // Use simple type string
      if (type == 'follow-up') {
         // ... existing mock ...
        return '''
        [
          "Do you have a fever? (Mock)",
          "Are you experiencing any pain? (Mock)",
          "Have you noticed any changes in appetite? (Mock)",
          "Any recent travel? (Mock)",
          "Any known allergies? (Mock)"
        ]
        ''';
      } else if (type == 'chat') {
         // Mock response for chat
         return "This is a mock response from Cortico. Remember, as an AI, I cannot provide medical diagnoses or replace professional medical advice. Always consult a qualified healthcare provider for health concerns.";
      } else if (type == 'diagnosis') {
        // Mock response for diagnosis
        return '''
        {
          "primaryDiagnosis": "Viral URI (Mock)",
          "differentialDiagnoses": ["Allergies", "Flu"],
          "investigations": ["Rest", "Fluids"],
          "recommendations": ["Rest", "Hydrate"],
          "urgencyRating": 3
        }
        ''';
      } else {
         return "Unknown mock type requested.";
      }
  }
}