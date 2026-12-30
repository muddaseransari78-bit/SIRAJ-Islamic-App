
const String kGroqKey = String.fromEnvironment(
  'GROQ_API_KEY',
  defaultValue: '',
);

const String kGroqModel = 'openai/gpt-oss-120b';

/// Fallback model
const List<String> kGroqFallbacks = [
  'openai/gpt-oss-20b',
];
