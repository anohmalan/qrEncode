require "bundler/inline"

gemfile do
    source "http://rubygems.org"
    gem "puma" 
    gem "rackup"
    gem "faraday"   
    gem "sinatra-contrib"
end

require "date"
require "sinatra/base"
require "sinatra/reloader"
require "securerandom"
require "random/formatter"
require_relative "auth.rb"

class MySinatraApp < Sinatra::Base
  set :views, File.join(__dir__, "views")
  set :public_folder, File.join(__dir__, "public")


    configure :development do
        register Sinatra::Reloader
    end

    def authorize
        auth =  Rack::Auth::Basic::Request.new(request.env) 

        return unless auth.provided? && auth.basic? && auth.credentials

        username, password = auth.credentials 
        user = authenticate(username, password)

        if user
          @user = username
        end
    end

    # Avant chaque route
    before do
        authorize
        # trouver l'utilisateur authentifié, s'il existe
    end

    def guard!
        auth_required = [
            401,
            { "WWW-Authenticate" => "Basic" },
            "Invalid credentials"
        ]
        halt auth_required unless @user
    end

    file_path = "database.json"

    ALLOWED_FORMATS = ["PNG", "PNG32", "EPS", "SVG", "XPM", "ANSI", "ANSI256", "ASCII", "ASCIIi", "UTF8", "UTF8i", "ANSIUTF8", "ANSIUTF8i", "ANSI256UTF8"]
    ALLOWED_OPTIONS = ["-t", "-s"]

    before do
      @file_content = File.read(file_path)
    end

    get "/" do
      erb :gallery
      #send_file File.join(__dir__, "gallery.html")
    end

    get "/files" do
      utilisateur = @user
      status = 200
      headers = {"Content-Type"=> "application/json"}

      data = JSON.parse(@file_content,symbolize_names: true) rescue []

      if !utilisateur.to_s.empty?
        data = data.sort_by { |p| [p[:username] == utilisateur ? 0 : 1 , (DateTime.parse(p[:timestamp]))]}
      else
        data = data.sort_by { |p| [DateTime.parse(p[:timestamp])]}.reverse
      end
      
      files = []

      data.each do |file| 
        private = !file[:password].to_s.empty?
        mine = (file[:username] == utilisateur) 
        files << file.slice(:uuid,:name,:timestamp).merge(private: private, mine: mine)
      end

      status = 200
      headers = {"Content-Type"=> "application/json"}

      return [status, headers, files.to_json]

    end

    get "/files/:uuid" do
      utilisateur = @user
      uuid = params["uuid"]
      password = params["pass"]

      data = JSON.parse(@file_content, symbolize_names: true) rescue []

      file_correspond = data.find { |file| file[:uuid] == uuid }

      halt 404, "File not found" if file_correspond.nil?

      mine = (file_correspond[:username] == utilisateur)
      private = !file_correspond[:password].to_s.empty?

      if private
        unless mine || file_correspond[:password] == password
          halt 403, "Access denied"
        end
      end

      filepath = File.join("results", "#{uuid}.PNG")

      halt 404, "Transformed file missing" unless File.exist?(filepath)

      headers "Content-Type" => "image/png"
      status = 200

      send_file filepath
      return [status, headers,""]
    end


    get "/login" do
      guard!
      headers = { "WWW-Authenticate" => "Basic"}

      redirect "/", 303
    end

    get "/add" do
      guard!
      erb :add
    end

    post "/files" do
      guard! 

      halt 400, "Options manquantes" unless params["options"]

      utilisateur = @user
      date = DateTime.now.to_s
      password = params["password"]
      is_private = !password.to_s.strip.empty?

      original_file = params["original_file"]
      file_name = original_file["filename"]
      file_temp_path = original_file["tempfile"].path

      id = SecureRandom.uuid
      options = JSON.parse(params["options"])
      option = options["option"]
      some = options["some"].to_s.strip.upcase
      output = id

      result = nil
      cmd = nil

      if option.nil? || option.empty?
        cmd = "qrencode -o results/#{output}.PNG -r #{file_temp_path}"
      else
        unless ALLOWED_OPTIONS.include?(option)
          halt 400, "Option invalide"
        end

        if option == "-t"
          unless ALLOWED_FORMATS.include?(some)
            halt 400, "Format invalide"
          end
          cmd = "qrencode -o results/#{output}.#{some} -r #{file_temp_path} #{option} #{some}"
        elsif option == "-s"
          cmd = "qrencode -o results/#{output}.PNG -r #{file_temp_path} #{option} #{some}"
        end
      end

      stdout, stderr, status = Open3.capture3(cmd)
      unless status.success?
        halt 400, stderr.strip
    end

    tranformation = { uuid: id, name: file_name, timestamp: date, username: utilisateur, password: password }

    data = JSON.parse(File.read("database.json")) rescue []
    data << tranformation
    File.write("database.json", JSON.pretty_generate(data))

    content_location = "/files/#{id}"

    headers "Content-Location" => content_location,
            "Content-Type" => "image/png"
    status 201

    redirect "/add"
    return [status, headers, ""]
  end

    patch "/files/:uuid" do
      guard!
      utilisateur = @user 

      uuid = params["uuid"]

      received = request.body.read
      request.body.rewind

      data = JSON.parse(@file_content, symbolize_names: true) rescue []

      unless data.any? { |file| file[:uuid] == uuid && utilisateur == file[:username]}
        return [404, {"Content-Type" => "text/plain"}, "File not found"]
      end

      data.each do |file|
        if file[:uuid] == uuid
           file[:password] = received
        end
      end
      File.write(("database.json"),JSON.pretty_generate(data))

      status = 204
      headers = {"Content-Type"=> "application/json"}

      return [status, headers, ""]
    end
    
    delete "/files/:uuid" do
      guard!
      utilisateur = @user 

      uuid = params["uuid"]

      data = JSON.parse(@file_content, symbolize_names: true) rescue []

      unless data.any? { |file| file[:uuid] == uuid && utilisateur == file[:username]}
        return [404, {"Content-Type" => "text/plain"}, "File not found"]
      end

      data.reject! do |file|
        if file[:uuid] == uuid
          file[:uuid] == uuid
        end
      end
      File.write(("database.json"),JSON.pretty_generate(data))

      status = 204
      headers = {"Content-Type"=> "application/json"}

      return [status, headers, ""]
    end

    get "/useradd" do 
      erb :useradd
    end
    post "/useradd" do
      username = params["username"]
      password = params["password"]

      user = add_user(username, password)

      headers = {"Content-Type"=> "text/plain"}
      return [200, user[1]]
    end
    
    # ...

    run! if app_file == $0
end