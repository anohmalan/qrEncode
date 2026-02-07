require "bundler/inline"

gemfile do
    source "http://rubygems.org"
    gem "faraday"

    # https://github.com/lostisland/faraday-multipart
    gem "faraday-multipart"
end

require "faraday"
require "faraday/multipart"

server = Faraday.new("http://localhost:4567") do |f|
  f.request :multipart
end

# -----------------------------
# Ajouter un new fichier
# -----------------------------

server.set_basic_auth "alice", "pwda"

# data = {
#   title: "demofileupload",
#   demo_file: Faraday::Multipart::FilePart.new("file.txt", "text/plain")
# }

payload = {
  password: "shawi123",
  original_file: Faraday::Multipart::FilePart.new("demo.txt", "text/plain"),
  options: { some: 30, option: "-s" }.to_json
}

response = server.post("/files", payload)

if(response.body.empty?)
  puts "... Fichier traité ..."
  elsif
    puts response.body
end

# -----------------------------
# Ajouter un new user
# -----------------------------

# data2 = {
#   username: "rosfl",
#   password: "dxlk"  
# }

# response = server.post(
#   "/useradd",
#   URI.encode_www_form(data),
#   { "Content-Type" => "application/x-www-form-urlencoded" }
# )

# p response.body