import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_container.dart';
import '../../models/chief_complaint.dart';
import '../../services/llm_service.dart';
import 'diagnosis_result_screen.dart';

import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;

class FollowUpQuestionsScreen extends StatefulWidget {
  final List<ChiefComplaint> complaints;

  const FollowUpQuestionsScreen({
    super.key,
    required this.complaints,
  });

  @override
  State<FollowUpQuestionsScreen> createState() =>
      _FollowUpQuestionsScreenState();
}

class _FollowUpQuestionsScreenState extends State<FollowUpQuestionsScreen> {
  List<String> _questions = [];
  final Map<String, String> _responses = {};
  bool _isLoading = true;
  int _currentQuestionIndex = 0;

  final List<types.Message> _chatMessages = [];
  final types.User _user = const types.User(id: 'user');
  final types.User _bot = const types.User(id: 'bot');

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() {
      _isLoading = true;
      _chatMessages.clear();
      _questions.clear();
      _responses.clear();
      _currentQuestionIndex = 0;
    });

    try {
      final questions =
      await LLMService.getFollowUpQuestions(widget.complaints);

      setState(() {
        _questions = questions;
        _isLoading = false;
      });

      if (_questions.isNotEmpty) {
        _sendBotMessage(_questions.first);
      }
    } catch (e) {
      setState(() {
        _questions = [
          'Are you experiencing any other symptoms not previously mentioned?',
          'Have you experienced this specific set of symptoms before?',
          'Does anything seem to trigger or worsen your symptoms?',
          'Have you tried any treatments or medications?',
        ];
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load questions from AI: $e')),
        );
      }

      if (_questions.isNotEmpty) {
        _sendBotMessage(_questions.first);
      }
    }
  }

  void _sendBotMessage(String text) {
    final msg = types.TextMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      author: _bot,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      text: text,
    );

    setState(() {
      _chatMessages.insert(0, msg);
    });
  }

  void _handleSendPressed(types.PartialText partial) {
    final userMsg = types.TextMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      author: _user,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      text: partial.text,
    );

    setState(() {
      _chatMessages.insert(0, userMsg);
    });

    if (_currentQuestionIndex < _questions.length) {
      final currentQuestion = _questions[_currentQuestionIndex];
      _responses[currentQuestion] = partial.text;
    }

    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;

      if (_currentQuestionIndex < _questions.length - 1) {
        setState(() {
          _currentQuestionIndex++;
        });
        _sendBotMessage(_questions[_currentQuestionIndex]);
      } else {
        _navigateToDiagnosis();
      }
    });
  }

  void _navigateToDiagnosis() {
    for (final q in _questions) {
      _responses[q] = _responses[q] ?? '';
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => DiagnosisResultScreen(
          complaints: widget.complaints,
          responses: Map.from(_responses),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Additional Questions'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _questions.isEmpty
                ? _buildErrorState('No questions available.')
                : _buildChatLayout(theme),
          ),
        ),
      ),
    );
  }

  Widget _buildChatLayout(ThemeData theme) {
    return Column(
      children: [
        const SizedBox(height: 10),
        Text(
          'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
          style: AppTheme.captionStyle.copyWith(
            color: theme.colorScheme.secondary,
          ),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: (_currentQuestionIndex + 1) / _questions.length,
          backgroundColor: AppTheme.mediumGrey,
        ),
        const SizedBox(height: 16),
        Expanded(
          child: GlassContainer(
            padding: EdgeInsets.zero,
            child: Chat(
              messages: _chatMessages,
              onSendPressed: _handleSendPressed,
              user: _user,
              theme: DefaultChatTheme(
                primaryColor: theme.colorScheme.primary,
                backgroundColor: Colors.transparent,
                sentMessageBodyTextStyle: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
                receivedMessageBodyTextStyle: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 16,
                ),
                inputBackgroundColor:
                theme.colorScheme.surface.withOpacity(0.95),
                inputTextColor: theme.colorScheme.onSurface,
                inputTextDecoration: const InputDecoration(
                  border: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  enabledBorder: InputBorder.none,
                ),
                inputContainerDecoration: BoxDecoration(
                  color: theme.colorScheme.surface.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: theme.colorScheme.primary.withOpacity(0.4),
                    width: 1.6,
                  ),
                ),
                sendButtonIcon: Icon(
                  Icons.send_rounded,
                  color: theme.colorScheme.primary,
                  size: 25,
                ),
                messageBorderRadius: 18,
                inputPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                inputTextStyle: TextStyle(
                  fontSize: 15,
                  height: 1,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTheme.bodyStyle.copyWith(
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            onPressed: _loadQuestions,
          ),
        ],
      ),
    );
  }
}