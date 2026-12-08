import 'package:get/get.dart';

import '../../../../app/common/utils/text_encoding_utils.dart';


class SuggestionChoice {
  final int id;
  final String label;

  const SuggestionChoice({required this.id, required this.label});

  factory SuggestionChoice.fromJson(Map<String, dynamic> json) {
    return SuggestionChoice(
      id: (json['id'] ?? 0) as int,
      label: repairDisplayText((json['feedback'] ?? '').toString()),
    );
  }
}


const SuggestionChoice kOtherChoice = SuggestionChoice(id: -1, label: 'Other');


enum RatingOption { best, good, bad }

class FeedbackSuggestionsState {
  
  final feedbacks = <String>[].obs;        
  final loading = false.obs;               
  final error = RxnString();               

  
  final selectedRating = Rxn<RatingOption>(); 

  
  final suggestions = <SuggestionChoice>[].obs; 
  final selectedSuggestionId = Rxn<int>();      
  final suggestionOtherText = ''.obs;           
  final loadingSuggestions = false.obs;         

  
  final submitting = false.obs;                 
  final submitError = RxnString();              

  
  void clearList() {
    feedbacks.clear();
    loading.value = false;
    error.value = null;
  }

  void clearSelections() {
    selectedRating.value = null;
    selectedSuggestionId.value = null;
    suggestionOtherText.value = '';
    submitError.value = null;
  }

  void setSuggestions(List<SuggestionChoice> choices) {
    suggestions.assignAll(choices);             
    if (selectedSuggestionId.value != null &&
        !choices.any((e) => e.id == selectedSuggestionId.value)) {
      selectedSuggestionId.value = null;        
      suggestionOtherText.value = '';
    }
  }
}
