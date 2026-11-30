import 'package:flutter_test/flutter_test.dart';
import 'package:language_coach_app/services/language_pack_20.dart';

void main() {
  test('All 20 languages have varied turns, nudges, non-repeating openings & grammar checks', () {
    const languages = [
      'Arabic', 'Chinese', 'Dutch', 'English', 'French',
      'German', 'Hindi', 'Indonesian', 'Italian', 'Japanese',
      'Korean', 'Portuguese', 'Russian', 'Sinhala', 'Spanish',
      'Swedish', 'Tamil', 'Thai', 'Turkish', 'Vietnamese',
    ];

    for (final lang in languages) {
      final b = LanguagePack20.resolve(lang);
      if (lang != 'English') {
        expect(b.code, isNot('en'), reason: '$lang fell back to English');
      }
      expect(b.dialogueTurns.length, greaterThanOrEqualTo(8));
      expect(b.nudges.length, greaterThanOrEqualTo(4));
      expect(b.dialogueTurns.map((t) => t.question).toSet().length, greaterThanOrEqualTo(8));
      expect(b.nudges.toSet().length, greaterThanOrEqualTo(4));

      final open1 = LanguagePack20.buildVariedOpeningQuestion(
        language: lang,
        defaultPrompt: 'Starter?',
        alternateQuestions: ['Alt 1?', 'Alt 2?'],
        lastUsedOpening: '',
      );
      final open2 = LanguagePack20.buildVariedOpeningQuestion(
        language: lang,
        defaultPrompt: 'Starter?',
        alternateQuestions: ['Alt 1?', 'Alt 2?'],
        lastUsedOpening: open1,
      );
      expect(open1, isNot(open2), reason: '$lang repeated the same opening!');
    }

    // Verify Offline Grammar Detection across all 20 languages
    final sampleErrors = <String, String>{
      'English': 'I am agree with you',
      'French': 'Je veux un café crème',
      'Spanish': 'Yo soy 20 años',
      'German': 'Ich habe 25 Jahre',
      'Italian': 'Sono 20 anni',
      'Portuguese': 'Eu sou 20 anos',
      'Japanese': 'tabeta',
      'Korean': '보고 싶어',
      'Chinese': '我是20岁',
      'Hindi': 'मेरे को यह पसंद है',
      'Tamil': 'நான் நேற்று போகிறேன்',
      'Sinhala': 'මම ඊයේ යනවා',
      'Arabic': 'أمس أذهب إلى العمل',
      'Russian': 'вчера я иду туда',
      'Turkish': 'dün gidiyorum',
      'Dutch': 'Ik heb 20 jaar',
      'Swedish': 'Jag har 20 år',
      'Indonesian': 'kemarin saya akan pergi',
      'Thai': 'เมื่อวานฉันจะไป',
      'Vietnamese': 'hôm qua tôi sẽ đi',
    };
    for (final entry in sampleErrors.entries) {
      final res = LanguagePack20.detectGrammarMistake(entry.value, entry.key);
      expect(res.hasCorrection, isTrue, reason: '${entry.key} failed to catch mistake: ${entry.value}');
      expect(res.correction.isNotEmpty, isTrue);
      expect(res.targetPhrase.isNotEmpty, isTrue);
    }

    expect(LanguagePack20.detectGrammarMistake("He don't play cricket", 'English').hasCorrection, isTrue);
    expect(LanguagePack20.detectGrammarMistake('Yesterday I go to Paris', 'English').hasCorrection, isTrue);
    expect(LanguagePack20.detectGrammarMistake("I didn't went there", 'English').hasCorrection, isTrue);
    expect(LanguagePack20.detectGrammarMistake('I can to do this', 'English').hasCorrection, isTrue);
    expect(LanguagePack20.detectGrammarMistake('I am very happy today.', 'English').hasCorrection, isFalse);
    expect(LanguagePack20.detectGrammarMistake('I would like a cup of tea.', 'English').hasCorrection, isFalse);

    // Verify 20-language incomplete connector detection for natural pause timing
    expect(LanguagePack20.endsWithIncompleteConnector('I went there because', 'English'), isTrue);
    expect(LanguagePack20.endsWithIncompleteConnector('මම ඊයේ ගියා නමුත්', 'Sinhala'), isTrue);
    expect(LanguagePack20.endsWithIncompleteConnector('நான் சென்றேன் ஆனால்', 'Tamil'), isTrue);
    expect(LanguagePack20.endsWithIncompleteConnector('私は昨日', 'Japanese'), isFalse);
    expect(LanguagePack20.endsWithIncompleteConnector('昨日は', 'Japanese'), isTrue);
  });
}
