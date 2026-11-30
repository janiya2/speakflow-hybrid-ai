import 'dart:math';
import 'category_questions_20.dart';

/// Unified 20-Language Native Pack for SpeakFlow AI Mobile App
/// Provides:
/// 1. 8+ distinct non-repeating conversational (reply, question) turns per language
/// 2. 4 varied gentle silence nudges per language (never repeats same nudge)
/// 3. Dynamic opening generators across all 20 languages (never starts every call with the same question)
/// 4. Comprehensive offline grammar & politeness detection across major languages

class DialoguePair {
  final String reply;
  final String question;
  const DialoguePair({required this.reply, required this.question});
}

class OfflineGrammarMatch {
  final bool hasCorrection;
  final String original;
  final String correction;
  final String explanation;
  final String targetPhrase;

  const OfflineGrammarMatch({
    required this.hasCorrection,
    this.original = '',
    this.correction = '',
    this.explanation = '',
    this.targetPhrase = '',
  });
}

class NativeLanguageBundle {
  final String code;
  final List<DialoguePair> dialogueTurns;
  final List<String> nudges;
  final List<String> openingPrefixes;
  final String praise;
  final String praiseQuestion;
  final String grace;
  final String graceQuestion;
  final String wrapUp;
  final String errorFallback;
  final String sampleUtterance;
  final String Function(String phrase) retryTemplate;
  final String Function(String phrase) drillPromptTemplate;
  final String Function(String phrase) correctionPromptTemplate;

  const NativeLanguageBundle({
    required this.code,
    required this.dialogueTurns,
    required this.nudges,
    required this.openingPrefixes,
    required this.praise,
    required this.praiseQuestion,
    required this.grace,
    required this.graceQuestion,
    required this.wrapUp,
    required this.errorFallback,
    required this.sampleUtterance,
    required this.retryTemplate,
    required this.drillPromptTemplate,
    required this.correctionPromptTemplate,
  });

  List<String> get offlineReplies => dialogueTurns.map((t) => '${t.reply} ${t.question}').toList();
  String get defaultFollowUpQuestion => dialogueTurns.first.question;
}

class LanguagePack20 {
  static final Random _rand = Random();

  static final Map<String, NativeLanguageBundle> _bundles = {
    'ja': NativeLanguageBundle(
      code: 'ja',
      dialogueTurns: [
        DialoguePair(reply: 'なるほど、よく伝わりました！', question: '次に具体的に何をしたいですか？'),
        DialoguePair(reply: 'とても自然な日本語ですね！', question: '普段も同じような経験がありますか？'),
        DialoguePair(reply: '素敵な考え方ですね！', question: '一番印象に残っていることは何ですか？'),
        DialoguePair(reply: '分かりました、その通りですね！', question: 'もう少し詳しく教えていただけますか？'),
        DialoguePair(reply: '素晴らしい表現です！', question: '別の選択肢があるとしたら、どれを選びますか？'),
        DialoguePair(reply: 'おっしゃる通りです！', question: 'それについて友達はどう思いますか？'),
        DialoguePair(reply: 'すごく興味深いお話ですね！', question: '今後どのように活かしていきたいですか？'),
        DialoguePair(reply: 'なるほど、そういう見方もありますね！', question: '一番好きなポイントはどこですか？'),
      ],
      nudges: [
        '聞いていますよ！ゆっくり考えて、思いついたことから話してみてくださいね。',
        '大丈夫ですよ、間違えても全然平気です！短い一言からでも大丈夫ですよ。',
        'もし難しければ、まずは「はい」か「いいえ」から答えてみてくださいね！',
        'お時間のある時に、今一番気になっていることを教えていただけますか？',
      ],
      openingPrefixes: [
        'こんにちは！今日も楽しく日本語を練習しましょう。',
        'やあ！お話しできて嬉しいです。準備はいいですか？',
        'お疲れ様です！リラックスして自然な会話から始めましょう。',
        'ようこそ！今日はこのテーマでしっかり会話力を伸ばしましょう。',
      ],
      praise: '素晴らしい！完璧な発音です！ 🎉',
      praiseQuestion: '他にはいかがですか？',
      grace: 'よく頑張りました！大丈夫です、続けていきましょう！',
      graceQuestion: 'もっと教えてください！',
      wrapUp: '今日の通話練習時間は終了しました！素晴らしい練習ができましたね。結果を見てみましょう！',
      errorFallback: 'よく分かりました！他にはいかがですか？',
      sampleUtterance: 'コーヒーを一杯お願いします。',
      retryTemplate: (p) => '惜しいです！よく聞いてもう一度言ってみてください:「$p」',
      drillPromptTemplate: (p) => 'リピートしてください:「$p」',
      correctionPromptTemplate: (p) => '惜しいですね！日本語では「$p」と言います。リピートしてみてください！',
    ),
    'ko': NativeLanguageBundle(
      code: 'ko',
      dialogueTurns: [
        DialoguePair(reply: '잘 이해했어요! 정말 자연스럽게 말씀하셨네요.', question: '그 다음에는 무엇을 하고 싶으신가요?'),
        DialoguePair(reply: '좋은 의견이에요!', question: '예전에도 비슷한 경험이 있으신가요?'),
        DialoguePair(reply: '와, 정말 흥미로운 이야기네요!', question: '가장 기억에 남는 순간은 언제였나요?'),
        DialoguePair(reply: '그렇군요, 충분히 공감돼요.', question: '조금만 더 자세히 설명해 주실 수 있나요?'),
        DialoguePair(reply: '표현력이 정말 좋으시네요!', question: '만약 다시 선택할 수 있다면 어떤 걸 고르실 건가요?'),
        DialoguePair(reply: '맞아요, 저도 그렇게 생각해요!', question: '주변 친구들은 보통 어떻게 말하나요?'),
        DialoguePair(reply: '아주 명확하게 잘 말씀하셨어요.', question: '그 중에서 가장 좋아하는 부분은 무엇인가요?'),
        DialoguePair(reply: '네, 알겠습니다!', question: '앞으로의 계획은 어떻게 되시나요?'),
      ],
      nudges: [
        '듣고 있어요! 틀려도 괜찮으니 편하게 말씀해 주세요.',
        '천천히 생각하셔도 돼요! 짧은 문장부터 시작해 볼까요?',
        '어려우시다면 간단히 느낌부터 말씀해 주셔도 좋아요!',
        '지금 머릿속에 가장 먼저 떠오르는 단어가 무엇인가요?',
      ],
      openingPrefixes: [
        '안녕하세요! 오늘도 재미있게 한국어 연습해 봐요.',
        '반가워요! 오늘 대화가 정말 기대되네요.',
        '편안하게 숨 한 번 쉬고, 자연스럽게 시작해 볼까요?',
        '환영합니다! 오늘 주제에 대해 함께 이야기해 봐요.',
      ],
      praise: '아주 좋아요! 완벽한 발음이에요! 🎉',
      praiseQuestion: '더 이야기하고 싶은 것이 있으신가요?',
      grace: '좋은 시도였어요! 괜찮아요, 계속해서 이야기해 봐요!',
      graceQuestion: '더 자세히 말씀해 주세요!',
      wrapUp: '오늘 연습 통화 시간이 모두 끝났어요! 정말 잘하셨습니다. 결과를 확인해 볼까요?',
      errorFallback: '잘 이해했어요! 더 이야기하고 싶은 것이 있으신가요?',
      sampleUtterance: '따뜻한 아메리카노 한 잔 주세요.',
      retryTemplate: (p) => "아쉬워요! 잘 듣고 한 번 더 말해보세요: '$p'",
      drillPromptTemplate: (p) => "따라 해보세요: '$p'",
      correctionPromptTemplate: (p) => "좋은 시도였어요! 한국어로는 '$p'(이)라고 해요. 다시 따라 해보시겠어요?",
    ),
    'zh': NativeLanguageBundle(
      code: 'zh',
      dialogueTurns: [
        DialoguePair(reply: '我完全明白了，表达得很自然！', question: '接下来您打算怎么做呢？'),
        DialoguePair(reply: '这个想法很有意思！', question: '您以前有过类似的经历吗？'),
        DialoguePair(reply: '说得非常地道！', question: '这其中您最喜欢哪个部分？'),
        DialoguePair(reply: '很有道理，我同意您的看法。', question: '能再多分享一些细节吗？'),
        DialoguePair(reply: '您的进步真快！', question: '如果是和朋友一起，您会怎么安排？'),
        DialoguePair(reply: '好的，没问题！', question: '除此之外，您还有其他偏好吗？'),
        DialoguePair(reply: '听起来非常棒！', question: '这件事对您有什么特别的启发吗？'),
        DialoguePair(reply: '我理解您的意思了。', question: '您未来对此有什么计划？'),
      ],
      nudges: [
        '我在听呢！不用紧张，想到什么就说什么。',
        '慢慢来，哪怕只说一个词或短句也完全可以！',
        '您可以先告诉我您最简单的第一反应吗？',
        '别担心语法对错，勇敢说出来就是进步！',
      ],
      openingPrefixes: [
        '你好！很高兴今天能陪你一起练习中文。',
        '嗨！准备好开始今天轻松有趣的对话了吗？',
        '欢迎回来！我们放松心情，自然地聊一聊吧。',
        '今天的话题非常实用，让我们直接开始吧！',
      ],
      praise: '太棒了！发音非常标准！ 🎉',
      praiseQuestion: '您还想分享什么吗？',
      grace: '很好的尝试！别担心，我们继续练习吧！',
      graceQuestion: '请多告诉我一些！',
      wrapUp: '今天的通话练习时间结束了！您表现得太出色了。让我们看看您的成绩吧！',
      errorFallback: '我明白了！您还想说点什么吗？',
      sampleUtterance: '你好，请给我来一杯拿铁咖啡。',
      retryTemplate: (p) => "很接近了！仔细听并再试一次：'$p'",
      drillPromptTemplate: (p) => "请跟读：'$p'",
      correctionPromptTemplate: (p) => "很棒的尝试！中文里我们说：'$p'。你能跟我重复一遍吗？",
    ),
    'ar': NativeLanguageBundle(
      code: 'ar',
      dialogueTurns: [
        DialoguePair(reply: 'ممتاز، فهمت قصدك تماماً!', question: 'كيف تود أن نتابع الحديث بعد ذلك؟'),
        DialoguePair(reply: 'تعبير رائع وطبيعي جداً!', question: 'هل مررت بتجربة مشابهة من قبل؟'),
        DialoguePair(reply: 'أحسنت، فكرة جميلة حقاً!', question: 'ما أكثر شيء أعجبك في هذا الأمر؟'),
        DialoguePair(reply: 'هذا واضح جداً ومقنع.', question: 'هل يمكنك إخباري بمزيد من التفاصيل؟'),
        DialoguePair(reply: 'نطقك يتحسن بسرعة!', question: 'ماذا كنت ستفعل لو تغير الموقف؟'),
        DialoguePair(reply: 'بالتأكيد، أتفق معك تماماً!', question: 'ما خطتك للخطوة القادمة؟'),
        DialoguePair(reply: 'جميل جداً!', question: 'من الشخص الذي تحب مشاركة هذا معه؟'),
        DialoguePair(reply: 'رائع، استمر بهذا الأسلوب!', question: 'هل هناك خيار آخر تفضله عادةً؟'),
      ],
      nudges: [
        'أنا أستمع إليك! خذ وقتك ولا تقلق من الأخطاء.',
        'لا بأس، يمكنك البدء بجملة قصيرة جداً!',
        'فكر بهدوء، ما أول شيء يخطر ببالك الآن؟',
        'أنا هنا لمساعدتك، جرب أن تجيب بكلمات بسيطة.',
      ],
      openingPrefixes: [
        'مرحباً بك! يسعدني جداً التدرب معك اليوم.',
        'أهلاً! لنبدأ محادثة طبيعية وممتعة باللغة العربية.',
        'أهلاً وسهلاً! خذ نفساً عميقاً ولنبدأ هذا التمرين الرائع.',
        'مرحباً! هذا الموضوع شيق جداً، هل أنت مستعد؟',
      ],
      praise: 'رائع! نطقك ممتاز جداً! 🎉',
      praiseQuestion: 'ما الذي ترغب في التحدث عنه أيضاً؟',
      grace: 'محاولة رائعة! لا تقلق، سنتعلمها معاً. دعنا نواصل حديثنا!',
      graceQuestion: 'أخبرني بالمزيد!',
      wrapUp: 'انتهى وقت تدريبنا لهذا اليوم! لقد قمت بعمل رائع حقاً. لنستعرض نتائجك الآن!',
      errorFallback: 'فهمت عليك! ما الذي ترغب في قوله أيضاً؟',
      sampleUtterance: 'أود طلب فنجان قهوة من فضلك.',
      retryTemplate: (p) => "قريب جداً! استمع جيداً وحاول مرة أخرى: '$p'",
      drillPromptTemplate: (p) => "من فضلك كرر: '$p'",
      correctionPromptTemplate: (p) => "محاولة جيدة! باللغة العربية نقول: '$p'. هل يمكنك تكرار ذلك معي؟",
    ),
    'es': NativeLanguageBundle(
      code: 'es',
      dialogueTurns: [
        DialoguePair(reply: '¡Muy bien! Te he entendido perfectamente.', question: '¿Qué te gustaría hacer a continuación?'),
        DialoguePair(reply: '¡Suena muy natural y fluido!', question: '¿Has tenido alguna experiencia parecida antes?'),
        DialoguePair(reply: '¡Excelente punto de vista!', question: '¿Qué es lo que más te gusta de esa idea?'),
        DialoguePair(reply: '¡Claro que sí, tienes toda la razón!', question: '¿Podrías contarme un poco más de detalle?'),
        DialoguePair(reply: '¡Qué buena respuesta!', question: '¿Y cómo reaccionarías si la situación cambiara?'),
        DialoguePair(reply: 'Entendido perfectamente.', question: '¿Cuál sería tu opción favorita en este caso?'),
        DialoguePair(reply: '¡Me encanta cómo lo expresaste!', question: '¿Con qué frecuencia sueles practicar o hacer esto?'),
        DialoguePair(reply: '¡Buen trabajo!', question: '¿Qué más te gustaría añadir sobre este tema?'),
      ],
      nudges: [
        '¡Te estoy escuchando! Tómate tu tiempo y responde cuando quieras.',
        'No te preocupes por cometer errores, ¡intenta con una frase corta!',
        '¿Qué es lo primero que se te viene a la mente ahora mismo?',
        'Tómalo con calma, estoy aquí para ayudarte. ¿Qué opinas?',
      ],
      openingPrefixes: [
        '¡Hola! Qué alegría practicar español contigo hoy.',
        '¡Buenas! Vamos a tener una conversación muy natural y divertida.',
        '¡Bienvenido! Relájate y charlemos como si estuviéramos ahí mismo.',
        '¡Qué gusto escucharte! Empecemos con este escenario práctico.',
      ],
      praise: '¡Genial! ¡Pronunciación perfecta! 🎉',
      praiseQuestion: '¿Qué más te gustaría compartir?',
      grace: '¡Buen intento! No te preocupes, lo dominarás la próxima vez. ¡Sigamos!',
      graceQuestion: '¡Cuéntame más!',
      wrapUp: '¡Nuestro tiempo de práctica ha concluido! Hiciste un trabajo increíble hoy. ¡Veamos tus resultados!',
      errorFallback: '¡Entendido! ¿Qué más te gustaría decir?',
      sampleUtterance: 'Quisiera un café con leche, por favor.',
      retryTemplate: (p) => "¡Muy cerca! Escucha atentamente: '$p'. ¡Inténtalo una vez más!",
      drillPromptTemplate: (p) => "Por favor repite: '$p'",
      correctionPromptTemplate: (p) => "¡Buen intento! En español decimos: '$p'. ¿Puedes repetirlo conmigo?",
    ),
    'fr': NativeLanguageBundle(
      code: 'fr',
      dialogueTurns: [
        DialoguePair(reply: "Très bien, j'ai parfaitement compris !", question: 'Que souhaitez-vous faire ou commander ensuite ?'),
        DialoguePair(reply: "C'est très clair et naturel !", question: "Avez-vous l'habitude de vivre ce genre de situation ?"),
        DialoguePair(reply: "Excellent choix, j'adore votre façon de le dire !", question: "Qu'est-ce qui vous plaît le plus dans cette option ?"),
        DialoguePair(reply: "Parfait, c'est noté avec plaisir !", question: 'Souhaitez-vous ajouter un petit détail ou une préférence ?'),
        DialoguePair(reply: 'Votre accent devient de plus en plus fluide !', question: 'Et comment réagiriez-vous si cela changeait ?'),
        DialoguePair(reply: "C'est une excellente idée !", question: 'Pouvez-vous m’expliquer pourquoi vous préférez cela ?'),
        DialoguePair(reply: "Tout à fait d'accord avec vous !", question: "Quel est votre prochain objectif aujourd'hui ?"),
        DialoguePair(reply: "C'est un plaisir de vous écouter !", question: 'Y a-t-il autre chose que vous aimeriez partager ?'),
      ],
      nudges: [
        'Je vous écoute ! Prenez votre temps et dites-moi ce que vous en pensez.',
        "N'ayez aucune crainte de faire des erreurs, essayez même une phrase courte !",
        "Quelle est la première réponse qui vous vient à l'esprit ?",
        'Tout va bien, prenez votre temps. Voulez-vous que je reformule plus simplement ?',
      ],
      openingPrefixes: [
        'Bonjour ! Je suis ravi de pratiquer le français avec vous aujourd’hui.',
        'Salut ! Plongeons tout de suite dans cette conversation réaliste.',
        'Bienvenue ! Détendez-vous et parlons naturellement comme à Paris.',
        'Enchanté de vous retrouver ! Commençons sans attendre.',
      ],
      praise: 'Magnifique ! Prononciation parfaite ! 🎉',
      praiseQuestion: "Que souhaitez-vous partager d'autre ?",
      grace: 'Bel effort ! Ne vous inquiétez pas, vous maîtriserez cela la prochaine fois. Continuons !',
      graceQuestion: "Dites-m'en plus !",
      wrapUp: 'Notre temps de pratique est terminé ! Vous avez fait du très bon travail aujourd’hui. Voyons vos résultats !',
      errorFallback: "J'ai bien compris ! Que souhaitez-vous dire d'autre ?",
      sampleUtterance: "Je voudrais un café crème, s'il vous plaît.",
      retryTemplate: (p) => "Vous y êtes presque ! Écoutez bien : '$p'. Essayez encore une fois !",
      drillPromptTemplate: (p) => "Veuillez répéter : '$p'",
      correctionPromptTemplate: (p) => "Bon essai ! En français, on dit : '$p'. Peux-tu répéter avec moi ?",
    ),
    'de': NativeLanguageBundle(
      code: 'de',
      dialogueTurns: [
        DialoguePair(reply: 'Sehr gut, das habe ich genau verstanden!', question: 'Was möchten Sie als Nächstes tun?'),
        DialoguePair(reply: 'Das klingt wirklich natürlich und flüssig!', question: 'Haben Sie das schon einmal erlebt?'),
        DialoguePair(reply: 'Eine großartige Ansicht!', question: 'Was gefällt Ihnen daran besonders gut?'),
        DialoguePair(reply: 'Verstanden, das macht absolut Sinn.', question: 'Könnten Sie mir noch ein Beispiel dazu nennen?'),
        DialoguePair(reply: 'Ihre Aussprache klingt sehr sicher!', question: 'Welche Alternative würden Sie sonst wählen?'),
        DialoguePair(reply: 'Das ist ein spannender Punkt!', question: 'Wie gehen Sie normalerweise in solchen Situationen vor?'),
        DialoguePair(reply: 'Wunderbar formuliert!', question: 'Haben Sie noch weitere Wünsche oder Fragen dazu?'),
        DialoguePair(reply: 'Ja, da stimme ich völlig zu!', question: 'Wie geht Ihre Geschichte weiter?'),
      ],
      nudges: [
        'Ich höre Ihnen zu! Lassen Sie sich ruhig Zeit.',
        'Keine Angst vor Fehlern — fangen Sie einfach mit einem kurzen Satz an!',
        'Was fällt Ihnen als Erstes zu dieser Situation ein?',
        'Alles gut, nehmen Sie sich einen Moment. Soll ich die Frage anders stellen?',
      ],
      openingPrefixes: [
        'Hallo! Schön, heute mit Ihnen Deutsch zu üben.',
        'Guten Tag! Lassen Sie uns direkt in ein natürliches Gespräch starten.',
        'Willkommen! Machen wir eine lockere, praxisnahe Übung zusammen.',
        'Freut mich sehr! Sind Sie bereit für unser heutiges Szenario?',
      ],
      praise: 'Wunderbar! Perfekte Aussprache! 🎉',
      praiseQuestion: 'Was möchten Sie noch teilen?',
      grace: 'Guter Versuch! Keine Sorge, beim nächsten Mal klappt es. Machen wir weiter!',
      graceQuestion: 'Erzählen Sie mir mehr!',
      wrapUp: 'Unsere Übungszeit ist um! Sie haben heute großartige Arbeit geleistet. Sehen wir uns Ihre Ergebnisse an!',
      errorFallback: 'Verstanden! Was möchten Sie sonst noch sagen?',
      sampleUtterance: 'Ich hätte gerne einen Kaffee, bitte.',
      retryTemplate: (p) => "Ganz nah dran! Hören Sie genau hin: '$p'. Versuchen Sie es noch einmal!",
      drillPromptTemplate: (p) => "Bitte wiederholen Sie: '$p'",
      correctionPromptTemplate: (p) => "Guter Versuch! Auf Deutsch sagen wir: '$p'. Kannst du das nachsprechen?",
    ),
    'it': NativeLanguageBundle(
      code: 'it',
      dialogueTurns: [
        DialoguePair(reply: 'Benissimo, ho capito perfettamente!', question: 'Cosa ti piacerebbe fare adesso?'),
        DialoguePair(reply: 'Suona molto naturale ed elegante!', question: 'Hai già avuto un’esperienza simile?'),
        DialoguePair(reply: 'Ottimo punto di vista!', question: 'Qual è la cosa che preferisci di più?'),
        DialoguePair(reply: 'Chiarissimo, ha molto senso!', question: 'Potresti raccontarmi qualche dettaglio in più?'),
        DialoguePair(reply: 'Stai parlando con molta sicurezza!', question: "E se dovessi scegliere un'alternativa?"),
        DialoguePair(reply: "Perfetto, sono proprio d'accordo!", question: 'Come ti organizzi di solito in questi casi?'),
        DialoguePair(reply: 'Bellissima risposta!', question: "C'è qualcos'altro che vorresti aggiungere?"),
        DialoguePair(reply: 'Fantastico!', question: 'Qual è il prossimo passo secondo te?'),
      ],
      nudges: [
        'Ti sto ascoltando! Prenditi il tuo tempo e rispondi con calma.',
        'Non temere di sbagliare, inizia pure con una frase breve!',
        'Qual è la prima cosa che ti viene in mente?',
        'Tutto bene, siamo qui per fare pratica. Vuoi che ripeta la domanda?',
      ],
      openingPrefixes: [
        'Ciao! Che bello esercitarci in italiano oggi.',
        'Buongiorno! Iniziamo subito una conversazione naturale e piacevole.',
        'Benvenuto! Rilassati e chiacchieriamo come in un vero incontro.',
        'Piacere mio! Cominciamo questo nuovo scenario insieme.',
      ],
      praise: 'Fantastico! Pronuncia perfetta! 🎉',
      praiseQuestion: "Cos'altro vorresti condividere?",
      grace: 'Ottimo tentativo! Non preoccuparti, ci riuscirai la prossima volta. Continuiamo!',
      graceQuestion: 'Raccontami di più!',
      wrapUp: 'Il nostro tempo di pratica è terminato! Hai fatto un ottimo lavoro oggi. Vediamo i tuoi risultati!',
      errorFallback: "Ho capito! Cos'altro vorresti dire?",
      sampleUtterance: 'Vorrei un caffè macchiato, per favore.',
      retryTemplate: (p) => "Ci sei quasi! Ascolta bene: '$p'. Prova ancora una volta!",
      drillPromptTemplate: (p) => "Per favore ripeti: '$p'",
      correctionPromptTemplate: (p) => "Ottimo tentativo! In italiano diciamo: '$p'. Puoi ripeterlo con me?",
    ),
    'pt': NativeLanguageBundle(
      code: 'pt',
      dialogueTurns: [
        DialoguePair(reply: 'Muito bem, entendi perfeitamente!', question: 'O que você gostaria de fazer em seguida?'),
        DialoguePair(reply: 'Soa muito natural e espontâneo!', question: 'Você já passou por uma situação parecida?'),
        DialoguePair(reply: 'Excelente ideia!', question: 'O que você mais gosta nessa escolha?'),
        DialoguePair(reply: 'Faz todo sentido!', question: 'Você poderia me dar mais um detalhe sobre isso?'),
        DialoguePair(reply: 'Sua pronúncia está ótima!', question: 'Qual seria a sua segunda opção?'),
        DialoguePair(reply: 'Concordo plenamente!', question: 'Como você costuma lidar com isso no dia a dia?'),
        DialoguePair(reply: 'Muito bom!', question: 'Gostaria de acrescentar mais alguma coisa?'),
        DialoguePair(reply: 'Perfeito!', question: 'Para onde vamos a partir daqui?'),
      ],
      nudges: [
        'Estou ouvindo! Fique à vontade para responder quando estiver pronto.',
        'Sem pressa e sem medo de errar — tente uma frase bem curtinha!',
        'Qual é a primeira resposta que vem à sua mente?',
        "Tudo bem, estou aqui para ajudar. Quer tentar responder com 'sim' ou 'não' primeiro?",
      ],
      openingPrefixes: [
        'Olá! Que ótimo praticar português com você hoje.',
        'Oi! Vamos ter uma conversa bem natural e leve agora.',
        'Seja bem-vindo! Relaxe e vamos conversar como amigos.',
        'Que bom falar com você! Vamos começar este cenário prático.',
      ],
      praise: 'Incrível! Pronúncia perfeita! 🎉',
      praiseQuestion: 'O que mais você gostaria de compartilhar?',
      grace: 'Bom esforço! Não se preocupe, você vai dominar na próxima. Vamos continuar!',
      graceQuestion: 'Conte-me mais!',
      wrapUp: 'Nosso tempo de prática terminou! Você fez um trabalho incrível hoje. Vamos ver seus resultados!',
      errorFallback: 'Entendi! O que mais você gostaria de dizer?',
      sampleUtterance: 'Eu gostaria de um café com leite, por favor.',
      retryTemplate: (p) => "Quase lá! Ouça com atenção: '$p'. Tente mais uma vez!",
      drillPromptTemplate: (p) => "Por favor, repita: '$p'",
      correctionPromptTemplate: (p) => "Boa tentativa! Em português dizemos: '$p'. Pode repetir comigo?",
    ),
    'ru': NativeLanguageBundle(
      code: 'ru',
      dialogueTurns: [
        DialoguePair(reply: 'Отлично, я вас прекрасно понял!', question: 'Что бы вы хотели сделать дальше?'),
        DialoguePair(reply: 'Звучит очень естественно!', question: 'У вас уже был похожий опыт раньше?'),
        DialoguePair(reply: 'Замечательная мысль!', question: 'Что вам нравится в этом больше всего?'),
        DialoguePair(reply: 'Да, это звучит очень логично.', question: 'Не могли бы вы рассказать немного подробнее?'),
        DialoguePair(reply: 'Вы говорите всё увереннее!', question: 'Какой другой вариант вы бы рассмотрели?'),
        DialoguePair(reply: 'Совершенно с вами согласен!', question: 'Как вы обычно поступаете в такой ситуации?'),
        DialoguePair(reply: 'Хорошо сформулировано!', question: 'Что бы вы хотели добавить к этому?'),
        DialoguePair(reply: 'Понятно!', question: 'Какой будет наш следующий шаг?'),
      ],
      nudges: [
        'Я вас слушаю! Не спешите и поделитесь своими мыслями.',
        'Не бойтесь ошибиться — попробуйте сказать хотя бы короткую фразу!',
        'Что первым приходит вам в голову по этому поводу?',
        'Всё в порядке, я здесь. Хотите, я задам вопрос немного проще?',
      ],
      openingPrefixes: [
        'Привет! Рад попрактиковаться с вами в русском языке сегодня.',
        'Здравствуйте! Давайте начнём живой и естественный разговор.',
        'Добро пожаловать! Расслабьтесь и представьте себя в этой ситуации.',
        'Отлично, начинаем! Готовы к сегодняшнему диалогу?',
      ],
      praise: 'Замечательно! Идеальное произношение! 🎉',
      praiseQuestion: 'Что бы вы ещё хотели добавить?',
      grace: 'Хорошая попытка! Не переживайте, в следующий раз всё получится. Продолжаем!',
      graceQuestion: 'Расскажите подробнее!',
      wrapUp: 'Наше время практики подошло к концу! Вы сегодня отлично поработали. Давайте посмотрим ваши результаты!',
      errorFallback: 'Я вас понял! Что бы вы ещё хотели сказать?',
      sampleUtterance: 'Я хотел бы заказать чашку кофе, пожалуйста.',
      retryTemplate: (p) => "Очень близко! Послушайте внимательно: '$p'. Попробуйте ещё раз!",
      drillPromptTemplate: (p) => "Пожалуйста, повторите: '$p'",
      correctionPromptTemplate: (p) => "Хорошая попытка! По-русски мы говорим: '$p'. Повторите за мной, пожалуйста?",
    ),
    'hi': NativeLanguageBundle(
      code: 'hi',
      dialogueTurns: [
        DialoguePair(reply: 'बहुत बढ़िया, मैं आपकी बात पूरी तरह समझ गया!', question: 'आगे आप क्या करना चाहेंगे?'),
        DialoguePair(reply: 'यह बहुत स्वाभाविक और स्पष्ट लगा!', question: 'क्या आपको पहले भी ऐसा अनुभव हुआ है?'),
        DialoguePair(reply: 'बहुत अच्छा विचार है!', question: 'इसमें आपको सबसे ज़्यादा क्या पसंद आया?'),
        DialoguePair(reply: 'बिल्कुल सही कहा आपने!', question: 'क्या आप इसके बारे में थोड़ा और विस्तार से बता सकते हैं?'),
        DialoguePair(reply: 'आपका आत्मविश्वास शानदार है!', question: 'अगर आपके पास दूसरा विकल्प होता, तो आप क्या चुनते?'),
        DialoguePair(reply: 'समझ गया, बहुत अच्छी बात है!', question: 'आम तौर पर आप ऐसी स्थिति में क्या करते हैं?'),
        DialoguePair(reply: 'वाह, बहुत बढ़िया जवाब!', question: 'क्या आप इसमें कुछ और जोड़ना चाहेंगे?'),
        DialoguePair(reply: 'अच्छा लगा सुनकर!', question: 'अब आपका अगला कदम क्या होगा?'),
      ],
      nudges: [
        'मैं सुन रहा हूँ! आराम से अपने विचार साझा करें।',
        'गलती होने की चिंता न करें — छोटे से वाक्य से शुरू करें!',
        'अभी आपके मन में पहला विचार क्या आ रहा है?',
        'कोई बात नहीं, समय लीजिए। क्या मैं प्रश्न को आसान शब्दों में पूछूँ?',
      ],
      openingPrefixes: [
        'नमस्ते! आज आपके साथ हिंदी का अभ्यास करके बहुत खुशी हो रही है।',
        'आइए, आज एक बिल्कुल स्वाभाविक बातचीत शुरू करते हैं।',
        'स्वागत है! आराम से बोलें और इस स्थिति की कल्पना करें।',
        'चलिए आज के विषय पर मज़ेदार चर्चा शुरू करते हैं!',
      ],
      praise: 'शानदार! बिल्कुल सही उच्चारण! 🎉',
      praiseQuestion: 'आप और क्या साझा करना चाहेंगे?',
      grace: 'अच्छा प्रयास! चिंता न करें, अगली बार आप इसे और बेहतर बोलेंगे। चलिए आगे बढ़ते हैं!',
      graceQuestion: 'मुझे थोड़ा और बताएं!',
      wrapUp: 'आज का अभ्यास समय समाप्त हो गया है! आपने बहुत अच्छा काम किया। आइए आपके परिणाम देखें!',
      errorFallback: 'मैं समझ गया! आप और क्या कहना चाहेंगे?',
      sampleUtterance: 'कृपया मुझे एक कप कॉफ़ी दीजिए।',
      retryTemplate: (p) => "बहुत करीब! ध्यान से सुनें और फिर से कोशिश करें: '$p'",
      drillPromptTemplate: (p) => "कृपया दोहराएं: '$p'",
      correctionPromptTemplate: (p) => "अच्छा प्रयास! हिंदी में हम कहते हैं: '$p'। क्या आप मेरे साथ दोहरा सकते हैं?",
    ),
    'ta': NativeLanguageBundle(
      code: 'ta',
      dialogueTurns: [
        DialoguePair(reply: 'மிக நன்று, நீங்கள் சொன்னது தெளிவாகப் புரிந்தது!', question: 'அடுத்து நீங்கள் என்ன செய்ய விரும்புகிறீர்கள்?'),
        DialoguePair(reply: 'மிகவும் இயல்பாகப் பேசினீர்கள்!', question: 'இதற்கு முன் இதே போன்ற அனுபவம் உங்களுக்கு இருந்ததா?'),
        DialoguePair(reply: 'சிறப்பான கருத்து!', question: 'இதில் உங்களுக்கு மிகவும் பிடித்த விஷயம் எது?'),
        DialoguePair(reply: 'சரியாகச் சொன்னீர்கள்!', question: 'இதைப்பற்றி இன்னும் கொஞ்சம் விவரமாகச் சொல்ல முடியுமா?'),
        DialoguePair(reply: 'உங்கள் தமிழ் உச்சரிப்பு அருமையாக உள்ளது!', question: 'வேறொரு வாய்ப்பு இருந்தால் நீங்கள் எதைத் தேர்ந்தெடுப்பீர்கள்?'),
        DialoguePair(reply: 'புரிந்தது, நல்ல முடிவு!', question: 'சாதாரணமாக இப்படிப்பட்ட நேரத்தில் நீங்கள் என்ன செய்வீர்கள்?'),
        DialoguePair(reply: 'மிகவும் சுவாரசியமாக இருக்கிறது!', question: 'இதைப் பற்றி வேறு ஏதாவது சொல்ல விரும்புகிறீர்களா?'),
        DialoguePair(reply: 'நல்லது!', question: 'உங்கள் அடுத்த திட்டம் என்ன?'),
      ],
      nudges: [
        'நான் கேட்டுக்கொண்டிருக்கிறேன்! தயங்காமல் உங்கள் கருத்தைச் சொல்லுங்கள்.',
        'தவறுகளைப் பற்றி கவலைப்படாதீர்கள் — ஒரு சின்ன வாக்கியத்தில் தொடங்குங்கள்!',
        'இப்போது உங்கள் மனதில் முதலில் தோன்றும் பதில் என்ன?',
        'பரவாயில்லை, மெதுவாகச் சிந்தித்துப் பேசுங்கள். நான் வேறு விதமாகக் கேட்கட்டுமா?',
      ],
      openingPrefixes: [
        'வணக்கம்! இன்று உங்களுடன் தமிழில் உரையாடுவதில் மிகவும் மகிழ்ச்சி.',
        'வாருங்கள், இன்று இயல்பான ஒரு உரையாடலைத் தொடங்குவோம்.',
        'நல்வரவு! நிதானமாகவும் நம்பிக்கையுடனும் பேசத் தொடங்குங்கள்.',
        'சரி, இன்றைய சூழலுக்கு ஏற்ப நமது பயிற்சியை ஆரம்பிக்கலாமா?',
      ],
      praise: 'அருமை! மிகச் சரியான உச்சரிப்பு! 🎉',
      praiseQuestion: 'வேறென்ன சொல்ல விரும்புகிறீர்கள்?',
      grace: 'நல்ல முயற்சி! கவலைப்படாதீர்கள், தொடர்ந்து பேசுவோம்!',
      graceQuestion: 'இன்னும் கொஞ்சம் சொல்லுங்கள்!',
      wrapUp: 'இன்றைய பயிற்சி நேரம் முடிவடைந்தது! நீங்கள் மிகச் சிறப்பாகப் பேசினீர்கள். உங்கள் முடிவுகளைப் பார்ப்போம்!',
      errorFallback: 'புரிந்தது! வேறென்ன சொல்ல விரும்புகிறீர்கள்?',
      sampleUtterance: 'தயவுசெய்து எனக்கு ஒரு காபி கொடுங்கள்.',
      retryTemplate: (p) => "மிகவும் நெருங்கிவிட்டீர்கள்! கவனமாகக் கேட்டு மீண்டும் சொல்லுங்கள்: '$p'",
      drillPromptTemplate: (p) => "திரும்பச் சொல்லுங்கள்: '$p'",
      correctionPromptTemplate: (p) => "நல்ல முயற்சி! தமிழில் நாம் '$p' என்று சொல்வோம். அதைத் திரும்பச் சொல்ல முடியுமா?",
    ),
    'si': NativeLanguageBundle(
      code: 'si',
      dialogueTurns: [
        DialoguePair(reply: 'හොඳයි, මට පැහැදිලිව තේරුණා!', question: 'ඊළඟට ඔබ කරන්න කැමති මොකක්ද?'),
        DialoguePair(reply: 'ඔබේ අදහස හරිම ස්වභාවිකයි!', question: 'මීට කලින් මේ වගේ අත්දැකීමක් තිබිලා තියෙනවද?'),
        DialoguePair(reply: 'නියම අදහසක්!', question: 'ඒකෙන් ඔබ වැඩියෙන්ම කැමති මොන කොටසටද?'),
        DialoguePair(reply: 'හරිම පැහැදිලියි!', question: 'මේ ගැන තව ටිකක් විස්තර කරන්න පුළුවන්ද?'),
        DialoguePair(reply: 'ඔබ හරිම විශ්වාසයෙන් කතා කරනවා!', question: 'වෙනත් විකල්පයක් තිබුණා නම් ඔබ මොකක්ද තෝරගන්නේ?'),
        DialoguePair(reply: 'ඇත්තටම මමත් ඒකට එකඟයි!', question: 'සාමාන්‍යයෙන් ඔබ මේ වගේ වෙලාවට මොකද කරන්නේ?'),
        DialoguePair(reply: 'හරිම රසවත් කතාවක්!', question: 'ඒ ගැන තව මොනවද එකතු කරන්න තියෙන්නේ?'),
        DialoguePair(reply: 'ස්තූතියි, මට තේරුණා!', question: 'ඔබේ ඊළඟ සැලැස්ම මොකක්ද?'),
      ],
      nudges: [
        'මම අහගෙන ඉන්නේ! සන්සුන්ව ඔබේ අදහස කියන්න.',
        'වැරදීම් ගැන බය වෙන්න එපා — පොඩි වාක්‍යයකින් පටන් ගමු!',
        'දැන්ම ඔබේ හිතට එන පළමු අදහස මොකක්ද?',
        'කලබල නැතුව කල්පනා කරලා කියන්න. මම ප්‍රශ්නය තව සරල කරන්නද?',
      ],
      openingPrefixes: [
        'ආයුබෝවන්! අද ඔබ එක්ක සිංහලෙන් පුහුණු වෙන්න ලැබීම සතුටක්.',
        'හෙලෝ! අපි ස්වභාවිකවම මේ සංවාදය පටන් ගමු.',
        'සාදරයෙන් පිළිගන්නවා! සැහැල්ලුවෙන් කතා කරන්න පටන් ගන්න.',
        'හරි, අද මාතෘකාව ගැන අපි උද්යෝගයෙන් කතා කරමු!',
      ],
      praise: 'ඉතා විශිෂ්ටයි! නිවැරදි උච්චාරණය! 🎉',
      praiseQuestion: 'ඔබට තව මොනවද කියන්න තියෙන්නේ?',
      grace: 'හොඳ උත්සාහයක්! බයවෙන්න එපා, අපි දිගටම කරමු!',
      graceQuestion: 'තව ටිකක් විස්තර කරන්න!',
      wrapUp: 'අද අපේ පුහුණු කාලය අවසන්! ඔබ අද හරිම හොඳින් කතා කළා. දැන් ඔබේ ප්‍රතිඵල බලමු!',
      errorFallback: 'මට තේරුණා! ඔබට තව මොනවද කියන්න තියෙන්නේ?',
      sampleUtterance: 'කරුණාකර මට කෝපි එකක් දෙන්න.',
      retryTemplate: (p) => "ඉතා ආසන්නයි! හොඳින් අහලා ආයෙත් කියලා බලන්න: '$p'",
      drillPromptTemplate: (p) => "කරුණාකර ආයෙත් කියන්න: '$p'",
      correctionPromptTemplate: (p) => "හොඳ උත්සාහයක්! සිංහලෙන් අපි කියන්නේ: '$p'. මාත් එක්ක ආයෙත් කියන්න පුළුවන්ද?",
    ),
    'nl': NativeLanguageBundle(
      code: 'nl',
      dialogueTurns: [
        DialoguePair(reply: 'Heel goed, dat klinkt duidelijk!', question: 'Wat zou je hierna willen doen?'),
        DialoguePair(reply: 'Dat klinkt heel natuurlijk!', question: 'Heb je zoiets al eens eerder meegemaakt?'),
        DialoguePair(reply: 'Wat een goed punt!', question: 'Wat spreekt je daar het meeste in aan?'),
        DialoguePair(reply: 'Begrepen, dat klinkt heel logisch!', question: 'Kun je daar iets meer over vertellen?'),
        DialoguePair(reply: 'Je uitspraak klinkt echt sterk!', question: 'Welk alternatief zou je kiezen als dat kon?'),
        DialoguePair(reply: 'Helemaal mee eens!', question: 'Hoe pak je dit normaal gesproken aan?'),
        DialoguePair(reply: 'Leuk om te horen!', question: 'Wil je daar nog iets aan toevoegen?'),
        DialoguePair(reply: 'Duidelijk!', question: 'Wat is de volgende stap volgens jou?'),
      ],
      nudges: [
        'Ik luister! Neem gerust de tijd om je gedachten te delen.',
        'Wees niet bang om fouten te maken — begin gewoon met een korte zin!',
        'Wat is het eerste dat in je opkomt?',
        'Geen probleem, neem even de tijd. Zal ik de vraag iets anders stellen?',
      ],
      openingPrefixes: [
        'Hallo! Leuk om vandaag samen Nederlands te oefenen.',
        'Hoi! Laten we meteen beginnen met een natuurlijk gesprek.',
        'Welkom! Ontspan je en laten we dit samen doornemen.',
        'Wat fijn dat je er bent! Klaar voor dit scenario?',
      ],
      praise: 'Geweldig! Perfecte uitspraak! 🎉',
      praiseQuestion: 'Wat zou je nog meer willen delen?',
      grace: 'Goede poging! Geen zorgen, volgende keer lukt het zeker. Laten we doorgaan!',
      graceQuestion: 'Vertel me meer!',
      wrapUp: 'Onze oefentijd zit erop! Je hebt het vandaag geweldig gedaan. Laten we je resultaten bekijken!',
      errorFallback: 'Ik heb je begrepen! Wat zou je nog meer willen zeggen?',
      sampleUtterance: 'Ik wil graag een kopje koffie, alstublieft.',
      retryTemplate: (p) => "Bijna goed! Luister aandachtig en probeer het nog eens: '$p'",
      drillPromptTemplate: (p) => "Herhaal alsjeblieft: '$p'",
      correctionPromptTemplate: (p) => "Goede poging! In het Nederlands zeggen we: '$p'. Kun je dat herhalen?",
    ),
    'tr': NativeLanguageBundle(
      code: 'tr',
      dialogueTurns: [
        DialoguePair(reply: 'Çok iyi, sizi gayet net anladım!', question: 'Bundan sonra ne yapmak istersiniz?'),
        DialoguePair(reply: 'Çok doğal ve akıcı konuşuyorsunuz!', question: 'Daha önce buna benzer bir deneyiminiz oldu mu?'),
        DialoguePair(reply: 'Harika bir bakış açısı!', question: 'Bu konuda en çok hoşunuza giden şey nedir?'),
        DialoguePair(reply: 'Kesinlikle çok mantıklı!', question: 'Bana biraz daha detay verebilir misiniz?'),
        DialoguePair(reply: 'Telaffuzunuz giderek güçleniyor!', question: 'Başka bir seçeneğiniz olsaydı hangisini tercih ederdiniz?'),
        DialoguePair(reply: 'Tamamen katılıyorum!', question: 'Genellikle böyle bir durumda nasıl davranırsınız?'),
        DialoguePair(reply: 'Çok güzel ifade ettiniz!', question: 'Eklemek istediğiniz başka bir şey var mı?'),
        DialoguePair(reply: 'Anlaşıldı!', question: 'Sizce sıradaki adım ne olmalı?'),
      ],
      nudges: [
        'Sizi dinliyorum! Hazır olduğunuzda fikrinizi paylaşabilirsiniz.',
        'Hata yapmaktan çekinmeyin — kısa bir cümleyle başlayabilirsiniz!',
        'Şu an aklınıza gelen ilk şey nedir?',
        'Acele etmeyin, buradayım. Soruyu biraz daha basitleştireyim mi?',
      ],
      openingPrefixes: [
        'Merhaba! Bugün sizinle Türkçe pratik yapmak harika.',
        'Selam! Hadi hemen gerçekçi ve doğal bir sohbete başlayalım.',
        'Hoş geldiniz! Rahatlayın ve sanki oradaymışsınız gibi konuşun.',
        'Harika, başlıyoruz! Bugünkü senaryoya hazır mısınız?',
      ],
      praise: 'Harika! Mükemmel telaffuz! 🎉',
      praiseQuestion: 'Başka ne paylaşmak istersiniz?',
      grace: 'Güzel deneme! Merak etmeyin, bir dahaki sefere başaracaksınız. Devam edelim!',
      graceQuestion: 'Bana biraz daha anlatın!',
      wrapUp: 'Bugünkü pratik süremiz doldu! Harika bir iş çıkardınız. Sonuçlarınıza bakalım!',
      errorFallback: 'Anladım! Başka ne söylemek istersiniz?',
      sampleUtterance: 'Bir fincan kahve alabilir miyim, lütfen?',
      retryTemplate: (p) => "Çok yaklaştınız! Dikkatlice dinleyin ve tekrar deneyin: '$p'",
      drillPromptTemplate: (p) => "Lütfen tekrar edin: '$p'",
      correctionPromptTemplate: (p) => "Güzel deneme! Türkçede şöyle deriz: '$p'. Benimle tekrar edebilir misin?",
    ),
    'vi': NativeLanguageBundle(
      code: 'vi',
      dialogueTurns: [
        DialoguePair(reply: 'Rất tốt, tôi đã hiểu ý bạn!', question: 'Bạn muốn làm gì tiếp theo?'),
        DialoguePair(reply: 'Rất tự nhiên và trôi chảy!', question: 'Trước đây bạn đã từng gặp tình huống này chưa?'),
        DialoguePair(reply: 'Ý kiến hay lắm!', question: 'Bạn thích điểm nào nhất trong lựa chọn đó?'),
        DialoguePair(reply: 'Hoàn toàn hợp lý!', question: 'Bạn có thể chia sẻ thêm một chút chi tiết không?'),
        DialoguePair(reply: 'Phát âm của bạn rất rõ ràng!', question: 'Nếu có lựa chọn khác, bạn sẽ chọn gì?'),
        DialoguePair(reply: 'Tôi hoàn toàn đồng ý!', question: 'Thông thường bạn sẽ xử lý việc này thế nào?'),
        DialoguePair(reply: 'Tuyệt vời!', question: 'Bạn có muốn nói thêm điều gì nữa không?'),
        DialoguePair(reply: 'Rõ rồi nhé!', question: 'Bước tiếp theo của bạn là gì?'),
      ],
      nudges: [
        'Tôi đang lắng nghe đây! Bạn hãy cứ thoải mái chia sẻ nhé.',
        'Đừng ngại mắc lỗi — cứ bắt đầu bằng một câu thật ngắn gọn thôi!',
        'Điều đầu tiên bạn nghĩ đến lúc này là gì?',
        'Không sao đâu, cứ từ từ nhé. Bạn muốn tôi hỏi lại đơn giản hơn không?',
      ],
      openingPrefixes: [
        'Xin chào! Hôm nay rất vui được luyện tiếng Việt cùng bạn.',
        'Chào bạn! Hãy cùng bắt đầu một cuộc trò chuyện thật tự nhiên nhé.',
        'Chào mừng bạn! Hãy thư giãn và trò chuyện thoải mái nào.',
        'Tuyệt lắm, chúng ta bắt đầu tình huống thực tế hôm nay nhé!',
      ],
      praise: 'Tuyệt vời! Phát âm hoàn hảo! 🎉',
      praiseQuestion: 'Bạn còn muốn chia sẻ thêm điều gì không?',
      grace: 'Cố gắng rất tốt! Đừng lo lắng, lần sau bạn sẽ làm tốt hơn. Hãy tiếp tục nhé!',
      graceQuestion: 'Hãy kể cho tôi nghe thêm đi!',
      wrapUp: 'Thời gian luyện tập hôm nay đã kết thúc! Bạn đã làm rất tốt. Hãy xem kết quả của bạn nhé!',
      errorFallback: 'Tôi đã hiểu! Bạn còn muốn nói thêm điều gì không?',
      sampleUtterance: 'Cho tôi gọi một ly cà phê sữa đá nhé.',
      retryTemplate: (p) => "Gần đúng rồi! Hãy nghe kỹ và thử lại lần nữa nhé: '$p'",
      drillPromptTemplate: (p) => "Vui lòng nhắc lại: '$p'",
      correctionPromptTemplate: (p) => "Cố gắng rất tốt! Trong tiếng Việt chúng ta nói: '$p'. Bạn có thể nhắc lại cùng tôi không?",
    ),
    'id': NativeLanguageBundle(
      code: 'id',
      dialogueTurns: [
        DialoguePair(reply: 'Bagus sekali, saya paham dengan jelas!', question: 'Apa yang ingin Anda lakukan selanjutnya?'),
        DialoguePair(reply: 'Terdengar sangat natural!', question: 'Apakah Anda pernah mengalami hal serupa sebelumnya?'),
        DialoguePair(reply: 'Ide yang sangat bagus!', question: 'Bagian mana yang paling Anda sukai dari itu?'),
        DialoguePair(reply: 'Masuk akal sekali!', question: 'Bisakah Anda ceritakan sedikit lebih banyak?'),
        DialoguePair(reply: 'Pelafalan Anda terdengar mantap!', question: 'Kalau ada pilihan lain, mana yang akan Anda pilih?'),
        DialoguePair(reply: 'Saya sangat setuju!', question: 'Bagaimana biasanya Anda menghadapi situasi seperti ini?'),
        DialoguePair(reply: 'Keren sekali!', question: 'Ada hal lain yang ingin Anda tambahkan?'),
        DialoguePair(reply: 'Dipahami dengan baik!', question: 'Apa rencana Anda setelah ini?'),
      ],
      nudges: [
        'Saya mendengarkan! Silakan santai dan sampaikan pendapat Anda.',
        'Jangan takut salah — coba mulai dengan kalimat pendek saja!',
        'Apa hal pertama yang terpikir oleh Anda sekarang?',
        'Tidak apa-apa, pelan-pelan saja. Mau saya ulangi dengan lebih sederhana?',
      ],
      openingPrefixes: [
        'Halo! Senang sekali bisa berlatih bahasa Indonesia bersama Anda hari ini.',
        'Hai! Mari kita mulai percakapan yang santai dan natural.',
        'Selamat datang! Tarik napas dan mari mengobrol seperti biasa.',
        'Bagus, mari kita mulai skenario seru hari ini!',
      ],
      praise: 'Luar biasa! Pelafalan yang sempurna! 🎉',
      praiseQuestion: 'Apa lagi yang ingin Anda bagikan?',
      grace: 'Usaha yang bagus! Jangan khawatir, Anda akan menguasainya lain kali. Mari lanjutkan!',
      graceQuestion: 'Ceritakan lebih banyak lagi!',
      wrapUp: 'Waktu latihan kita hari ini sudah selesai! Anda melakukan pekerjaan yang luar biasa. Mari lihat hasilnya!',
      errorFallback: 'Saya mengerti! Apa lagi yang ingin Anda katakan?',
      sampleUtterance: 'Saya ingin memesan secangkir kopi, tolong.',
      retryTemplate: (p) => "Hampir tepat! Dengarkan baik-baik dan coba lagi: '$p'",
      drillPromptTemplate: (p) => "Silakan ulangi: '$p'",
      correctionPromptTemplate: (p) => "Usaha yang bagus! Dalam bahasa Indonesia kita bilang: '$p'. Bisa ulangi bersama saya?",
    ),
    'th': NativeLanguageBundle(
      code: 'th',
      dialogueTurns: [
        DialoguePair(reply: 'ดีมากเลยครับ เข้าใจชัดเจนเลย!', question: 'ต่อไปอยากจะทำอะไรต่อดีครับ?'),
        DialoguePair(reply: 'เป็นธรรมชาติมากครับ!', question: 'คุณเคยเจอสถานการณ์แบบนี้มาก่อนไหมครับ?'),
        DialoguePair(reply: 'เป็นความคิดที่ดีมากครับ!', question: 'คุณชอบส่วนไหนของเรื่องนี้มากที่สุดครับ?'),
        DialoguePair(reply: 'ฟังดูสมเหตุสมผลมากเลยครับ!', question: 'เล่าเพิ่มเติมให้ฟังอีกนิดได้ไหมครับ?'),
        DialoguePair(reply: 'ออกเสียงได้ชัดเจนมากครับ!', question: 'ถ้าเลือกอย่างอื่นได้ คุณจะเลือกอะไรครับ?'),
        DialoguePair(reply: 'เห็นด้วยเลยครับ!', question: 'ปกติแล้วคุณจัดการเรื่องแบบนี้ยังไงครับ?'),
        DialoguePair(reply: 'ยอดเยี่ยมมากครับ!', question: 'มีอะไรอยากพูดเพิ่มเติมอีกไหมครับ?'),
        DialoguePair(reply: 'เข้าใจแล้วครับ!', question: 'คุณคิดอย่างไรเกี่ยวกับเรื่องนี้ครับ?'),
      ],
      nudges: [
        'ผมกำลังฟังอยู่นะครับ! สบายๆ แล้วแชร์ความคิดเห็นได้เลยครับ',
        'ไม่ต้องกลัวผิดนะครับ ลองเริ่มจากประโยคสั้นๆ ดูก่อนก็ได้!',
        'สิ่งแรกที่คุณนึกถึงตอนนี้คืออะไรครับ?',
        'ไม่เป็นไรครับ ค่อยๆ คิดนะ อยากให้ผมถามให้ง่ายขึ้นไหมครับ?',
      ],
      openingPrefixes: [
        'สวัสดีครับ! ยินดีมากที่ได้ฝึกภาษาไทยด้วยกันวันนี้',
        'สวัสดีครับ! เรามาเริ่มคุยกันแบบเป็นธรรมชาติเลยนะครับ',
        'ยินดีต้อนรับครับ! ผ่อนคลายแล้วลองคุยเหมือนอยู่ในสถานการณ์จริงเลยนะ',
        'พร้อมแล้วนะครับ มาเริ่มบทสนทนาวันนี้กันเลย!',
      ],
      praise: 'ยอดเยี่ยมมาก! ออกเสียงได้สมบูรณ์แบบเลยครับ! 🎉',
      praiseQuestion: 'มีอะไรอยากเล่าเพิ่มเติมอีกไหมครับ?',
      grace: 'พยายามได้ดีมากครับ! ไม่ต้องกังวล คราวหน้าจะเก่งขึ้นแน่นอน มาคุยกันต่อครับ!',
      graceQuestion: 'เล่าให้ฟังอีกหน่อยสิครับ!',
      wrapUp: 'หมดเวลาฝึกพูดสำหรับวันนี้แล้วครับ! วันนี้คุณทำได้ดีมาก มาดูผลคะแนนกันเลย!',
      errorFallback: 'เข้าใจแล้วครับ! มีอะไรอยากพูดเพิ่มเติมอีกไหมครับ?',
      sampleUtterance: 'ขอสั่งกาแฟเย็นหนึ่งแก้วครับ',
      retryTemplate: (p) => "ใกล้เคียงมากแล้วครับ! ตั้งใจฟังแล้วลองพูดอีกครั้งนะครับ: '$p'",
      drillPromptTemplate: (p) => "กรุณาพูดตาม: '$p'",
      correctionPromptTemplate: (p) => "พยายามได้ดีมาก! ในภาษาไทยเราพูดว่า: '$p'. ลองพูดตามอีกครั้งได้ไหม?",
    ),
    'sv': NativeLanguageBundle(
      code: 'sv',
      dialogueTurns: [
        DialoguePair(reply: 'Jättebra, jag förstod precis vad du menade!', question: 'Vad vill du göra härnäst?'),
        DialoguePair(reply: 'Väldigt naturligt uttryckt!', question: 'Har du varit med om något liknande tidigare?'),
        DialoguePair(reply: 'Vilken bra tanke!', question: 'Vad tycker du bäst om med det?'),
        DialoguePair(reply: 'Det låter helt rimligt!', question: 'Kan du berätta lite mer om det?'),
        DialoguePair(reply: 'Ditt uttal låter riktigt bra!', question: 'Vad skulle du välja som alternativ?'),
        DialoguePair(reply: 'Jag håller helt med dig!', question: 'Hur brukar du göra i en sådan situation?'),
        DialoguePair(reply: 'Härligt att höra!', question: 'Finns det något mer du vill lägga till?'),
        DialoguePair(reply: 'Uppfattat!', question: 'Vad tycker du är nästa steg?'),
      ],
      nudges: [
        'Jag lyssnar! Ta god tid på dig och berätta vad du tycker.',
        'Var inte rädd för att göra fel — börja bara med en kort mening!',
        'Vad är det första du kommer att tänka på just nu?',
        'Ingen fara, ta en sekund. Vill du att jag ställer frågan lite enklare?',
      ],
      openingPrefixes: [
        'Hej! Vad kul att öva svenska tillsammans idag.',
        'Hejsan! Låt oss börja ett naturligt och avslappnat samtal.',
        'Välkommen! Slappna av och låtsas att vi pratar på riktigt.',
        'Toppen, nu kör vi igång med dagens scenario!',
      ],
      praise: 'Fantastiskt! Perfekt uttal! 🎉',
      praiseQuestion: 'Vad mer skulle du vilja dela med dig av?',
      grace: 'Bra försök! Oroa dig inte, du kommer att klara det nästa gång. Vi fortsätter!',
      graceQuestion: 'Berätta mer!',
      wrapUp: 'Vår övningstid är slut för idag! Du gjorde ett fantastiskt jobb. Låt oss se dina resultat!',
      errorFallback: 'Jag förstår! Vad mer skulle du vilja säga?',
      sampleUtterance: 'Jag skulle vilja beställa en kopp kaffe, tack.',
      retryTemplate: (p) => "Mycket nära! Lyssna noga och försök en gång till: '$p'",
      drillPromptTemplate: (p) => "Vänligen upprepa: '$p'",
      correctionPromptTemplate: (p) => "Bra försök! På svenska säger vi: '$p'. Kan du upprepa det med mig?",
    ),
    'en': NativeLanguageBundle(
      code: 'en',
      dialogueTurns: [
        DialoguePair(reply: 'That makes total sense!', question: 'How do you usually handle that in real life?'),
        DialoguePair(reply: 'I love the way you phrased that!', question: 'What first got you interested in this?'),
        DialoguePair(reply: 'You explained that so clearly!', question: 'If you had another option, which one would you pick?'),
        DialoguePair(reply: 'Great point — I completely agree with you!', question: 'Could you give me a quick real-life example?'),
        DialoguePair(reply: 'That sounds really interesting!', question: 'What has been the biggest challenge with it so far?'),
        DialoguePair(reply: 'Awesome, your tone sounded super confident!', question: 'What do you enjoy most about this experience?'),
        DialoguePair(reply: 'Good thinking!', question: 'How would a friend or colleague usually respond to that?'),
        DialoguePair(reply: 'Nice! That flows very naturally.', question: 'What would your next step be from here?'),
      ],
      nudges: [
        "I'm listening! Take your time and share whatever comes to mind first.",
        "No pressure at all — even a short answer is great practice! Give it a quick try.",
        "Take a breath, you're doing great! Would you like to start with 'Well, I think...'?",
        "Still with me? Let's keep it simple: do you like this option or prefer something else?",
      ],
      openingPrefixes: [
        'Hey there! So great to practice speaking with you today.',
        "Welcome back! Let's jump right into a natural conversation.",
        'Hi! Relax and imagine we are right there in person.',
        "Awesome to hear from you! Let's kick off this scenario together.",
      ],
      praise: 'Awesome! Perfect pronunciation! 🎉',
      praiseQuestion: 'What else would you like to share?',
      grace: "Good effort! Don't worry, you'll master it next time. Let's keep going!",
      graceQuestion: 'Tell me more!',
      wrapUp: 'Our practice time for this call has concluded! You did an amazing job today. Let’s see your results!',
      errorFallback: 'I understood! What else would you like to say?',
      sampleUtterance: 'I would like to order a coffee, please.',
      retryTemplate: (p) => "Very close! Listen carefully: '$p'. Try once more!",
      drillPromptTemplate: (p) => "Please repeat: '$p'",
      correctionPromptTemplate: (p) => "Good effort! In English, we say: '$p'. Can you repeat that for me?",
    ),
  };

  static NativeLanguageBundle resolve(String language) {
    final l = language.toLowerCase().trim();
    if (l.contains('jap') || l == 'ja' || l.startsWith('ja-')) return _bundles['ja']!;
    if (l.contains('kor') || l == 'ko' || l.startsWith('ko-')) return _bundles['ko']!;
    if (l.contains('chin') || l.contains('mandarin') || l == 'zh' || l.startsWith('zh-')) return _bundles['zh']!;
    if (l.contains('arab') || l == 'ar' || l.startsWith('ar-')) return _bundles['ar']!;
    if (l.contains('span') || l.contains('espa') || l == 'es' || l.startsWith('es-')) return _bundles['es']!;
    if (l.contains('french') || l.contains('fran') || l == 'fr' || l.startsWith('fr-')) return _bundles['fr']!;
    if (l.contains('germ') || l.contains('deutsch') || l == 'de' || l.startsWith('de-')) return _bundles['de']!;
    if (l.contains('ital') || l == 'it' || l.startsWith('it-')) return _bundles['it']!;
    if (l.contains('portug') || l == 'pt' || l.startsWith('pt-')) return _bundles['pt']!;
    if (l.contains('russ') || l == 'ru' || l.startsWith('ru-')) return _bundles['ru']!;
    if (l.contains('hind') || l == 'hi' || l.startsWith('hi-')) return _bundles['hi']!;
    if (l.contains('tamil') || l == 'ta' || l.startsWith('ta-')) return _bundles['ta']!;
    if (l.contains('sinha') || l == 'si' || l.startsWith('si-')) return _bundles['si']!;
    if (l.contains('dutch') || l.contains('nederland') || l == 'nl' || l.startsWith('nl-')) return _bundles['nl']!;
    if (l.contains('turk') || l == 'tr' || l.startsWith('tr-')) return _bundles['tr']!;
    if (l.contains('viet') || l == 'vi' || l.startsWith('vi-')) return _bundles['vi']!;
    if (l.contains('indones') || l == 'id' || l.startsWith('id-')) return _bundles['id']!;
    if (l.contains('thai') || l == 'th' || l.startsWith('th-')) return _bundles['th']!;
    if (l.contains('swed') || l.contains('svensk') || l == 'sv' || l == 'se' || l.startsWith('sv-')) return _bundles['sv']!;
    return _bundles['en']!;
  }

  /// Generates a fresh, varied opening prompt every time a call starts, never stuck on the exact same question!
  static String buildVariedOpeningQuestion({
    required String language,
    required String defaultPrompt,
    required List<String> alternateQuestions,
    String lastUsedOpening = '',
    String category = '',
    String subCategory = '',
    String title = '',
    String scenario = '',
  }) {
    final bundle = resolve(language);
    final List<String> pool = [];
    final cleanDefault = defaultPrompt.replaceAll(RegExp(r'\([^)]*\)'), '').replaceAll(RegExp(r'\[[^\]]*\]'), '').trim();
    if (cleanDefault.isNotEmpty) pool.add(cleanDefault);

    for (final q in alternateQuestions) {
      final cleanQ = q.replaceAll(RegExp(r'\([^)]*\)'), '').replaceAll(RegExp(r'\[[^\]]*\]'), '').trim();
      if (cleanQ.isNotEmpty) {
        final prefix = bundle.openingPrefixes[_rand.nextInt(bundle.openingPrefixes.length)];
        pool.add('$prefix $cleanQ');
      }
    }

    for (var i = 0; i < 2; i++) {
      final catQ = CategoryQuestions20.pickQuestion(
        langCode: bundle.code,
        category: category,
        subCategory: subCategory,
        title: title,
        scenario: scenario.isNotEmpty ? scenario : cleanDefault,
        starterQuestions: alternateQuestions,
        recentBotTexts: [lastUsedOpening, ...pool],
      );
      if (catQ.isNotEmpty) {
        final prefix = bundle.openingPrefixes[_rand.nextInt(bundle.openingPrefixes.length)];
        pool.add('$prefix $catQ');
      }
    }

    final fresh = pool.where((p) => p != lastUsedOpening).toList();
    final target = fresh.isNotEmpty ? fresh : pool;
    return target[_rand.nextInt(target.length)];
  }

  /// Evaluates a list of regex-based grammar rules uniformly against [text].
  static OfflineGrammarMatch? _matchRegexRules(
    String text,
    List<({RegExp rx, String orig, String corr, String exp, String? target})> rules,
  ) {
    for (final r in rules) {
      if (r.rx.hasMatch(text)) {
        return OfflineGrammarMatch(
          hasCorrection: true,
          original: r.orig,
          correction: r.corr,
          explanation: r.exp,
          targetPhrase: r.target ?? r.corr,
        );
      }
    }
    return null;
  }

  /// Trailing words/particles across all 20 languages indicating the speaker is still mid-sentence.
  static final Map<String, Set<String>> _incompleteTrailingWords = {
    'en': {
      'like', 'to', 'the', 'a', 'an', 'is', 'are', 'was', 'were', 'am', 'be',
      'want', 'need', 'have', 'has', 'had', 'can', 'could', 'would', 'should',
      'will', 'shall', 'may', 'might', 'because', 'but', 'and', 'or', 'so', 'if',
      'when', 'that', 'which', 'who', 'what', 'where', 'how', 'for', 'of', 'in',
      'on', 'at', 'with', 'from', 'by', 'as', 'into', 'about', 'my', 'your',
      'his', 'her', 'our', 'their', 'this', 'these', 'those', 'very', 'really',
      'think', 'say', 'then', 'while',
    },
    'si': {'සහ', 'නමුත්', 'නිසා', 'මම', 'මගේ', 'ඔයා', 'එතකොට', 'ඒක', 'ගැන', 'වගේ', 'කියලා', 'හින්දා', 'එක්ක'},
    'ta': {'மற்றும்', 'ஆனால்', 'ஏனென்றால்', 'நான்', 'என்', 'அந்த', 'இந்த', 'பற்றி', 'கூட', 'அப்போது'},
    'hi': {'और', 'लेकिन', 'क्योंकि', 'मैं', 'मेरा', 'मेरी', 'वह', 'यह', 'कि', 'तो', 'से', 'में', 'पर', 'को', 'के'},
    'fr': {'et', 'mais', 'parce', 'que', 'je', 'un', 'une', 'le', 'la', 'les', 'de', 'du', 'des', 'à', 'avec', 'pour', 'dans', 'mon', 'ma'},
    'es': {'y', 'pero', 'porque', 'yo', 'el', 'la', 'los', 'las', 'un', 'una', 'de', 'del', 'en', 'con', 'para', 'que', 'mi', 'cuando'},
    'de': {'und', 'aber', 'weil', 'ich', 'der', 'die', 'das', 'ein', 'eine', 'mit', 'für', 'in', 'zu', 'von', 'dass', 'wenn'},
    'it': {'e', 'ma', 'perché', 'io', 'il', 'la', 'lo', 'un', 'una', 'di', 'con', 'per', 'in', 'che', 'quando'},
    'pt': {'e', 'mas', 'porque', 'eu', 'o', 'a', 'um', 'uma', 'de', 'do', 'da', 'em', 'com', 'para', 'que', 'quando'},
    'nl': {'en', 'maar', 'omdat', 'ik', 'de', 'het', 'een', 'van', 'met', 'voor', 'in', 'dat', 'als'},
    'sv': {'och', 'men', 'eftersom', 'jag', 'en', 'ett', 'den', 'det', 'med', 'för', 'i', 'att', 'när'},
    'tr': {'ve', 'ama', 'çünkü', 'ben', 'bir', 'bu', 'ile', 'için', 'gibi', 'eğer'},
    'id': {'dan', 'tapi', 'tetapi', 'karena', 'saya', 'aku', 'yang', 'di', 'ke', 'dari', 'untuk', 'dengan'},
    'vi': {'và', 'nhưng', 'vì', 'tôi', 'là', 'của', 'ở', 'cho', 'với', 'nếu', 'khi'},
    'ar': {'و', 'لكن', 'لأن', 'أنا', 'في', 'من', 'إلى', 'على', 'عن', 'مع', 'أن'},
    'ru': {'и', 'но', 'потому', 'что', 'я', 'в', 'на', 'с', 'для', 'как', 'если', 'когда'},
  };

  static final RegExp _cjkTrailingParticleRx = RegExp(r'(は|が|を|に|で|と|も|から|けど|ので|を|은|는|이|가|을|를|에서|고|면|的|了|和|因为|但是|が|ว่า|และ|แต่|เพราะ)$');

  /// Returns true if [text] clearly ends mid-clause in [targetLanguage] (connector/particle/conjunction).
  static bool endsWithIncompleteConnector(String text, String targetLanguage) {
    final bundle = resolve(targetLanguage);
    final trimmed = text.trim().toLowerCase();
    if (trimmed.isEmpty) return false;
    if (_cjkTrailingParticleRx.hasMatch(trimmed)) return true;
    final words = trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return false;
    final pool = _incompleteTrailingWords[bundle.code] ?? _incompleteTrailingWords['en']!;
    return pool.contains(words.last);
  }

  /// Comprehensive Offline Grammar & Politeness Detector across all 20 Languages.
  static OfflineGrammarMatch detectGrammarMistake(String spokenText, String targetLanguage) {
    final bundle = resolve(targetLanguage);
    final trimmed = spokenText.trim();
    final lower = trimmed.toLowerCase();
    if (trimmed.isEmpty) return const OfflineGrammarMatch(hasCorrection: false);

    if (bundle.code == 'en') {
      final rules = <({RegExp rx, String orig, String corr, String exp, String? target})>[
        (rx: RegExp(r'\b(i|you|we|they)\s+(like|want|need|love|hate)\s+to\s+(that|this|it)\b'), orig: trimmed, corr: "I'd like to do that", exp: "After 'like/want to', add an action verb like 'do' (say \"I'd like to do that\").", target: "I'd like to do that"),
        (rx: RegExp(r'\b(i am|i\x27m|we are|he is|she is|they are|you are)\s+(agree|understand|know|want|need|like|live|work)\b'), orig: 'am/is/are + verb', corr: 'I agree / I live', exp: "Action/state verbs like 'agree' or 'live' don't take 'am/is/are' before them in simple present.", target: 'I agree with you'),
        (rx: RegExp(r'\bi\s+was\s+(very\s+)?enjoy\b|\bwas\s+very\s+enjoy\b'), orig: 'I was enjoy', corr: 'I really enjoyed', exp: "'Enjoy' uses past tense '-ed' ('I really enjoyed'), never 'was enjoy'.", target: 'I really enjoyed it'),
        (rx: RegExp(r"\b(he|she|it)\s+don'?t\b"), orig: "he/she don't", corr: "he/she doesn't", exp: "Use 'doesn't' with singular third-person subjects (he, she, it).", target: "he doesn't know"),
        (rx: RegExp(r'\b(he|she|it)\s+have\b'), orig: 'he/she have', corr: 'he/she has', exp: "Use 'has' instead of 'have' with he, she, or it.", target: 'she has one'),
        (rx: RegExp(r'\b(he|she|it)\s+(go|like|want|need|work|live|make|say|think|know)\b'), orig: 'he/she + base verb', corr: 'he/she + verb-s (e.g. goes / likes)', exp: "Add '-s' or '-es' to verbs after he, she, or it in simple present.", target: 'he likes it'),
        (rx: RegExp(r'\b(they|we|you)\s+(is|was|has)\b|\bi\s+(is|are|has)\b'), orig: 'subject-verb mismatch', corr: 'I am / you were / they are', exp: "Match the verb to the subject: 'I am/have', 'you/we/they are/were/have'.", target: 'they are ready'),
        (rx: RegExp(r'\bthere\s+is\s+(many|several|two|three|four|five|a lot of)\b'), orig: 'there is + plural', corr: 'there are many ...', exp: "Use 'there are' before plural nouns or 'many'.", target: 'there are many'),
        (rx: RegExp(r"\bdidn'?t\s+(went|came|saw|ate|did|bought|got|made|took|had)\b"), orig: "didn't + past verb", corr: "didn't go / didn't see", exp: "After 'didn't', always use the base verb form (e.g., 'didn't go').", target: "I didn't go"),
        (rx: RegExp(r"\bdoesn'?t\s+(goes|likes|wants|needs|works|has|does)\b"), orig: "doesn't + verb-s", corr: "doesn't go / doesn't like", exp: "After 'doesn't', drop '-s' and use the base verb.", target: "it doesn't work"),
        (rx: RegExp(r'\b(can|could|will|would|should|must|might)\s+to\s+[a-z]+\b'), orig: 'modal + to + verb', corr: 'can / should + base verb (without to)', exp: "Never put 'to' directly after modal verbs like 'can', 'should', or 'must'.", target: 'I can do it'),
        (rx: RegExp(r'\bmore\s+(better|faster|easier|cheaper|bigger|good|bad)\b'), orig: 'more better', corr: 'much better', exp: "Avoid 'more' before short/irregular comparatives; say 'much better' or 'faster'.", target: 'That is much better'),
        (rx: RegExp(r'\b(yesterday|last\s+(?:week|night|month|year))\b.*\b(i|we|he|she|they)\s+(go|come|see|eat|buy|take|get|make|have|do)\b|\b(i|we|he|she|they)\s+(go|come|see|eat|buy|take|get)\b.*\byesterday\b'), orig: 'present verb with yesterday', corr: 'went / came / saw yesterday', exp: "Use past tense ('went', 'saw', 'ate', 'did') for finished past time like yesterday.", target: 'Yesterday I went there'),
        (rx: RegExp(r'\b(i|he|she|it|we|they)\s+(very|really|so)\s+(good|happy|tired|busy|sorry|excited|hungry|late|ready|sad)\b'), orig: 'missing be-verb before adjective', corr: 'I am very ... / It is very ...', exp: "English adjectives need a linking verb ('am', 'is', or 'are') before them.", target: 'I am very happy'),
        (rx: RegExp(r'\b(i|we|they)\s+from\s+[a-z]+\b'), orig: 'I/we from ...', corr: 'I am from ... / We are from ...', exp: "Include 'am' or 'are' before 'from'.", target: 'I am from Sri Lanka'),
        (rx: RegExp(r'\bwant\s+(order|eat|go|buy|ask|speak|see|meet|visit)\b'), orig: 'want + verb', corr: 'want to order / go', exp: "Always place 'to' between 'want' and another verb.", target: 'I want to go'),
        (rx: RegExp(r'\blook(ing)?\s+forward\s+to\s+(meet|see|hear|work|go|visit)\b'), orig: 'look forward to + base verb', corr: 'looking forward to meeting', exp: "Use verb + '-ing' after 'looking forward to'.", target: 'looking forward to meeting you'),
        (rx: RegExp(r'\bdiscuss\s+about\b'), orig: 'discuss about', corr: 'discuss', exp: "'Discuss' already includes 'about', so say 'discuss the topic'.", target: "let's discuss it"),
        (rx: RegExp(r'\bsince\s+\d+\s+(years|months|days|hours)\b'), orig: 'since X years', corr: 'for X years', exp: "Use 'for' for durations of time, and 'since' for a starting point.", target: 'for two years'),
        (rx: RegExp(r'\bmarried\s+with\b'), orig: 'married with', corr: 'married to', exp: "In English, we say 'married to someone', not 'married with'.", target: 'married to'),
        (rx: RegExp(r'\blisten\s+music\b'), orig: 'listen music', corr: 'listen to music', exp: "The verb 'listen' requires the preposition 'to' before an object.", target: 'listen to music'),
        (rx: RegExp(r'\bdepend\s+of\b'), orig: 'depend of', corr: 'depend on', exp: "In English, 'depend' is followed by 'on'.", target: 'It depends on you'),
        (rx: RegExp(r'\bexplain\s+(me|us|him|her)\b'), orig: 'explain me', corr: 'explain it to me', exp: "Say 'explain it to me', not 'explain me'.", target: 'explain it to me'),
        (rx: RegExp(r'\b(informations|advices|furnitures|luggages|baggages|equipments)\b'), orig: 'uncountable plural (-s)', corr: 'information / advice / luggage', exp: 'These nouns are uncountable in English and do not take a plural -s.', target: 'more information'),
        (rx: RegExp(r'\bmuch\s+peoples?\b|\bmany\s+persons\b|\bmany\s+(money|water|time)\b|\bmuch\s+(books|friends|cars)\b'), orig: 'much/many mismatch', corr: 'many people / much time', exp: "Use 'many' with countable plurals (people, books) and 'much' with uncountables (time, money).", target: 'many people'),
        (rx: RegExp(r'\bme\s+(want|like|go|think|have)\b'), orig: 'me + verb', corr: 'I would like / I think', exp: "Use subject pronoun 'I' (not 'me') before a verb.", target: 'I would like that'),
        (rx: RegExp(r'\bmy\s+name\s+(?!is\b|was\b)[a-z]+\b'), orig: 'my name [Name]', corr: 'my name is ...', exp: "Include the linking verb 'is' after 'my name'.", target: 'My name is ...'),
        (rx: RegExp(r'\bwhat\s+you\s+(want|do|doing|say|mean|like|need|think)\b'), orig: 'what you ...', corr: 'what do you ... / what are you ...', exp: "Questions in English need an auxiliary verb ('do' or 'are') after 'what'.", target: 'What do you think?'),
        (rx: RegExp(r'\bhow\s+much\s+it\s+cost\b'), orig: 'how much it cost', corr: 'how much does it cost', exp: "Use 'does' in questions with 'it': 'How much does it cost?'.", target: 'How much does it cost?'),
        (rx: RegExp(r'\bi\s+(am\s+)?have\s+\d+\s+years?\b'), orig: 'I have ... years', corr: 'I am ... years old', exp: "In English, use 'am' + 'years old' for age, never 'have'.", target: 'I am twenty years old'),
        (rx: RegExp(r'\bi\s+no\s+(understand|know|like|want|have|think|go)\b'), orig: 'I no + verb', corr: "I don't understand / don't like", exp: "Use 'don't' before verbs in negative English sentences.", target: "I don't understand"),
        (rx: RegExp(r'\b(i|we|they)\s+going\s+to\b'), orig: 'I/we going to', corr: 'I am / we are going to', exp: "Pair '-ing' verbs with 'am' or 'are' (e.g., 'I am going to').", target: 'I am going to try'),
        (rx: RegExp(r'\bwhat\s+(do|does|did)\s+(you|he|she|they|we)\s+[a-z]+ing\b'), orig: 'what do you ...-ing', corr: 'what are you ...-ing?', exp: "Form continuous questions with 'are' + '-ing', not 'do'.", target: 'What are you doing?'),
        (rx: RegExp(r'\bgo(ing)?\s+to\s+the\s+(school|bed|work|college|university)\b'), orig: 'go to the school/work', corr: 'go to school / go to work', exp: "Drop 'the' before 'school', 'work', or 'bed' for regular attendance.", target: 'go to school'),
        (rx: RegExp(r'\ba\s+(apple|orange|umbrella|egg|hour|elephant|example|idea|answer)\b'), orig: 'a + vowel sound', corr: 'an apple / an idea / an hour', exp: "Use 'an' instead of 'a' before words starting with a vowel sound.", target: 'an interesting idea'),
        (rx: RegExp(r'\b(two|three|four|five|many)\s+(child|person|man|woman|foot|tooth)\b'), orig: 'irregular plural mismatch', corr: 'two children / many people', exp: "Remember irregular English plurals like 'children', 'people', 'men', and 'women'.", target: 'many people'),
        (rx: RegExp(r'^(what|why|how|where|who|when)\??$'), orig: trimmed, corr: 'Could you explain what you mean?', exp: 'Expand single-word question prompts into a polite full sentence.', target: 'Could you tell me more?'),
      ];
      return _matchRegexRules(lower, rules) ?? const OfflineGrammarMatch(hasCorrection: false);
    }

    final nonEnRules = <String, List<({RegExp rx, String orig, String corr, String exp, String? target})>>{
      'si': [
        (rx: RegExp(r'(ඊයේ|පෙරේදා|ගිය සතියේ).*(යනවා|එනවා|කරනවා|කනවා|බොනවා|ගන්නවා|ලියනවා|බලනවා)'), orig: trimmed, corr: 'මම ඊයේ ගියා / කළා', exp: "'ඊයේ / ගිය සතියේ' ගැන කියද්දී අතීත කාලය ('ගියා / ආවා / කළා') භාවිතා කරන්න.", target: 'මම ඊයේ ගියා'),
        (rx: RegExp(r'(හෙට|ලබන සතියේ).*(ගියා|ආවා|කළා|කෑවා|බිව්වා|ගත්තා)'), orig: trimmed, corr: 'මම හෙට යනවා / යන්නම්', exp: "'හෙට' ගැන කියද්දී අනාගත/වර්තමාන ක්‍රියා පදය ('යනවා / යන්නම්') භාවිතා කරන්න.", target: 'මම හෙට යන්නම්'),
        (rx: RegExp(r'මට\s+පුළුවන්\s+නෑ|මම\s+පුළුවන්\s+නෑ|මම\s+බැහැ'), orig: 'මට පුළුවන් නෑ', corr: 'මට බැහැ', exp: "නොහැකියාව කියද්දී 'මට බැහැ' කියන ස්වභාවික රූපය භාවිතා කරන්න.", target: 'මට කරන්න බැහැ'),
        (rx: RegExp(r'මට\s+(ගෙදර\s+|පාසල්\s+|වැඩට\s+)?යනවා|මට\s+එනවා|මම\s+ඕනේ'), orig: 'මට යනවා / මම ඕනේ', corr: 'මම යනවා / මට ඕනේ', exp: "'යනවා' සඳහා 'මම' සහ 'ඕනේ' සඳහා 'මට' යෙදීම නිවැරදියි.", target: 'මට ඒක ඕනේ'),
        (rx: RegExp(r'මම\s+.+\s+යමු|මම\s+.+\s+කරමු|ඔහු\s+.+\s+ගියෙමි'), orig: 'කර්තෘ-ක්‍රියා නොගැලපීම', corr: 'අපි යමු / මම ගියා', exp: "කර්තෘ පදයට අනුව ක්‍රියා පදයේ වචනය ගැලපිය යුතුයි.", target: 'අපි හෙට යමු'),
      ],
      'ta': [
        (rx: RegExp(r'(நேற்று|கடந்த வாரம்).*(போறேன்|போகிறேன்|வருகிறேன்|வரேன்|செய்கிறேன்|சாப்பிடுகிறேன்|பார்க்கிறேன்)'), orig: trimmed, corr: 'நான் நேற்று சென்றேன்', exp: "'நேற்று' என்று கூறும்போது இறந்தகால வினைச்சொல்லை ('சென்றேன் / வந்தேன்') பயன்படுத்த வேண்டும்.", target: 'நான் நேற்று சென்றேன்'),
        (rx: RegExp(r'(நாளை|அடுத்த வாரம்).*(போனேன்|வந்தேன்|சென்றேன்|செய்தேன்|சாப்பிட்டேன்)'), orig: trimmed, corr: 'நான் நாளை போவேன்', exp: "'நாளை' பற்றிப் பேசும்போது எதிர்கால வினைச்சொல் ('போவேன் / வருவேன்') பயன்படுத்தவும்.", target: 'நான் நாளை போவேன்'),
        (rx: RegExp(r'எனக்கு\s+தெரியும்\s+இல்லை|எனக்கு\s+பிடிக்கும்\s+இல்லை'), orig: 'தெரியும் இல்லை', corr: 'எனக்குத் தெரியாது / பிடிக்காது', exp: "தமிழில் எதிர்மறைக்கு 'தெரியாது / பிடிக்காது' எனச் சொல்ல வேண்டும்.", target: 'எனக்குத் தெரியாது'),
        (rx: RegExp(r'நான்\s+.+\s+போகிறோம்|நாங்கள்\s+.+\s+போகிறேன்|அவர்\s+.+\s+போகிறேன்'), orig: 'எழுவாய்-பயனிலை பிழை', corr: 'நான் போகிறேன் / நாங்கள் போகிறோம்', exp: "எழுவாய்க்கு ஏற்ப வினைமுற்று அமைய வேண்டும் ('நான் -ஏன்', 'நாங்கள் -ஓம்').", target: 'நாங்கள் இன்று போகிறோம்'),
      ],
      'hi': [
        (rx: RegExp(r'मेरे को|तेरे को'), orig: 'मेरे को / तेरे को', corr: 'मुझे / तुम्हें', exp: "स्वाभाविक हिंदी में 'मेरे को' की जगह 'मुझे' का उपयोग करें।", target: 'मुझे यह पसंद है'),
        (rx: RegExp(r'कल\s+मैं\s+(जाता\s+हूँ|जा\s+रहा\s+हूँ|आता\s+हूँ|खाता\s+हूँ).*था?'), orig: 'कल मैं जाता हूँ', corr: 'कल मैं गया था', exp: "बीते हुए कल के लिए भूतकाल ('गया था / आया था') का प्रयोग करें।", target: 'कल मैं वहाँ गया था'),
        (rx: RegExp(r'मैं\s+खाना\s+खाया|मैं\s+काम\s+किया|मैं\s+देखा'), orig: 'मैं किया (बिना ने)', corr: 'मैंने खाना खाया / मैंने काम किया', exp: "सकर्मक भूतकाल की क्रिया के साथ 'मैं' की जगह 'मैंने' का प्रयोग होता है।", target: 'मैंने खाना खाया'),
        (rx: RegExp(r'हम\s+जाता\s+हूँ|तुम\s+जाता\s+है|वह\s+जाते\s+हैं\b'), orig: 'कर्ता-क्रिया असंगति', corr: 'मैं जाता हूँ / तुम जाते हो', exp: "कर्ता के अनुसार क्रिया का वचन और पुरुष मिलाएँ।", target: 'हम रोज़ अभ्यास करते हैं'),
      ],
      'fr': [
        (rx: RegExp(r'\bje\s+veux\s+(un|une|du|de|le|la)\b'), orig: 'je veux ...', corr: 'je voudrais ...', exp: "En français poli, on dit 'Je voudrais...' plutôt que 'Je veux...'.", target: 'Je voudrais un café'),
        (rx: RegExp(r'\bje\s+suis\s+\d+\s+ans?\b'), orig: 'je suis ... ans', corr: "j'ai ... ans", exp: "On utilise le verbe 'avoir' pour l'âge (j'ai 20 ans).", target: "J'ai vingt ans"),
        (rx: RegExp(r'\bje\s+suis\s+(faim|soif|chaud|froid|peur)\b'), orig: 'je suis faim/soif', corr: "j'ai faim / j'ai soif", exp: "On utilise 'avoir' : j'ai faim, j'ai soif, j'ai chaud.", target: "J'ai très faim"),
        (rx: RegExp(r'\bbeaucoup\s+des\b|\bun\s+peu\s+des\b'), orig: 'beaucoup des', corr: 'beaucoup de', exp: "Après 'beaucoup' ou 'un peu', on utilise toujours 'de' sans article.", target: 'beaucoup de temps'),
        (rx: RegExp(r"(j'ai\s+allé|j'ai\s+alle|je\s+suis\s+mangé|hier\s+je\s+vais)"), orig: 'auxiliaire / temps incorrect', corr: 'je suis allé / hier je suis allé', exp: "Avec 'aller', on utilise l'auxiliaire 'être' au passé composé : je suis allé.", target: 'Hier je suis allé là-bas'),
      ],
      'es': [
        (rx: RegExp(r'\b(yo\s+)?soy\s+\d+\s+años?\b'), orig: 'soy ... años', corr: 'tengo ... años', exp: "En español se usa 'tener' para la edad (tengo 20 años).", target: 'Tengo veinte años'),
        (rx: RegExp(r'\b(yo\s+)?gusto\b|\bme\s+gusto\b'), orig: 'me gusto / gusto', corr: 'me gusta', exp: "Con el verbo gustar se dice 'me gusta'.", target: 'Me gusta mucho'),
        (rx: RegExp(r'\bla\s+problema\b|\bla\s+día\b|\bla\s+mapa\b'), orig: 'la problema / la día', corr: 'el problema / el día', exp: "'Problema', 'día' y 'mapa' son sustantivos masculinos.", target: 'el problema'),
        (rx: RegExp(r'\bayer\s+(yo\s+)?(voy|como|hago|tengo)\b'), orig: 'ayer + presente', corr: 'ayer fui / ayer comí', exp: "Con 'ayer' usa el pretérito perfecto simple ('fui', 'hice', 'comí').", target: 'Ayer fui al mercado'),
        (rx: RegExp(r'\byo\s+es\b|\btú\s+soy\b|\bnosotros\s+va\b'), orig: 'concordancia verbal', corr: 'yo soy / nosotros vamos', exp: "Conjuga el verbo según la persona gramatical.", target: 'Nosotros vamos juntos'),
      ],
      'de': [
        (rx: RegExp(r'\bich\s+habe\s+\d+\s+jahre\b'), orig: 'ich habe ... Jahre', corr: 'ich bin ... Jahre alt', exp: "Auf Deutsch benutzt man 'sein' für das Alter.", target: 'Ich bin zwanzig Jahre alt'),
        (rx: RegExp(r'\bich\s+will\s+(bestellen|ein|eine|einen)\b'), orig: 'ich will ...', corr: 'ich hätte gerne ...', exp: "Höflicher sagt man 'Ich hätte gerne...'.", target: 'Ich hätte gerne einen Kaffee'),
        (rx: RegExp(r'\bich\s+habe\s+gegangen\b|\bich\s+bin\s+gegessen\b'), orig: 'Hilfsverb Fehler', corr: 'ich bin gegangen / ich habe gegessen', exp: "Bewegungsverben wie 'gehen' bilden das Perfekt mit 'sein'.", target: 'Ich bin gestern gegangen'),
        (rx: RegExp(r'\bgestern\s+ich\s+gehe\b|\bich\s+gehe\s+gestern\b'), orig: 'gestern + Präsens', corr: 'gestern bin ich gegangen', exp: "Für gestern nutzt man die Vergangenheit und Verb-Zweit-Stellung.", target: 'Gestern bin ich gegangen'),
      ],
      'it': [
        (rx: RegExp(r'\bsono\s+\d+\s+anni\b'), orig: 'sono ... anni', corr: 'ho ... anni', exp: "In italiano si usa 'avere' per l'età.", target: 'Ho venti anni'),
        (rx: RegExp(r'\bieri\s+(io\s+)?vado\b|\bio\s+ho\s+andato\b'), orig: 'ieri vado / ho andato', corr: 'ieri sono andato', exp: "Con 'andare' al passato prossimo si usa l'ausiliare 'essere'.", target: 'Ieri sono andato lì'),
        (rx: RegExp(r'\bmi\s+piace\s+molti\b|\bio\s+piaccio\b'), orig: 'io piaccio / piace molti', corr: 'mi piace / mi piacciono', exp: "Usa 'mi piace' al singolare e 'mi piacciono' al plurale.", target: 'Mi piace molto'),
      ],
      'pt': [
        (rx: RegExp(r'\b(eu\s+)?sou\s+\d+\s+anos?\b'), orig: 'eu sou ... anos', corr: 'eu tenho ... anos', exp: "Em português usa-se o verbo 'ter' para idade.", target: 'Eu tenho vinte anos'),
        (rx: RegExp(r'\beu\s+gosto\s+(?!de\b|do\b|da\b|muito\b)[a-záéíóúãõç]+'), orig: 'eu gosto ...', corr: 'eu gosto de ...', exp: "O verbo 'gostar' pede a preposição 'de' antes do substantivo.", target: 'Eu gosto de viajar'),
        (rx: RegExp(r'\bontem\s+(eu\s+)?vou\b|\beu\s+sabia\s+não\b'), orig: 'ontem vou', corr: 'ontem eu fui', exp: "Com 'ontem', use o pretérito perfeito ('fui', 'fiz', 'vi').", target: 'Ontem eu fui lá'),
      ],
      'ja': [
        (rx: RegExp(r'(食べ|行き|見|し)ますでした|ますでした'), orig: '〜ますでした', corr: '食べました / 行きました', exp: '丁寧な過去形は「〜ました」を使います。', target: '食べました'),
        (rx: RegExp(r'(tabeta|食べた)(?!.*(mashita|ました))', caseSensitive: false), orig: '食べた', corr: '食べました', exp: '丁寧な会話では「食べた」より「食べました」が自然です。', target: '食べました'),
        (rx: RegExp(r'(綺麗|静か|元気|好き|有名)かった'), orig: 'な形容詞 + かった', corr: '綺麗でした / 静かでした', exp: 'な形容詞の過去形は「〜でした」を使います。', target: 'とても綺麗でした'),
        (rx: RegExp(r'昨日.*(行きます|食べます|見ます|します)'), orig: '昨日 + 現在形', corr: '昨日行きました', exp: '「昨日」のことを話すときは過去形「〜ました」を使います。', target: '昨日行きました'),
      ],
      'ko': [
        (rx: RegExp(r'(먹었요|갔요|했요|가았어요|오았어요)'), orig: '과거형 축약 오류', corr: '먹었어요 / 갔어요', exp: "올바른 과거 시제 어미('-았/었어요')를 사용하세요.", target: '어제 갔어요'),
        (rx: RegExp(r'(어제|지난주).*(가요|먹어요|해요|봐요)'), orig: '어제 + 현재형', corr: '어제 갔어요 / 먹었어요', exp: "과거 시간 표현('어제')에는 '-았/었어요'를 씁니다.", target: '어제 친구를 만났어요'),
        (rx: RegExp(r'보고\s*싶어(?!요)|가고\s*싶어(?!요)'), orig: '반말 어미', corr: '보고 싶어요 / 가고 싶어요', exp: "정중한 대화에서는 '-요'를 붙이는 것이 자연스럽습니다.", target: '정말 가고 싶어요'),
      ],
      'zh': [
        (rx: RegExp(r'我是\d+岁'), orig: '我是...岁', corr: '我今年二十岁', exp: "在中文里说年龄时不需要加'是'，直接说'我二十岁'。", target: '我今年二十岁'),
        (rx: RegExp(r'昨天我(去|吃|看|买)(?!.*了)'), orig: '昨天 + 动词 (缺了)', corr: '我昨天去了', exp: "表达昨天做过的事通常在动词后面加上'了'。", target: '我昨天去了'),
        (rx: RegExp(r'我明天去了|我昨天要去'), orig: '时间词与体助词冲突', corr: '我明天要去 / 我昨天去了', exp: "'明天'配合将要做的事，'了'表示已经完成。", target: '我明天要去'),
      ],
      'ar': [
        (rx: RegExp(r'أمس.*(أذهب|أروح|آكل|أشرب)'), orig: 'أمس + مضارع', corr: 'ذهبتُ أمس', exp: "عند التحدث عن 'أمس' نستخدم الفعل الماضي مثل 'ذهبتُ أمس'.", target: 'ذهبتُ أمس'),
        (rx: RegExp(r'غداً.*(ذهبت|أكلت|شربت|جئت)'), orig: 'غداً + ماضي', corr: 'سأذهب غداً', exp: "عند التحدث عن 'غداً' نستخدم صيغة المستقبل 'سأذهب'.", target: 'سأذهب غداً'),
        (rx: RegExp(r'أنا\s+يحب|أنا\s+يذهب|نحن\s+أحب'), orig: 'عدم تطابق الضمير', corr: 'أنا أحب / نحن نحب', exp: "يجب أن يطابق الفعل المضارع الضمير ('أنا أ...' و'نحن ن...').", target: 'أنا أحب هذا'),
      ],
      'ru': [
        (rx: RegExp(r'вчера.*(я\s+иду|еду|делаю|смотрю)'), orig: 'вчера + настоящее время', corr: 'вчера я ходил', exp: "Со словом 'вчера' используйте прошедшее время.", target: 'Вчера я ходил туда'),
        (rx: RegExp(r'завтра.*(ходил|делал|пошёл|купил)'), orig: 'завтра + прошедшее время', corr: 'завтра я пойду', exp: "Со словом 'завтра' используйте будущее время.", target: 'Завтра я пойду туда'),
        (rx: RegExp(r'\bя\s+имею\s+\d+\s+лет\b'), orig: 'я имею ... лет', corr: 'мне двадцать лет', exp: "В русском языке для возраста говорят 'Мне ... лет'.", target: 'Мне двадцать лет'),
      ],
      'tr': [
        (rx: RegExp(r'\bdün\b.*\b(gidiyorum|geliyorum|yapıyorum|yiyorum)\b'), orig: 'dün + şimdiki zaman', corr: 'dün gittim', exp: "'Dün' ile geçmiş zaman eki kullanılır: 'dün gittim'.", target: 'Dün gittim'),
        (rx: RegExp(r'\byarın\b.*\b(gittim|geldim|yaptım)\b'), orig: 'yarın + geçmiş zaman', corr: 'yarın gideceğim', exp: "'Yarın' için gelecek zaman eki '-ecek/-acak' kullanılır.", target: 'Yarın gideceğim'),
        (rx: RegExp(r'\bben\s+gidiyoruz\b|\bbiz\s+gidiyorum\b'), orig: 'özne-yüklem uyumsuzluğu', corr: 'ben gidiyorum / biz gidiyoruz', exp: "Şahıs ekini özneye göre uyumlu kullanın.", target: 'Biz gidiyoruz'),
      ],
      'nl': [
        (rx: RegExp(r'\bik\s+heb\s+\d+\s+jaar\b'), orig: 'ik heb ... jaar', corr: 'ik ben ... jaar oud', exp: "In het Nederlands gebruik je 'zijn' voor leeftijd.", target: 'Ik ben twintig jaar oud'),
        (rx: RegExp(r'\bgisteren\s+(ik\s+)?ga\b|\bik\s+ga\s+gisteren\b'), orig: 'gisteren + tegenwoordige tijd', corr: 'gisteren ging ik', exp: "Gebruik voor 'gisteren' de verleden tijd (ging / ben gegaan).", target: 'Gisteren ben ik gegaan'),
        (rx: RegExp(r'\bik\s+loopt\b|\bwij\s+loopt\b'), orig: 'werkwoordsvervoeging', corr: 'ik loop / wij lopen', exp: "Let op de juiste persoonsvorm van het werkwoord.", target: 'Wij lopen samen'),
      ],
      'sv': [
        (rx: RegExp(r'\bjag\s+har\s+\d+\s+år\b'), orig: 'jag har ... år', corr: 'jag är ... år', exp: "På svenska säger man 'Jag är 20 år'.", target: 'Jag är tjugo år'),
        (rx: RegExp(r'\bigår\s+(jag\s+)?går\b|\bjag\s+går\s+igår\b'), orig: 'igår + presens', corr: 'igår gick jag', exp: "Använd preteritum ('gick', 'gjorde') med 'igår'.", target: 'Igår gick jag dit'),
      ],
      'id': [
        (rx: RegExp(r'\bkemarin\b.*\bakan\b'), orig: 'kemarin ... akan', corr: 'kemarin saya sudah', exp: "Untuk waktu lampau ('kemarin'), gunakan 'sudah' bukan 'akan'.", target: 'Kemarin saya sudah pergi'),
        (rx: RegExp(r'\bbesok\b.*\bsudah\b'), orig: 'besok ... sudah', corr: 'besok saya akan', exp: "Untuk masa depan ('besok'), gunakan 'akan' bukan 'sudah'.", target: 'Besok saya akan pergi'),
      ],
      'th': [
        (rx: RegExp(r'เมื่อวาน.*จะ(ไป|ทำ|กิน)'), orig: 'เมื่อวาน...จะ', corr: 'เมื่อวานฉันไปมาแล้ว', exp: "สำหรับอดีต ('เมื่อวาน') ให้ใช้ 'ไปมาแล้ว' แทน 'จะไป'", target: 'เมื่อวานฉันไปมาแล้ว'),
        (rx: RegExp(r'พรุ่งนี้.*มาแล้ว'), orig: 'พรุ่งนี้...มาแล้ว', corr: 'พรุ่งนี้ฉันจะไป', exp: "สำหรับอนาคต ('พรุ่งนี้') ให้ใช้ 'จะ...' แทน 'มาแล้ว'", target: 'พรุ่งนี้ฉันจะไป'),
      ],
      'vi': [
        (rx: RegExp(r'(?:^|\s)hôm qua\s+.*\bsẽ(?=\s|[.,!?]|$)'), orig: 'hôm qua ... sẽ', corr: 'hôm qua tôi đã', exp: "Với 'hôm qua', hãy dùng thì quá khứ 'đã' thay cho 'sẽ'.", target: 'Hôm qua tôi đã đi'),
        (rx: RegExp(r'(?:^|\s)ngày mai\s+.*đã(?=\s|[.,!?]|$)'), orig: 'ngày mai ... đã', corr: 'ngày mai tôi sẽ', exp: "Với 'ngày mai', hãy dùng thì tương lai 'sẽ' thay cho 'đã'.", target: 'Ngày mai tôi sẽ đi'),
      ],
    };

    final matched = nonEnRules[bundle.code];
    if (matched != null) {
      final hit = _matchRegexRules(bundle.code == 'si' || bundle.code == 'ta' || bundle.code == 'hi' || bundle.code == 'ja' || bundle.code == 'zh' || bundle.code == 'ar' || bundle.code == 'th' ? trimmed : lower, matched);
      if (hit != null) return hit;
    }

    return const OfflineGrammarMatch(hasCorrection: false);
  }

  /// Detects English speech when the learner is practicing any non-English language.
  static bool isEnglishInNonNativeSession(String spokenText, String targetLanguage) {
    final bundle = resolve(targetLanguage);
    if (bundle.code == 'en') return false;
    final trimmed = spokenText.trim();
    if (trimmed.length < 3) return false;

    final nonLatinRegexMap = <String, RegExp>{
      'ja': RegExp(r'[\u3040-\u30ff\u4e00-\u9faf]'),
      'ko': RegExp(r'[\uac00-\ud7af\u1100-\u11ff]'),
      'zh': RegExp(r'[\u4e00-\u9fff]'),
      'hi': RegExp(r'[\u0900-\u097f]'),
      'ta': RegExp(r'[\u0b80-\u0bff]'),
      'si': RegExp(r'[\u0d80-\u0dff]'),
      'ar': RegExp(r'[\u0600-\u06ff]'),
      'ru': RegExp(r'[\u0400-\u04ff]'),
      'th': RegExp(r'[\u0e00-\u0e7f]'),
    };
    final nativeRegex = nonLatinRegexMap[bundle.code];
    if (nativeRegex != null) {
      return !nativeRegex.hasMatch(trimmed) && RegExp(r'[a-zA-Z]{3,}').hasMatch(trimmed);
    }

    return RegExp(
      r"\b(what do you|where is|how much|can you|i want to|i would like|my name is|good morning|thank you|i don't know|please tell me)\b",
      caseSensitive: false,
    ).hasMatch(trimmed);
  }

  /// Builds a contextual native-language reaction referencing the learner's spoken words/question
  /// when running offline/local resilience across all 20 languages.
  static String buildContextualLocalReply({
    required String spokenText,
    required String targetLanguage,
    List<String> recentBotTexts = const [],
  }) {
    final bundle = resolve(targetLanguage);
    final clean = spokenText
        .replaceAll(RegExp(r'''[.,\/#!$%\^&\*;:{}=\-_`~()?"'「」『』、。！？\u060C\u061B\u061F\u0964]'''), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final words = clean.split(' ').where((w) => w.length >= 2).toList();
    final excerpt = words.isNotEmpty
        ? words.take(4).join(' ')
        : (clean.length > 20 ? clean.substring(0, 20) : clean);
    final isQuestion = RegExp(r'[?？؟]').hasMatch(spokenText);

    final Map<String, Map<String, List<String>>> echoTemplates = {
      'si': {
        'q': ['ඔබ ඇහුව "$excerpt" ගැන හොඳ ප්‍රශ්නයක්!'],
        'a': ['ඔබ කිව්ව "$excerpt" ගැන අදහස හරිම හොඳයි!', '"$excerpt" ගැන මට පැහැදිලිව තේරුණා!'],
      },
      'ta': {
        'q': ['"$excerpt" பற்றி நீங்கள் கேட்டது நல்ல கேள்வி!'],
        'a': ['"$excerpt" என்று நீங்கள் சொன்னது தெளிவாகப் புரிந்தது!', '"$excerpt" பற்றிய உங்கள் கருத்து அருமை!'],
      },
      'hi': {
        'q': ['"$excerpt" के बारे में यह एक अच्छा सवाल है!'],
        'a': ['"$excerpt" के बारे में आपने बहुत सही कहा!', '"$excerpt" सुनकर अच्छा लगा!'],
      },
      'ja': {
        'q': ['「$excerpt」について良い質問ですね！'],
        'a': ['「$excerpt」とおっしゃったのはとても自然ですね！', 'なるほど、「$excerpt」ということですね！'],
      },
      'ko': {
        'q': ["'$excerpt'에 대해 좋은 질문이에요!"],
        'a': ["'$excerpt'라고 말씀하신 표현이 아주 자연스러워요!", "'$excerpt' 이야기 잘 들었어요!"],
      },
      'zh': {
        'q': ['关于“$excerpt”，这是个很好的问题！'],
        'a': ['你提到的“$excerpt”非常自然！', '明白，你刚才说的“$excerpt”很有道理！'],
      },
      'ar': {
        'q': ['سؤال رائع حول "$excerpt"!'],
        'a': ['فهمت حديثك عن "$excerpt" بكل وضوح!', 'تعبيرك عن "$excerpt" طبيعي جداً!'],
      },
      'ru': {
        'q': ['Отличный вопрос про «$excerpt»!'],
        'a': ['Понятно насчёт «$excerpt» — звучит естественно!', 'Отлично сказали про «$excerpt»!'],
      },
      'fr': {
        'q': ['Excellente question à propos de « $excerpt » !'],
        'a': ["C'est très naturel ce que vous avez dit à propos de « $excerpt » !"],
      },
      'es': {
        'q': ['¡Muy buena pregunta sobre "$excerpt"!'],
        'a': ['¡Entendido lo de "$excerpt", sonó muy natural!'],
      },
      'de': {
        'q': ['Gute Frage zu „$excerpt“!'],
        'a': ['Alles klar zu „$excerpt“, das klang sehr natürlich!'],
      },
      'it': {
        'q': ['Ottima domanda su "$excerpt"!'],
        'a': ['Capito perfettamente riguardo a "$excerpt"!'],
      },
      'pt': {
        'q': ['Ótima pergunta sobre "$excerpt"!'],
        'a': ['Entendi sobre "$excerpt", soou muito natural!'],
      },
      'nl': {
        'q': ['Goede vraag over "$excerpt"!'],
        'a': ['Duidelijk over "$excerpt", dat klonk heel natuurlijk!'],
      },
      'tr': {
        'q': ['"$excerpt" hakkında güzel bir soru!'],
        'a': ['"$excerpt" hakkında söylediklerin gayet net ve doğal!'],
      },
      'vi': {
        'q': ['Câu hỏi rất hay về "$excerpt"!'],
        'a': ['Tôi hiểu ý bạn về "$excerpt" rồi, nghe rất tự nhiên!'],
      },
      'id': {
        'q': ['Pertanyaan bagus tentang "$excerpt"!'],
        'a': ['Mengerti soal "$excerpt", kedengarannya sangat natural!'],
      },
      'th': {
        'q': ['เป็นคำถามที่ดีเกี่ยวกับ "$excerpt" เลยครับ!'],
        'a': ['เข้าใจเรื่อง "$excerpt" แล้วครับ พูดได้เป็นธรรมชาติมาก!'],
      },
      'sv': {
        'q': ['Bra fråga om "$excerpt"!'],
        'a': ['Jag förstår vad du menar med "$excerpt", det lät väldigt naturligt!'],
      },
    };

    final langPool = echoTemplates[bundle.code];
    if (excerpt.length >= 2 && langPool != null) {
      final candidates = isQuestion ? langPool['q']! : langPool['a']!;
      final freshEcho = candidates
          .where((c) => !recentBotTexts.any((h) => h.toLowerCase().contains(c.substring(0, c.length > 12 ? 12 : c.length).toLowerCase())))
          .toList();
      if (freshEcho.isNotEmpty) {
        return freshEcho[_rand.nextInt(freshEcho.length)];
      }
    }

    final unusedTurns = bundle.dialogueTurns
        .where((t) => !recentBotTexts.any((prev) => prev.contains(t.reply)))
        .toList();
    final turnPool = unusedTurns.isNotEmpty ? unusedTurns : bundle.dialogueTurns;
    return turnPool[_rand.nextInt(turnPool.length)].reply;
  }
}
