CREATE TABLE lifestyle_habits (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  name TEXT NOT NULL,
  reminder_hour INTEGER,
  reminder_minute INTEGER,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE lifestyle_habit_logs (
  id TEXT PRIMARY KEY,
  habit_id TEXT NOT NULL,
  user_id TEXT NOT NULL,
  completed_on TEXT NOT NULL,
  created_at TEXT NOT NULL,
  FOREIGN KEY (habit_id) REFERENCES lifestyle_habits(id) ON DELETE CASCADE
);

CREATE TABLE lifestyle_meals (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  meal_date TEXT NOT NULL,
  meal_type TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  calories INTEGER NOT NULL,
  source TEXT NOT NULL DEFAULT 'generated',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE lifestyle_food_logs (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  meal_type TEXT NOT NULL,
  name TEXT NOT NULL,
  calories INTEGER NOT NULL,
  logged_at TEXT NOT NULL
);

CREATE TABLE lifestyle_exercises (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  focus_area TEXT NOT NULL,
  duration_minutes INTEGER NOT NULL,
  beginner_friendly INTEGER NOT NULL DEFAULT 1,
  plan_source TEXT NOT NULL DEFAULT 'generated',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE lifestyle_exercise_logs (
  id TEXT PRIMARY KEY,
  exercise_id TEXT NOT NULL,
  user_id TEXT NOT NULL,
  completed_on TEXT NOT NULL,
  duration_minutes INTEGER,
  created_at TEXT NOT NULL,
  FOREIGN KEY (exercise_id) REFERENCES lifestyle_exercises(id) ON DELETE CASCADE
);

CREATE TABLE lifestyle_daily_routines (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  period TEXT NOT NULL,
  title TEXT NOT NULL,
  position_index INTEGER NOT NULL,
  is_generated INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE lifestyle_ai_recommendations (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  category TEXT NOT NULL,
  message TEXT NOT NULL,
  priority TEXT NOT NULL DEFAULT 'medium',
  generated_at TEXT NOT NULL
);
