CREATE TABLE health_profiles (
  id TEXT PRIMARY KEY,
  full_name TEXT NOT NULL,
  age INTEGER NOT NULL,
  gender TEXT NOT NULL,
  height_cm REAL NOT NULL,
  weight_kg REAL NOT NULL,
  blood_group TEXT NOT NULL,
  smoking_habit TEXT NOT NULL,
  alcohol_consumption TEXT NOT NULL,
  allergies TEXT,
  other_condition TEXT,
  family_history_none INTEGER NOT NULL DEFAULT 0,
  include_health_records_for_ai INTEGER NOT NULL DEFAULT 1,
  include_activity_tracking_for_ai INTEGER NOT NULL DEFAULT 1,
  include_sleep_metrics INTEGER NOT NULL DEFAULT 1,
  include_water_tracking INTEGER NOT NULL DEFAULT 1,
  include_step_tracking INTEGER NOT NULL DEFAULT 1,
  last_updated TEXT NOT NULL
);

CREATE TABLE health_profile_conditions (
  id TEXT PRIMARY KEY,
  profile_id TEXT NOT NULL,
  condition_name TEXT NOT NULL,
  FOREIGN KEY (profile_id) REFERENCES health_profiles(id) ON DELETE CASCADE
);

CREATE TABLE health_profile_medications (
  id TEXT PRIMARY KEY,
  profile_id TEXT NOT NULL,
  medication_name TEXT NOT NULL,
  FOREIGN KEY (profile_id) REFERENCES health_profiles(id) ON DELETE CASCADE
);

CREATE TABLE health_profile_family_history (
  id TEXT PRIMARY KEY,
  profile_id TEXT NOT NULL,
  condition_name TEXT NOT NULL,
  relationship TEXT NOT NULL,
  FOREIGN KEY (profile_id) REFERENCES health_profiles(id) ON DELETE CASCADE
);

CREATE TABLE health_profile_goals (
  id TEXT PRIMARY KEY,
  profile_id TEXT NOT NULL,
  goal_name TEXT NOT NULL,
  FOREIGN KEY (profile_id) REFERENCES health_profiles(id) ON DELETE CASCADE
);
