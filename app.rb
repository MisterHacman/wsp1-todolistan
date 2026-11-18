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
        @priorities = db.execute("SELECT id, name FROM priorities")
        @todo_hash = {}
        @priorities.each do |priority|
            @todo_hash[priority["id"]] = db.execute("SELECT id, name FROM todos WHERE priority_id=?", priority["id"])
        end
        ap @priorities
        ap @todo_hash
        erb :'todos/index'
    end

end
