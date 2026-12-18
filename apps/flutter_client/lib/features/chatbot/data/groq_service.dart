import 'package:cloud_functions/cloud_functions.dart';

class GroqService {
  Future<String> sendMessage(List<Map<String, String>> messages) async {
    final result = await FirebaseFunctions.instance
        .httpsCallable('generateChatCompletion')
        .call({'messages': messages});
    if (result.data is! String) {
      throw const FormatException('AI service returned an invalid response.');
    }
    return result.data as String;
  }
}
