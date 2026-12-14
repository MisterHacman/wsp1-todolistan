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
            name TEXT NOT NULL)')

puts "🍎 Fyller på med data..."
db.execute('INSERT INTO priorities (name) VALUES ("Brådskande")')
db.execute('INSERT INTO priorities (name) VALUES ("Sekundär")')
db.execute('INSERT INTO priorities (name) VALUES ("Ovesäntlig")')

db.execute('INSERT INTO roles (name) VALUES ("Ägare")')
db.execute('INSERT INTO roles (name) VALUES ("Ansvarig")')
db.execute('INSERT INTO roles (name) VALUES ("Revisor")')

db.execute('INSERT INTO users (name, password) VALUES ("admin", "admin")')
db.execute('INSERT INTO users (name, password) VALUES ("random", "admin2")')

db.execute("INSERT INTO todos (name,description, completed,created,deadline, priority_id,user_id ) VALUES ('Todolistan','Gör färdigt projektet.',0,'2026-12-09','2026-12-15',2,1)")
db.execute("INSERT INTO todos (name,description, completed,created,deadline, priority_id,user_id ) VALUES ('Fixa ändringar','Mycket viktigt att göra klart för CRUD.',1,'2026-12-14','2026-12-15',1,1)")
db.execute("INSERT INTO todos (name,description, completed,created,deadline, priority_id,user_id ) VALUES ('Todo-CRUD','Implementera CRUD för todo-tabellen.',1,'2026-12-14','2026-12-15',1,1)")
db.execute("INSERT INTO todos (name,description, completed,created,priority_id,user_id ) VALUES ('Nånting','Vad ska jag göra?',0,'2026-12-14',3,2)")
db.execute("INSERT INTO todos (name,description, completed,created,deadline, priority_id,user_id ) VALUES ('User-CRUD','Fixa CRUD för user-tabellen',0,'2026-12-14','2026-12-15',1,1)")

db.execute("INSERT INTO owners (user_id, todo_id, role_id) VALUES (1, 1, 1)")
db.execute("INSERT INTO owners (user_id, todo_id, role_id) VALUES (1, 2, 1)")
db.execute("INSERT INTO owners (user_id, todo_id, role_id) VALUES (1, 3, 1)")
db.execute("INSERT INTO owners (user_id, todo_id, role_id) VALUES (2, 4, 1)")
db.execute("INSERT INTO owners (user_id, todo_id, role_id) VALUES (1, 5, 1)")

puts "✅ Databasen är seedad!"