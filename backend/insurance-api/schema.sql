CREATE TABLE policies (
  id TEXT PRIMARY KEY,
  company_name TEXT NOT NULL,
  policy_number TEXT NOT NULL UNIQUE,
  policy_holder_name TEXT NOT NULL,
  coverage_amount REAL NOT NULL,
  premium_amount REAL NOT NULL,
  start_date TEXT NOT NULL,
  expiry_date TEXT NOT NULL,
  premium_due_date TEXT,
  notes TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE family_members (
  id TEXT PRIMARY KEY,
  policy_id TEXT NOT NULL,
  name TEXT NOT NULL,
  relationship TEXT,
  created_at TEXT NOT NULL,
  FOREIGN KEY (policy_id) REFERENCES policies(id) ON DELETE CASCADE
);

CREATE TABLE claims (
  id TEXT PRIMARY KEY,
  policy_id TEXT NOT NULL,
  member_id TEXT,
  member_name TEXT,
  hospital_name TEXT NOT NULL,
  claim_amount REAL NOT NULL,
  claim_date TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('pending', 'approved', 'rejected')),
  notes TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (policy_id) REFERENCES policies(id) ON DELETE CASCADE,
  FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE SET NULL
);

CREATE TABLE documents (
  id TEXT PRIMARY KEY,
  policy_id TEXT,
  claim_id TEXT,
  kind TEXT NOT NULL,
  file_name TEXT NOT NULL,
  mime_type TEXT,
  storage_path TEXT NOT NULL,
  created_at TEXT NOT NULL,
  FOREIGN KEY (policy_id) REFERENCES policies(id) ON DELETE CASCADE,
  FOREIGN KEY (claim_id) REFERENCES claims(id) ON DELETE CASCADE
);

CREATE TABLE claim_health_records (
  claim_id TEXT NOT NULL,
  health_record_id TEXT NOT NULL,
  health_record_title TEXT NOT NULL,
  PRIMARY KEY (claim_id, health_record_id),
  FOREIGN KEY (claim_id) REFERENCES claims(id) ON DELETE CASCADE
);

CREATE INDEX idx_policies_expiry_date ON policies(expiry_date);
CREATE INDEX idx_claims_policy_id ON claims(policy_id);
CREATE INDEX idx_claims_status ON claims(status);
CREATE INDEX idx_documents_policy_id ON documents(policy_id);
CREATE INDEX idx_documents_claim_id ON documents(claim_id);
