require 'base64'
require 'rack/mock'
require File.expand_path('../../../lib/admin_authentication', __FILE__)

describe AdminAuthentication do
  let(:application_calls) { [] }
  let(:protected_application) do
    calls = application_calls
    described_class.wrap(lambda do |env|
      calls << env['PATH_INFO']
      [200, { 'Content-Type' => 'text/plain' }, [env['REMOTE_USER'].to_s]]
    end)
  end
  let(:rack_request) { Rack::MockRequest.new(protected_application) }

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

  def get_secure(path, credentials = nil, env = {})
    env = { 'HTTPS' => 'on' }.merge(env)
    env['HTTP_AUTHORIZATION'] = authorization(credentials) if credentials
    rack_request.get(path, env)
  end

  it 'rejects an anonymous request before it reaches the application' do
    response = get_secure('/admin/resque')

    expect(response.status).to eq(401)
    expect(response['WWW-Authenticate']).to eq('Basic realm="Administration"')
    expect(application_calls).to be_empty
  end

  it 'rejects an incorrect username or password before it reaches the application' do
    ['other:a long test password', 'admin:wrong password'].each do |credentials|
      response = get_secure('/admin/resque', credentials)

      expect(response.status).to eq(401)
    end
    expect(application_calls).to be_empty
  end

  it 'rejects malformed credentials without a password before it reaches the application' do
    response = get_secure('/admin/resque', 'admin')

    expect(response.status).to eq(401)
    expect(application_calls).to be_empty
  end

  it 'rejects valid-looking credentials when configuration is absent' do
    ENV.delete('ADMIN_USERNAME')
    ENV.delete('ADMIN_PASSWORD')

    response = get_secure('/admin/resque', 'admin:a long test password')

    expect(response.status).to eq(401)
    expect(application_calls).to be_empty
  end

  it 'rejects a blank configured username or password' do
    [['', 'a long test password'], ['admin', '']].each do |username, password|
      ENV['ADMIN_USERNAME'] = username
      ENV['ADMIN_PASSWORD'] = password

      response = get_secure('/admin/resque', "#{username}:#{password}")

      expect(response.status).to eq(401)
    end
    expect(application_calls).to be_empty
  end

  it 'rejects a configured username that contains a colon' do
    ENV['ADMIN_USERNAME'] = 'admin:owner'

    response = get_secure('/admin/resque', 'admin:owner:a long test password')

    expect(response.status).to eq(401)
    expect(application_calls).to be_empty
  end

  it 'rejects credentials over HTTP before it reaches the application' do
    response = rack_request.get('/admin/resque', 'HTTP_AUTHORIZATION' => authorization('admin:a long test password'))

    expect(response.status).to eq(403)
    expect(response['WWW-Authenticate']).to be_nil
    expect(application_calls).to be_empty
  end

  it 'allows a request with the configured administrator credentials over HTTPS' do
    response = get_secure('/admin/resque', 'admin:a long test password')

    expect(response.status).to eq(200)
    expect(response.body).to eq('admin')
    expect(application_calls).to eq(['/admin/resque'])
  end

  it 'allows HTTPS terminated at a proxy with the configured credentials' do
    response = get_secure('/admin/resque', 'admin:a long test password', 'HTTPS' => 'off', 'HTTP_X_FORWARDED_PROTO' => 'https')

    expect(response.status).to eq(200)
    expect(application_calls).to eq(['/admin/resque'])
  end

  it 'authenticates a RailsAdmin controller over HTTPS with the same credentials' do
    controller = double(request: double(ssl?: true))
    expect(described_class).to receive(:valid?).with('admin', 'a long test password').and_return(true)
    expect(controller).to receive(:authenticate_or_request_with_http_basic)
      .with('Administration')
      .and_yield('admin', 'a long test password')
      .and_return(:authenticated)

    expect(described_class.authenticate(controller)).to eq(:authenticated)
  end

  it 'rejects a RailsAdmin controller over HTTP before it requests credentials' do
    controller = double(request: double(ssl?: false))
    expect(controller).to receive(:head).with(:forbidden).and_return(:forbidden)
    expect(controller).not_to receive(:authenticate_or_request_with_http_basic)

    expect(described_class.authenticate(controller)).to eq(:forbidden)
  end
end
