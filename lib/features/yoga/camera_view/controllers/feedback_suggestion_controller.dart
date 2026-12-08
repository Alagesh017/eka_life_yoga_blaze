import 'package:get/get.dart';
import '../../../../app/core/config/globals.dart';
import '../services/feedback_suggestion_services.dart';
import '../services/yoga_review_service.dart';
import '../models/feedback_suggestion_models.dart';

enum RatingOption { best, better, good }

class FeedbackSuggestionsController extends GetxController {
  final FeedbackSuggestionsService _suggestionsService;
  final YogaReviewService _yogaReviewService;

  FeedbackSuggestionsController({
    required FeedbackSuggestionsService suggestionsService,
    required YogaReviewService yogaReviewService,
  })  : _suggestionsService = suggestionsService,
        _yogaReviewService = yogaReviewService;

  final suggestions = <SuggestionChoice>[].obs;
  final loadingSuggestions = false.obs;
  final selectedSuggestionId = Rxn<int>();
  final suggestionOtherText = ''.obs;
  final selectedRating = Rxn<RatingOption>();
  final submitting = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    loadSuggestions();
  }

  Future<void> loadSuggestions({bool includeDeleted = false}) async {
    try {
      loadingSuggestions.value = true;
      final list = await _suggestionsService.fetchSuggestionChoices(
        includeDeleted: includeDeleted,
      );
      // Remove kOtherChoice if it exists in the list, we'll add it at the end
      final filteredList = list.where((e) => e.id != kOtherChoice.id).toList();
      // Add kOtherChoice at the end
      filteredList.add(kOtherChoice);
      suggestions.assignAll(filteredList);
      if (selectedSuggestionId.value != null &&
          !filteredList.any((e) => e.id == selectedSuggestionId.value)) {
        selectedSuggestionId.value = null;
        suggestionOtherText.value = '';
      }
    } catch (_) {
      suggestions.assignAll(const <SuggestionChoice>[kOtherChoice]);
    } finally {
      loadingSuggestions.value = false;
    }
  }

  void selectRating(RatingOption r) => selectedRating.value = r;

  void selectSuggestion(int id) {
    selectedSuggestionId.value = id;
    if (id != kOtherChoice.id) suggestionOtherText.value = '';
  }

  String? validateRating() =>
      selectedRating.value == null ? 'Please select a rating' : null;

  String _ratingForApi() {
    return switch (selectedRating.value) {
      RatingOption.best => 'best',
      RatingOption.better => 'better',
      RatingOption.good => 'good',
      _ => 'good',
    };
  }

  String _today() {
    final d = DateTime.now();
    String two(int n) => n < 10 ? '0$n' : '$n';
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  void resetForm() {
    selectedRating.value = null;
    selectedSuggestionId.value = null;
    suggestionOtherText.value = '';
    errorMessage.value = null;
    submitting.value = false;
    // keep 'suggestions' list; only selections are cleared
  }

  String buildComments() {
    final sug =
        suggestions.firstWhereOrNull((e) => e.id == selectedSuggestionId.value);
    final label = (sug?.id == kOtherChoice.id) ? 'Other' : (sug?.label ?? '');
    final details = suggestionOtherText.value.trim();
    final parts = <String>[];
    if (label.isNotEmpty) parts.add('Suggestion: $label');
    if (sug?.id == kOtherChoice.id && details.isNotEmpty) {
      parts.add('Details: $details');
    }
    return parts.join('\n');
  }

  Future<bool> submitYogaReviewMain({required String exerciseTitle}) async {
    final err = validateRating();
    if (err != null) {
      errorMessage.value = err;
      return false;
    }
    try {
      submitting.value = true;
      errorMessage.value = null;

      final email = (Globals.sharedPreferences.getString('email') ?? '').trim();
      if (email.isEmpty) {
        errorMessage.value = 'User not found. Please sign in again.';
        return false;
      }

      final comments = buildComments();

      await _yogaReviewService
          .addYogaReviewMain(
            userId: email,
            date: _today(),
            yogaName: exerciseTitle,
            rating: _ratingForApi(),
            comments: comments.isEmpty ? null : comments,
          )
          .timeout(const Duration(seconds: 15));

      return true;
    } catch (e) {
      errorMessage.value = 'Submit failed: $e';
      return false;
    } finally {
      submitting.value = false;
    }
  }

  Future<bool> submitLegacySingleText({required String exerciseTitle}) async {
    try {
      submitting.value = true;
      errorMessage.value = null;

      final parts = <String>[
        'Exercise: $exerciseTitle',
        'Rating: ${switch (selectedRating.value) {
          RatingOption.best => "Best",
          RatingOption.better => "Better",
          RatingOption.good => "Good",
          _ => "Unrated"
        }}',
      ];
      final sug = suggestions
          .firstWhereOrNull((e) => e.id == selectedSuggestionId.value);
      final label = (sug?.id == kOtherChoice.id) ? 'Other' : (sug?.label ?? '');
      final details = suggestionOtherText.value.trim();
      if (label.isNotEmpty) parts.add('Suggestion: $label');
      if (sug?.id == kOtherChoice.id && details.isNotEmpty) {
        parts.add('Details: $details');
      }

      await _suggestionsService.createFeedbackSuggestion(
          feedback: parts.join('\n'));
      return true;
    } catch (e) {
      errorMessage.value = 'Submit failed: $e';
      return false;
    } finally {
      submitting.value = false;
    }
  }
}
