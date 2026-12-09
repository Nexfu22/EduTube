import 'package:google_generative_ai/google_generative_ai.dart';
import 'secrets.dart';

class GeminiService {
  static const String _apiKey = geminiApiKey; // paste your key here

  late final GenerativeModel _model;

  GeminiService() {
    _model = GenerativeModel(
      model: 'gemini-3.5-flash-lite',
      apiKey: _apiKey,
    );
  }

  /// Returns true if the query is educational, false otherwise.
  Future<bool> isEducational(String query) async {
 final prompt = '''
You are a strict content classifier for a search query filter. Your ONLY job is to decide if a search query is EDUCATIONAL or NOT, for the purpose of allowing/blocking a YouTube search.

Definition of EDUCATIONAL:
- Programming, cybersecurity, software tools, and tech tutorials
- Skill-building content (how something works, technical how-tos)
- Gym, fitness, and workout content (exercises, training routines, form tutorials)
- Documentaries and explainer content about real technology topics
- Certification/exam prep content
- University lectures or academic course content

Definition of NOT EDUCATIONAL:
- Political or economic commentary, analysis, or news (even if presented in an "explainer" style by commentary channels)
- Entertainment talk shows, storytelling, podcasts, or Q&A/chat content meant for entertainment rather than instruction
- Sports content (football, handball, or any sport commentary/highlights/matches) — NOTE: gym/fitness/workout content is NOT sports commentary and should be classified as educational
- General entertainment, comedy, pranks, vlogs, gaming for fun, music videos, memes
- Celebrity/gossip content, reaction videos, unboxing for entertainment
- Generic/ambiguous single words with no clear educational intent (e.g. "funny", "trending")

Rules:
- If the query mentions a technical tool, course, tutorial, or a clear academic/skill topic, classify as educational — even if the topic sounds advanced or niche (e.g. hacking tools, security tools used for learning purposes count as educational).
- Gym/fitness/workout queries are ALWAYS educational, even though they involve physical activity.
- Sports (football, handball, etc.) is NEVER educational, even if it includes analysis or commentary.
- Political/economic commentary channels are NEVER educational, even if they use an explainer or "did you know" style.
- If genuinely ambiguous with no educational signal at all, default to NOT educational.
- Do not explain your reasoning. Do not add punctuation.

Examples:
Query: "nmap full course" -> yes
Query: "cybersecurity for beginners" -> yes
Query: "sql injection tutorial" -> yes
Query: "chest workout for beginners" -> yes
Query: "how to deadlift properly" -> yes
Query: "economic analysis today" -> no
Query: "political commentary" -> no
Query: "football match highlights" -> no
Query: "funny storytelling podcast" -> no

Now classify this query. Reply with ONLY "yes" or "no", nothing else.

Query: "$query"
Answer:
''';

    try {
  final response = await _model.generateContent([Content.text(prompt)]);
  final answer = response.text?.trim().toLowerCase() ?? '';
  print('Gemini raw answer: $answer'); 
  return answer.startsWith('yes');
} catch (e) {
  print('Gemini error: $e'); 
  return false;
}
  }
}
