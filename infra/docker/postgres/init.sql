-- Runs once on first container start.
-- Separate database for the automated test suite so tests never touch dev data.
CREATE DATABASE nova_test OWNER nova;
\connect nova
CREATE EXTENSION IF NOT EXISTS pgcrypto;
\connect nova_test
CREATE EXTENSION IF NOT EXISTS pgcrypto;
