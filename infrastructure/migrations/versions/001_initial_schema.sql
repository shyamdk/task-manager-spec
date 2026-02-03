-- Migration: 001_initial_schema
-- Description: Initial database schema for Task Manager
-- Created: 2026-02-03

-- Create tasks table
CREATE TABLE IF NOT EXISTS tasks (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL CHECK(length(title) <= 200),
    description TEXT CHECK(length(description) <= 5000),
    status TEXT NOT NULL CHECK(status IN ('TODO', 'IN_PROGRESS', 'COMPLETED', 'ARCHIVED')),
    priority TEXT NOT NULL DEFAULT 'MEDIUM' CHECK(priority IN ('LOW', 'MEDIUM', 'HIGH', 'URGENT')),
    owner_ocid TEXT NOT NULL CHECK(owner_ocid LIKE 'ocid1.user.oc1.%'),
    assignee_ocid TEXT CHECK(assignee_ocid IS NULL OR assignee_ocid LIKE 'ocid1.user.oc1.%'),
    due_date TEXT,
    tags TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_tasks_owner ON tasks(owner_ocid);
CREATE INDEX IF NOT EXISTS idx_tasks_assignee ON tasks(assignee_ocid) WHERE assignee_ocid IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_tasks_status ON tasks(status);
CREATE INDEX IF NOT EXISTS idx_tasks_priority ON tasks(priority);
CREATE INDEX IF NOT EXISTS idx_tasks_due_date ON tasks(due_date) WHERE due_date IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_tasks_created_at ON tasks(created_at);

-- Create trigger for auto-updating updated_at
CREATE TRIGGER IF NOT EXISTS tasks_updated_at_trigger
AFTER UPDATE ON tasks
FOR EACH ROW
BEGIN
    UPDATE tasks SET updated_at = datetime('now') WHERE id = NEW.id;
END;

-- Create schema_migrations table
CREATE TABLE IF NOT EXISTS schema_migrations (
    version INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    applied_at TEXT NOT NULL DEFAULT (datetime('now'))
);

-- Record this migration
INSERT INTO schema_migrations (version, name) VALUES (1, 'initial_schema');

-- Enable WAL mode for better concurrency
PRAGMA journal_mode=WAL;
PRAGMA foreign_keys=ON;
PRAGMA synchronous=NORMAL;
