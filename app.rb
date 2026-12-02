require 'debug'
require "awesome_print"

class App < Sinatra::Base
    register Sinatra::Reloader

    def db
      return @db if @db

      @db = SQLite3::Database.new(DB_PATH)
      @db.results_as_hash = true

      return @db
    end

    get '/' do
        erb :'index'
    end

    get '/todos' do
        @priorities = db.execute("SELECT * FROM priorities")
        @todo_hash = {}
        @priorities.each do |priority|
            @todo_hash[priority["id"]] = db.execute("SELECT * FROM todos WHERE priority_id=?", priority["id"])
        end
        ap @priorities
        ap @todo_hash
        erb :'todos/index'
    end

    get '/todos/:id' do |id|
        @todo = db.execute("SELECT * FROM todos WHERE id=?", id).first
        @created = Date.parse(@todo["created"])
        @deadline = @todo["deadline"] != nil ? Date.parse(@todo["deadline"]) : nil
        @swedish_months = [
            "Januari", "Februari", "Mars", "April", "Maj", "Juni",
            "Juli", "Augusti", "September", "Oktober" "November", "December"
        ]
        @priority = db.execute("SELECT * FROM priorities WHERE id=?", @todo["priority_id"]).first
        @user = db.execute("SELECT id, name FROM users WHERE id=?", @todo["user_id"]).first
        @owners = db.execute("SELECT users.id, users.name FROM users JOIN owners ON users.id=owners.user_id WHERE owners.todo_id=?", id)
        ap @todo
        ap @priority
        ap @user
        ap @owners
        erb :'todos/show'
    end
end
