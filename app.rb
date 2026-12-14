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
        if hash != Digest::SHA2.hexdigest(user["password"])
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
        user_id = db.execute("SELECT id FROM users WHERE name=?", params["name"]).first["id"]
        password = Digest::SHA2.hexdigest(params["password"])
        validate_password(user_id, password)
        redirect "/users/#{user_id}?password=#{password}"
    end
    get '/failed_login' do
        erb :'failed_login'
    end

    get '/users/new' do
        erb :'users/new'
    end
    post '/users' do
        @name = params["name"]
        @password = params["password"]
        if @name == ""
            @invalid_name = true
        end
        if db.execute("SELECT id FROM users WHERE name=?", @name).length > 0
            @name_taken = true
            @keep_name = true
        end
        if @password.length < 5
            @invalid_password = true
            @keep_name = true
            @remove_password = true
        end
        if @password != params["password_rep"]
            @unequal_passwords = true
            @keep_name = true
        end
        if @invalid_name || @invalid_password || @unequal_passwords
            return erb :'users/new'
        end
        db.execute("INSERT INTO users (name, password) VALUES (?, ?)", [@name, @password])
        id = db.last_insert_row_id
        password = Digest::SHA2.hexdigest(@password)
        print "User id: "
        ap id
        redirect "/users/#{id}?password=#{password}"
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

    get '/users/:id/edit' do |id|
        @user, @url_password = validate_password(id, params["password"])
        @original_password = db.execute("SELECT password FROM users WHERE id=?", id).first["password"]
        @remove_password = true
        erb :'users/edit'
    end
    post '/users/:id/update' do |id|
        @user, @url_password = validate_password(id, params["old_password"])
        @original_password = db.execute("SELECT password FROM users WHERE id=?", id).first
        @name = params["name"]
        @password = params["password"]
        if @name == ""
            @invalid_name = true
        end
        if db.execute("SELECT id FROM users WHERE name=?", @name).length > 0
            @name_taken = true
            @keep_name = true
        end
        if @password.length < 5
            @invalid_password = true
            @keep_name = true
            @remove_password = true
        end
        if @password != params["password_rep"]
            @unequal_passwords = true
            @keep_name = true
        end
        if @invalid_name || @invalid_password || @unequal_passwords
            return erb :'users/new'
        end
        db.execute("UPDATE users SET name=? WHERE id=?", [params["name"], id])
        db.execute("UPDATE users SET password=? WHERE id=?", [params["password"], id])
        password = Digest::SHA2.hexdigest(@password)
        redirect "/users/#{id}?password=#{password}"
    end

    post '/users/:id/delete' do |id|
        db.execute("DELETE FROM users WHERE id=?", id)
        db.execute("DELETE FROM owners WHERE user_id=?", id)
        db.execute("DELETE FROM todos WHERE user_id=?", id)
        redirect "/todos"
    end

    get '/todos(/user/:id)?' do
        if params["id"]
            @user, @url_password = validate_password(params["id"], params["password"])
        end
        @priorities = db.execute("SELECT * FROM priorities")
        @todo_hash = {}
        @priorities.each do |priority|
            @todo_hash[priority["id"]] = db.execute("SELECT * FROM todos WHERE priority_id=?", priority["id"])
        end
        @completed_todos = db.execute("SELECT * FROM todos WHERE completed=1")
        todos = db.execute("SELECT * FROM owners")
        todos.each do |todo|
            puts "db.execute(\"INSERT INTO owners (user_id, todo_id, role_id) VALUES (#{todo["user_id"]}, #{todo["todo_id"]}, #{todo["role_id"]})\")"
        end
        print "Priorities: "
        ap @priorities
        print "Todo hash: "
        ap @todo_hash
        erb :'todos/index'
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
        if matches.length > 0
            redirect "/users/#{user_id}?password=#{@url_password}"
        end
        db.execute(
            "INSERT INTO todos (name, description, completed, created, deadline, priority_id, user_id) VALUES (?, ?, 0, DATE(), ?, ?, ?)",
            [
                params["name"], params["description"] != "" ? params["description"] : nil,
                params["deadline"] != "" ? params["deadline"] : nil, params["priority"], params["user_id"]
            ]
        )
        todo_id = db.last_insert_row_id
        db.execute("INSERT INTO owners (todo_id, user_id, role_id) VALUES (?, ?, 1)", [todo_id, params["user_id"]])
        print "Todo id: "
        ap todo_id
        redirect "/users/#{@user["id"]}?password=#{@url_password}"
    end

    get '/todos/:id(/users/:user_id)?' do
        if params["user_id"]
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
            "SELECT * FROM owners WHERE owners.user_id=? AND owners.todo_id=?",
            [params["user_id"], params["id"]]
        ).length > 0
        if @is_owner
            @role = db.execute(
                "SELECT roles.id FROM roles JOIN owners ON roles.id=owners.role_id WHERE owners.user_id=? AND owners.todo_id=?",
                [params["user_id"], params["id"]]
            ).first
        end
        users = db.execute("SELECT id, name FROM users")
        @non_owners = users.select {|user| db.execute("SELECT id FROM owners WHERE user_id=? AND todo_id=?", [user["id"], params["id"]]).length == 0}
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
    post '/todos/:id/update' do |id|
        @user, @url_password = validate_password(params["user_id"], params["password"])
        if params.has_key?("name") and params["name"] != ""
            db.execute("UPDATE todos SET name=? WHERE id=?", [params["name"], id])
        end
        if params.has_key? "description"
            db.execute("UPDATE todos SET description=? WHERE id=?", [params["description"] == "" ? nil : params["description"], id])
        end
        if params.has_key? "completed"
            db.execute("UPDATE todos SET completed=? WHERE id=?", [params["completed"].to_i, id])
        end
        if params.has_key? "deadline"
            db.execute("UPDATE todos SET deadline=? WHERE id=?", [params["deadline"] == "" ? nil : params["deadline"], id])
        end
        if params.has_key? "priority"
            db.execute("UPDATE todos SET priority_id=? WHERE id=?", [params["priority"].to_i, id])
        end
        print "Params: "
        ap params.except("id", "user_id", "password")
        redirect "/users/#{@user["id"]}?password=#{@url_password}"
    end

    post '/todos/:id/delete' do |id|
        @user, @url_password = validate_password(params["user_id"], params["password"])
        db.execute("DELETE FROM todos WHERE id=?", id)
        db.execute("DELETE FROM owners WHERE todo_id=?", id)
        redirect "/users/#{@user["id"]}?password=#{@url_password}"
    end

    post '/owners' do
        @user, @url_password = validate_password(params["id"], params["password"])
        db.execute("INSERT INTO owners (user_id, todo_id, role_id) VALUES (?, ?, ?)", [params["user_id"], params["todo_id"], params["role_id"]])
        redirect "/todos/#{params["todo_id"]}/users/#{@user["id"]}?password=#{@url_password}"
    end

    post '/owners/:id/update' do |id|
        @user, @url_password = validate_password(params["user_id"], params["password"])
        owner = db.execute("SELECT * FROM owners WHERE id=?", id).first
        if params["role_id"] == ""
            db.execute("DELETE FROM owners WHERE id=?", id)
        else
            db.execute("UPDATE owners SET role_id=? WHERE id=?", [params["role_id"], id])
        end
        redirect "/todos/#{owner["todo_id"]}/users/#{@user["id"]}?password=#{@url_password}"
    end
end