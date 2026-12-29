require 'rack/auth/basic'
require 'rack/utils'

class AdminAuthentication
  REALM = 'Administration'.freeze

  def self.wrap(app)
    Rack::Auth::Basic.new(app, REALM) do |username, password|
      valid?(username, password)
    end
  end

  def self.valid?(username, password)
    expected_username = ENV['ADMIN_USERNAME']
    expected_password = ENV['ADMIN_PASSWORD']

    return false unless username.is_a?(String) && password.is_a?(String)
    return false if expected_username.nil? || expected_username.empty?
    return false if expected_password.nil? || expected_password.empty?

    Rack::Utils.secure_compare(username, expected_username) &&
      Rack::Utils.secure_compare(password, expected_password)
  end
end
