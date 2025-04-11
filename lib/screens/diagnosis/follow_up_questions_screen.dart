import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_container.dart';
import '../../models/chief_complaint.dart';
import '../../services/llm_service.dart';
import 'diagnosis_result_screen.dart';

class FollowUpQuestionsScreen extends StatefulWidget {
  final List<ChiefComplaint> complaints;

  const FollowUpQuestionsScreen({
    super.key,
    required this.complaints,
  });

  @override
  State<FollowUpQuestionsScreen> createState() => _FollowUpQuestionsScreenState();
}

class _FollowUpQuestionsScreenState extends State<FollowUpQuestionsScreen> {
  List<String> _questions = [];
  final Map<String, TextEditingController> _answerControllers = {};
  final Map<String, String> _responses = {}; // To store final answers
  int _currentQuestionIndex = 0;
  bool _isLoading = true;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _loadQuestions();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _answerControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    setState(() => _isLoading = true);
    try {
      final questions = await LLMService.getFollowUpQuestions(widget.complaints);
      setState(() {
        _questions = questions;
        // Initialize controllers for each question
        for (var q in _questions) {
          _answerControllers[q] = TextEditingController();
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        // Provide default/fallback questions on error
        _questions = [
          'Are you experiencing any other symptoms not previously mentioned?',
          'Have you experienced this specific set of symptoms before?',
          'Does anything seem to trigger or worsen your symptoms?',
          'Have you tried any treatments or medications?',
        ];
         for (var q in _questions) {
          _answerControllers[q] = TextEditingController();
        }
        _isLoading = false;
      });
      // Consider showing an error message
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Could not load questions from AI: $e'))
         );
      }
    }
  }

  void _saveAndProceed() {
     // Save the current answer
     if (_currentQuestionIndex < _questions.length) {
       final currentQuestion = _questions[_currentQuestionIndex];
       _responses[currentQuestion] = _answerControllers[currentQuestion]?.text ?? '';
     }

    if (_currentQuestionIndex < _questions.length - 1) {
      _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
    } else {
      // All questions answered, move to diagnosis
      _navigateToDiagnosis();
    }
  }
  
  void _navigateToDiagnosis() {
     // Ensure all responses are captured before navigating
     _questions.asMap().forEach((index, q) { 
        _responses[q] = _answerControllers[q]?.text ?? '';
     });

    Navigator.pushReplacement( // Replace this screen
      context,
      MaterialPageRoute(
        builder: (context) => DiagnosisResultScreen(
          complaints: widget.complaints,
          responses: Map.from(_responses), // Pass a copy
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
                    : _buildQuestionPager(theme),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionPager(ThemeData theme) {
    return Column(
      children: [
        const SizedBox(height: 10),
        // Progress Indicator
         Padding(
           padding: const EdgeInsets.symmetric(vertical: 8.0),
           child: Text(
            'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
             style: AppTheme.captionStyle.copyWith(color: theme.colorScheme.secondary),
          ),
         ),
        LinearProgressIndicator(
          value: (_currentQuestionIndex + 1) / _questions.length,
          backgroundColor: AppTheme.mediumGrey,
        ),
       
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _questions.length,
            onPageChanged: (index) {
              setState(() {
                 _currentQuestionIndex = index;
              });
            },
            itemBuilder: (context, index) {
              return _buildQuestionCard(_questions[index], _answerControllers[_questions[index]]!, theme);
            },
          ),
        ),
        
        // Navigation
        _buildNavigationControls(theme),
      ],
    );
  }

  Widget _buildQuestionCard(String question, TextEditingController controller, ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      child: GlassContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              question,
              style: AppTheme.headingStyle.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'Your answer...',
                border: const OutlineInputBorder(),
                enabledBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: AppTheme.mediumGrey)
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: theme.colorScheme.primary)
                ),
              ),
              maxLines: 4,
              textInputAction: TextInputAction.done,
              style: AppTheme.bodyStyle,
              onSubmitted: (_) => _saveAndProceed(), // Allow submitting with keyboard done
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationControls(ThemeData theme) {
     return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        child: Row(
          mainAxisAlignment: _currentQuestionIndex > 0 
              ? MainAxisAlignment.spaceBetween 
              : MainAxisAlignment.end,
          children: [
            if (_currentQuestionIndex > 0)
              TextButton.icon(
                icon: const Icon(Icons.arrow_back_ios),
                label: const Text('Previous'),
                onPressed: () {
                  _pageController.previousPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
              ),
            
            ElevatedButton.icon(
              icon: Icon(
                _currentQuestionIndex == _questions.length - 1
                    ? Icons.check_circle_outline
                    : Icons.arrow_forward_ios,
              ),
              label: Text(
                _currentQuestionIndex == _questions.length - 1
                    ? 'View Diagnosis'
                    : 'Next',
              ),
              onPressed: _saveAndProceed,
            ),
          ],
        ),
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