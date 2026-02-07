require "openssl"
require "json"

SHA_KEY = "DFkkjhjkfghdrtuJhjfgkhj7676tYEtyut67587buig67O0jObuy7i6"
USERS_FILE = "users.json"

def sha256(value)
  return nil if value.nil? || value.empty?
  OpenSSL::HMAC.hexdigest("sha256", SHA_KEY, value)
end

def load_users
  return [] unless File.exist?(USERS_FILE) || File.empty?(USERS_FILE)

  JSON.parse(File.read(USERS_FILE), symbolize_names: true) rescue []
end

def add_user(username, password)
  users = load_users

  if users.any? { |u| u[:username] == username }
    halt 400, "L'utilisateur existe déjà"
  end

  if password.nil? || password.strip.empty?
    halt 400, "Mot de passe invalide"
  end

  new_user = {
    id: users.empty? ? 1 : users.last[:id] + 1,
    username: username,
    password: sha256(password)
  }

  users << new_user
  File.write(USERS_FILE, JSON.pretty_generate(users))

  result = new_user.slice(:id, :username)
  return [result, "Utilisateur enregistré !"]
end

def authenticate(username, password)
  users = load_users

  users.select do |user|
    user.slice(:username, :password) == { username: username, password: sha256(password) }
  end.first&.slice(:id, :username)

end












# require "openssl"

# SHA_KEY = "DFkkjhjkfghdrtuJhjfgkhj7676tYEtyut67587buig67O0jObuy7i6"

# def sha256(value)
#   nil if value.nil? || value.empty?

#   OpenSSL::HMAC.hexdigest("sha256", SHA_KEY, value)
# end

# USERS = [
#   { id: 1, username: "alice", password: sha256("pwda") },
#   { id: 2, username: "bob", password: sha256("pwdb") },
#   { id: 3, username: "charlie", password: sha256("pwdc") },
#   { id: 4, username: "dave", password: sha256("pwdd") }
# ]
  
# # Returns corresponding user if username and password are correct
# def authenticate(username, password)
#   USERS.select do |user|
#     user.slice(:username, :password) == { username: username, password: sha256(password) }
#   end.first&.slice(:id, :username)
# end

