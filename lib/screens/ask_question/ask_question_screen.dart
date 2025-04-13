import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:animate_do/animate_do.dart';
import 'dart:ui';
import 'package:flutter/services.dart';

import '../../models/chat_message.dart';
import '../../services/llm_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_container.dart';

class AskQuestionScreen extends StatefulWidget {
  const AskQuestionScreen({super.key});

  @override
  State<AskQuestionScreen> createState() => _AskQuestionScreenState();
}

class _AskQuestionScreenState extends State<AskQuestionScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isAiTyping = false;
  final String _prefsKey = 'chatHistory_askQuestion';

  final List<String> _suggestionChips = [
    'What are common cold symptoms?',
    'Headache relief tips?',
    'When should I see a doctor for a cough?',
    'Information about seasonal allergies?',
  ];

  @override
  void initState() {
    super.initState();
    _loadChatHistory();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadChatHistory() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    final String? historyJson = prefs.getString(_prefsKey);

    if (historyJson != null) {
      try {
        final List<dynamic> decodedList = jsonDecode(historyJson);
        _messages.addAll(decodedList
            .map((json) => ChatMessage.fromJson(json as Map<String, dynamic>))
            .toList());
      } catch (e) {
        print("Error loading chat history: $e");
        // Handle error, maybe clear corrupted history
        await prefs.remove(_prefsKey);
      }
    }
    setState(() => _isLoading = false);
    _scrollToBottom();
  }

  Future<void> _saveChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String historyJson = jsonEncode(_messages.map((m) => m.toJson()).toList());
    await prefs.setString(_prefsKey, historyJson);
  }

  Future<void> _startNewChat() async {
    // Confirmation dialog
    final bool? confirmClear = await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Start New Chat?'), // Updated title
          content: const Text('This will clear the current conversation history.'), // Updated content
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Start New', style: TextStyle(color: Colors.red)), // Updated button text
            ),
          ],
        );
      },
    );

    if (confirmClear == true) {
       // Save the CURRENT chat before clearing (if not empty)
       // TODO: Implement saving the current chat with a unique ID/name
       // if (_messages.isNotEmpty) { ... save logic ... }

       // Clear the state for the new chat
       setState(() {
         _messages.clear();
         _isAiTyping = false;
       });
       
       // DON'T remove from prefs here - we want to keep old chats
       // final prefs = await SharedPreferences.getInstance();
       // await prefs.remove(_prefsKey);

       ScaffoldMessenger.of(context).showSnackBar(
         const SnackBar(content: Text('New chat started.')),
       );
       // TODO: Set _currentChatId = null (when multi-chat is implemented)
    }
  }

  void _sendMessage({String? messageText}) {
    final text = messageText ?? _textController.text.trim();
    if (text.isEmpty) return;

    _textController.clear();
    FocusScope.of(context).unfocus(); // Dismiss keyboard

    setState(() {
      _messages.add(ChatMessage(text: text, role: ChatMessageRole.user));
      _isAiTyping = true; // Show typing indicator
    });
    _scrollToBottom();
    _saveChatHistory(); // Save after adding user message

    _getAIResponse();
  }

  Future<void> _getAIResponse() async {
    try {
      // Pass relevant history (maybe limit length if needed by API)
      final responseText = await LLMService.getChatResponse(_messages);
      setState(() {
        _messages.add(ChatMessage(text: responseText, role: ChatMessageRole.ai));
      });
       _saveChatHistory(); // Save after adding AI message
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
            text: "Sorry, something went wrong: ${e.toString()}",
            role: ChatMessageRole.ai));
      });
       _saveChatHistory(); // Save error message too
    } finally {
      setState(() {
        _isAiTyping = false; // Hide typing indicator
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    // Slight delay to allow list view to update before scrolling
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Ask Cortico'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(color: colorScheme.surface.withOpacity(0.3)),
          ),
        ),
        systemOverlayStyle: SystemUiOverlayStyle(
           statusBarIconBrightness: theme.brightness == Brightness.dark ? Brightness.light : Brightness.dark,
           statusBarBrightness: theme.brightness,
        ),
        actions: [
           // Placeholder for Chat History
           IconButton(
             icon: const Icon(Icons.history_rounded),
             tooltip: 'Chat History',
             onPressed: () {
                // TODO: Implement navigation to Chat History screen
                 ScaffoldMessenger.of(context).showSnackBar(
                   const SnackBar(content: Text('Chat History - Coming Soon!')),
                 );
             },
           ),
           // New Chat Button (existing)
           IconButton(
             icon: const Icon(Icons.add_comment_outlined),
             tooltip: 'New Chat',
             onPressed: _messages.isEmpty && !_isAiTyping ? null : _startNewChat,
           ),
        ],
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        width: double.infinity,
        height: double.infinity,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
                        itemCount: _messages.length + (_isAiTyping ? 1 : 0), // Add space for typing indicator
                        itemBuilder: (context, index) {
                          if (_isAiTyping && index == _messages.length) {
                            return _buildMessageBubble(ChatMessage(text: '...', role: ChatMessageRole.ai), isTyping: true);
                          }
                          final message = _messages[index];
                          return _buildMessageBubble(message);
                        },
                      ),
              ),
              _buildTextInputArea(theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message, {bool isTyping = false}) {
    final theme = Theme.of(context);
    final isUser = message.role == ChatMessageRole.user;
    final alignment = isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bubbleThemeColor = isUser ? theme.colorScheme.primaryContainer : theme.colorScheme.secondaryContainer.withOpacity(0.8);
    final textColor = isUser ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSecondaryContainer;
    final BorderRadius messageBorderRadius = isUser
       ? const BorderRadius.only(topLeft: Radius.circular(18), topRight: Radius.circular(18), bottomLeft: Radius.circular(18))
       : const BorderRadius.only(topLeft: Radius.circular(18), topRight: Radius.circular(18), bottomRight: Radius.circular(18));

    Widget bubbleContent = Container(
       decoration: AppTheme.glassDecoration(
          color: bubbleThemeColor,
          borderRadius: 18.0,
          isDense: false,
       ),
       child: ClipRRect(
          borderRadius: messageBorderRadius,
          child: BackdropFilter( 
             filter: ImageFilter.blur(sigmaX: AppTheme.blurSigma, sigmaY: AppTheme.blurSigma),
             child: Container(
                 padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                 color: bubbleThemeColor.withOpacity(AppTheme.containerOpacity),
                 child: isTyping
                     ? FadeIn(duration: const Duration(milliseconds: 500), child: Text('Cortico is typing...', style: TextStyle(color: textColor.withOpacity(0.8))))
                     : Text(message.text, style: AppTheme.bodyStyle.copyWith(color: textColor, height: 1.4)),
               ), 
          ),
       ),
    );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      padding: isUser ? EdgeInsets.zero : const EdgeInsets.only(right: 40.0), // Indent AI message slightly
      child: Column(
        crossAxisAlignment: alignment,
        children: [
           bubbleContent // Display the bubble directly
        ],
      ),
    );
  }

  Widget _buildTextInputArea(ThemeData theme) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8.0, sigmaY: 8.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          color: theme.colorScheme.surface.withOpacity(0.5),
          child: Column(
             mainAxisSize: MainAxisSize.min,
            children: [
              if (_messages.isEmpty)
                 Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Wrap(
                       spacing: 8.0,
                       runSpacing: 4.0,
                       alignment: WrapAlignment.center, // Center align the chips
                       children: _suggestionChips.map((suggestion) => ActionChip(
                         label: Text(suggestion, style: theme.textTheme.bodySmall),
                         onPressed: () => _sendMessage(messageText: suggestion),
                         backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.7),
                         shape: StadiumBorder(side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.2))), 
                       )).toList(),
                    ),
                 ),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: AppTheme.glassDecoration(
                         color: theme.colorScheme.surfaceVariant,
                         borderRadius: 25.0,
                         isDense: true,
                      ),
                      child: ClipRRect(
                         borderRadius: BorderRadius.circular(25.0),
                         child: BackdropFilter(
                           filter: ImageFilter.blur(sigmaX: AppTheme.blurSigma, sigmaY: AppTheme.blurSigma),
                           child: Container(
                             color: theme.colorScheme.surfaceVariant.withOpacity(AppTheme.containerOpacity * 0.8),
                             child: TextField(
                               controller: _textController,
                               maxLines: null,
                               keyboardType: TextInputType.multiline,
                               textInputAction: TextInputAction.send,
                               onSubmitted: (value) => _sendMessage(),
                               style: TextStyle(color: theme.colorScheme.onSurface),
                               decoration: InputDecoration(
                                 hintText: 'Type your question...',
                                 border: InputBorder.none,
                                 hintStyle: TextStyle(color: theme.hintColor.withOpacity(0.7)),
                                 contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                               ),
                             ),
                           ),
                         ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  Container(
                     decoration: AppTheme.glassDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: 25.0,
                        isDense: false,
                     ),
                     child: ClipRRect(
                        borderRadius: BorderRadius.circular(25.0),
                        child: BackdropFilter(
                           filter: ImageFilter.blur(sigmaX: AppTheme.blurSigma, sigmaY: AppTheme.blurSigma),
                           child: Container(
                              color: theme.colorScheme.primary.withOpacity(AppTheme.containerOpacity),
                              child: IconButton(
                                 icon: Icon(Icons.send_rounded, color: theme.colorScheme.onPrimary),
                                 onPressed: _sendMessage,
                                 tooltip: 'Send Message',
                                 padding: const EdgeInsets.all(12),
                              ),
                           ),
                        ),
                     ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
} 