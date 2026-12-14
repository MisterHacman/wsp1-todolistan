require 'debug'
require "awesome_print"
require 'digest'

class App < Sinatra::Base
    register Sinatra::Reloader

    def db
      return @db if @db

      @db = SQLite3::Database.new(DB_PATH)
      @db.results_as_hash = true

      return @db
    end

    def validate_password(user_id, hash)
        user = db.execute("SELECT * FROM users WHERE id=?", user_id).first
        if hash != Digest::SHA2.hexdigest(user["password"]) then
            redirect 'failed_login'
        end
        return user, hash
    end

    get '/' do
        erb :'index'
    end

    get '/login' do
        erb :'login'
    end
    post '/login' do
        user_id = db.execute("SELECT id FROM users WHERE name=?", params["username"]).first["id"]
        password = Digest::SHA2.hexdigest(params["password"])
        validate_password(user_id, password)
        redirect "/users/#{user_id}?password=#{password}"
    end
    get '/failed_login' do
        erb :'failed_login'
    end

    get '/users/:id/todos/new' do |id|
        @user, @url_password = validate_password(id, params["password"])
        @priorities = db.execute("SELECT * FROM priorities")
        print "Priorities: "
        ap @priorities
        erb :'todos/new'
    end
    post '/todos' do
        @user, @url_password = validate_password(params["user_id"], params["password"])
        matches = db.execute("SELECT * FROM todos WHERE name=?", params["name"])
        if matches.length > 0 then
            redirect "/users/#{user_id}?password=#{password}"
        end
        db.execute(
            "INSERT INTO todos (name, description, completed, created, deadline, priority_id, user_id) VALUES (?, ?, 0, DATE(), ?, ?, ?)",
            [
                params["name"], params["description"] != "" ? params["description"] : "NULL",
                params["deadline"] != "" ? params["deadline"] : "NULL", params["priority"], params["user_id"]
            ]
        )
        todo_id = db.last_insert_row_id
        db.execute("INSERT INTO owners (todo_id, user_id, role_id) VALUES (?, ?, 1)", [todo_id, params["user_id"]])
        print "Todo_id: "
        ap todo_id
        redirect "/users/#{params["user_id"]}?password=#{params["password"]}"
    end

    get '/users/:id' do |id|
        @user, @url_password = validate_password(id, params["password"])
        @user = db.execute("SELECT id, name FROM users WHERE id=?", id).first
        @todos = db.execute(
            "SELECT todos.*, roles.name as role_name FROM owners\
                JOIN todos ON todos.id=owners.todo_id\
                JOIN roles ON roles.id=owners.role_id\
                WHERE owners.user_id=?", id)
        print "User: "
        ap @user
        print "Todos: "
        ap @todos
        erb :'users/show'
    end

    get '/todos(/user/:id)?' do
        if params["id"] then
            @user, @url_password = validate_password(params["id"], params["password"])
        end
        @priorities = db.execute("SELECT * FROM priorities")
        @todo_hash = {}
        @priorities.each do |priority|
            @todo_hash[priority["id"]] = db.execute("SELECT * FROM todos WHERE priority_id=?", priority["id"])
        end
        @completed_todos = db.execute("SELECT * FROM todos WHERE completed=1")
        print "Priorities: "
        ap @priorities
        print "Todo hash: "
        ap @todo_hash
        erb :'todos/index'
    end

    get '/todos/:id(/users/:user_id)?' do
        if params["user_id"] then
            @user, @url_password = validate_password(params["user_id"], params["password"])
        end
        @todo = db.execute("SELECT * FROM todos WHERE id=?", params["id"]).first
        @created = Date.parse(@todo["created"])
        @deadline = @todo["deadline"] != nil ? Date.parse(@todo["deadline"]) : nil
        @swedish_months = [
            "Januari", "Februari", "Mars", "April", "Maj", "Juni", "Juli", "Augusti", "September", "Oktober", "November", "December"
        ]
        @priority = db.execute("SELECT * FROM priorities WHERE id=?", @todo["priority_id"]).first
        @creator = db.execute("SELECT id, name FROM users WHERE id=?", @todo["user_id"]).first
        @owners = db.execute(
            "SELECT owners.*, users.name, roles.name as role_name FROM users\
                JOIN owners ON users.id=owners.user_id\
                JOIN roles ON owners.role_id=roles.id\
                WHERE owners.todo_id=?", params["id"])
        @is_owner = db.execute(
            "SELECT * FROM roles JOIN owners ON roles.id=owners.role_id WHERE owners.user_id=? AND owners.todo_id=?",
            [params["user_id"], params["id"]]
        ).length > 0
        @roles = db.execute("SELECT * FROM roles")
        print "Todo: "
        ap @todo
        print "Priority: "
        ap @priority
        print "Creator: "
        ap @creator
        print "Owners: "
        ap @owners
        print "Is owner: "
        ap @is_owner
        erb :'todos/show'
    end

    post '/todos/:id/delete' do |id|
        @user, @url_password = validate_password(params["user_id"], params["password"])
        db.execute("DELETE FROM todos WHERE id=?", id)
        db.execute("DELETE FROM owners WHERE todo_id=?", id)
        redirect "/users/#{params["user_id"]}?password=#{params["password"]}"
    end

    get '/todos/:id/edit' do |id|
        @user, @url_password = validate_password(params["user_id"], params["password"])
        @todo = db.execute("SELECT * FROM todos WHERE id=?", id).first
        @priorities = db.execute("SELECT * FROM priorities")
        print "Todo: "
        ap @todo
        print "Priorities: "
        ap @priorities
        erb :'todos/edit'
    end

    post '/owners/:id/update' do |id|
        @user, @url_password = validate_password(params["user_id"], params["password"])
        if params["role_id"] == "" then
            db.execute("DELETE FROM owners WHERE id=?", id)
        else
            db.execute("UPDATE owners SET role_id=? WHERE id=?", [params["role_id"], id])
        end
        redirect "/users/#{params["user_id"]}?password=#{params["password"]}"
    end
    post '/users/:id/update' do |id|
        @user, @url_password = validate_password(params["user_id"], params["password"])
        if params.has_key? "name" then
            db.execute("UPDATE todos SET name=? WHERE id=?", [params["name"], id])
        end
        if params.has_key? "password" then
            db.execute("UPDATE todos SET password=? WHERE id=?", [params["password"], id])
        end
        redirect "/users/#{params["user_id"]}?password=#{params["password"]}"
    end
    post '/todos/:id/update' do |id|
        @user, @url_password = validate_password(params["user_id"], params["password"])
        if params.has_key? "name"
            db.execute("UPDATE todos SET name=? WHERE id=?", [params["name"], id])
        end
        if params.has_key? "description"
            db.execute("UPDATE todos SET description=? WHERE id=?", [params["description"], id])
        end
        if params.has_key? "completed" then
            db.execute("UPDATE todos SET completed=? WHERE id=?", [params["completed"].to_i, id])
        end
        if params.has_key? "deadline"
            db.execute("UPDATE todos SET deadline=? WHERE id=?", [params["deadline"], id])
        end
        if params.has_key? "priority"
            db.execute("UPDATE todos SET priority_id=? WHERE id=?", [params["priority"], id])
        end
        ap params.except("id", "user_id", "password")
        redirect "/users/#{params["user_id"]}?password=#{params["password"]}"
    end
end
