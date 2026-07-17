PRAGMA foreign_keys = ON;

CREATE TABLE users (
  id TEXT PRIMARY KEY,
  name TEXT,
  primary_language TEXT NOT NULL,
  studied_languages_json TEXT NOT NULL DEFAULT '[]',
  language_levels_json TEXT NOT NULL DEFAULT '{}',
  learning_preferences_json TEXT NOT NULL DEFAULT '{}',
  daily_goal INTEGER NOT NULL DEFAULT 10,
  created_at TEXT NOT NULL
);

CREATE TABLE learning_items (
  id TEXT PRIMARY KEY,
  source_text TEXT NOT NULL,
  translation TEXT NOT NULL,
  source_language TEXT NOT NULL,
  target_language TEXT NOT NULL,
  explanation TEXT,
  examples_json TEXT NOT NULL DEFAULT '[]',
  alternatives_json TEXT NOT NULL DEFAULT '[]',
  category TEXT,
  theme TEXT,
  difficulty INTEGER NOT NULL DEFAULT 1 CHECK(difficulty BETWEEN 1 AND 5),
  created_at TEXT NOT NULL,
  last_reviewed_at TEXT,
  next_review_at TEXT,
  review_count INTEGER NOT NULL DEFAULT 0,
  correct_count INTEGER NOT NULL DEFAULT 0,
  incorrect_count INTEGER NOT NULL DEFAULT 0,
  mastery REAL NOT NULL DEFAULT 0 CHECK(mastery BETWEEN 0 AND 1),
  review_priority REAL NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'new'
    CHECK(status IN ('new', 'learning', 'review', 'mastered', 'archived')),
  ease_factor REAL NOT NULL DEFAULT 2.5,
  interval_days INTEGER NOT NULL DEFAULT 0,
  lapse_count INTEGER NOT NULL DEFAULT 0,
  UNIQUE(source_text, translation, source_language, target_language)
);

CREATE TABLE learning_sessions (
  id TEXT PRIMARY KEY,
  started_at TEXT NOT NULL,
  duration_seconds INTEGER NOT NULL DEFAULT 0,
  exercise_type TEXT NOT NULL,
  studied_language TEXT NOT NULL,
  question_count INTEGER NOT NULL,
  correct_answers INTEGER NOT NULL,
  incorrect_answers INTEGER NOT NULL,
  score REAL NOT NULL,
  item_ids_json TEXT NOT NULL DEFAULT '[]'
);

CREATE TABLE user_answers (
  id TEXT PRIMARY KEY,
  session_id TEXT NOT NULL,
  learning_item_id TEXT,
  question TEXT NOT NULL,
  expected_answer TEXT NOT NULL,
  given_answer TEXT NOT NULL,
  result TEXT NOT NULL,
  response_time_ms INTEGER NOT NULL,
  hints_used INTEGER NOT NULL DEFAULT 0,
  error_type TEXT,
  answered_at TEXT NOT NULL,
  FOREIGN KEY(session_id) REFERENCES learning_sessions(id) ON DELETE CASCADE,
  FOREIGN KEY(learning_item_id) REFERENCES learning_items(id) ON DELETE SET NULL
);

CREATE TABLE settings (
  key TEXT PRIMARY KEY,
  value_json TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE INDEX idx_learning_items_due
  ON learning_items(status, next_review_at);
CREATE INDEX idx_learning_items_languages
  ON learning_items(source_language, target_language);
CREATE INDEX idx_answers_date ON user_answers(answered_at);
