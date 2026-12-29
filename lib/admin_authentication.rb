require 'rack/auth/basic'
require 'rack/request'
require 'rack/utils'

class AdminAuthentication < Rack::Auth::Basic
  REALM = 'Administration'.freeze

  def self.wrap(app)
    new(app)
  end

  def self.authenticate(controller)
    return controller.head(:forbidden) unless controller.request.ssl?

    controller.authenticate_or_request_with_http_basic(REALM) do |username, password|
      valid?(username, password)
    end
  end

  def self.valid?(username, password)
    expected_username = ENV['ADMIN_USERNAME']
    expected_password = ENV['ADMIN_PASSWORD']

    return false unless username.is_a?(String) && password.is_a?(String)
    return false if expected_username.nil? || expected_username.empty?
    return false if expected_username.include?(':')
    return false if expected_password.nil? || expected_password.empty?

    Rack::Utils.secure_compare(username, expected_username) &&
      Rack::Utils.secure_compare(password, expected_password)
  end

  def initialize(app)
    super(app, REALM) do |username, password|
      AdminAuthentication.valid?(username, password)
    end
  end

  def call(env)
    return forbidden unless Rack::Request.new(env).ssl?

    super
  end

  private

  def forbidden
    [403, { 'Content-Type' => 'text/plain', 'Content-Length' => '0' }, []]
  end
end
