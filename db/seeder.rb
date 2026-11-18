require 'sqlite3'
require_relative '../config'

db = SQLite3::Database.new(DB_PATH)

puts "Använder databasen: #{DB_PATH}"
puts "🧹 Tar bort gamla tabeller..."
db.execute('DROP TABLE IF EXISTS todos')
db.execute('DROP TABLE IF EXISTS priorities')
db.execute('DROP TABLE IF EXISTS users')
db.execute('DROP TABLE IF EXISTS owners')
db.execute('DROP TABLE IF EXISTS roles')

puts "🧱 Skapar tabeller..."
db.execute('CREATE TABLE todos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            description TEXT,
            completed INTEGER DEFAULT 0,
            created DATE NOT NULL,
            deadline DATE,
            priority_id INTEGER NOT NULL,
            user_id INTEGER NOT NULL)')
db.execute('CREATE TABLE priorities (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL)')
db.execute('CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            password TEXT NOT NULL)')
db.execute('CREATE TABLE owners (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            todo_id INTEGER NOT NULL,
            user_id INTEGER NOT NULL,
            role_id INTEGER NOT NULL)')
db.execute('CREATE TABLE roles (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            description TEXT)')

puts "🍎 Fyller på med data..."
db.execute('INSERT INTO priorities (name) VALUES ("Brådskande")')
db.execute('INSERT INTO priorities (name) VALUES ("Prioriterad")')
db.execute('INSERT INTO priorities (name) VALUES ("Sekundär")')
db.execute('INSERT INTO priorities (name) VALUES ("Ovesäntlig")')
db.execute('INSERT INTO priorities (name) VALUES ("Obetydlig")')

db.execute('INSERT INTO roles (name, description) VALUES ("Ägare", "Ytterst ansvarig, men inte skapare")')
db.execute('INSERT INTO roles (name, description) VALUES ("Vice", "Ställföreträdande ägare")')
db.execute('INSERT INTO roles (name, description) VALUES ("Ansvarig", "Endast ansvarig för att slutföra todoposten")')
db.execute('INSERT INTO roles (name, description) VALUES ("Revisor", "Kontrollerar att todoavklarandet sköts rätt")')

db.execute('INSERT INTO users (name, password) VALUES ("admin", "admin")')

db.execute('INSERT INTO todos (name, created, priority_id, user_id) VALUES ("Skapa todolistan", DATE(), 1, 1)')
db.execute('INSERT INTO owners (todo_id, user_id, role_id) VALUES (1, 1, 1)')

puts "✅ Databasen är seedad!"