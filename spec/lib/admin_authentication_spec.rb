require 'base64'
require 'rack/mock'
require File.expand_path('../../../lib/admin_authentication', __FILE__)

describe AdminAuthentication do
  let(:protected_application) do
    described_class.wrap(lambda do |env|
      [200, { 'Content-Type' => 'text/plain' }, [env['REMOTE_USER'].to_s]]
    end)
  end
  let(:request) { Rack::MockRequest.new(protected_application) }

  around do |example|
    previous_username = ENV['ADMIN_USERNAME']
    previous_password = ENV['ADMIN_PASSWORD']

    begin
      example.run
    ensure
      previous_username.nil? ? ENV.delete('ADMIN_USERNAME') : ENV['ADMIN_USERNAME'] = previous_username
      previous_password.nil? ? ENV.delete('ADMIN_PASSWORD') : ENV['ADMIN_PASSWORD'] = previous_password
    end
  end

  before do
    ENV['ADMIN_USERNAME'] = 'admin'
    ENV['ADMIN_PASSWORD'] = 'a long test password'
  end

  def authorization(credentials)
    "Basic #{Base64.strict_encode64(credentials)}"
  end

  it 'rejects an anonymous request before it reaches the application' do
    response = request.get('/admin')

    expect(response.status).to eq(401)
    expect(response['WWW-Authenticate']).to eq('Basic realm="Administration"')
    expect(response.body).to eq('')
  end

  it 'rejects an incorrect username or password' do
    ['other:a long test password', 'admin:wrong password'].each do |credentials|
      response = request.get('/admin', 'HTTP_AUTHORIZATION' => authorization(credentials))

      expect(response.status).to eq(401)
      expect(response.body).to eq('')
    end
  end

  it 'rejects malformed credentials without a password' do
    response = request.get('/admin', 'HTTP_AUTHORIZATION' => authorization('admin'))

    expect(response.status).to eq(401)
  end

  it 'rejects valid-looking credentials when configuration is absent' do
    ENV.delete('ADMIN_USERNAME')
    ENV.delete('ADMIN_PASSWORD')

    response = request.get('/admin', 'HTTP_AUTHORIZATION' => authorization('admin:a long test password'))

    expect(response.status).to eq(401)
  end

  it 'rejects a blank configured username or password' do
    [['', 'a long test password'], ['admin', '']].each do |username, password|
      ENV['ADMIN_USERNAME'] = username
      ENV['ADMIN_PASSWORD'] = password

      response = request.get('/admin', 'HTTP_AUTHORIZATION' => authorization("#{username}:#{password}"))

      expect(response.status).to eq(401)
    end
  end

  it 'allows a request with the configured administrator credentials' do
    response = request.get('/admin', 'HTTP_AUTHORIZATION' => authorization('admin:a long test password'))

    expect(response.status).to eq(200)
    expect(response.body).to eq('admin')
  end
end
